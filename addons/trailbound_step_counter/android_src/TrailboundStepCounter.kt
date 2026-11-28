package com.trailbound.stepcounter

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import org.godotengine.godot.Godot
import org.godotengine.godot.plugin.GodotPlugin
import org.godotengine.godot.plugin.UsedByGodot
import java.util.concurrent.atomic.AtomicInteger

/**
 * Godot 4 Android v2 plugin exposing Android's dedicated hardware step-counter
 * chip (Sensor.TYPE_STEP_COUNTER with Sensor.TYPE_STEP_DETECTOR fallback).
 */
class TrailboundStepCounter(godot: Godot) : GodotPlugin(godot), SensorEventListener {

    private val pendingSteps = AtomicInteger(0)
    private var sensorManager: SensorManager? = null
    private var stepCounterSensor: Sensor? = null
    private var stepDetectorSensor: Sensor? = null
    private var lastCounterTotal: Float = -1f
    private var registered = false

    override fun getPluginName(): String = "TrailboundStepCounter"

    @UsedByGodot
    fun requestActivityPermission() {
        val act = activity ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            val granted = ContextCompat.checkSelfPermission(
                act,
                Manifest.permission.ACTIVITY_RECOGNITION
            ) == PackageManager.PERMISSION_GRANTED
            if (!granted) {
                ActivityCompat.requestPermissions(
                    act,
                    arrayOf(Manifest.permission.ACTIVITY_RECOGNITION),
                    4701
                )
            }
        }
    }

    @UsedByGodot
    fun startStepCounter(): Boolean {
        val act = activity ?: return false
        requestActivityPermission()
        if (sensorManager == null) {
            sensorManager = act.getSystemService(Context.SENSOR_SERVICE) as? SensorManager
        }
        val sm = sensorManager ?: return false
        if (registered) return true

        stepCounterSensor = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (stepCounterSensor != null) {
            registered = sm.registerListener(this, stepCounterSensor, SensorManager.SENSOR_DELAY_NORMAL)
            return registered
        }

        stepDetectorSensor = sm.getDefaultSensor(Sensor.TYPE_STEP_DETECTOR)
        if (stepDetectorSensor != null) {
            registered = sm.registerListener(this, stepDetectorSensor, SensorManager.SENSOR_DELAY_NORMAL)
            return registered
        }
        return false
    }

    @UsedByGodot
    fun consumePendingSteps(): Int {
        return pendingSteps.getAndSet(0)
    }

    override fun onSensorChanged(event: SensorEvent?) {
        val ev = event ?: return
        if (ev.sensor.type == Sensor.TYPE_STEP_COUNTER && ev.values.isNotEmpty()) {
            val total = ev.values[0]
            if (lastCounterTotal < 0f) {
                // Baseline established on first sensor reading to avoid counting boot-time history
                lastCounterTotal = total
            } else {
                val delta = (total - lastCounterTotal).toInt()
                if (delta > 0) {
                    pendingSteps.addAndGet(delta)
                    lastCounterTotal = total
                } else if (total < lastCounterTotal) {
                    // Device reboot reset cumulative counter
                    lastCounterTotal = total
                }
            }
        } else if (ev.sensor.type == Sensor.TYPE_STEP_DETECTOR) {
            pendingSteps.incrementAndGet()
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onMainDestroy() {
        sensorManager?.unregisterListener(this)
        registered = false
        super.onMainDestroy()
    }
}
