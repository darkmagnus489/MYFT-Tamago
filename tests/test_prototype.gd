extends SceneTree

const State = preload("res://scripts/care_state.gd")
const Store = preload("res://scripts/persistence.gd")
const Model = preload("res://scripts/play_state.gd")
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
	var s = State.new()
	check(s.day() == 1 and s.hearts() == 3, "initial day and bond")
	for key in State.NEEDS:
		s.care(key)
	check(s.completed() == 4 and s.bond == 80, "all chores grant one heart")
	for i in range(20):
		s.care("food")
	check(s.bond == 80, "repeat care cannot farm bond")
	s.advance(State.DAY)
	check(s.day() == 2 and s.completed() == 0 and s.bond == 80, "completed day rolls over without bond loss")
	check(s.needs["food"] < 100 and s.needs["clean"] < 100, "needs decay while time advances")
	s.advance(State.DAY * 10)
	check(s.bond == 0 and s.needs["food"] == 0, "long neglect bounded at zero")
	for key in State.NEEDS:
		s.care(key)
	check(s.bond == 20 and s.needs["food"] == 100, "care restores needs immediately, bond only one heart")
	s.advance(State.DAY)
	for key in State.NEEDS:
		s.care(key)
	check(s.bond == 40, "bond can be regained over several days")
	var c = State.new()
	c.sync_clock(100000.0)
	c.sync_clock(100000.0 + State.DAY * 2)
	check(c.day() == 3 and c.bond == 20, "offline clock advances two missing days")
	var saved_elapsed: float = c.elapsed
	c.sync_clock(90000.0)
	check(c.elapsed == saved_elapsed, "clock rollback cannot rewind or duplicate time")
	var original: Dictionary = s.to_dict()
	var restored = State.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(original))), "JSON versioned restore")
	check(restored.bond == s.bond and restored.day() == s.day() and restored.completed() == 4, "restored state matches")
	check(Store.save_state(s), "write local save")
	var loaded = Store.load_state()
	check(loaded.bond == s.bond and loaded.day() == s.day(), "real disk persistence")
	s.advance(State.DAY)
	check(Store.save_state(s), "replace local save")
	check(Store.load_state().day() == s.day(), "updated save survives reload")
	var corrupt := FileAccess.open((Store.path_prefix + ".json"), FileAccess.WRITE)
	corrupt.store_string("broken JSON")
	corrupt.close()
	check(Store.load_state().day() == restored.day(), "recover previous valid save after corruption")
	for path in [(Store.path_prefix + ".json"), (Store.path_prefix + ".backup.json"), (Store.path_prefix + ".tmp")]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	# Test the running scene and its actual button signal connections.
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(main.state.life.is_egg() and main.hatch_button.visible and not main.room.targets.food.visible, "fresh install starts with egg and no care buttons")
	main.hatch_buddy("Bumble")
	check(main.state.day() == 1 and main.room != null and main.state.life.species == "Bumble", "main scene hatches into fresh day-one Bumble")
	check(main.heart_icons.size() == 5 and main.heart_icons[0].texture != main.heart_icons[4].texture, "five pixel hearts reflect Bond")
	# Exercise the viewport's pointer handling as well as individual signals.
	var center: Vector2 = main.room.targets.food.get_global_rect().get_center()
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	mouse.position = center
	mouse.global_position = center
	mouse.pressed = true
	root.push_input(mouse, true)
	mouse = mouse.duplicate()
	mouse.pressed = false
	root.push_input(mouse, true)
	await process_frame
	main.sheet.body.get_child(1).pressed.emit()
	check(main.state.chores["food"], "desktop pointer activates Feed")
	main.room.targets.rest.pressed.emit()
	main.chores_button.pressed.emit()
	main.sheet.body.get_child(1).pressed.emit()
	main.room.door.pressed.emit()
	await process_frame
	check(main.active_play != null and main.active_play.screen == "menu", "Play opens minigame selection")
	check(not main.state.chores.play, "opening menu does not grant care")
	var game = main.active_play
	game.start_round("snack")
	await process_frame
	# Click and drag in live game field.
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = Vector2(240, 280)
	click.global_position = click.position
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	check(absf(game.model.player_x - 220.0) < 1.0, "pointer moves snack catcher")
	var motion := InputEventMouseMotion.new()
	motion.position = Vector2(110, 280)
	motion.global_position = motion.position
	root.push_input(motion, true)
	await process_frame
	check(absf(game.model.player_x - 90.0) < 1.0, "drag updates catcher position")
	click.pressed = false
	root.push_input(click, true)
	game.model.score = 7
	game.model.elapsed = 29.999
	game.model.step(0.02)
	game.finish_round()
	await process_frame
	check(game.screen == "result" and main.state.bests.snack == 7, "finished snack round records personal best")
	check(main.state.chores.play and main.state.needs.play == 100.0, "finished game fulfills Play chore")
	# Keep original clean reaction assertion valid by performing it last.
	game.close_screen()
	await process_frame
	main.chores_button.pressed.emit()
	main.sheet.body.get_child(1).pressed.emit()
	check(main.state.completed() == 4 and main.state.bond == 80, "care buttons reach simulation")
	check(main.chores_label.text.contains("Done"), "daily completion updates UI")
	check(main.room.anim == "side" or main.room.anim == "happy", "clean action triggers reaction")
	check(is_equal_approx(main.room.size.aspect(), 336.0/280) and main.room.scale.x == main.room.scale.y, "room preserves artwork aspect")
	main.open_play()
	var repeat_game = main.active_play
	repeat_game.start_round("hop")
	repeat_game.model.running = false
	repeat_game.finish_round()
	check(main.state.bond == 80 and main.state.completed() == 4, "replaying at full daily care cannot farm Bond")
	repeat_game.close_screen()
	await process_frame
	main.advance_test()
	check(main.state.day() == 2 and main.state.completed() == 0, "test clock resets chores")
	var persisted = Store.load_state()
	check(persisted.bests.snack == 7, "personal best survives disk reload")
	# Replay from a new day at a lower score, then test second game path.
	main.open_play()
	game = main.active_play
	game.start_round("snack")
	game.model.score = 2
	game.model.running = false
	game.finish_round()
	check(main.state.bests.snack == 7 and main.state.chores.play, "lower score cannot erase best")
	game.start_round("hop")
	await process_frame
	var tap := InputEventMouseButton.new()
	tap.button_index = MOUSE_BUTTON_LEFT
	tap.position = Vector2(160, 260)
	tap.global_position = tap.position
	tap.pressed = true
	root.push_input(tap, true)
	await process_frame
	check(game.model.velocity < 0.0, "tap on field jumps")
	tap.pressed = false
	root.push_input(tap, true)
	game.model.score = 3
	game.model.running = false
	game.finish_round()
	check(main.state.bests.hop == 3, "Buddy Hop saves separate best")
	game.start_round("hop")
	game.show_menu()
	check(not game.model.running and game.screen == "menu", "quit cancels active round")
	game.close_screen()
	await process_frame
	check(main.active_play == null, "back to room closes minigames")
	var old_save: Dictionary = restored.to_dict()
	old_save.version = 1
	old_save.erase("bests")
	var migrated = State.new()
	check(migrated.restore(JSON.parse_string(JSON.stringify(old_save))) and migrated.bests.snack == 0 and migrated.bond == restored.bond, "v0.1 save migrates without losing Bond")
	# Nighttime and offline simulation, using synthetic local UTC dates.
	var n = State.new()
	var evening := 100.0 * State.DAY + 21.0 * State.HOUR
	n.sync_clock(evening, 0)
	n.needs.rest = 20.0
	n.sync_clock(evening + State.HOUR, 0)
	check(n.is_sleeping() and n.clock_text() == "22:00", "night starts at 22:00")
	check(absf(n.needs.rest - 17.5) < 0.001, "energy decays during awake hour")
	n.sync_clock(evening + 5.0 * State.HOUR, 0)
	check(n.is_sleeping() and n.clock_text() == "02:00" and absf(n.needs.rest - 67.5) < 0.001, "four hours of offline sleep regenerate energy across midnight")
	n.sync_clock(evening + 9.0 * State.HOUR, 0)
	check(not n.is_sleeping() and n.clock_text() == "06:00" and n.needs.rest == 100.0, "Bumble wakes fully rested at 06:00")
	check(not n.chores.rest and n.completed() == 0, "automatic sleep does not falsely complete chores")
	check(n.needs.food < 75.0 and n.needs.clean < 85.0, "other needs continue to decay while sleeping")
	n.sync_clock(evening + 10.0 * State.HOUR, 0)
	check(absf(n.needs.rest - 97.5) < 0.001, "morning energy resumes normal decay")
	n.care("rest")
	check(n.needs.rest == 100.0 and n.chores.rest, "manual nap still fulfills daily Rest")
	var local = State.new()
	local.sync_clock(100.0 * State.DAY + 1.0 * State.HOUR, -300)
	check(local.clock_text() == "20:00" and not local.is_sleeping(), "local timezone offset controls bedtime")
	local.advance_test(2.0 * State.HOUR)
	check(local.clock_text() == "22:00" and local.is_sleeping(), "test clock advances into bedtime")
	local.sync_clock(100.0 * State.DAY + 1.0 * State.HOUR, -300)
	check(local.clock_text() == "22:00" and local.is_sleeping(), "real clock sync retains simulated hour shift")
	var phase_save = State.new()
	check(phase_save.restore(JSON.parse_string(JSON.stringify(local.to_dict()))) and phase_save.clock_shift == local.clock_shift, "test clock shift survives serialization")
	phase_save.sync_clock(100.0 * State.DAY + 2.0 * State.HOUR, -300)
	check(phase_save.clock_text() == "23:00", "offline progression retains test shift")
	var old_v2: Dictionary = restored.to_dict()
	old_v2.version = 2
	old_v2.bests = {"snack":46, "hop":1}
	old_v2.erase("clock_phase")
	old_v2.erase("clock_shift")
	var v2_migrated = State.new()
	check(v2_migrated.restore(JSON.parse_string(JSON.stringify(old_v2))) and v2_migrated.bests.snack == 46 and v2_migrated.bests.hop == 1, "v0.2 save migrates preserving both records")
	var fast = State.new()
	var slow = State.new()
	fast.clock_phase = 23.5 * State.HOUR
	slow.clock_phase = fast.clock_phase
	fast.needs.rest = 8.0
	slow.needs.rest = 8.0
	fast.advance(400.0 * State.DAY + 7.0 * State.HOUR)
	for i in range(400):
		slow.advance(State.DAY)
	slow.advance(7.0 * State.HOUR)
	check(absf(fast.needs.rest - slow.needs.rest) < 0.001 and fast.bond == slow.bond and fast.day() == slow.day(), "long offline gap matches day-by-day progression")
	# Recover fully written pending save if primary is corrupt.
	var prior_path := Store.path_prefix
	Store.path_prefix = prior_path + "_pending"
	var completed_tmp := FileAccess.open(Store.path_prefix + ".tmp", FileAccess.WRITE)
	completed_tmp.store_string(JSON.stringify(old_v2))
	completed_tmp.close()
	var invalid_primary := FileAccess.open(Store.path_prefix + ".json", FileAccess.WRITE)
	invalid_primary.store_string("{}")
	invalid_primary.close()
	check(Store.load_state().bests.snack == 46, "interrupted write recovers valid temp snapshot")
	check(FileAccess.file_exists(Store.path_prefix + ".json") and not FileAccess.file_exists(Store.path_prefix + ".tmp"), "recovered temp is promoted to primary")
	for suffix in [".json", ".backup.json", ".tmp"]:
		var path: String = Store.path_prefix + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Store.path_prefix = prior_path
	# Exercise the actual app lifecycle handlers.
	main.open_play()
	var lifecycle_game = main.active_play
	lifecycle_game.start_round("snack")
	main._notification(Node.NOTIFICATION_APPLICATION_PAUSED)
	var before_pause: float = lifecycle_game.model.elapsed
	lifecycle_game._process(0.25)
	check(main.suspended and lifecycle_game.suspended and lifecycle_game.model.elapsed == before_pause, "app suspend freezes minigame")
	check(Store.load_state().bests.hop == 3, "suspend writes personal bests to save")
	main.state.last_seen -= 2.0 * State.HOUR
	var prior_elapsed: float = main.state.elapsed
	main._notification(Node.NOTIFICATION_APPLICATION_RESUMED)
	check(not main.suspended and not lifecycle_game.suspended and main.state.elapsed >= prior_elapsed + 2.0 * State.HOUR - 0.01, "resume reconciles offline time and resumes minigame")
	lifecycle_game._process(0.1)
	check(lifecycle_game.model.elapsed > before_pause, "resumed minigame continues rather than consuming background time")
	lifecycle_game.close_screen()
	await process_frame
	main.state.clock_phase = 23.0 * State.HOUR
	main.refresh()
	await process_frame
	check(main.room.night and main.mood_label.text.contains("Sleeping"), "night presentation and sleeping status visible")
	main.state.clock_phase = 12.0 * State.HOUR
	main.refresh()
	check(not main.room.night, "daylight returns when awake")
	var previous_shift: float = main.state.clock_shift
	main.advance_hour()
	check(main.state.clock_shift == fposmod(previous_shift + State.HOUR, State.DAY), "hour test button updates simulation clock")
	# Full life cycle and Care Score.
	var raise_state = State.new()
	raise_state.start_egg()
	raise_state.advance(State.DAY * 20)
	check(raise_state.day() == 1 and raise_state.life.is_egg() and not raise_state.care("food"), "egg waits indefinitely without aging or neglect")
	check(raise_state.hatch("Liger") and not raise_state.hatch("Dino"), "hatch only once and retains selected species")
	check(raise_state.life.stage(1) == "Small" and raise_state.life.stage(4) == "Small" and raise_state.life.stage(5) == "Medium" and raise_state.life.stage(9) == "Medium" and raise_state.life.stage(10) == "Adult", "exact growth boundaries")
	check(not raise_state.retire(), "cannot retire before day 14")
	raise_state.life.rename_buddy("  Sunny  ")
	raise_state.record_best("snack",46)
	for d in range(1,15):
		for key in State.NEEDS:
			raise_state.care(key)
		if d < 14:
			raise_state.advance(State.DAY)
	check(raise_state.day() == 14 and raise_state.life.can_retire(14), "eligible on day 14")
	check(raise_state.life.score(14,raise_state.chores,raise_state.bond).total == 100, "perfect 14-day care scores 100")
	raise_state.advance(State.DAY * 30)
	check(raise_state.day() == 44 and raise_state.bond == 0 and raise_state.life.score(44,raise_state.chores,raise_state.bond).total == 100, "first-14-days score freezes despite later neglect")
	check(raise_state.retire() and raise_state.life.is_egg() and raise_state.life.journal.size() == 1, "retire archives Buddy and creates new egg")
	check(raise_state.life.journal[0].nickname == "Sunny" and raise_state.life.journal[0].species == "Liger" and raise_state.life.journal[0].total == 100 and raise_state.bests.snack == 46, "retirement retains name species score and global high score")
	check(not raise_state.retire(), "egg can't create duplicate journal entry")
	check(raise_state.hatch("Dino") and raise_state.day() == 1 and raise_state.life.history.is_empty() and raise_state.bond == 60, "second raising starts fresh without deleting collection")
	raise_state.advance(State.DAY * 13)
	check(raise_state.life.score(14,raise_state.chores,raise_state.bond).total == 0, "missed care scores zero")
	raise_state.care("food")
	check(raise_state.life.score(14,raise_state.chores,raise_state.bond).breakdown.food == 1, "individual chore score uses daily completion")
	check(raise_state.retire() and raise_state.life.journal.size() == 2, "second retirement adds record")
	raise_state.hatch("Dino")
	raise_state.advance(State.DAY * 13)
	raise_state.retire()
	check(raise_state.life.journal.size() == 3 and raise_state.life.journal[1].species == raise_state.life.journal[2].species, "duplicate species remain separate records")
	var archive = State.new()
	check(archive.restore(JSON.parse_string(JSON.stringify(raise_state.to_dict()))) and archive.life.journal.size() == 3 and archive.life.is_egg() and archive.bests.snack == 46, "egg, journal and scores survive save round trip")
	var prior_v3: Dictionary = restored.to_dict()
	prior_v3.version = 3
	prior_v3.erase("life")
	prior_v3.elapsed = State.DAY * 9
	prior_v3.bests = {"snack":46,"hop":1}
	var legacy = State.new()
	check(legacy.restore(JSON.parse_string(JSON.stringify(prior_v3))) and legacy.life.species == "Bumble" and legacy.day() == 10 and legacy.life.legacy and legacy.bests.snack == 46 and legacy.bests.hop == 1, "v0.3 migration preserves active species, age, and records")
	check(legacy.life.score(10,legacy.chores,legacy.bond).tracked == 1, "legacy score never invents unavailable past days")
	var sampled := {}
	for i in range(90):
		var random_egg = State.new()
		random_egg.start_egg()
		random_egg.hatch()
		sampled[random_egg.life.species] = true
	check(sampled.size() == 3, "random hatching reaches all three species")
	# Actual room and journal interactions.
	main.open_journal()
	await process_frame
	var journal = main.active_journal
	check(journal != null and journal.view_mode == "browse", "Journal opens from room")
	journal.name_field.text = "Button"
	journal.save_name()
	check(main.state.life.nickname == "Button" and main.buddy_label.text == "Button", "nickname saves and updates room")
	main.state.advance(State.DAY*14)
	main.refresh()
	journal.show_list()
	journal.show_retire()
	check(journal.view_mode == "retire" and not main.state.life.is_egg(), "retirement preview requires explicit confirmation")
	journal.show_list()
	check(not main.state.life.is_egg() and main.state.life.journal.is_empty(), "cancel retirement retains current Buddy")
	journal.show_retire()
	journal.confirm_retire()
	await process_frame
	check(main.state.life.is_egg() and main.state.life.journal.size() == 1 and main.hatch_button.visible and main.active_journal == null, "retirement UI returns to egg")
	main.hatch_buddy("Dino")
	main.open_play()
	await process_frame
	check(main.room.species == "Dino" and main.active_play.buddy_texture.atlas.resource_path.ends_with("dino_0_small_idle.png"), "Dino appears in room and minigame")
	main.close_play()
	main.open_journal()
	await process_frame
	journal = main.active_journal
	journal.show_entry(0)
	check(journal.view_mode == "detail", "journal displays archived score details")
	journal.close_screen()
	await process_frame
	check(Store.load_state().life.journal.size() == 1 and Store.load_state().life.species == "Dino", "retirement and new hatch persist on disk")
	# All palette variants and multi-stage art.
	var Art = preload("res://scripts/buddy_art.gd")
	var appearances := {}
	for i in range(300):
		var sample = State.new()
		sample.start_egg()
		sample.hatch()
		appearances["%s-%d" % [sample.life.species,sample.life.variant]] = true
	check(appearances.size() == 9, "random eggs can hatch all nine appearances")
	var unique_art := {}
	var loaded_count := 0
	for sp in ["Bumble","Liger","Dino"]:
		for v in range(3):
			for stage in ["Small","Medium","Adult"]:
				for pose in Art.POSES:
					var tex: Texture2D = Art.sprite(sp,v,stage,pose)
					if tex != null and tex.get_size() == Vector2(64,64):
						loaded_count += 1
						if pose == "idle":
							unique_art[tex.get_image().get_data().hex_encode()] = true
	check(loaded_count == 189 and unique_art.size() == 27, "all 189 frames load and all 27 growth/appearance combinations are unique")
	var coloured = State.new()
	coloured.start_egg()
	coloured.hatch("Bumble",2)
	coloured.advance(State.DAY*13)
	var snapshot := coloured.to_dict()
	var palette_restore = State.new()
	check(palette_restore.restore(JSON.parse_string(JSON.stringify(snapshot))) and palette_restore.life.variant == 2 and palette_restore.life.palette_name() == "Cocoa", "active palette survives save reload")
	coloured.retire()
	coloured.hatch("Bumble",1)
	var retired_palette = State.new()
	check(retired_palette.restore(JSON.parse_string(JSON.stringify(coloured.to_dict()))) and retired_palette.life.variant == 1 and retired_palette.life.journal[0].variant == 2, "retired and current palettes are independent and persist")
	var v4_save: Dictionary = coloured.to_dict()
	v4_save.version = 4
	v4_save.life.erase("variant")
	v4_save.life.journal[0].erase("variant")
	var v4_migrated = State.new()
	check(v4_migrated.restore(JSON.parse_string(JSON.stringify(v4_save))) and v4_migrated.life.variant == 0 and v4_migrated.life.journal[0].variant == 0 and v4_migrated.life.journal.size() == 1, "v0.4 migration supplies default colours without losing collection")
	main.room.set_buddy("Liger","Small",2)
	var first_tex: Texture2D = main.room.frames.idle
	main.room.set_buddy("Liger","Adult",2)
	check(main.room.frames.idle != first_tex and main.room.frames.idle.resource_path.ends_with("liger_2_adult_idle.png"), "room swaps actual stage texture")
	main.refresh()
	# Left/right frames stay on a shared ground anchor, and mirroring
	# is a true pixel flip rather than a negative rectangle offset.
	var right_tex: Texture2D = main.room.frames.idle
	var left_tex: Texture2D = main.room.mirrored_frames.idle
	var mirror_image := right_tex.get_image()
	mirror_image.flip_x()
	check(mirror_image.get_data() == left_tex.get_image().get_data(), "left-facing sprite is an exact mirrored frame")
	main.room.flipped = false
	var rect_right: Rect2 = main.room.buddy_draw_rect(Vector2(82,98),0,2)
	main.room.flipped = true
	var rect_left: Rect2 = main.room.buddy_draw_rect(Vector2(82,98),0,2)
	check(rect_left == rect_right and rect_left.get_center().x == 164.0 and rect_left.size.x > 0.0, "left and right sprites align over the same shadow")
	check(main.bars.food.size == Vector2(48,48) and not main.bars.food.get_rect().intersects(main.bars.play.get_rect()), "HUD icons fit without overlap")
	# Sound preference, original clips and game hooks.
	check(main.sfx.EFFECTS.size() == 14, "all 14 sound effects load")
	var before_sounds: int = main.sfx.played_count
	main.play_sound("feed")
	check(main.sfx.played_count == before_sounds+1 and main.sfx.last_effect == "feed", "enabled sound reaches audio player")
	main.toggle_sound()
	var muted_count: int = main.sfx.played_count
	main.play_sound("growth")
	check(not main.state.sound_enabled and main.sfx.played_count == muted_count and main.sound_button.text.contains("Off"), "sound toggle mutes effects and updates UI")
	check(not Store.load_state().sound_enabled, "muted preference persists in save")
	main.toggle_sound()
	check(Store.load_state().sound_enabled and main.sfx.enabled and main.sound_button.text.contains("On"), "unmute persists and re-enables sound")
	var before_feed: int = main.sfx.played_count
	main.do_care("food")
	check(main.sfx.played_count > before_feed, "care action plays sound")
	main.open_play()
	var sound_game = main.active_play
	sound_game.start_round("hop")
	sound_game.jump_with_sound()
	check(main.sfx.last_effect == "jump", "Buddy Hop plays jump effect")
	check(absf(main.sfx.EFFECTS.jump.get_length() - 0.341) < 0.02, "approved cute jump sound loaded")
	sound_game.start_round("snack")
	sound_game.model.objects.append({"x":160.0, "y":Model.FLOOR - 37.0, "kind":0})
	sound_game._process(0.01)
	check(main.sfx.last_effect == "catch" and sound_game.model.score == 1, "catch uses dedicated crunch sound")
	check(absf(main.sfx.EFFECTS.catch.get_length() - 0.35) < 0.02, "approved crunch duration preserved")
	check(sound_game.SUMMER.get_size() == Vector2(160, 144) and sound_game.GROUND.get_size() == Vector2(160, 18), "summer scenery textures load")
	check(sound_game.BUSH.get_width() > 0 and sound_game.BUSH.get_height() > 0, "bush obstacle texture loads")
	check(sound_game.APPLE_DRAW_SIZE == Vector2(32, 32), "apple art renders at 2x native resolution")
	check(sound_game.SUMMER_LOOP.get_size() == Vector2(320, 144), "wide mirrored landscape loop loads")
	check(is_zero_approx(sound_game.hop_distance(0.0)) and is_equal_approx(sound_game.hop_distance(10.0), 1345.0), "scroll starts at zero and matches accelerating run")
	check(is_equal_approx(sound_game.hop_distance(100.0) - sound_game.hop_distance(99.0), 230.0), "scroll matches capped runner speed")
	check(sound_game.strip_offset(640.0, 320) == 0 and sound_game.strip_offset(642.0, 320) == 1, "scroll wraps at exact source width")
	check(sound_game.strip_offset(sound_game.hop_distance(1.0) * 0.28, 320) < sound_game.strip_offset(sound_game.hop_distance(1.0), 160), "distant landscape moves slower than ground")
	sound_game.close_screen()
	await process_frame
	main.open_journal()
	var saw_bests := false
	for child in main.active_journal.get_children():
		if child is Label and child.text.contains("Game bests: Catch"):
			saw_bests = true
	check(saw_bests, "Journal shows global minigame records")
	main.close_journal()
	await process_frame
	check(main.developer_clock and main.debug_buttons.size() == 2, "desktop debug retains accelerated clock")
	# Pure minigame simulation.
	var model = Model.new()
	model.start("snack", 123)
	model.aim(-500)
	check(model.player_x == 20.0, "snack catcher bounded at left wall")
	model.aim(999)
	check(model.player_x == 300.0, "snack catcher bounded at right wall")
	model.aim(160)
	model.objects.assign([{"x":160.0, "y":250.0, "kind":0}, {"x":20.0, "y":329.0, "kind":1}])
	model.spawn_in = 100.0
	model.step(0.1)
	check(model.score == 1 and model.running and model.objects.is_empty(), "catch scores, missed snack does not end game")
	for i in range(120):
		model.step(0.25)
	check(not model.running and model.elapsed == 30.0, "snack ends after 30 seconds")
	model.start("hop", 123)
	model.spawn_in = 100.0
	model.jump()
	model.step(0.25)
	check(model.jump_y < -40.0, "jump lifts Buddy")
	var velocity: float = model.velocity
	model.jump()
	check(model.velocity == velocity, "midair jumping blocked")
	model.objects.assign([{"x":64.0, "height":20.0, "width":18.0, "passed":false}])
	model.step(0.25)
	model.step(0.10)
	check(model.score == 1 and model.running, "clearing an obstacle scores once")
	model.step(0.25)
	model.step(0.25)
	check(model.jump_y == 0.0, "Buddy lands after jump")
	model.objects.assign([{"x":55.0, "height":20.0, "width":18.0, "passed":false}])
	model.step(0.02)
	check(not model.running, "collision ends hop round")

	check(persisted.day() == 2 and persisted.bond == 80, "button actions persist immediately")
	# Ensure UI controls remain inside the authored base viewport.
	var fits := true
	for child in main.get_children():
		if child is Control:
			var bounds: Rect2 = child.get_rect()
			if bounds.position.x < 0 or bounds.position.y < 0 or bounds.end.x > 360.01 or bounds.end.y > 640.01:
				fits = false
				printerr("Out of bounds: ", child.name, " ", bounds)
	check(fits, "all UI elements fit base viewport")
	for suffix in [".json", ".backup.json", ".tmp"]:
		var path: String = Store.path_prefix + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	main.sfx.stop_all()
	# Allow the audio server to drain before scene teardown.
	await create_timer(0.30).timeout
	main.queue_free()
	await process_frame
	await process_frame
	print("RESULT: ", checks - failures, "/", checks, " passed")
	quit(1 if failures > 0 else 0)
