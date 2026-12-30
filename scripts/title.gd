extends Control

const Store = preload("res://scripts/persistence.gd")
const Art = preload("res://scripts/buddy_art.gd")
const BACKGROUND = preload("res://assets/title/title_background.png")
const LOGO = preload("res://assets/title/title_logo.png")
const NORMAL = preload("res://assets/title/begin_normal.png")
const FOCUSED = preload("res://assets/title/begin_focused.png")
const PRESSED = preload("res://assets/title/begin_pressed.png")

var begin := Button.new()
var tagline := Label.new()
var loading := Label.new()
var frames := {}
var elapsed := 0.0
var previous_aspect: Window.ContentScaleAspect
var leaving := false

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	previous_aspect = get_window().content_scale_aspect
	get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	for pose in ["idle", "hop", "blink"]:
		frames[pose] = Art.sprite("Bumble", 0, "Adult", pose)
	frames.sleep = Art.sprite("Liger", 0, "Adult", "sleep")
	for pose in ["eat", "eat_bite", "eat_chew"]:
		frames[pose] = Art.sprite("Dino", 0, "Adult", pose, true)
	begin.text = "Begin"
	begin.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	begin.add_theme_font_size_override("font_size", 24)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var style := StyleBoxTexture.new()
		style.texture = NORMAL if state == "normal" else (PRESSED if "pressed" in state else FOCUSED)
		begin.add_theme_stylebox_override(state, style)
		begin.add_theme_color_override("font_" + state + "_color", Color("#35183d"))
	begin.add_theme_color_override("font_color", Color("#35183d"))
	# The focus style is drawn over the pressed style by Godot.
	begin.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	begin.focus_entered.connect(func(): begin.add_theme_stylebox_override("normal", begin.get_theme_stylebox("hover")))
	var normal := begin.get_theme_stylebox("normal")
	begin.focus_exited.connect(func(): begin.add_theme_stylebox_override("normal", normal))
	begin.pressed.connect(enter_game)
	add_child(begin)
	tagline.text = "Raise · Care · Play · Grow"
	loading.text = "Loading…"
	for label in [tagline, loading]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.mouse_filter = MOUSE_FILTER_IGNORE
		label.add_theme_font_size_override("font_size", 17 if label == tagline else 21)
		label.add_theme_color_override("font_color", Color("#fff6d3"))
		label.add_theme_color_override("font_outline_color", Color("#492438"))
		label.add_theme_constant_override("outline_size", 6)
		add_child(label)
	# Main remains the sole loader, including protected and recovery saves.
	loading.visible = false
	for suffix in [".json", ".tmp", ".backup.json"]:
		if FileAccess.file_exists(Store.path_prefix + suffix):
			loading.show()
			break
	begin.visible = not loading.visible
	if loading.visible:
		# Present the title before the synchronous loader takes the main thread.
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		enter_game.call_deferred()

func enter_game() -> void:
	if leaving or not is_inside_tree():
		return
	leaving = true
	get_window().content_scale_aspect = previous_aspect
	get_tree().change_scene_to_file("res://main.tscn")

func _unhandled_key_input(event: InputEvent) -> void:
	if begin.visible and event.is_action_pressed("ui_accept"):
		get_viewport().set_input_as_handled()
		enter_game()

func _process(delta: float) -> void:
	elapsed += delta
	queue_redraw()

func safe_rect() -> Rect2:
	var area := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var display := Rect2(DisplayServer.get_display_safe_area())
		var safe := area.intersection(get_screen_transform().affine_inverse() * display)
		if safe.has_area():
			return safe
	return area

func _draw() -> void:
	var safe := safe_rect()
	var center := safe.get_center().x
	var bottom := safe.end.y - 9
	var rug_end := bottom - 105
	var scale_px := minf(safe.size.x / 360.0, (rug_end - safe.position.y) / 520.0)
	var feet := rug_end - 47 * scale_px
	var width := 360 * scale_px
	var left := center - width / 2
	# Keep the rug and its occupants together, extending the wallpaper above
	# and the floor below when the screen has additional vertical space.
	var top := rug_end - 523 * scale_px
	var wall := top + 129 * scale_px
	# Limit horizontal stretch on tablets and desktop windows.
	var room_width := minf(size.x, width * 1.13)
	var room_x := clampf(center - room_width / 2, 0, size.x - room_width)
	draw_texture_rect_region(BACKGROUND, Rect2(0, 0, size.x, size.y), Rect2(0, 155, 434, 1))
	draw_texture_rect_region(BACKGROUND, Rect2(room_x, 0, room_width, wall), Rect2(0, 155, 434, 1))
	var trim := top + 573 * scale_px
	draw_texture_rect_region(BACKGROUND, Rect2(room_x, wall, room_width, trim-wall), Rect2(0, 156, 434, 535))
	draw_texture_rect_region(BACKGROUND, Rect2(room_x, trim, room_width, size.y-trim), Rect2(0, 691, 434, 81))
	var logo_width := minf(minf(width * 0.87, 355.0), (top + 156 * scale_px - safe.position.y) * 2.15)
	var extent := (LOGO.get_size() * (logo_width / LOGO.get_width())).round()
	var logo_y := (safe.position.y + top + 156 * scale_px - extent.y) / 2
	draw_texture_rect(LOGO, Rect2(Vector2(center - extent.x/2, logo_y).round(), extent), false)
	var phase := fmod(elapsed + 0.29, 2.5)
	var lift := sin(PI * phase / 0.62) if phase < 0.62 else 0.0
	var pose := "hop" if lift > 0.15 else ("blink" if phase > 2.35 else "idle")
	buddy(frames[pose], Vector2(left + 93 * scale_px, feet), scale_px, maxf(0, 31 * lift - 10))
	buddy(frames.sleep, Vector2(center, feet + 14 * scale_px), scale_px, 0, sin(elapsed * 2.4) * 2)
	buddy(frames[Art.eat_pose(elapsed)], Vector2(left + 267 * scale_px, feet), scale_px)
	begin.position = Vector2(center - 90, rug_end + 9).round()
	begin.size = Vector2(180, 53)
	loading.position = begin.position
	loading.size = begin.size
	tagline.position = Vector2(safe.position.x, bottom - 33).round()
	tagline.size = Vector2(safe.size.x, 30)

func buddy(texture: Texture2D, foot: Vector2, factor: float, lift := 0.0, breath := 0.0) -> void:
	draw_set_transform(foot.round(), 0, Vector2(factor * 29, factor * 5))
	draw_circle(Vector2.ZERO, 1, Color("#66343755"))
	draw_set_transform(Vector2.ZERO, 0)
	var extent := (Vector2(96, 96 + breath) * factor).round()
	var origin := foot - Vector2(extent.x / 2, extent.y * 62 / 64 + lift * factor)
	draw_texture_rect(texture, Rect2(origin.round(), extent), false)
