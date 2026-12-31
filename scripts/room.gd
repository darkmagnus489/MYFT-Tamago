extends Control

signal exit_requested

const CANVAS := Vector2(336, 280)
const DOOR := Rect2(34, 48, 74, 100)
# Bottom centers in artwork pixels, 14x18 maximum per slot.
const TROPHY_ANCHORS := [
	Vector2(264,101), Vector2(282,101), Vector2(300,101),
	Vector2(264,128), Vector2(282,128), Vector2(300,128)
]
const WINDOWS := {
	"clear_day": preload("res://assets/room/window_clear_day.png"),
	"clear_night": preload("res://assets/room/window_clear_night.png"),
	"rain_day": preload("res://assets/room/window_rain_day.png"),
	"rain_night": preload("res://assets/room/window_rain_night.png"),
	"snow_day": preload("res://assets/room/window_snow_day.png"),
	"snow_night": preload("res://assets/room/window_snow_night.png"),
}
const SUNNY = preload("res://assets/room/room_day_foreground.png")
const NEUTRAL = preload("res://assets/room/room_neutral_foreground.png")
# Buddy coordinates use the original 160x132 movement space.
const BED_FEET := Vector2(22, 113)
const CENTER := Vector2(80, 100)
var rug: Texture2D = preload("res://assets/room/rug_default.png")
var bed: Texture2D = preload("res://assets/room/bed_default.png")
var door := Button.new()
var preview := ""
var upper := 0.0
var lower := 0.0

const Art = preload("res://scripts/buddy_art.gd")
var bond_hearts := 3
var cleanliness := 85.0
var buddy_pos := CENTER
var target := CENTER
var wander := 0.8
var anim := ""
var anim_left := 0.0
var clock := 0.0
var night := false
var species := ""
var growth := "Egg"
var variant := -1
var frames: Dictionary = {}
var bumble_display := {}
var mirrored_frames: Dictionary = {}
var flipped := false
var rng := RandomNumberGenerator.new()

func environment() -> String:
	return preview if preview != "" else ("clear_night" if night else "clear_day")

func foreground() -> Texture2D:
	return SUNNY if environment() == "clear_day" else NEUTRAL

func layout_door() -> void:
	door.position = (DOOR.position * size / CANVAS).round()
	door.size = (DOOR.size * size / CANVAS).round()

func setup_door() -> void:
	door.flat = true
	door.focus_mode = Control.FOCUS_NONE
	door.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	door.visible = not species.is_empty()
	for style in ["normal", "hover", "pressed", "hover_pressed"]:
		door.add_theme_stylebox_override(style, StyleBoxEmpty.new())
	door.pressed.connect(exit_requested.emit)
	add_child(door)
	resized.connect(layout_door)
	layout_door()

# Offsets in native artwork pixels. Keep the play space and animation clocks
# independent of how much room is visible above the toolbar or a sheet.
const BOWL_FEET := Vector2(116, 115)
var rug_drop := 0.0
var bed_drop := 0.0
var bowl_drop := 0.0
var window_lift := 0.0

func care_anchor(base: Vector2) -> Vector2:
	var drop := bed_drop if base == BED_FEET else bowl_drop
	var dx := INSET if base == BED_FEET else -INSET
	return base + Vector2(dx, drop - rug_drop) * 160.0 / CANVAS.x

