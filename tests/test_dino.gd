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
	app.hatch_buddy("Dino", 0)
	for stage in ["Small", "Medium", "Adult"]:
		for variant in 3:
			app.state.life.variant = variant
			app.refresh()
			var room = app.room
			var label := "%s %s" % [stage, ["Leaf","Ember","Tide"][variant]]
			check(room.growth == stage and app.state.life.palette_name() == ["Leaf","Ember","Tide"][variant], label + " identity")
			var valid := true
			for pose in Art.BUMBLE_POSES:
				var right: Image = room.frames[pose].get_image().duplicate()
				var left: Image = room.mirrored_frames[pose].get_image()
				var bottom := 55 if pose == "hop" else (59 if pose in ["run","run_stride"] else 62)
				valid = valid and right.get_size() == Vector2i(64,64) and right.get_used_rect().end.y == bottom
				right.flip_x()
				valid = valid and right.get_data() == left.get_data()
			check(valid and Art.BUMBLE_POSES.size() == 16, label + " mirrored poses and anchors")
			var grounded := true
			for key in ["idle","eat","eat_bite","eat_chew","sleep","run_contact"]:
				var image: Image = room.bumble_display[key].get_image()
				grounded = grounded and image.get_width() == 96 and image.get_used_rect().end.y == 93
			check(grounded, label + " grounded room poses")
			app.open_play()
			var game = app.active_play
			var inside := true
			for pose in ["catch_ready","catch_success","catch_miss"]:
				for suffix in ["","_left"]:
					var frame: Image = game.bumble_frames[pose + suffix].get_image()
					var rect := frame.get_used_rect()
					var center := frame.get_width() / 2.0
					inside = inside and rect.position.x >= center - 20 and rect.end.x <= center + 20
			check(inside, label + " both Snack Catch limits")
			check(game.bumble_frames.hop.get_width() == 48 and game.bumble_frames.size() == 14, label + " field animations")
			app.close_play()
		if stage != "Adult":
			app.state.advance((4 if stage == "Small" else 5) * 86400)
	app.free()
	for suffix in [".json",".backup.json"]:
		DirAccess.remove_absolute(Store.path_prefix + suffix)
	print("RESULT: %d/%d passed" % [total - failed, total])
	quit(1 if failed else 0)
