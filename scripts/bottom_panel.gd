extends Control

signal dismissed
signal tab_selected(index: int)
const INK := Color("#402348")
const CREAM := Color("#fff5d7")
const FRAME = preload("res://assets/ui/panels/panel_frame.png")
const HEADER = preload("res://assets/ui/panels/header.png")
const SLOT = preload("res://assets/ui/panels/slot.png")
const PRIMARY = preload("res://assets/ui/panels/button_primary.png")
const SECONDARY = preload("res://assets/ui/panels/button_secondary.png")
const ACTIVE = preload("res://assets/ui/panels/tab_active.png")
const INACTIVE = preload("res://assets/ui/panels/tab_inactive.png")
var surface := PanelContainer.new()
var heading := Label.new()
var close_button := Button.new()
var tabs := HBoxContainer.new()
var scroll := ScrollContainer.new()
var body := VBoxContainer.new()
var actions := HBoxContainer.new()
var selected := 0
var column := VBoxContainer.new()

static func patch(texture: Texture2D) -> StyleBoxTexture:
	var style := StyleBoxTexture.new()
	style.texture = texture
	style.set_texture_margin_all(10)
	style.set_content_margin_all(0)
	return style

static func skin(button: Button, texture: Texture2D, dark_text: bool) -> void:
	var normal := patch(texture)
	button.add_theme_stylebox_override("normal", normal)
	for state in ["pressed", "hover", "disabled"]:
		var variant := normal.duplicate() as StyleBoxTexture
		variant.modulate_color = Color(1.1,1.1,1.1) if state == "hover" else Color(0.83,0.8,0.9)
		button.add_theme_stylebox_override(state, variant)
	for state in ["font_color","font_hover_color","font_pressed_color","font_focus_color","font_disabled_color"]:
		button.add_theme_color_override(state, INK if dark_text else CREAM)
	button.add_theme_font_size_override("font_size", 15)

static func button(text: String, primary: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(48,48)
	b.size_flags_horizontal = SIZE_EXPAND_FILL
	b.text = text
	skin(b, PRIMARY if primary else SECONDARY, primary)
	return b

func _ready() -> void:
	texture_filter = TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	add_child(surface)
	var frame := patch(FRAME)
	frame.set_content_margin_all(10)
	surface.add_theme_stylebox_override("panel", frame)
	surface.add_child(column)
	column.add_theme_constant_override("separation", 6)
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", patch(HEADER))
	column.add_child(header)
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_color_override("font_color", CREAM)
	heading.add_theme_font_size_override("font_size", 17)
	header.add_child(heading)
	close_button.flat = true
	close_button.custom_minimum_size = Vector2(48,44)
	close_button.size_flags_horizontal = SIZE_SHRINK_END
	close_button.icon = preload("res://assets/ui/panels/close.png")
	close_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	close_button.tooltip_text = "Close"
	close_button.pressed.connect(dismissed.emit)
	header.add_child(close_button)
	column.add_child(tabs)
	tabs.hide()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)
	body.size_flags_horizontal = SIZE_EXPAND_FILL
	scroll.add_child(body)
	column.add_child(actions)
	close_button.grab_focus()

func layout(area: Rect2, height: float) -> void:
	surface.size = Vector2(minf(480,area.size.x - 8), minf(height, area.size.y - 8))
	surface.position = Vector2(area.get_center().x - surface.size.x/2, area.end.y - surface.size.y - 4).round()

func set_tabs(names: Array) -> void:
	tabs.visible = not names.is_empty()
	for i in names.size():
		var b := button(names[i], false)
		tabs.add_child(b)
		b.pressed.connect(select.bind(i))
	if tabs.visible:
		select(0)

func select(index: int) -> void:
	selected = index
	for i in tabs.get_child_count():
		skin(tabs.get_child(i), ACTIVE if i == index else INACTIVE, i == index)
	scroll.scroll_vertical = 0
	tab_selected.emit(index)

func slot(art: Control, text: String, parent: Container) -> Label:
	var item := PanelContainer.new()
	item.add_theme_stylebox_override("panel", patch(SLOT))
	item.size_flags_horizontal = SIZE_EXPAND_FILL
	item.custom_minimum_size.y = 70
	var stack := VBoxContainer.new()
	stack.alignment = BoxContainer.ALIGNMENT_CENTER
	stack.add_theme_constant_override("separation", 0)
	art.custom_minimum_size = Vector2(48,48)
	art.size_flags_horizontal = SIZE_SHRINK_CENTER
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", INK)
	label.add_theme_font_size_override("font_size", 13)
	item.add_child(stack)
	stack.add_child(art)
	stack.add_child(label)
	parent.add_child(item)
	return label

func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		dismissed.emit()

func slide_in() -> void:
	var target := surface.position.y
	surface.position.y = size.y
	var motion := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	motion.tween_property(surface, "position:y", target, 0.16)
