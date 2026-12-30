extends SceneTree

const Store = preload("res://scripts/persistence.gd")
var failures := 0
var checks := 0

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL: ", description)
	else:
		print("PASS: ", description)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	# Use a separate test save path; never touch a player save.
	Store.path_prefix = "user://tamago_test_%d" % Time.get_ticks_usec()
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	main.set_process(false)
	if main.state.sound_enabled: main.toggle_sound()
	await process_frame
	var room = main.room
	var center: Vector2 = room.door.get_global_rect().get_center()
	await tap(center)
	check(not room.door.visible and main.active_play == null, "egg cannot exit")
	main.hatch_buddy("Bumble", 0)
	await process_frame
	check(room.door.size == Vector2(70,95) and room.door.get_rect().has_point(Vector2(87,98)), "portrait target includes knob")
	await tap(room.get_global_transform() * Vector2(168,60))
	check(main.active_play == null, "window is inert")
	await tap(center)
	check(is_instance_valid(main.active_play) and not main.state.chores.play, "door opens selection without awarding care")
	await tap(main.active_play.get_global_transform() * Vector2(180,585))
	check(main.active_play == null, "back returns to room")
	if DisplayServer.get_name() != "headless":
		for down in [true, false]:
			var touch := InputEventScreenTouch.new()
			touch.position = root.get_screen_transform() * center
			touch.pressed = down
			Input.parse_input_event(touch)
			await process_frame
			await process_frame
		check(is_instance_valid(main.active_play), "touch emulation opens selection")
		main.close_play()
	await tap(main.action_buttons.play.get_global_rect().get_center())
	check(is_instance_valid(main.active_play), "Play still opens selection")
	main.close_play()
	for hour in [21,22,0,5,6]:
		main.state.clock_phase = hour * 3600
		main.refresh()
		var asleep := int(hour) >= 22 or int(hour) < 6
		check(room.environment() == ("clear_night" if asleep else "clear_day"), "automatic scenery at hour %d" % hour)
	var key := InputEventKey.new()
	key.keycode = KEY_F6
	key.pressed = true
	for mode in ["clear_day","clear_night","rain_day","rain_night","snow_day","snow_night"]:
		main._unhandled_key_input(key)
		check(room.environment() == mode and room.WINDOWS[mode].get_size() == Vector2(64,60) and not room.night, mode + " preview leaves sleep unchanged")
		check((room.foreground() == room.SUNNY) == (mode == "clear_day"), mode + " lighting")
	main._unhandled_key_input(key)
	check(room.preview.is_empty(), "return to automatic scenery")
	main.sfx.stop_all()
	main.queue_free()
	await process_frame
	for suffix in [".json",".backup.json",".tmp"]:
		var path: String = Store.path_prefix + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	print("RESULT: ",checks-failures,"/",checks," passed")
	quit(1 if failures else 0)

func tap(point: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = point
		event.global_position = point
		event.pressed = down
		root.push_input(event, true)
		await process_frame
