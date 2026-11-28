extends RefCounted
class_name StepTracker
## Handles hardware accelerometer step detection (where supported by the device)
## and clearly labeled simulation step tracking for desktop/QA testing.
##
## Platform limitation note: Standard Godot 4 does not expose OS background pedometer
## services (Android Health Connect / TYPE_STEP_COUNTER or iOS CMPedometer) without
## a native platform plugin. Foreground accelerometer step detection uses rhythmic
## cadence filtering to reject stationary noise and isolated shakes.

const SAMPLE_HZ: float = 30.0
const STEP_THRESHOLD_DELTA: float = 1.95
const MAX_SINGLE_SPIKE: float = 18.0
const MIN_STEP_INTERVAL_SEC: float = 0.34
const MAX_STEP_INTERVAL_SEC: float = 1.65
const GRAVITY_ALPHA: float = 0.88

var _gravity_estimate: Vector3 = Vector3(0.0, -9.81, 0.0)
var _last_step_time: float = -10.0
var _prev_delta: float = 0.0
var _rising: bool = false
var _candidate_streak: int = 0
var _sensor_available: bool = false
var _elapsed: float = 0.0

var auto_walk_sim_enabled: bool = false
var journey_sim_linked: bool = true
var sim_steps_per_second: float = 2.0
var _sim_accumulator: float = 0.0


func poll(delta: float, sensor_enabled: bool, is_traveling: bool = false) -> Dictionary:
	_elapsed += delta
	var sensor_steps := 0
	var sim_steps := 0

	if sensor_enabled:
		var accel := Input.get_accelerometer()
		if accel.length_squared() > 0.25:
			_sensor_available = true
			sensor_steps = _process_accelerometer_sample(accel)

	var should_sim := auto_walk_sim_enabled or (is_traveling and journey_sim_linked and not _sensor_available)
	if should_sim:
		_sim_accumulator += delta * sim_steps_per_second
		var whole := int(floor(_sim_accumulator))
		if whole > 0:
			_sim_accumulator -= float(whole)
			sim_steps = whole

	return {
		"sensor_steps": sensor_steps,
		"simulated_steps": sim_steps,
		"sensor_available": _sensor_available
	}


func is_sensor_available() -> bool:
	return _sensor_available or Input.get_accelerometer().length_squared() > 0.25


func _process_accelerometer_sample(accel: Vector3) -> int:
	_gravity_estimate = _gravity_estimate * GRAVITY_ALPHA + accel * (1.0 - GRAVITY_ALPHA)
	var linear_accel := accel - _gravity_estimate
	var mag := linear_accel.length()

	var detected := 0
	if mag > _prev_delta:
		_rising = true
	elif _rising:
		# Peak detected on transition from rising to falling
		_rising = false
		if _prev_delta >= STEP_THRESHOLD_DELTA and _prev_delta <= MAX_SINGLE_SPIKE:
			var dt := _elapsed - _last_step_time
			if dt >= MIN_STEP_INTERVAL_SEC:
				if dt <= MAX_STEP_INTERVAL_SEC:
					_candidate_streak += 1
				else:
					_candidate_streak = 1
				_last_step_time = _elapsed
				# Require at least 2 rhythmic peaks to reject single artificial shakes
				if _candidate_streak >= 2:
					detected = 1
	_prev_delta = mag
	return detected


func reset_buffers() -> void:
	_sim_accumulator = 0.0
	_candidate_streak = 0
	_rising = false
	_prev_delta = 0.0
