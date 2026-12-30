extends Control

var images := {}
var plate := Rect2(0,0,48,48)
var bounds: Rect2i
var value := 0.0:
	set(next):
		value = clampf(next, 0, 100)
		queue_redraw()

func setup(key: String) -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	mouse_filter = MOUSE_FILTER_IGNORE
	for color in ["empty", "red", "yellow", "green", "mask"]:
		images[color] = load("res://assets/ui/hud/%s_%s.png" % [key, color])
	if key == "food":
		# Row 45 has two detached extraction marks below the apple.
		plate.size.y = 45
	bounds = images.mask.get_image().get_used_rect()

func tone() -> String:
	if value == 0:
		return "empty"
	return "red" if value < 30 else ("yellow" if value < 60 else "green")

func _draw() -> void:
	draw_texture_rect_region(images.empty, Rect2(Vector2.ZERO, plate.size * size / 48), plate)
	if value > 0:
		# Use the painted interior, excluding transparent padding and outline.
		var rows := maxi(1, roundi(bounds.size.y * value / 100.0))
		var src := Rect2(0, bounds.end.y - rows, 48, rows)
		draw_texture_rect_region(images[tone()], Rect2(src.position * size / 48, src.size * size / 48), src)