func layout_depth(free_floor: float) -> void:
	var old_bed := care_anchor(BED_FEET)
	var old_bowl := care_anchor(BOWL_FEET)
	var previous_depth := maxf(old_bed.y, old_bowl.y)
	var pixels := free_floor * CANVAS.y / size.y
	window_lift = roundf(minf(upper * 0.45, 51))
	rug_drop = roundf(pixels * 0.09)
	bed_drop = maxf(rug_drop, roundf(pixels * 0.67) - 25)
	# Preserve the approved responsive positions, then move both props
	# 25 artwork pixels (27 at reference width) toward the rug.
	var previous := pixels * 0.65
	var remainder := fmod(previous,53)
	var offset := 36 if remainder >= 36 else (16 if remainder >= 16 else 0)
	bowl_drop = maxf(rug_drop, floorf(previous / 53) * 53 + offset - 25)

	# Keep resting and eating poses attached across panel changes. A Buddy
	# walking back from the foreground retains its progress toward the rug.
	if buddy_pos == old_bed or buddy_pos == old_bowl:
		var moved := care_anchor(BED_FEET if buddy_pos == old_bed else BOWL_FEET)
		if target == buddy_pos:
			target = moved
		buddy_pos = moved
	elif buddy_pos.y > 114 and previous_depth > 114:
		var depth := maxf(care_anchor(BED_FEET).y, care_anchor(BOWL_FEET).y)
		buddy_pos.y = lerpf(114,depth,inverse_lerp(114,previous_depth,buddy_pos.y))

# Each course includes its bottom joint exactly once. Use only the diffuse
# wood to the left of the bowl. The far rows keep their original perspective.
const COURSES := [Vector3i(222,16,136), Vector3i(238,20,141), Vector3i(258,17,145)]
const PHASES := [0, 0, 0, 72, 20, 113, 34, 91, 63, 110, 47, 17]
const INSET := 9.0

func draw_floor(light: Color) -> void:
	var wood := Color(1.16,1.15,0.94) if foreground() == SUNNY else light
	# Keep only the doorway and cabinet contact shadows from the sunny layer.
	var back := Rect2(0,144,336,78)
	draw_texture_rect_region(NEUTRAL,back,back,wood)
	if foreground() == SUNNY:
		for strip in [Rect2(0,144,113,10), Rect2(245,144,91,22)]:
			draw_texture_rect_region(SUNNY,strip,strip,light)
	var bottom := CANVAS.y + lower * CANVAS.y / size.y
	var y := 222
	var row := 0
	while y < bottom:
		var course: Vector3i = COURSES[row % COURSES.size()]
		var height := minf(course.y,bottom-y)
		var source: int = PHASES[row % PHASES.size()]
		var x := 0
		while x < 336:
			var width := mini(256-source,336-x)
			draw_texture_rect_region(NEUTRAL,Rect2(x,y,width,height),Rect2(source,course.x,width,height),wood)
			x += width
			source = 256-course.z
		y += course.y
		row += 1

# One projection for the two panes, above the floor and rug but behind the
# Buddy. The window's lower edge determines how far the light reaches.
func draw_sunlight() -> void:
	var depth := 115.0 + window_lift
	for pane in [Vector2(146,175),Vector2(180,210)]:
		for halo in [4.0,0.0]:
			var a: float = pane.x-halo
			var b: float = pane.y+halo
			var far_a := a + (a-205) * depth / 105.0
			var far_b := b + (b-205) * depth / 105.0
			var start := Color(1,0.89,0.52,0.16 if halo else 0.52)
			var fade := Color(start,0)
			draw_polygon(PackedVector2Array([Vector2(a,145),Vector2(b,145),
				Vector2(far_b,145+depth),Vector2(far_a,145+depth)]),
				PackedColorArray([start,start,fade,fade]))

signal interacted(key: String)
var targets := {}
var scrub := 0.0
var scrub_mess := false
const DISHES := [
	preload("res://assets/ui/room/bowl_empty.png"),
	preload("res://assets/ui/room/bowl_partial.png"),
	preload("res://assets/ui/room/bowl_full.png")
]
const MESS = preload("res://assets/ui/room/poop.png")
const BRUSH = preload("res://assets/ui/room/brush_bubbles.png")
const FOAM = preload("res://assets/ui/room/bubbles.png")
const SHINE = preload("res://assets/ui/room/sparkles.png")

