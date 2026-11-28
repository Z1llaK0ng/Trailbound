extends RefCounted
class_name StepTracker
## Multi-tier step tracking system for Trailbound:
##   1) Native Android Hardware Step Counter (Engine singleton "TrailboundStepCounter"
##      using Android Sensor.TYPE_STEP_COUNTER / TYPE_STEP_DETECTOR when plugin .aar is installed)
##   2) Built-in Godot Android Accelerometer peak-cadence detector (Input.get_accelerometer(),
##      enabled via project.godot sensors/enable_accelerometer=true — works immediately in APK/USB deploy)
##   3) Clearly labeled Simulation Mode for desktop/QA testing.

const PLUGIN_SINGLETON_NAME: String = "TrailboundStepCounter"

const STEP_THRESHOLD_DELTA: float = 1.45
const MAX_SINGLE_SPIKE: float = 16.0
const MIN_STEP_INTERVAL_SEC: float = 0.30
const MAX_STEP_INTERVAL_SEC: float = 1.80
const SCALAR_GRAVITY_ALPHA: float = 0.90

var _gravity_scalar: float = 9.81
var _last_step_time: float = -10.0
var _prev_delta: float = 0.0
var _last_live_delta: float = 0.0
var _last_accel_len: float = 0.0
var _rising: bool = false
var _candidate_streak: int = 0
var _sensor_available: bool = false
var _elapsed: float = 0.0

var _android_plugin: Object = null
var _plugin_checked: bool = false
var _plugin_started: bool = false

var auto_walk_sim_enabled: bool = false
var journey_sim_linked: bool = true
var sim_steps_per_second: float = 2.0
var _sim_accumulator: float = 0.0


func _ensure_android_plugin() -> void:
	if _plugin_checked:
		return
	_plugin_checked = true
	if Engine.has_singleton(PLUGIN_SINGLETON_NAME):
		_android_plugin = Engine.get_singleton(PLUGIN_SINGLETON_NAME)
		if _android_plugin != null and _android_plugin.has_method("startStepCounter"):
			_android_plugin.call("startStepCounter")
			_plugin_started = true


func has_native_step_plugin() -> bool:
	_ensure_android_plugin()
	return _android_plugin != null


func request_android_permission() -> String:
	_ensure_android_plugin()
	if _android_plugin != null and _android_plugin.has_method("requestActivityPermission"):
		_android_plugin.call("requestActivityPermission")
		return "Requested Android ACTIVITY_RECOGNITION permission."
	if OS.get_name() == "Android":
		OS.request_permissions()
		return "Requested Godot Android runtime permissions (Accelerometer fallback active)."
	return "Running on %s (Android permissions apply on Android devices)." % OS.get_name()


func poll(delta: float, sensor_enabled: bool, is_traveling: bool = false) -> Dictionary:
	_elapsed += delta
	var sensor_steps := 0
	var sim_steps := 0

	if sensor_enabled:
		_ensure_android_plugin()
		if _android_plugin != null and _plugin_started:
			if _android_plugin.has_method("consumePendingSteps"):
				var hw_steps := int(_android_plugin.call("consumePendingSteps"))
				if hw_steps > 0:
					_sensor_available = true
					sensor_steps += hw_steps
		else:
			var accel := Input.get_accelerometer()
			var alen := accel.length()
			_last_accel_len = alen
			if alen > 0.5:
				_sensor_available = true
				sensor_steps = _process_accelerometer_sample(alen)

	var should_sim := auto_walk_sim_enabled or (is_traveling and journey_sim_linked and not is_sensor_available())
	if should_sim:
		_sim_accumulator += delta * sim_steps_per_second
		var whole := int(floor(_sim_accumulator))
		if whole > 0:
			_sim_accumulator -= float(whole)
			sim_steps = whole

	return {
		"sensor_steps": sensor_steps,
		"simulated_steps": sim_steps,
		"sensor_available": is_sensor_available()
	}


func is_sensor_available() -> bool:
	_ensure_android_plugin()
	if _android_plugin != null:
		return true
	if _sensor_available:
		return true
	return Input.get_accelerometer().length() > 0.5


func get_sensor_source_label() -> String:
	_ensure_android_plugin()
	if _android_plugin != null:
		return "Android Hardware Step Counter (TYPE_STEP_COUNTER)"
	if OS.get_name() == "Android" or is_sensor_available():
		return "Android Accelerometer Step Detector (Live)"
	return "Not Detected (Desktop — Use [SIM] Controls)"


func get_telemetry_summary() -> String:
	if has_native_step_plugin():
		return "Native Android Step Sensor Active"
	return "Accel: %.2f m/s2 | Pulse Delta: %.2f" % [_last_accel_len, _last_live_delta]


func _process_accelerometer_sample(accel_len: float) -> int:
	# Orientation-independent scalar gravity tracking for handheld/pocket walking
	_gravity_scalar = _gravity_scalar * SCALAR_GRAVITY_ALPHA + accel_len * (1.0 - SCALAR_GRAVITY_ALPHA)
	var mag := absf(accel_len - _gravity_scalar)
	_last_live_delta = mag

	var detected := 0
	if mag > _prev_delta:
		_rising = true
	elif _rising:
		_rising = false
		if _prev_delta >= STEP_THRESHOLD_DELTA and _prev_delta <= MAX_SINGLE_SPIKE:
			var dt := _elapsed - _last_step_time
			if dt >= MIN_STEP_INTERVAL_SEC:
				if dt <= MAX_STEP_INTERVAL_SEC:
					_candidate_streak += 1
				else:
					_candidate_streak = 1
				_last_step_time = _elapsed
				# Require 2 rhythmic footstep peaks to filter out stationary bumps/shakes
				if _candidate_streak >= 2:
					detected = 1
	_prev_delta = mag
	return detected


func reset_buffers() -> void:
	_sim_accumulator = 0.0
	_candidate_streak = 0
	_rising = false
	_prev_delta = 0.0
	_last_live_delta = 0.0
