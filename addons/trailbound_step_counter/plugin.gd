@tool
extends EditorPlugin

var _export_plugin: EditorExportPlugin


func _enter_tree() -> void:
	_export_plugin = AndroidStepExportPlugin.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null


class AndroidStepExportPlugin extends EditorExportPlugin:
	const AAR_DEBUG_PATH := "res://addons/trailbound_step_counter/bin/trailbound-step-counter-debug.aar"
	const AAR_RELEASE_PATH := "res://addons/trailbound_step_counter/bin/trailbound-step-counter-release.aar"

	func _get_name() -> String:
		return "TrailboundStepCounter"

	func _supports_platform(platform: EditorExportPlatform) -> bool:
		return platform is EditorExportPlatformAndroid

	func _get_android_libraries(_platform: EditorExportPlatform, debug: bool) -> PackedStringArray:
		var candidate := AAR_DEBUG_PATH if debug else AAR_RELEASE_PATH
		if FileAccess.file_exists(candidate):
			return PackedStringArray([candidate])
		if FileAccess.file_exists(AAR_RELEASE_PATH):
			return PackedStringArray([AAR_RELEASE_PATH])
		return PackedStringArray()

	func _get_android_manifest_element_contents(_platform: EditorExportPlatform, _debug: bool) -> String:
		return "<uses-permission android:name=\"android.permission.ACTIVITY_RECOGNITION\" />\n<uses-feature android:name=\"android.hardware.sensor.stepcounter\" android:required=\"false\" />\n<uses-feature android:name=\"android.hardware.sensor.accelerometer\" android:required=\"false\" />"
