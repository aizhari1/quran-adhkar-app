package com.example.quran_adhkar_app

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.EventChannel

/**
 * Streams the device heading in degrees (0 = north, clockwise) with the sensor's
 * own accuracy rating, so the screen can ask for a figure-eight calibration
 * when the reading is poor instead of pretending it is precise.
 *
 * The rotation vector is the fused sensor: it already merges the magnetometer
 * with the gyroscope and gravity, which is what stops the needle from jumping.
 * Phones without it fall back to accelerometer + magnetometer.
 */
class CompassChannel(context: Context) :
    EventChannel.StreamHandler, SensorEventListener {

    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var sink: EventChannel.EventSink? = null
    private val main = Handler(Looper.getMainLooper())

    private val rotationSensor =
        sensorManager.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
    private val accelerometer =
        sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
    private val magnetometer =
        sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD)

    private val rotationMatrix = FloatArray(9)
    private val orientation = FloatArray(3)
    private var gravity: FloatArray? = null
    private var geomagnetic: FloatArray? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        sink = events
        val usable = rotationSensor != null ||
            (accelerometer != null && magnetometer != null)
        events?.success(mapOf("available" to usable))
        if (!usable) return
        if (rotationSensor != null) {
            sensorManager.registerListener(
                this, rotationSensor, SensorManager.SENSOR_DELAY_UI
            )
        } else {
            accelerometer?.let {
                sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
            }
            magnetometer?.let {
                sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
            }
        }
    }

    override fun onCancel(arguments: Any?) {
        sensorManager.unregisterListener(this)
        sink = null
        gravity = null
        geomagnetic = null
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onSensorChanged(event: SensorEvent) {
        when (event.sensor.type) {
            Sensor.TYPE_ROTATION_VECTOR -> {
                SensorManager.getRotationMatrixFromVector(rotationMatrix, event.values)
                SensorManager.getOrientation(rotationMatrix, orientation)
                emit(orientation[0], event.accuracy)
            }
            Sensor.TYPE_ACCELEROMETER -> {
                gravity = event.values.clone()
                emitFromRaw(event.accuracy)
            }
            Sensor.TYPE_MAGNETIC_FIELD -> {
                geomagnetic = event.values.clone()
                emitFromRaw(event.accuracy)
            }
        }
    }

    private fun emitFromRaw(accuracy: Int) {
        val g = gravity ?: return
        val m = geomagnetic ?: return
        if (!SensorManager.getRotationMatrix(rotationMatrix, null, g, m)) return
        SensorManager.getOrientation(rotationMatrix, orientation)
        emit(orientation[0], accuracy)
    }

    private fun emit(azimuthRadians: Float, accuracy: Int) {
        var degrees = Math.toDegrees(azimuthRadians.toDouble()).toFloat()
        if (degrees < 0f) degrees += 360f
        val payload = mapOf(
            "available" to true,
            "heading" to degrees.toDouble(),
            "accuracy" to accuracy
        )
        main.post { sink?.success(payload) }
    }
}
