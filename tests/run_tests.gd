extends SceneTree
## Headless CLI test runner for Trailbound.
## Usage: godot --headless --path . --script res://tests/run_tests.gd

func _init() -> void:
	call_deferred("_execute")


func _execute() -> void:
	if root.get_node_or_null("GameData") == null:
		var gd_script := load("res://scripts/data/game_data.gd")
		var gd_node := gd_script.new()
		gd_node.name = "GameData"
		root.add_child(gd_node)

	var gs_node := root.get_node_or_null("GameState")
	if gs_node == null:
		var gs_script := load("res://scripts/autoload/game_state.gd")
		gs_node = gs_script.new()
		gs_node._headless_test_mode = true
		gs_node.name = "GameState"
		root.add_child(gs_node)
	else:
		gs_node._headless_test_mode = true

	var suite := load("res://tests/test_suite.gd")
	var summary: Dictionary = suite.run_all()
	print("==================================================")
	print("TRAILBOUND AUTOMATED TEST REPORT (%d/%d PASSED)" % [summary["passed"], summary["total"]])
	print("==================================================")
	for c in summary["cases"]:
		var badge := "PASS" if bool(c["passed"]) else "FAIL"
		print("[%s] %s" % [badge, c["name"]])
		print("   Expected: %s" % c["expected"])
		print("   Actual:   %s" % c["actual"])
	quit(0 if int(summary["failed"]) == 0 else 1)
