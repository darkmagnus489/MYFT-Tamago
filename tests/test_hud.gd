extends SceneTree
const Store = preload("res://scripts/persistence.gd")
var bad := 0
var total := 0

func check(ok: bool, label: String) -> void:
	total += 1
	if not ok:
		bad += 1
	print("PASS: " if ok else "FAIL: ", label)

func _initialize() -> void:
	call_deferred("run")

func tap(node: Control) -> void:
	var p := node.get_global_rect().get_center()
	for down in [true,false]:
		if DisplayServer.get_name() == "headless":
			var click := InputEventMouseButton.new()
			click.button_index = MOUSE_BUTTON_LEFT
			click.position = p
			click.global_position = p
			click.pressed = down
			root.push_input(click,true)
		else:
			var touch := InputEventScreenTouch.new()
			touch.position = root.get_screen_transform() * p
			touch.pressed = down
			Input.parse_input_event(touch)
		await process_frame
		await process_frame

func run() -> void:
	Store.path_prefix = "user://hud_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	await process_frame
	app.toggle_sound()
	await tap(app.hatch_button)
	check(not app.state.life.is_egg(), "Hatch remains reachable")
	var controls: Array = [app.chores_button,app.info_button] + app.bars.values() + [app.journal_button,app.settings,app.buddy_label,app.mood_label,app.day_label,app.clock_label,app.message_label,app.chores_label,app.save_label] + app.heart_icons
	var clear := true
	for node in controls:
		var rect: Rect2 = node.get_global_rect()
		clear = clear and app.safe_area().encloses(rect)
		if node is Button:
			clear = clear and rect.size.x >= 48 and rect.size.y >= 48
		for other in controls:
			if other != node and rect.intersects(other.get_global_rect()):
				clear = false
				print(node.name," overlaps ",other.name)
	check(clear, "Room controls fit without overlap")
	for sample in [[0,"empty"],[0.1,"red"],[29.99,"red"],[30,"yellow"],[59.99,"yellow"],[60,"green"],[100,"green"]]:
		for key in app.KEYS:
			app.state.needs[key] = sample[0]
		app.refresh()
		var valid := true
		for meter in app.bars.values():
			valid = valid and meter.tone() == sample[1] and is_equal_approx(meter.value,sample[0]) and meter.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST
		check(valid, "Four meters at %s" % sample[0])
	await tap(app.settings)
	await create_timer(0.25).timeout
	check(app.sheet != null and app.sound_button.is_visible_in_tree(), "Settings accessible")
	if app.sheet == null:
		quit(1)
		return
	await tap(app.sound_button)
	check(app.state.sound_enabled,"Sound accessible")
	await tap(app.sound_button)
	await tap(app.sheet.body.get_child(0).get_child(1))
	check(app.stat_labels.size() == 4,"Stats slots accessible")
	app.state.needs.food = 21
	app.refresh()
	check(app.stat_labels[0].text == "21%", "Open panel updates")
	await tap(app.sheet.tabs.get_child(1))
	check(app.footer_bests.is_visible_in_tree(), "Records tab")
	await tap(app.sheet.actions.get_child(0))
	await create_timer(0.25).timeout
	check(app.sound_button.is_visible_in_tree(),"Back to settings")
	await tap(app.room.door)
	check(app.active_play == null,"Modal blocks room input")
	await tap(app.sheet.close_button)
	check(app.sheet == null and app.settings.has_focus(),"Close restores focus")
	await tap(app.journal_button)
	check(app.active_journal != null,"Journal reachable")
	app.close_journal()
	for key in ["food","rest","clean","play"]:
		if key == "play":
			await tap(app.room.door)
		elif key == "rest":
			await tap(app.room.targets.rest)
		else:
			await tap(app.room.targets.food if key == "food" else app.chores_button)
			await create_timer(0.22).timeout
			await tap(app.sheet.body.get_child(1))
		check(app.active_play != null if key == "play" else app.state.chores[key],key + " accessible")
	app.close_play()
	app.free()
	for suffix in [".json",".backup.json",".tmp"]:
		var file: String = Store.path_prefix+suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("RESULT: ",total-bad,"/",total," passed")
	quit(1 if bad else 0)
