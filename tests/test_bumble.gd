extends SceneTree
const Art = preload("res://scripts/buddy_art.gd")
const Store = preload("res://scripts/persistence.gd")
var total := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		failed += 1
	print("PASS: " if ok else "FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	Store.path_prefix = "user://visual_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	var app = preload("res://main.tscn").instantiate()
	root.add_child(app)
	app.toggle_sound()
	app.hatch_buddy("Bumble", 0)
	var room = app.room
	for stage in ["Small", "Medium", "Adult"]:
		for variant in 3:
			room.set_buddy("Bumble", stage, variant)
			var valid := true
			for pose in Art.BUMBLE_POSES:
				var right: Image = room.frames[pose].get_image()
				var left: Image = room.mirrored_frames[pose].get_image()
				var used := right.get_used_rect()
				valid = valid and right.get_size() == Vector2i(64, 64) and used.has_area() and used.end.y <= 62
				if pose.begins_with("catch_"):
					valid = valid and used.position.x >= 6 and used.end.x <= 58
				right.flip_x()
				valid = valid and right.get_data() == left.get_data()
			check(valid and Art.BUMBLE_POSES.size() == 16, "%s %d all 16 frame pairs and field margins" % [stage, variant])
	check(room.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest room")
	check([Art.eat_pose(0.0), Art.eat_pose(0.2), Art.eat_pose(0.4), Art.eat_pose(0.6), Art.eat_pose(0.75)] == ["eat","eat_bite","eat_chew","eat_bite","eat"], "chewing loop")
	check([Art.run_pose(0.05), Art.run_pose(0.15), Art.run_pose(0.25), Art.run_pose(0.35)] == Art.RUN, "run cycle")
	app.refresh()
	app.open_play()
	var game = app.active_play
	check(game.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest play field")
	game.start_round("snack")
	check(game.field_pose() == "catch_ready", "ready on entry")
	game.model.objects.append({"x":160.0,"y":250.0,"kind":0})
	game._process(0.02)
	check(game.model.score == 1 and game.field_pose() == "catch_success", "successful catch")
	game.model.aim(20)
	game.model.objects.append({"x":290.0,"y":284.5,"kind":0})
	game._process(0.02)
	check(game.facing_left and game.field_pose() == "catch_miss" and game.model.score == 1, "left miss unchanged score")
	game.set_suspended(true)
	game._process(1.0)
	check(game.field_pose() == "catch_miss", "suspend freezes reaction")
	game.set_suspended(false)
	game.model.aim(300)
	game._process(0.25)
	check(not game.facing_left and game.field_pose() == "catch_ready", "right ready after miss")
	game.start_round("hop")
	game.jump_with_sound()
	game._process(0.2)
	check(game.field_pose() == "hop", "airborne")
	while game.model.jump_y < 0:
		game._process(1.0/60.0)
	check(game.field_pose() == "run_contact", "landing")
	game._process(0.15)
	check(game.field_pose() == Art.run_pose(game.model.elapsed), "resume run")
	app.free()
	for suffix in [".json",".backup.json"]:
		DirAccess.remove_absolute(Store.path_prefix + suffix)
	print("RESULT: %d/%d passed" % [total - failed, total])
	quit(1 if failed else 0)
