extends Control

var shown_stage := ""
signal exited
const Model = preload("res://scripts/play_state.gd")
const Art = preload("res://scripts/buddy_art.gd")
const APPLES = [
	preload("res://assets/apple_red.png"),
	preload("res://assets/apple_gold.png"),
	preload("res://assets/apple_green.png"),
]
const SUMMER = preload("res://assets/minigame_summer.png")
const SUMMER_LOOP = preload("res://assets/minigame_summer_loop.png")
const APPLE_DRAW_SIZE := Vector2(32, 32)
const GROUND = preload("res://assets/minigame_ground.png")
const BUSH = preload("res://assets/minigame_bush.png")
const Sheet = preload("res://scripts/bottom_panel.gd")
const BACKDROP := Color("#392442")
var frame_style := Sheet.patch(Sheet.FRAME)
var header_style := Sheet.patch(Sheet.HEADER)
var slot_style := Sheet.patch(Sheet.SLOT)
const FIELD := Rect2(20, 122, 320, 320)
var model = Model.new()
var host
var buddy_texture: Texture2D
var happy_texture: Texture2D
var buddy_name := "Bumble"
var screen := "menu"
var bests := {"snack": 0, "hop": 0}
var score_label: Label
var clock_label: Label
var info_label: Label
var play_again: Button
var menu_button: Button
var drag_active := false
var touch_id := -1
var suspended := false

var bumble_frames := {}
var catch_pose := "catch_ready"
var reaction_until := 0.0
var landed_at := -1.0
var facing_left := false
var last_x := 160.0

func refresh_stage() -> void:
	var sp: String = host.state.life.species
	if not sp.is_empty():
		var stage: String = host.state.life.stage(host.state.day())
		if stage == shown_stage:
			return
		shown_stage = stage
		if Art.uses_animation_set(sp):
			for pose in ["run_contact", "run_stride", "run", "hop", "catch_ready", "catch_success", "catch_miss"]:
				var source := Art.sprite(sp, host.state.life.variant, stage, pose)
				# Keep wide tails inside the 20px margin at both edges.
				var pixels := 48
				if pose.begins_with("catch_"):
					if sp == "Dino":
						pixels = 44
					elif sp == "Liger":
						pixels = 46
				Art.cache_pair(bumble_frames, pose, source, pixels)
		buddy_texture = Art.trimmed(sp,host.state.life.variant,stage,"idle")
		happy_texture = Art.trimmed(sp,host.state.life.variant,stage,"happy")
		buddy_name = host.state.life.display_name()
		queue_redraw()

func _ready() -> void:
	refresh_stage()
	size = Vector2(360, 640)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	show_menu()

func wipe() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	drag_active = false
	touch_id = -1
	queue_redraw()

func title(txt: String, pos: Vector2, extent: Vector2, fs: int = 16, color: Color = Sheet.INK) -> Label:
	var l: Label = host.label_at(txt, pos, extent, fs, color, true)
	host.remove_child(l)
	add_child(l)
	return l

func button(txt: String, pos: Vector2, extent: Vector2, cb: Callable, fs: int = 16) -> Button:
	var primary := txt in ["Jump", "Play again", "Retry save"]
	var b := Button.new()
	Sheet.skin(b, Sheet.PRIMARY if primary else Sheet.SECONDARY, primary)
	b.text = txt
	b.position = pos
	b.size = extent
	b.add_theme_font_size_override("font_size", fs)
	add_child(b)
	b.pressed.connect(cb)
	return b

func show_menu() -> void:
	model.running = false
	wipe()
	screen = "menu"
	host.game_menu()

