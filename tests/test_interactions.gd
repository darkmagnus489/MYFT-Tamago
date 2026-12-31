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

func snap(key: String) -> void:
	await create_timer(0.22).timeout
	var path := OS.get_environment("ROOM_CAPTURE")
	if path != "":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(path+key+".png")

func run() -> void:
	Store.path_prefix = "user://room_taps_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var app = load("res://main.tscn").instantiate()
	root.add_child(app)
	app.set_process(false)
	var room = app.room
	room.set_process(false)
	var t = room.targets
	await snap("egg")
	for key in t:
		app.interact(key)
		check(not t[key].visible and not app.sheet,"egg blocks "+key)
	check(not app.bars.food.visible and not app.heart_icons[0].visible,"egg HUD")
	app.hatch_buddy("Bumble",0)
	for i in 5:
		app.state.advance(86400)
		for key in app.KEYS:
			app.state.care(key)
	app.state.advance(86400)
	app.message_label.text = "Tap your Buddy or an object in the room."
	app.state.clock_phase = 43200
	app.state.needs = {"food":81.0,"play":72.0,"rest":90.0,"clean":66.0}
	app.refresh()
	room.clock = 1.5
	room.buddy_pos = room.CENTER
	room.target = room.CENTER
	room.layout_targets()
	room.queue_redraw()
	await snap("room")
	var before = app.state.to_dict()
	await tap(t.pet)
	check(room.anim == "happy" and before == app.state.to_dict(),"pet without awarding care")
	room.anim_left = 0
	for key in ["records","dresser","food"]:
		await tap(t[key])
		await snap(key)
		check(not app.sheet.scroll.get_v_scroll_bar().visible,key+" fits without scrolling")
		check(app.sheet != null and before == app.state.to_dict(),key+" opens read-only")
		await tap(room.door)
		check(not app.active_play and app.sheet != null,"isolated "+key)
		if key == "food":
			break
		if key == "dresser":
			await tap(app.sheet.body.get_child(1).get_child(2))
			await snap("preview")
			check(before == app.state.to_dict(),"preview has no save effects")
		await tap(app.sheet.close_button)
	await tap(app.sheet.body.get_child(1))
	check(not app.sheet and app.state.chores.food and room.dish_index()==2,"serve and close")
	await snap("full")
	room._process(1.2)
	check(room.dish_index()==1,"partial")
	await snap("partial")
	room._process(1.4)
	check(room.dish_index()==0,"empty")
	await tap(t.rest)
	check(app.state.chores.rest and room.anim=="sleep","rest")
	await snap("rest")
	app.state.needs.clean = 20.0
	app.refresh()
	await snap("mess")
	for key in t:
		var rect: Rect2 = t[key].get_global_rect()
		check(rect.size.x>=48 and rect.size.y>=48 and app.safe_area().encloses(rect),"target "+key)
	await tap(t.clean)
	check(app.state.chores.clean and room.scrub>0 and room.scrub_mess and not t.clean.visible,"direct clean")
	room._process(0.28)
	await snap("brush")
	room._process(0.5)
	await snap("sparkles")
	room._process(0.23)
	check(room.scrub==0,"one second scrub")
	await tap(room.door)
	await snap("games")
	check(app.active_play != null and not app.state.chores.play,"door opens games")
	for i in [0,2]:
		await tap(app.sheet.body.get_child(i))
		check(app.active_play.screen=="playing" and not app.sheet,"start game "+str(i))
		app.active_play.show_menu()
		await snap("games")
	await tap(app.sheet.close_button)
	check(not app.active_play and not app.sheet,"return")
	await tap(app.chores_button)
	await snap("chores")
	check(app.checklist.text.contains("Feed") and not t.clean.visible,"chores available without mess")
	await tap(app.sheet.body.get_child(1))
	check(not app.sheet and room.scrub>0 and not room.scrub_mess,"clean without mess")
	room._process(1.1)
	await tap(app.info_button)
	await snap("stats")
	check(app.stat_labels.size()==4,"direct stats")
	await tap(app.sheet.close_button)
	await tap(app.settings)
	await snap("settings")
	check(not app.sheet.scroll.get_v_scroll_bar().visible,"settings fits")
	await tap(app.sheet.close_button)
	await tap(app.journal_button)
	await snap("journal")
	check(app.active_journal != null,"journal opens")
	app.close_journal()
	check(Store.load_state().chores == app.state.chores,"care survived reload")
	app.free()
	for suffix in [".json",".backup.json",".tmp"]:
		var file: String = Store.path_prefix+suffix
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
	print("RESULT: ",total-bad,"/",total," passed")
	quit(1 if bad else 0)
