package com.example.quran_adhkar_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.VpnService
import android.os.Build
import android.os.ParcelFileDescriptor
import androidx.core.app.NotificationCompat
import java.io.FileInputStream
import java.io.FileOutputStream
import java.net.DatagramPacket
import java.net.DatagramSocket
import java.net.InetAddress
import java.util.concurrent.Executors

/**
 * A DNS filter that works in every app on the phone.
 *
 * An app cannot stop another app from drawing something. The only lever Android
 * gives one app over the whole device is a VpnService, so this is what this is:
 * a local tunnel that carries DNS and nothing else. It adds a single /32 route
 * for its own DNS address, which means every other packet on the device never
 * enters the tunnel at all — no proxying, no slowdown of ordinary traffic.
 *
 * Every query is answered by a family resolver that refuses adult domains, so a
 * name is blocked before any app can connect to it. What this cannot do is
 * documented in docs/CONTENT_BLOCKER.md, and the screen that switches it on
 * repeats it: it stops names, not raw IPs, not apps with their own encrypted
 * DNS, and not content inside a site that is otherwise allowed.
 */
class ContentFilterService : VpnService() {

    companion object {
        const val ACTION_START = "com.example.quran_adhkar_app.CONTENT_FILTER_START"
        const val ACTION_STOP = "com.example.quran_adhkar_app.CONTENT_FILTER_STOP"

        private const val CHANNEL_ID = "content_filter"
        private const val NOTIFICATION_ID = 4711
        private const val VPN_ADDRESS = "10.111.222.1"
        private const val DNS_ADDRESS = "10.111.222.2"

        /** Cloudflare for Families: 1.1.1.3 blocks malware and adult content. */
        private val UPSTREAM = listOf("1.1.1.3", "1.0.0.3")

        @Volatile
        var running = false
            private set

        private fun prefs(context: Context) =
            context.getSharedPreferences("content_filter", Context.MODE_PRIVATE)

        /** What the user asked for, which outlives the process. */
        fun isEnabled(context: Context) = prefs(context).getBoolean("enabled", false)

        private fun setEnabled(context: Context, on: Boolean) {
            prefs(context).edit().putBoolean("enabled", on).apply()
        }

        /**
         * off      — not running and not asked for
         * waiting  — asked for, but the tunnel is not up (permission revoked,
         *            another VPN took over, or the service was killed)
         * on       — the tunnel is up and answering DNS
         */
        fun status(context: Context): String = when {
            running -> "on"
            isEnabled(context) -> "waiting"
            else -> "off"
        }

        fun start(context: Context) {
            setEnabled(context, true)
            val intent = Intent(context, ContentFilterService::class.java)
                .setAction(ACTION_START)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun stop(context: Context) {
            setEnabled(context, false)
            context.startService(
                Intent(context, ContentFilterService::class.java).setAction(ACTION_STOP)
            )
        }
    }

    private var tunnel: ParcelFileDescriptor? = null
    private var worker: Thread? = null

    /** A slow resolver answer must not hold up the next app's lookup. */
    private val resolvers = Executors.newFixedThreadPool(4)

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                shutdown()
                return START_NOT_STICKY
            }
            else -> {
                setEnabled(this, true)
                startForeground(NOTIFICATION_ID, buildNotification())
                if (tunnel == null) openTunnel()
            }
        }
        return START_STICKY
    }

    private fun openTunnel() {
        val builder = Builder()
            .setSession("حجب المحتوى")
            .setMtu(1500)
            .addAddress(VPN_ADDRESS, 32)
            .addDnsServer(DNS_ADDRESS)
            // The whole trick: only our own DNS address is routed into the
            // tunnel, so ordinary traffic is untouched and needs no forwarding.
            .addRoute(DNS_ADDRESS, 32)
        val fd = try {
            builder.establish()
        } catch (e: Exception) {
            null
        }
        if (fd == null) {
            running = false
            setEnabled(this, false)
            stopSelf()
            return
        }
        tunnel = fd
        running = true
        worker = Thread({ pump(fd) }, "content-filter-dns").also { it.start() }
    }

    private fun buildNotification(): android.app.Notification {
        val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "حجب المحتوى",
                NotificationManager.IMPORTANCE_LOW,
            ).apply {
                description = "يظهر طول ما الفلتر شغّال، لأن أندرويد يطلب إشعاراً لأي VPN."
                setShowBadge(false)
            }
            manager.createNotificationChannel(channel)
        }
        val open = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat)
            .setLargeIcon(Notifications.largeIcon(this))
            .setContentTitle("فلتر المحتوى شغّال")
            .setContentText("بيحجب النطاقات الإباحية في كل التطبيقات. إيقافه من جوّه التطبيق.")
            .setOngoing(true)
            .setShowWhen(false)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .setContentIntent(open)
            .build()
    }

    private fun pump(fd: ParcelFileDescriptor) {
        val input = FileInputStream(fd.fileDescriptor)
        val output = FileOutputStream(fd.fileDescriptor)
        val buffer = ByteArray(32767)
        try {
            while (running) {
                val length = input.read(buffer)
                if (length <= 0) continue
                val packet = buffer.copyOf(length)
                if (packet.size < 28) continue
                val version = (packet[0].toInt() and 0xF0) shr 4
                if (version != 4) continue // IPv6 fixes are not needed for DNS here
                val headerLength = (packet[0].toInt() and 0x0F) * 4
                if (packet.size < headerLength + 8) continue
                val protocol = packet[9].toInt() and 0xFF
                if (protocol != 17) continue // UDP only; DNS over TCP is left alone
                val dst = InetAddress.getByAddress(packet.copyOfRange(16, 20))
                if (dst.hostAddress != DNS_ADDRESS) continue
                val srcPort = ((packet[headerLength].toInt() and 0xFF) shl 8) or
                    (packet[headerLength + 1].toInt() and 0xFF)
                val dstPort = ((packet[headerLength + 2].toInt() and 0xFF) shl 8) or
                    (packet[headerLength + 3].toInt() and 0xFF)
                if (dstPort != 53) continue
                val query = packet.copyOfRange(headerLength + 8, packet.size)
                resolvers.execute {
                    val answer = ask(query) ?: return@execute
                    val reply = buildReply(packet, headerLength, srcPort, dstPort, answer)
                    try {
                        output.write(reply)
                    } catch (_: Exception) {
                    }
                }
            }
        } catch (_: Exception) {
            // The tunnel was closed under us (revoked, or another VPN took over).
        } finally {
            running = false
        }
    }

    /** Asks the family resolver, and falls back to the second one if it is slow. */
    private fun ask(query: ByteArray): ByteArray? {
        for (upstream in UPSTREAM) {
            var socket: DatagramSocket? = null
            try {
                socket = DatagramSocket()
                protect(socket)
                socket.soTimeout = 3000
                val address = InetAddress.getByName(upstream)
                socket.send(DatagramPacket(query, query.size, address, 53))
                val response = ByteArray(4096)
                val packet = DatagramPacket(response, response.size)
                socket.receive(packet)
                return response.copyOf(packet.length)
            } catch (_: Exception) {
                // try the next resolver
            } finally {
                socket?.close()
            }
        }
        return null
    }

    /** Rebuilds the original packet with the answer in it, sender and receiver swapped. */
    private fun buildReply(
        request: ByteArray,
        headerLength: Int,
        srcPort: Int,
        dstPort: Int,
        answer: ByteArray,
    ): ByteArray {
        val total = headerLength + 8 + answer.size
        val reply = ByteArray(total)
        System.arraycopy(request, 0, reply, 0, headerLength + 8)
        // Swap addresses.
        System.arraycopy(request, 16, reply, 12, 4)
        System.arraycopy(request, 12, reply, 16, 4)
        // Swap ports.
        reply[headerLength] = (dstPort shr 8).toByte()
        reply[headerLength + 1] = dstPort.toByte()
        reply[headerLength + 2] = (srcPort shr 8).toByte()
        reply[headerLength + 3] = srcPort.toByte()
        // Lengths.
        reply[2] = (total shr 8).toByte()
        reply[3] = total.toByte()
        reply[headerLength + 4] = ((8 + answer.size) shr 8).toByte()
        reply[headerLength + 5] = (8 + answer.size).toByte()
        // A UDP checksum of zero means "not computed", which IPv4 allows.
        reply[headerLength + 6] = 0
        reply[headerLength + 7] = 0
        System.arraycopy(answer, 0, reply, headerLength + 8, answer.size)
        // IP header checksum.
        reply[10] = 0
        reply[11] = 0
        var sum = 0
        var i = 0
        while (i < headerLength) {
            sum += ((reply[i].toInt() and 0xFF) shl 8) or (reply[i + 1].toInt() and 0xFF)
            i += 2
        }
        while (sum shr 16 != 0) sum = (sum and 0xFFFF) + (sum shr 16)
        val checksum = sum.inv() and 0xFFFF
        reply[10] = (checksum shr 8).toByte()
        reply[11] = checksum.toByte()
        return reply
    }

    private fun shutdown() {
        running = false
        setEnabled(this, false)
        worker?.interrupt()
        worker = null
        try {
            tunnel?.close()
        } catch (_: Exception) {
        }
        tunnel = null
        stopForeground(true)
        stopSelf()
    }

    override fun onRevoke() {
        // Another VPN took over, or the user revoked consent in system settings.
        running = false
        try {
            tunnel?.close()
        } catch (_: Exception) {
        }
        tunnel = null
        stopForeground(true)
        stopSelf()
        super.onRevoke()
    }

    override fun onDestroy() {
        running = false
        try {
            tunnel?.close()
        } catch (_: Exception) {
        }
        tunnel = null
        resolvers.shutdownNow()
        super.onDestroy()
    }
}