func start_round(game: String) -> void:
	host.leave_game_menu()
	wipe()
	model.start(game)
	last_x = model.player_x
	facing_left = false
	landed_at = -1.0
	reaction_until = 0.0
	screen = "playing"
	title("Snack Catch" if game == "snack" else "Buddy Hop", Vector2(20, 12), Vector2(320, 40), 22, Sheet.CREAM)
	score_label = title("Score: 0", Vector2(20, 60), Vector2(145, 40), 19)
	clock_label = title("30s" if game == "snack" else "Best: %d" % bests.hop, Vector2(195, 60), Vector2(145, 40), 19)
	info_label = title("Drag to catch the apples" if game == "snack" else "Tap the field to jump over bushes", Vector2(20, 460), Vector2(320, 32), 15)
	if game == "hop":
		button("Jump", Vector2(20, 501), Vector2(320, 48), jump_with_sound, 21)
		title("Or press Space", Vector2(20, 552), Vector2(320, 20), 12)
	else:
		title("Best: %d" % bests.snack, Vector2(20, 499), Vector2(320, 30), 18)
		title("Keep going if you miss!", Vector2(20, 538), Vector2(320, 26), 14)
	button("Quit round", Vector2(20, 586), Vector2(320, 42), show_menu, 15)
	queue_redraw()

func close_screen() -> void:
	model.running = false
	exited.emit()

func finish_round() -> void:
	if screen not in ["playing", "retry"]:
		return
	screen = "result"
	var game: String = model.mode
	var score: int = model.score
	if not host.do_care("play", game, score):
		screen = "retry"
		wipe()
		title("Score %d · Save failed" % score, Vector2(20,180), Vector2(320,40), 18)
		button("Retry save", Vector2(20,260), Vector2(320,48), finish_round)
		button("Discard round", Vector2(20,330), Vector2(320,48), show_menu)
		return
	var new_best := score > int(bests[game])
	if new_best:
		bests[game] = score
	host.play_sound("best" if new_best else "finish")
	wipe()
	title("Time's up!" if game == "snack" else "Nice run!", Vector2(20, 20), Vector2(320, 48), 24, Sheet.CREAM)
	title("Snack Catch" if game == "snack" else "Buddy Hop", Vector2(20, 245), Vector2(320, 35), 20)
	title(str(score), Vector2(20, 280), Vector2(320, 64), 46)
	title("New personal best!" if new_best else "Personal best: %d" % bests[game], Vector2(20, 353), Vector2(320, 30), 17)
	title("Play chore complete!", Vector2(20, 396), Vector2(320, 35), 16)
	play_again = button("Play again", Vector2(20, 462), Vector2(320, 51), start_round.bind(game))
	menu_button = button("Choose another game", Vector2(20, 520), Vector2(320, 47), show_menu, 15)
	button("Back to room", Vector2(20, 574), Vector2(320, 46), close_screen)
	queue_redraw()

func set_suspended(value: bool) -> void:
	suspended = value
	drag_active = false
	touch_id = -1

func _process(delta: float) -> void:
	if suspended or screen != "playing":
		return
	var previous_score: int = model.score
	var was_airborne: bool = model.jump_y < 0.0
	var falling: Array = []
	if not bumble_frames.is_empty() and model.mode == "snack":
		# Keep references to detect crossing the catch line, even on slow frames.
		for snack in model.objects:
			if snack.y <= Model.FLOOR:
				falling.append(snack)
	model.step(delta)
	if not bumble_frames.is_empty():
		if model.mode == "hop":
			if was_airborne and model.jump_y == 0.0:
				landed_at = model.elapsed
		else:
			if absf(model.player_x - last_x) >= 3.0:
				facing_left = model.player_x < last_x
				last_x = model.player_x
			if model.score > previous_score:
				catch_pose = "catch_success"
				reaction_until = model.elapsed + 0.30
			else:
				for snack in falling:
					if snack.y > Model.FLOOR:
						catch_pose = "catch_miss"
						reaction_until = model.elapsed + 0.24
	if model.score > previous_score:
		host.play_sound("catch" if model.mode == "snack" else "point")
	score_label.text = "Score: %d" % model.score
	if model.mode == "snack":
		clock_label.text = "%ds" % int(ceil(maxf(0.0, Model.SNACK_DURATION - model.elapsed)))
	if not model.running:
		finish_round()
	queue_redraw()