func setup_targets() -> void:
	for key in ["records","dresser","pet","food","rest","clean"]:
		var hit := Button.new()
		hit.flat = true
		hit.focus_mode = FOCUS_NONE
		hit.mouse_default_cursor_shape = CURSOR_POINTING_HAND
		for style in ["normal","hover","pressed","hover_pressed"]:
			hit.add_theme_stylebox_override(style,StyleBoxEmpty.new())
		hit.pressed.connect(interacted.emit.bind(key))
		targets[key] = hit
		add_child(hit)
	layout_targets()

func layout_targets() -> void:
	if targets.is_empty():
		return
	var unit := size / CANVAS
	var rug_offset := Vector2.DOWN * roundf(rug_drop * unit.y)
	var centers := {
		"records": Vector2(284,99)*unit,
		"dresser": Vector2(284,148)*unit,
		"food": Vector2(294-INSET,241+bowl_drop)*unit,
		"rest": Vector2(43+INSET,233+bed_drop)*unit,
		"clean": Vector2(222,245)*unit + rug_offset,
		"pet": buddy_pos*size.x/160 + rug_offset - Vector2(0,30)
	}
	for key in targets:
		var hit: Button = targets[key]
		hit.visible = not species.is_empty() and (key != "clean" or cleanliness < 45)
		var wide: bool = key in ["records","dresser","rest"]
		hit.size = Vector2(68 if wide else 54, 46 if key in ["records","dresser"] else 54)
		hit.position = (centers[key]-hit.size/2).round()

func dish_index() -> int:
	if anim != "eat" or anim_left <= 0.4:
		return 0
	return 2 if anim_left > 1.45 else 1

func draw_feedback() -> void:
	draw_set_transform(Vector2.ZERO,0)
	for key in targets:
		var hit: Button = targets[key]
		if not hit.visible:
			continue
		if hit.is_hovered() or hit.button_pressed:
			draw_rect(hit.get_rect().grow(-2),Color(1,0.92,0.66,0.16))
		if key in ["records","dresser","rest","food"]:
			var p := hit.position + Vector2(hit.size.x-10,12)
			var tint := Color(1,0.95,0.73,0.55+0.22*sin(clock*3))
			draw_rect(Rect2(p-Vector2(3,0),Vector2(7,1)),tint)
			draw_rect(Rect2(p-Vector2(0,3),Vector2(1,7)),tint)
	var center: Vector2 = targets.clean.get_rect().get_center()
	if cleanliness < 45 or (scrub_mess and scrub > 0.55):
		draw_texture_rect(MESS,Rect2(center-Vector2(20,20),Vector2(40,40)),false)
	if scrub > 0:
		var offset := Vector2(roundf(sin(scrub*30)*9),-10)
		if scrub > 0.38:
			draw_texture(BRUSH,center+offset-Vector2(32,32))
		if scrub < 0.8:
			draw_texture(FOAM if scrub > 0.32 else SHINE,center-Vector2(32,32+roundf((0.8-scrub)*14)))

func draw_interior(light: Color) -> void:
	draw_set_transform(Vector2.ZERO, 0, size / CANVAS)
	var above := upper * CANVAS.y / size.y
	if above > 0:
		draw_texture_rect_region(foreground(), Rect2(0,-above,336,above),Rect2(0,0,336,1),light)
		# Continue the wallpaper's small motifs along the original stripes.
		var y := -31
		while y - 6 > -above:
			for x in [67, 120, 171, 222, 273, 325]:
				draw_texture_rect_region(foreground(), Rect2(x-4,y-5,9,11),Rect2(x-4,6,9,11),light)
			y -= 42
	# Split at the plain wallpaper either side of the fixed window frame.
	for strip in [Rect2(0,0,113,125), Rect2(243,0,93,125), Rect2(0,125,336,19)]:
		draw_texture_rect_region(foreground(),strip,strip,light)
	var frame := Rect2(113,0,130,122)
	draw_texture(WINDOWS[environment()],Vector2(146,36-window_lift))
	draw_texture_rect_region(foreground(),Rect2(113,-window_lift,130,122),frame,light)
	if foreground() == NEUTRAL:
		var trim := Rect2(114,20,128,95)
		draw_texture_rect_region(SUNNY,Rect2(trim.position-Vector2(0,window_lift),trim.size),trim,light)
	draw_texture_rect_region(foreground(),Rect2(113,122-window_lift,130,3+window_lift),Rect2(113,122,130,1),light)
	draw_floor(light)
	draw_texture(rug, Vector2(69,158+rug_drop), light)
	if foreground() == SUNNY:
		draw_sunlight()
	draw_texture(bed, Vector2(4+INSET,205+bed_drop), light)
	draw_texture(DISHES[dish_index()],Vector2(262-INSET,209+bowl_drop),light)
	if door.visible:
		var cue := Color("#fff4bc")
		cue.a = 1.0 if door.is_hovered() or door.button_pressed else 0.62
		var x := 72 if door.button_pressed else 69
		for i in range(-3,4):
			draw_rect(Rect2(x - abs(i)*2, 104 + i*2, 4, 2), cue)
	draw_set_transform(Vector2.ZERO, 0)

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()
	setup_door()
	setup_targets()

