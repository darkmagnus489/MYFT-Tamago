extends SceneTree
const State = preload("res://scripts/care_state.gd")
const Store = preload("res://scripts/persistence.gd")
const Main = preload("res://main.tscn")
var base := "user://regression_%d_%d" % [OS.get_process_id(), Time.get_ticks_usec()]
var count := 0
var failed := 0

func check(ok: bool, label: String) -> void:
	count += 1
	if not ok:
		failed += 1
	print("PASS: " if ok else "FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func write(suffix: String, raw: String) -> void:
	var file := FileAccess.open(Store.path_prefix + suffix, FileAccess.WRITE)
	file.store_string(raw)
	file.close()

func storage() -> void:
	var future := State.new().to_dict()
	future.version = 6
	var valid := JSON.stringify(State.new().to_dict())
	for raw in ["{", JSON.stringify(future), "{}"]:
		Store.path_prefix = base + str(count)
		write(".json", raw)
		var app = Main.instantiate()
		root.add_child(app)
		app._process(16.0)
		app._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
		app._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
		app.hatch_buddy()
		check(app.state.write_blocked and app.state.life.is_egg() and FileAccess.get_file_as_string(Store.path_prefix + ".json") == raw, "H1 protected startup, autosave, suspend and action " + str(count))
		app.free()
	Store.path_prefix = base + "_future"
	write(".json", JSON.stringify(future))
	write(".backup.json", valid)
	var loaded = Store.load_state()
	check(loaded.write_blocked and not Store.save_state(loaded), "H1 older backup cannot replace future primary")
	Store.path_prefix = base + "_bad"
	write(".json", "{broken")
	write(".backup.json", valid)
	loaded = Store.load_state()
	check(not loaded.life.is_egg() and Store.save_state(loaded), "H1 recover valid backup")
	var preserved := false
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(Store.path_prefix.get_file() + ".json.corrupt-"):
			preserved = FileAccess.get_file_as_string("user://" + file) == "{broken"
	check(preserved, "H1 preserve original bytes before recovery")
	Store.path_prefix = base + "_tmp"
	write(".tmp", "broken")
	check(not Store.save_state(Store.load_state()) and FileAccess.get_file_as_string(Store.path_prefix + ".tmp") == "broken", "H1 damaged lone temporary file protected")
	write(".json", valid)
	future.version = 5
	future.bond = 80
	write(".tmp", JSON.stringify(future))
	check(Store.load_state().bond == 60, "primary still precedes complete temp")
	write(".json", "{}")
	check(Store.load_state().bond == 80 and not FileAccess.file_exists(Store.path_prefix + ".tmp"), "valid temporary still promoted over corrupt primary")

	Store.path_prefix = base + "_backup_failure"
	write(".json", valid)
	var backup := Store.path_prefix + ".backup.json"
	DirAccess.make_dir_absolute(backup)
	var next := State.new()
	next.bond = 80
	check(not Store.save_state(next) and Store.load_state().bond == 60 and not FileAccess.file_exists(Store.path_prefix + ".tmp"), "H2 failed backup leaves primary intact and no failed candidate")
	DirAccess.remove_absolute(backup)

func validation() -> void:
	var s := State.new()
	var silent_era := s.to_dict()
	silent_era.erase("sound_enabled")
	check(s.restore(silent_era) and s.sound_enabled, "M1 v0.5 schema 5 without sound preference")
	for key in State.NEEDS:
		s.care(key)
	var data := s.to_dict()
	data.erase("rewarded")
	check(not State.new().restore(data), "M1 reject absent daily reward flag")
	data.rewarded = false
	check(not State.new().restore(data), "M1 reject repeat reward opportunity")
	data.version = 3
	data.erase("life")
	data.elapsed = 20 * State.DAY
	var migrated := State.new()
	check(migrated.restore(data) and migrated.life.legacy and not migrated.care("food") and State.new().restore(migrated.to_dict()), "M1 mature legacy migration and resave")
	s.advance(15 * State.DAY)
	data = s.to_dict()
	data.life.history.clear()
	check(not State.new().restore(data), "M1 reject missing history")
	data = s.to_dict()
	data.life.final_bond = -1
	check(not State.new().restore(data), "M1 reject unfrozen late score")
	data = s.to_dict()
	data.life.history["01"] = data.life.history["1"]
	check(not State.new().restore(data), "M1 reject noncanonical days")
	data = s.to_dict()
	data.life.variant = 1.5
	check(not State.new().restore(data), "M1 reject fractional variant")
	s.retire()
	data = s.to_dict()
	data.life.journal[0].total += 1
	check(not State.new().restore(data), "M1 journal totals must match breakdown")
	data = s.to_dict()
	data.elapsed = 1
	check(not State.new().restore(data), "M1 eggs cannot have age")

func clock_checks() -> void:
	var s := State.new()
	var start := State.DAY + 23 * State.HOUR
	s.sync_clock(start)
	s.sync_clock(start - 11 * State.HOUR)
	check(s.clock_text() == "12:00" and not s.is_sleeping() and s.elapsed == 0, "M2 display corrects immediately without duplicate credit")
	s.sync_clock(start - 10 * State.HOUR, 0, State.HOUR)
	check(s.elapsed == State.HOUR and s.clock_text() == "13:00", "M2 monotonic play during rollback")
	var r := State.new()
	r.restore(s.to_dict())
	r.sync_clock(start + State.HOUR)
	check(r.elapsed == State.HOUR, "M2 restart and catch-up cannot replay credited time")
	r.sync_clock(start + 2 * State.HOUR)
	check(r.elapsed == 2 * State.HOUR, "M2 only new offline time counts")
	r.sync_clock(start + 10 * State.DAY, 60, 1.0)
	check(r.elapsed == 7201.0 and r.clock_text() == "00:00", "M2 forward correction while active cannot age Buddy by days")

func touch(game, index: int, x: float, pressed: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = Vector2(x, 250)
	event.pressed = pressed
	event.canceled = canceled
	game._gui_input(event)

func inputs(game) -> void:
	touch(game, 0, 80, true)
	touch(game, 1, 280, true)
	touch(game, 1, 280, false)
	check(game.touch_id == 0 and game.model.player_x == 60, "M5 second finger cannot steal or release control")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(150, 250)
	game._gui_input(drag)
	check(game.model.player_x == 130, "M5 original drag remains active")
	touch(game, 0, 150, false, true)
	check(game.touch_id == -1, "M5 cancellation releases owner")
	var mouse := InputEventMouseButton.new()
	mouse.device = InputEvent.DEVICE_ID_EMULATION
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.pressed = true
	mouse.position = Vector2(280, 250)
	game._gui_input(mouse)
	check(not game.drag_active and game.model.player_x == 130, "M5 emulated mouse cannot start duplicate drag")
	touch(game, 2, 80, true)
	game.set_suspended(true)
	game.set_suspended(false)
	check(game.touch_id == -1, "M5 suspend clears pointer")

func run() -> void:
	storage()
	validation()
	clock_checks()
	var path := base + "_actions"
	var missing := base + "/missing"
	Store.path_prefix = path
	var app = Main.instantiate()
	root.add_child(app)
	app.toggle_sound()
	Store.path_prefix = missing
	app.hatch_buddy()
	check(app.state.life.is_egg() and app.save_label.text.contains("failed"), "H2 failed hatch rolls back")
	app.toggle_sound()
	check(not app.state.sound_enabled and not app.sfx.enabled, "H2 failed toggle rolls back")
	Store.path_prefix = path
	app.hatch_buddy("Dino")
	Store.path_prefix = missing
	app.do_care("food")
	check(not app.state.chores.food, "H2 failed care rolls back")
	app.advance_test()
	check(app.state.day() == 1, "H2 failed test advance rolls back")
	app.open_play()
	var game = app.active_play
	game.start_round("snack")
	inputs(game)
	app.state.advance(4 * State.DAY)
	app.refresh()
	check(game.shown_stage == "Medium" and game.screen == "playing", "M4 refresh portrait without restarting game")
	game.model.score = 9
	game.model.running = false
	game.finish_round()
	check(game.screen == "retry" and app.state.bests.snack == 0 and not app.state.chores.play, "H2 failed score and chore stay uncommitted")
	Store.path_prefix = path
	game.finish_round()
	check(game.screen == "result" and Store.load_state().bests.snack == 9, "H2 retry saves score before success")
	game.close_screen()
	app.open_journal()
	var j = app.active_journal
	var field = j.name_field
	field.text = "WWWWWWWWWWWWWW"
	field.grab_focus()
	Store.path_prefix = missing
	j.save_name()
	check(app.state.life.nickname == "" and field.text.length() == 14, "H2 failed rename retains draft")
	app.state.advance(9 * State.DAY)
	app.refresh()
	check(j.name_field == field and field.has_focus() and field.text.length() == 14 and not j.retire_button.disabled and j.stage_label.text.contains("Adult"), "M4 live eligibility preserves edit and focus")
	Store.path_prefix = path
	j.save_name()
	app.state.bond = 60
	app.save_game()
	j.show_retire()
	var preview: int = j.preview.total
	app.state.advance(State.DAY)
	j.confirm_retire()
	check(j.preview.total != preview and j.view_mode == "retire" and app.state.life.journal.is_empty(), "M3 changed score requires another confirmation")
	Store.path_prefix = missing
	j.confirm_retire()
	check(not app.state.life.is_egg() and app.state.life.journal.is_empty() and j.status.text.contains("failed"), "H2 failed retirement stays on preview")
	Store.path_prefix = path
	check(not Store.load_state().life.is_egg(), "H2 disk retains Buddy")
	j.confirm_retire()
	var saved = Store.load_state()
	check(saved.life.is_egg() and saved.life.journal.size() == 1 and saved.life.journal[0].total != preview, "M3 renewed confirmation archives revised score once")
	app.open_journal()
	await process_frame
	var fits := false
	for child in app.active_journal.get_children():
		if child is Button and child.text.contains("WWW"):
			fits = child.get_rect().end.x <= 340 and child.text.ends_with("/100") and child.get_theme_font("font").get_string_size(child.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x <= 244
	check(fits, "14 wide glyphs fit journal row")
	app.free()
	await process_frame
	for file in DirAccess.get_files_at("user://"):
		if file.begins_with(base.get_file()):
			DirAccess.remove_absolute("user://" + file)
	print("RESULT: %d/%d passed" % [count - failed, count])
	quit(1 if failed else 0)
