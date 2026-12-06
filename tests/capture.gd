extends Node
## Renders reference screenshots of the battle screen (run under a virtual display):
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 720x1280 res://tests/capture.tscn

var view: Control
var out_dir := "user://shots"

func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out_dir))
	view = load("res://scenes/battle.tscn").instantiate()
	add_child(view)
	_run()

func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [out_dir, name])
	print("[capture] ", ProjectSettings.globalize_path("%s/%s.png" % [out_dir, name]))

func _wait(t: float) -> void:
	await get_tree().create_timer(t).timeout

func _wait_for_player(limit := 20.0) -> void:
	var t := 0.0
	while not view._can_act() and t < limit:
		await _wait(0.1)
		t += 0.1

func _run() -> void:
	view.start_battle(4242)
	await _wait_for_player()
	await _wait(0.3)
	await _shot("01_player_turn")
	# Surge: open the branch picker.
	view.battle.sp = 5
	view._refresh_controls()
	view._on_surge()
	await _wait(0.3)
	await _shot("02_branch_picker")
	view._do_surge("A")
	await _wait(0.45)
	await _shot("03_surge")
	await _wait(0.6)
	view._on_skill()
	await _wait(0.75)
	await _shot("04_skill_hit")
	var t := 0.0
	var shot_taken := false
	while view.battle.result == "" and t < 300.0:
		if view._can_act():
			view.debug_ai_turn()
		await _wait(0.25)
		t += 0.25
		if not shot_taken and t > 9.0:
			shot_taken = true
			await _shot("05_mid_battle")
	await _wait(1.0)
	await _shot("06_end")
	get_tree().quit()
