extends SceneTree

const Store = preload("res://scripts/persistence.gd")
const Game = preload("res://scripts/play_screen.gd")
var total := 0
var failures := 0

class Preview extends "res://scripts/main.gd":
	func save_game() -> bool:
		return true

func check(ok: bool, description: String) -> void:
	total += 1
	if not ok:
		failures += 1
	print("PASS: " if ok else "FAIL: ",description)

func _initialize() -> void:
	call_deferred("run")

func fits(game: Control) -> bool:
	var area := Rect2(Vector2.ZERO,game.size)
	for item in game.get_children():
		if not area.encloses(item.get_rect()):
			return false
		if game.screen == "playing" and Game.FIELD.intersects(item.get_rect()):
			return false
		if item is Label and item.get_minimum_size().x > item.size.x:
			return false
	return true

func run() -> void:
	Store.path_prefix = "user://visual_%d_%d" % [OS.get_process_id(),Time.get_ticks_usec()]
	var app := Preview.new()
	root.add_child(app)
	app.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	app.set_process(false)
	app.sfx.set_enabled(false)
	app.hatch_buddy("Liger",1)
	app.open_play()
	var game = app.active_play
	game.set_process(false)
	await create_timer(0.25).timeout
	check(game.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST,"nearest filtering")
	check(Game.FIELD == Rect2(20,122,320,320) and game.model.FLOOR == 285,"unchanged field")
	for texture in [Game.GROUND,Game.SUMMER_LOOP]:
		var pixels: Image = texture.get_image()
		var w := pixels.get_width()
		var joined := true
		for y in pixels.get_height():
			joined = joined and pixels.get_pixel(0,y)==pixels.get_pixel(w-1,y) and pixels.get_pixel(w/2-1,y)==pixels.get_pixel(w/2,y)
		check(joined,"wrap and reflected center "+texture.resource_path)
	for apple in Game.APPLES:
		var bounds: Rect2i = apple.get_image().get_used_rect()
		check(apple.get_size()==Vector2(16,16) and Rect2i(1,1,14,14).encloses(bounds),"apple margin "+apple.resource_path)
	check(Game.BUSH.get_image().get_used_rect()==Rect2i(0,0,16,13),"bush silhouette")
	check(not app.sheet.scroll.get_v_scroll_bar().visible,"choices fit panel")
	for i in [0,2]:
		var item = app.sheet.body.get_child(i)
		var icon = item.get_child(1)
		check(icon.size == icon.texture.get_size()*2 and icon.position.x > item.size.x/2+54,"preview clears text "+str(i))
	for mode in ["snack","hop"]:
		game.start_round(mode)
		game.model.score = 42
		game._process(0.01)
		check(game.score_label.text.contains("42") and fits(game),mode+" HUD and controls")
		game.model.running = false
		game.finish_round()
		check(fits(game) and game.play_again.visible and game.menu_button.visible,mode+" results fit")
		game.play_again.pressed.emit()
		check(game.screen=="playing" and game.model.score==0,mode+" replay resets display")
		game.show_menu()
		await process_frame
		check(app.sheet.body.get_child(1 if mode=="snack" else 3).text.contains("42"),mode+" menu refreshes best")
	app.close_play()
	app.free()
	await process_frame
	print("RESULT: ",total-failures,"/",total," passed")
	quit(1 if failures else 0)
