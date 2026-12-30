extends SceneTree
const Store = preload("res://scripts/persistence.gd")
var bad := 0
func check(v: bool, label: String) -> void:
	if v:
		print("PASS: ",label)
	else:
		bad += 1
		printerr("FAIL: ",label)
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	Store.path_prefix = "user://tamago_release_test_%d" % Time.get_ticks_usec()
	var state = preload("res://scripts/care_state.gd").new()
	state.advance_test(3600.0)
	state.bests.snack = 49
	state.bests.hop = 1
	state.sound_enabled = false
	Store.save_state(state)
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(not main.developer_clock and main.debug_buttons.is_empty(),"release UI omits developer clock buttons")
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	main._unhandled_key_input(key)
	check(main.room.preview.is_empty(), "release ignores environment preview")
	check(main.state.clock_shift == 0.0 and not main.clock_label.text.contains("Test"),"release mode restores real local clock")
	var day: int = main.state.day()
	main.advance_test()
	check(main.state.day() == day,"release mode blocks time advancement")
	check(main.footer_bests.text.contains("49") and main.footer_bests.text.contains("1"),"release footer displays saved personal bests")
	check(not main.sfx.enabled and main.sound_button.text.contains("Off"),"release mode restores existing mute setting")
	var fits := true
	for child in main.get_children():
		if child is Control:
			var rect: Rect2 = child.get_rect()
			if rect.position.x < 0 or rect.position.y < 0 or rect.end.x > 360.01 or rect.end.y > 640.01:
				fits = false
	check(fits,"release controls fit portrait viewport")
	main.sfx.stop_all()
	main.queue_free()
	await process_frame
	for suffix in [".json",".backup.json",".tmp"]:
		var path: String = Store.path_prefix + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT: ",7-bad,"/7 passed")
	quit(1 if bad else 0)