func jump_with_sound() -> void:
	var prior_velocity: float = model.velocity
	model.jump()
	if model.velocity < 0.0 and prior_velocity >= 0.0:
		host.play_sound("jump")

func _gui_input(event: InputEvent) -> void:
	if suspended or screen != "playing":
		return
	if event is InputEventMouse and (event.device == InputEvent.DEVICE_ID_EMULATION or touch_id != -1):
		return
	if event is InputEventScreenTouch:
		if event.index == touch_id and (event.canceled or not event.pressed):
			touch_id = -1
			accept_event()
			return
		if touch_id != -1 or drag_active or event.canceled:
			return
		if event.pressed and FIELD.has_point(event.position):
			touch_id = event.index
			if model.mode == "snack":
				model.aim(event.position.x - FIELD.position.x)
			else:
				jump_with_sound()
			accept_event()
	elif event is InputEventScreenDrag and event.index == touch_id and model.mode == "snack":
		model.aim(event.position.x - FIELD.position.x)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and FIELD.has_point(event.position):
			drag_active = true
			if model.mode == "snack":
				model.aim(event.position.x - FIELD.position.x)
			else:
				jump_with_sound()
			accept_event()
		elif not event.pressed:
			drag_active = false
	elif event is InputEventMouseMotion and drag_active and model.mode == "snack":
		model.aim(event.position.x - FIELD.position.x)
		accept_event()

func _input(event: InputEvent) -> void:
	if not suspended and screen == "playing" and model.mode == "hop" and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE:
		jump_with_sound()
		get_viewport().set_input_as_handled()

# A presentation-only distance integrating the existing runner speed curve.
# Using model time also freezes scrolling while paused and resets on new rounds.
static func hop_distance(seconds: float) -> float:
	var t := maxf(seconds, 0.0)
	var ramp_time := (230.0 - 122.0) / 2.5
	var ramp := minf(t, ramp_time)
	return 122.0 * ramp + 1.25 * ramp * ramp + 230.0 * maxf(0.0, t - ramp_time)

static func strip_offset(distance: float, texture_width: int) -> int:
	return posmod(int(floor(distance / 2.0)), texture_width)

func draw_scrolling_strip(texture: Texture2D, destination: Rect2, distance: float) -> void:
	# Wrap a source strip, keeping every pixel at exactly 2x scale.
	var source_x := strip_offset(distance, texture.get_width())
	var left_px := int(destination.size.x / 2.0)
	var draw_x := destination.position.x
	while left_px > 0:
		var count := mini(left_px, texture.get_width() - source_x)
		draw_texture_rect_region(texture, Rect2(draw_x, destination.position.y, count * 2, destination.size.y), Rect2(source_x, 0, count, destination.size.y / 2.0))
		left_px -= count
		draw_x += count * 2
		source_x = 0

func draw_apple(texture: Texture2D, center: Vector2) -> void:
	# Preserve the original 16px sprite at a crisp 2x scale and clip it to the field.
	var full := Rect2(center.round() - APPLE_DRAW_SIZE / 2.0, APPLE_DRAW_SIZE)
	var visible := full.intersection(FIELD)
	if visible.has_area():
		draw_texture_rect_region(texture, visible, Rect2((visible.position - full.position) / 2.0, visible.size / 2.0))

func field_pose() -> String:
	if model.mode == "snack":
		return catch_pose if model.elapsed < reaction_until else "catch_ready"
	if model.jump_y < 0 or model.velocity < 0:
		return "hop"
	# Restart the stride on contact, avoiding a second contact frame
	# when the independent round clock also enters its contact phase.
	if landed_at >= 0:
		return Art.run_pose(model.elapsed - landed_at)
	if model.elapsed < 0.10:
		return "catch_ready"
	return Art.run_pose(model.elapsed)

