# Testing Trailbound with Android Step Counting (Godot 4.7)

Trailbound supports **two** Android step-counting modes out of the box:

## Option A — Immediate Test on Android Phone (Built-in Accelerometer, Zero Extra Build)
`project.godot` now has `sensors/enable_accelerometer=true` enabled, and `StepTracker` runs an orientation-independent scalar footstep detector (`Input.get_accelerometer()`).

1. On your Android phone, enable **Developer Options -> USB Debugging**, and connect via USB.
2. In **Godot 4.7**:
   - Ensure **Android Export Templates** are installed (`Editor -> Manage Export Templates`).
   - Add an **Android** preset (`Project -> Export... -> Add... -> Android`) or use **One-Click Deploy** (the Android icon at the top-right next to Play).
   - Run the game on your Android phone.
3. Open **Dev/Sim** in-game to see live telemetry (`Accel: ~9.81 m/s2 | Pulse Delta: ...`) and walk normally with your phone in hand or pocket—steps increment **Energy Cells**, **XP**, and **Journey Trail Progress** automatically!

## Option B — Native Android Hardware Step Counter (`Sensor.TYPE_STEP_COUNTER`)
For dedicated low-power OS pedometer hardware counting (`Sensor.TYPE_STEP_COUNTER`), compile the included Godot v2 Android plugin in `android_src/`:

1. Copy `godot-lib.template_release.aar` from your Godot 4.7 Android export template (or Maven `org.godotengine:godot:4.7.0.stable` if published) into `addons/trailbound_step_counter/android_src/libs/godot-lib.template_release.aar`.
2. Build the `.aar` with Gradle / Android Studio (`./gradlew assembleRelease`).
3. Copy the output `.aar` to:
   `addons/trailbound_step_counter/bin/trailbound-step-counter-release.aar`
4. Re-export your Android APK with **Use Gradle Build** enabled in Godot's Android export preset. `StepTracker` automatically detects `Engine.has_singleton("TrailboundStepCounter")` and switches to `TYPE_STEP_COUNTER`.
