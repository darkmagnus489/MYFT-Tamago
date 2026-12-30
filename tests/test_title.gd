extends SceneTree

const Store = preload("res://scripts/persistence.gd")
var total := 0
var failures := 0

func check(ok: bool, message: String) -> void:
	total += 1
	if not ok:
		failures += 1
	print("PASS: " if ok else "FAIL: ", message)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var modes := ["keyboard", "mouse", ".json", ".tmp", ".backup.json", "protected"]
	if DisplayServer.get_name() != "headless":
		modes.append("touch")
	for mode in modes:
		Store.path_prefix = "user://title_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
		var fresh: bool = mode in ["keyboard", "mouse", "touch"]
		var path := Store.path_prefix + ".json"
		if mode == "protected":
			var file := FileAccess.open(path, FileAccess.WRITE)
			file.store_string('{"version":999}')
			file.close()
		elif not fresh:
			var state = Store.State.new()
			state.sound_enabled = false
			state.life.nickname = "Sunny"
			Store.save_state(state)
			if mode != ".json":
				DirAccess.rename_absolute(path, Store.path_prefix + mode)
		var title = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(title)
		current_scene = title
		check(title.begin.visible == fresh and title.loading.visible != fresh, mode + " initial screen")
		if fresh:
			await process_frame
			check(not FileAccess.file_exists(path), mode + " no save before Begin")
			if mode == "keyboard":
				var key := InputEventKey.new()
				key.keycode = KEY_ENTER
				key.pressed = true
				root.push_input(key, true)
			else:
				var point: Vector2 = title.begin.get_global_rect().get_center()
				for down in [true, false]:
					if mode == "touch":
						var touch := InputEventScreenTouch.new()
						touch.position = root.get_screen_transform() * point
						touch.pressed = down
						Input.parse_input_event(touch)
					else:
						var click := InputEventMouseButton.new()
						click.button_index = MOUSE_BUTTON_LEFT
						click.position = point
						click.global_position = point
						click.pressed = down
						root.push_input(click, true)
					await process_frame
		for i in 5:
			await process_frame
		var main = current_scene
		check(main != null and main.name == "PocketBuddy", mode + " enters existing scene")
		if main != null and main.name == "PocketBuddy":
			if fresh:
				check(main.state.life.is_egg() and main.hatch_button.visible, mode + " existing hatch flow")
			elif mode == "protected":
				check(main.state.write_blocked and FileAccess.get_file_as_string(path) == '{"version":999}', "save remains protected")
			else:
				check(main.state.life.nickname == "Sunny" and not main.state.sound_enabled, mode + " restored automatically")
		if main != null:
			main.free()
		for suffix in [".json", ".tmp", ".backup.json"]:
			var file: String = Store.path_prefix + suffix
			if FileAccess.file_exists(file):
				DirAccess.remove_absolute(file)
	print("RESULT: %d/%d passed" % [total - failures, total])
	quit(1 if failures else 0)