func portrait(texture: Texture2D, box: Rect2) -> void:
	if not bumble_frames.is_empty():
		var fit := box.size / texture.get_size()
		var extent := (texture.get_size() * minf(fit.x, fit.y)).round()
		box = Rect2((box.get_center() - extent * 0.5).round(), extent)
	draw_texture_rect(texture, box, false)

func _draw() -> void:
	draw_style_box(frame_style, Rect2(0,0,360,640))
	if screen in ["result", "retry"]:
		if screen == "retry" and not bumble_frames.is_empty():
			portrait(happy_texture, Rect2(126, 46, 108, 112))
			return
		draw_style_box(header_style, Rect2(12,14,336,56))
		draw_style_box(slot_style, Rect2(14,76,332,170))
		# Use a full-width landscape crop behind the existing results portrait.
		var landscape := SUMMER if model.mode == "snack" else SUMMER_LOOP
		draw_texture_rect_region(landscape,Rect2(20,82,320,158),Rect2(0,64,160,79))
		draw_style_box(slot_style, Rect2(32,282,296,104))
		portrait(happy_texture, Rect2(116, 91, 128, 139))
		return
	draw_style_box(header_style, Rect2(12,10,336,44))
	draw_style_box(slot_style, Rect2(18,59,151,48))
	draw_style_box(slot_style, Rect2(191,59,151,48))
	draw_style_box(header_style, FIELD.grow(8))
	if model.mode == "snack":
		draw_style_box(slot_style, Rect2(88,494,184,40))
	var landscape_rect := Rect2(FIELD.position, Vector2(320, 285))
	var ground_rect := Rect2(FIELD.position + Vector2(0, Model.FLOOR), Vector2(320, 35))
	if model.mode == "hop":
		var distance := hop_distance(model.elapsed)
		draw_scrolling_strip(SUMMER_LOOP, landscape_rect, distance * 0.28)
		draw_scrolling_strip(GROUND, ground_rect, distance)
	else:
		draw_texture_rect_region(SUMMER, landscape_rect, Rect2(0, 0, 160, 142.5))
		draw_texture_rect_region(GROUND, ground_rect, Rect2(0, 0, 160, 17.5))
	var origin := FIELD.position
	if model.mode == "snack":
		for obj in model.objects:
			var p := origin + Vector2(obj.x, obj.y)
			draw_apple(APPLES[obj.kind], p)
	else:
		for obj in model.objects:
			var x: float = clampf(obj.x, 0, 320)
			var w: float = clampf(obj.x + obj.width, 0, 320) - x
			if w > 0:
				# Crop at the field edge rather than squeezing the incoming bush.
				var texture_size := BUSH.get_size()
				var src := Rect2((x - obj.x) / obj.width * texture_size.x, 0, w / obj.width * texture_size.x, texture_size.y)
				draw_texture_rect_region(BUSH, Rect2(origin + Vector2(x, Model.FLOOR - obj.height), Vector2(w, obj.height)), src)
	var p := origin + Vector2(model.player_x, Model.FLOOR + model.jump_y)
	draw_rect(Rect2(origin + Vector2(model.player_x-17, Model.FLOOR-2), Vector2(34, 3)), Color("#8a7867"))
	if bumble_frames.is_empty():
		draw_texture_rect(buddy_texture, Rect2(p - Vector2(21, 44), Vector2(42, 45)), false)
	else:
		var pose := field_pose()
		var key := pose + ("_left" if facing_left else "")
		# Hop art already lifts the feet seven source pixels. Let physics
		# supply that lift instead of adding a five-pixel pop at takeoff.
		if pose == "hop":
			p.y += 5.0
		var frame: Texture2D = bumble_frames[key]
		var anchor := Vector2(frame.get_width() * 0.5, frame.get_height() - 1)
		draw_texture(frame, p.round() - anchor)
