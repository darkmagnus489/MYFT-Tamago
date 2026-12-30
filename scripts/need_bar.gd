extends Control
## A font-free pixel meter avoids native ProgressBar minimum-height changes.
var fill_color := Color.WHITE
var value := 0.0:
	set(new_value):
		value = clampf(new_value,0.0,100.0)
		queue_redraw()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,size),Color("#cec7ad"))
	draw_rect(Rect2(Vector2.ZERO,Vector2(roundf(size.x * value / 100.0),size.y)),fill_color)
