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
	await create_timer(0.22).timeout
	await tap(main.sheet.close_button.get_global_rect().get_center())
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
	await tap(room.door.get_global_rect().get_center())
	check(is_instance_valid(main.active_play), "Door reopens selection")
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
	# Exercise responsive anchors without advancing care or changing a save.
	room.set_process(false)
	var old_size: Vector2 = main.size
	for height in [640,800,880]:
		main.size = Vector2(360,height)
		main.layout_room()
		var boundary: float = room.position.y + 143 * room.scale.y * room.size.y / 280
		if height == 800:
			check(absf(boundary - 369) < 2, "tall floor starts 45px higher")
		check(room.window_lift > 0 and room.window_lift < room.upper, "raised window clears HUD %d" % height)
		check(room.bed_drop > room.rug_drop and room.bowl_drop > room.rug_drop, "foreground separated %d" % height)
		var door_rect: Rect2 = room.door.get_global_rect()
		check(door_rect.position.y > main.header.get_global_rect().end.y and door_rect.end.y < boundary + 10, "door aligned %d" % height)
		for kind in ["rest","food"]:
			room.react(kind)
			var anchor: Vector2 = room.BED_FEET if kind == "rest" else room.BOWL_FEET
			main.open_settings()
			main.show_stats()
			main.sheet.select(1)
			var feet: Vector2 = room.get_global_transform() * (room.buddy_pos * 2 + Vector2.DOWN * room.rug_drop * room.size.y / 280)
			check(feet.y < main.sheet.surface.position.y and room.buddy_pos == room.care_anchor(anchor), "%s visible above records %d" % [kind,height])
			main.close_sheet()
			check(room.buddy_pos == room.care_anchor(anchor) and room.target == room.buddy_pos, "%s returns with prop %d" % [kind,height])
	main.size = old_size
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
