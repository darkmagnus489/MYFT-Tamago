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
	app.hatch_buddy("Liger", 0)
	var room = app.room
	for stage in ["Small", "Medium", "Adult"]:
		for variant in 3:
			room.set_buddy("Liger", stage, variant)
			var valid := true
			var grounded := true
			for key in ["idle", "blink", "eat", "eat_bite", "eat_chew", "sleep", "run_contact"]:
				var scaled: Image = room.bumble_display[key].get_image().duplicate()
				var mirror: Image = room.bumble_display[key + "_left"].get_image()
				grounded = grounded and scaled.get_size() == Vector2i(96,96) and scaled.get_used_rect().end.y == 93
				scaled.flip_x()
				grounded = grounded and mirror.get_data() == scaled.get_data()
			check(grounded, "%s %d scaled pairs share a floor" % [stage, variant])
			for pose in Art.BUMBLE_POSES:
				var right: Image = room.frames[pose].get_image().duplicate()
				var left: Image = room.mirrored_frames[pose].get_image()
				var used := right.get_used_rect()
				valid = valid and right.get_size() == Vector2i(64, 64) and used.has_area() and used.end.y <= 62
				if pose.begins_with("catch_"):
					right.resize(46,46,Image.INTERPOLATE_NEAREST)
					var bounds := right.get_used_rect()
					valid = valid and bounds.position.x >= 3 and bounds.end.x <= 43
					right = room.frames[pose].get_image().duplicate()
				right.flip_x()
				valid = valid and right.get_data() == left.get_data()
			check(valid and Art.BUMBLE_POSES.size() == 16, "%s %d all 16 frame pairs and field margins" % [stage, variant])
	var rect: Rect2 = room.buddy_draw_rect(Vector2(82.5, 98), 0, 2)
	check(rect.position + Vector2(48,93) == Vector2(165,196), "one-pixel room motion preserves feet")
	check(room.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest room")
	check([Art.eat_pose(0.0), Art.eat_pose(0.2), Art.eat_pose(0.4), Art.eat_pose(0.6), Art.eat_pose(0.75)] == ["eat","eat_bite","eat_chew","eat_bite","eat"], "chewing loop")
	check([Art.run_pose(0.05), Art.run_pose(0.15), Art.run_pose(0.25), Art.run_pose(0.35)] == Art.RUN, "run cycle")
	app.refresh()
	app.open_play()
	var game = app.active_play
	check(game.bumble_frames.size() == 14 and game.bumble_frames.catch_ready.get_width() == 46 and game.bumble_frames.hop.get_width() == 48, "Liger field poses cached for both directions")
	check(game.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "nearest play field")
	game.start_round("snack")
	check(game.field_pose() == "catch_ready", "ready on entry")
	game.model.aim(159)
	game._process(0.01)
	check(not game.facing_left and game.model.player_x == 159, "one pixel drag moves without facing jitter")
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
	game.landed_at = game.model.elapsed - 0.34
	game.model.elapsed = game.landed_at + 0.10
	check(game.field_pose() == "run_stride", "contact gives way to stride after 100ms")
	app.free()
	for suffix in [".json",".backup.json"]:
		DirAccess.remove_absolute(Store.path_prefix + suffix)
	print("RESULT: %d/%d passed" % [total - failed, total])
	quit(1 if failed else 0)