func set_buddy(new_species: String, new_growth: String, new_variant: int = 0) -> void:
	if species == new_species and growth == new_growth and variant == new_variant:
		return
	var changed_species := species != new_species or variant != new_variant
	species = new_species
	door.visible = not species.is_empty()
	growth = new_growth
	scrub = 0
	bumble_display.clear()
	variant = new_variant
	if not species.is_empty():
		for key in (Art.BUMBLE_POSES if Art.uses_animation_set(species) else Art.POSES):
			var tex: Texture2D = Art.sprite(species,variant,growth,key)
			frames[key] = tex
			mirrored_frames[key] = Art.sprite(species,variant,growth,key,true)
			if Art.uses_animation_set(species) and key not in ["catch_ready", "catch_success", "catch_miss", "hop"]:
				Art.cache_pair(bumble_display, key, tex, 96)
	if changed_species:
		anim_left = 0
		buddy_pos = care_anchor(BED_FEET) if night else CENTER
		target = buddy_pos
	queue_redraw()

func set_night(value: bool) -> void:
	if night == value:
		return
	night = value
	if anim_left <= 0.0:
		buddy_pos = care_anchor(BED_FEET) if night else CENTER
		target = buddy_pos
		flipped = false
	queue_redraw()

func react(kind: String) -> void:
	anim_left = 2.5
	match kind:
		"food":
			anim = "eat"
			buddy_pos = care_anchor(BOWL_FEET)
			flipped = false
		"rest":
			anim = "sleep"
			buddy_pos = care_anchor(BED_FEET)
		"clean":
			scrub_mess = cleanliness < 45
			scrub = 1.0
			anim = "side" if species == "Bumble" and rng.randf() < 0.45 else "happy"
		"play":
			anim = "happy"
	target = buddy_pos
	wander = 1.5

func _process(delta: float) -> void:
	clock += delta
	scrub = maxf(0,scrub-delta)
	if species.is_empty():
		queue_redraw()
		return
	if anim_left > 0:
		anim_left -= delta
	elif night:
		buddy_pos = care_anchor(BED_FEET)
		target = buddy_pos
		flipped = false
	else:
		wander -= delta
		if wander <= 0:
			wander = rng.randf_range(2.5, 5.5)
			target = Vector2(rng.randf_range(53, 108), rng.randf_range(92, 114))
		if bond_hearts > 1:
			if absf(target.x - buddy_pos.x) > 0.3:
				flipped = target.x < buddy_pos.x
			buddy_pos = buddy_pos.move_toward(target, delta * 14.0)
	queue_redraw()

func buddy_draw_rect(pos: Vector2, jump: float, scale_factor: float) -> Rect2:
	if Art.uses_animation_set(species):
		# Scale the source foot anchor (32,62) together with its 64px canvas.
		var feet := ((pos - Vector2(0, jump)) * scale_factor).round()
		return Rect2(feet - Vector2(48, 93), Vector2(96, 96))
	return Rect2((pos + Vector2(-16, -31 - roundf(jump))) * scale_factor, Vector2(32,32) * scale_factor)

