package com.example.quran_adhkar_app

import android.app.Activity
import android.os.Build
import ai.quranlab.tajweedformer.TajweedClient
import ai.quranlab.tajweedformer.TajweedDecoded
import ai.quranlab.tajweedformer.TajweedError
import ai.quranlab.tajweedformer.TajweedModel
import ai.quranlab.tajweedformer.TajweedSession
import ai.quranlab.tajweedformer.TajweedSessionOptions
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext

/**
 * TajweedFormer V4, the Quran Lab recogniser, behind one channel.
 *
 * The app pushes the samples it already recorded (16 kHz mono floats) and gets
 * back what the model heard: the sounds with their times and confidence. The
 * comparison with the ayah is the app's, done in Dart; the SDK judges nothing.
 *
 * Off until the key is in the build: without a key the methods answer
 * `unavailable` and the app keeps using the sherpa model.
 */
class TajweedChannel private constructor(
    private val activity: Activity,
    messenger: BinaryMessenger,
) {
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    private var sink: EventChannel.EventSink? = null
    private var session: TajweedSession? = null

    private val client: TajweedClient? get() = sharedClient
    private val model: TajweedModel? get() = sharedModel

    /** The client of the process: a second one while the first is open is
     *  `client_exists`, and the activity's engine can be made again. */
    private suspend fun openModel(): TajweedModel {
        sharedModel?.let { return it }
        val c = sharedClient ?: TajweedClient(
            activity.applicationContext,
            BuildConfig.QURANLAB_KEY,
        ).also { sharedClient = it }
        // On the device already: this opens it, and needs the network only for
        // the first open's lease.
        val opened = c.model()
        sharedModel = opened
        return opened
    }

    private val hasKey: Boolean get() = BuildConfig.QURANLAB_KEY.isNotEmpty()

    private fun emit(event: Map<String, Any?>) {
        sink?.success(event)
    }

    private fun failure(e: Throwable): Map<String, Any?> {
        val error = e as? TajweedError
        return mapOf(
            "code" to (error?.code ?: "failed"),
            "message" to (error?.message ?: e.message ?: "failed"),
            "fix" to (error?.fix ?: ""),
        )
    }

    /** Downloads the model once, reporting how far it has got. */
    private fun prepare(result: MethodChannel.Result) {
        if (!hasKey) {
            result.error("unavailable", "no Quran Lab key in this build", null)
            return
        }
        scope.launch {
            try {
                if (model == null) {
                    val c = sharedClient ?: TajweedClient(
                        activity.applicationContext,
                        BuildConfig.QURANLAB_KEY,
                    ).also { sharedClient = it }
                    c.prefetch { done, total ->
                        emit(mapOf("type" to "progress", "done" to done, "total" to total))
                    }
                    sharedModel = c.model()
                }
                emit(mapOf("type" to "ready"))
                result.success(true)
            } catch (e: Throwable) {
                emit(failure(e) + mapOf("type" to "failed"))
                result.error("prepare_failed", e.message ?: "prepare failed", failure(e))
            }
        }
    }

    /** The expected sounds of one ayah, in order, and the id that separates words. */
    private fun units(surah: Int, ayah: Int, result: MethodChannel.Result) {
        scope.launch {
            try {
                val m = openModel()
                val out = withContext(Dispatchers.Default) {
                    val reference = m.reference
                        ?: throw IllegalStateException("this build carries no reference data")
                    // 4.1 keeps the reference as a pack; units() throws
                    // reference_missing until it is on the device.
                    if (!reference.isDownloaded) reference.fetch()
                    val ids = reference.units(surah, ayah)
                    mapOf(
                        "units" to ids.toList(),
                        "wordBar" to m.tokens.wordBar,
                    )
                }
                result.success(out)
            } catch (e: Throwable) {
                result.error("units_failed", e.message ?: "units failed",
                    failure(e) + mapOf("step" to "units"))
            }
        }
    }

    /** One take: the samples in, what the model heard out. */
    private fun recognize(samples: FloatArray, sampleRate: Int, result: MethodChannel.Result) {
        if (samples.isEmpty()) {
            result.success(mapOf("tokens" to emptyList<Map<String, Any?>>()))
            return
        }
        scope.launch {
            try {
                val m = openModel()
                val tokens = withContext(Dispatchers.Default) {
                    val take = m.session(TajweedSessionOptions(sampleRate = sampleRate))
                    session = take
                    var last: TajweedDecoded? = null
                    val collect = launch {
                        take.chunks.collect { chunk -> last = chunk.decoded }
                    }
                    take.push(samples)
                    take.finish()
                    collect.join()
                    session = null
                    (last?.tokens ?: emptyList()).map { t ->
                        mapOf(
                            "id" to t.id,
                            "name" to t.name,
                            "firstMs" to t.firstMs,
                            "lastMs" to t.lastMs,
                            "confidence" to t.confidence.toDouble(),
                        )
                    }
                }
                result.success(mapOf("tokens" to tokens))
            } catch (e: Throwable) {
                session = null
                result.error("recognize_failed", e.message ?: "recognize failed",
                    failure(e) + mapOf("step" to "recognize"))
            }
        }
    }

    private fun cancel(result: MethodChannel.Result) {
        try {
            session?.cancel()
        } catch (_: Throwable) {
        }
        session = null
        result.success(null)
    }

    private fun register(messenger: BinaryMessenger) {
        EventChannel(messenger, EVENTS).setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                sink = events
            }

            override fun onCancel(arguments: Any?) {
                sink = null
            }
        })
        MethodChannel(messenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(
                    mapOf(
                        "key" to hasKey,
                        "android" to Build.VERSION.SDK_INT,
                        "abis" to Build.SUPPORTED_ABIS.toList(),
                    )
                )
                "prepare" -> prepare(result)
                "units" -> units(call.argument<Int>("surah") ?: 0, call.argument<Int>("ayah") ?: 0, result)
                "recognize" -> {
                    // A typed list arrives as a Float64List, a plain one as a List.
                    val raw = call.argument<List<Double>>("samples")
                        ?: call.argument<DoubleArray>("samples")?.toList()
                        ?: emptyList()
                    val floats = FloatArray(raw.size) { raw[it].toFloat() }
                    recognize(floats, call.argument<Int>("sampleRate") ?: 16000, result)
                }
                "cancel" -> cancel(result)
                else -> result.notImplemented()
            }
        }
    }

    companion object {
        private const val CHANNEL = "athkar/tajweed"
        private const val EVENTS = "athkar/tajweed_events"

        /** The one client and the one open model of the process. */
        @Volatile private var sharedClient: TajweedClient? = null
        @Volatile private var sharedModel: TajweedModel? = null

        fun register(activity: Activity, messenger: BinaryMessenger) {
            TajweedChannel(activity, messenger).register(messenger)
        }
    }
}
