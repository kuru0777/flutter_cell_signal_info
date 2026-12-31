package com.kuru0777.flutter_cell_signal_info

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.display.DisplayManager
import android.view.Display
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.atan2

/** Streams the compass heading. The sensor runs only while Dart listens. */
internal class HeadingReader(context: Context) : EventChannel.StreamHandler, SensorEventListener {
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
    private val displays = context.getSystemService(Context.DISPLAY_SERVICE) as? DisplayManager
    private val rotation = FloatArray(9)
    private var sink: EventChannel.EventSink? = null

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        val sensor = sensors?.getDefaultSensor(Sensor.TYPE_ROTATION_VECTOR)
            ?: sensors?.getDefaultSensor(Sensor.TYPE_GEOMAGNETIC_ROTATION_VECTOR)
        if (sensor == null) {
            events.error("UNSUPPORTED", "This device has no compass", null)
            return
        }
        sink = events
        sensors?.registerListener(this, sensor, SensorManager.SENSOR_DELAY_UI)
    }

    override fun onCancel(arguments: Any?) {
        sensors?.unregisterListener(this)
        sink = null
    }

    override fun onSensorChanged(event: SensorEvent) {
        SensorManager.getRotationMatrixFromVector(rotation, event.values)
        val display = displays?.getDisplay(Display.DEFAULT_DISPLAY)?.rotation ?: Surface.ROTATION_0
        // The fifth value is the estimated error in radians, or -1 when there is none.
        val accuracy = event.values.getOrNull(4)?.takeIf { it >= 0 }
        sink?.success(
            mapOf(
                "degrees" to headingDegrees(rotation, display),
                "accuracyDegrees" to accuracy?.let { Math.toDegrees(it.toDouble()) },
            ),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor, accuracy: Int) = Unit
}

/**
 * Degrees clockwise from magnetic north for a rotation matrix from [SensorManager].
 *
 * The top edge gives no heading when the phone stands upright, and the back camera gives none
 * when it lies flat. The sum of the two directions works at every tilt in between.
 */
internal fun headingDegrees(rotation: FloatArray, displayRotation: Int): Double {
    // Column 0 is the device's x axis in the world, 1 is y and 2 is z. Row 0 is east, 1 is north.
    fun up(row: Int): Float = when (displayRotation) {
        Surface.ROTATION_90 -> rotation[row * 3]
        Surface.ROTATION_180 -> -rotation[row * 3 + 1]
        Surface.ROTATION_270 -> -rotation[row * 3]
        else -> rotation[row * 3 + 1]
    }
    val east = up(0) - rotation[2]
    val north = up(1) - rotation[5]
    return (Math.toDegrees(atan2(east, north).toDouble()) + 360) % 360
}