func _draw() -> void:
	layout_targets()
	var light := Color(0.60, 0.63, 0.79) if environment().ends_with("_night") else Color.WHITE
	draw_interior(light)
	var scale_factor := size.x / 160.0
	draw_set_transform(Vector2(0,roundf(rug_drop * size.y / CANVAS.y)),0)
	if species.is_empty():
		draw_texture_rect(preload("res://assets/egg.png"), Rect2(Vector2(68,73)*scale_factor, Vector2(24,26)*scale_factor), false, light)
		return
	var pos := buddy_pos.round()
	var frame := "idle"
	var jump := 0.0
	var animated := Art.uses_animation_set(species)
	if animated:
		# Snap once in display pixels so the shadow follows one-pixel steps.
		pos = (buddy_pos * scale_factor).round() / scale_factor
	if anim_left > 0:
		frame = Art.eat_pose(2.5 - anim_left) if animated and anim == "eat" else anim
		if animated and anim == "happy":
			# Start and finish grounded, independent of the idle clock.
			jump = absf(sin((2.5 - anim_left) * TAU * 2.0)) * 5.0
		elif anim == "happy":
			jump = absf(sin(clock * (15.0 if species == "Dino" else 12.0))) * (7.0 if species == "Dino" else 5.0)
	elif night:
		frame = "sleep"
	else:
		if bond_hearts <= 1:
			frame = "side" if fmod(clock, 5.0) < 1.0 else "back"
		elif species == "Liger" and buddy_pos.distance_to(target) <= 1.0 and fmod(clock, 7.0) < 1.0:
			frame = "side"
		elif bond_hearts == 2 and fmod(clock, 4.0) < 1.5:
			frame = "side"
		elif animated and buddy_pos.distance_to(target) > 1.0:
			frame = Art.run_pose(clock)
		elif animated and absf(fmod(clock, 4.92) - 2.46) < 0.06:
			frame = "blink"
		elif not animated and fmod(clock, 3.8) < 0.15:
			frame = "blink"
		if not animated and buddy_pos.distance_to(target) > 1.0 and bond_hearts > 1:
			jump = absf(sin(clock * 10.0)) * 2.0
	# Shadow and sprite share one center anchor; mirrored frames use the same
	# positive rectangle rather than negative-width drawing offsets.
	var shadow_width := 19 if growth == "Small" else (24 if growth == "Medium" else 29)
	if animated:
		shadow_width += 6
	draw_rect(Rect2((pos + Vector2(-shadow_width / 2.0, -1)) * scale_factor, Vector2(shadow_width, 3) * scale_factor), Color("#55494a66"))
	draw_rect(Rect2((pos + Vector2(-shadow_width / 2.0 + 3, 2)) * scale_factor, Vector2(shadow_width - 6, 1) * scale_factor), Color("#55494a66"))
	var texture: Texture2D = mirrored_frames[frame] if flipped else frames[frame]
	if animated:
		texture = bumble_display[frame + ("_left" if flipped else "")]
	draw_texture_rect(texture, buddy_draw_rect(pos,jump,scale_factor), false, light)
	if night and anim_left <= 0:
		var z := Vector2(38, 80 if animated else 87) + pos - BED_FEET
		z.y -= floorf(fmod(clock, 2.0) * 3.0)
		for i in range(2):
			var q := z + Vector2(i*5,-i*5)
			draw_rect(Rect2(q*scale_factor, Vector2(4,1)*scale_factor), Color("#e4e9db"))
			draw_rect(Rect2((q+Vector2(1,1))*scale_factor, Vector2(2,1)*scale_factor), Color("#e4e9db"))
			draw_rect(Rect2((q+Vector2(0,2))*scale_factor, Vector2(4,1)*scale_factor), Color("#e4e9db"))
	draw_feedback()
