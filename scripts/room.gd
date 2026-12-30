extends Control

const ROOM = preload("res://assets/room.png")
const Art = preload("res://scripts/buddy_art.gd")
var bond_hearts := 3
var cleanliness := 85.0
var buddy_pos := Vector2(82, 98)
var target := Vector2(82, 98)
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

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	rng.randomize()

func set_buddy(new_species: String, new_growth: String, new_variant: int = 0) -> void:
	if species == new_species and growth == new_growth and variant == new_variant:
		return
	var changed_species := species != new_species or variant != new_variant
	species = new_species
	growth = new_growth
	bumble_display.clear()
	variant = new_variant
	if not species.is_empty():
		for key in (Art.BUMBLE_POSES if species == "Bumble" else Art.POSES):
			var tex: Texture2D = Art.sprite(species,variant,growth,key)
			frames[key] = tex
			mirrored_frames[key] = Art.sprite(species,variant,growth,key,true)
			if species == "Bumble" and key not in ["catch_ready", "catch_success", "catch_miss", "hop"]:
				Art.cache_pair(bumble_display, key, tex, 96)
	if changed_species:
		anim_left = 0
		buddy_pos = Vector2(82,98)
		target = buddy_pos
	queue_redraw()

func set_night(value: bool) -> void:
	if night == value:
		return
	night = value
	if night and anim_left <= 0.0:
		buddy_pos = Vector2(30, 72)
		target = buddy_pos
		flipped = false
	queue_redraw()

func react(kind: String) -> void:
	anim_left = 2.5
	match kind:
		"food":
			anim = "eat"
			buddy_pos = Vector2(125, 106)
		"rest":
			anim = "sleep"
			buddy_pos = Vector2(30, 72)
		"clean":
			anim = "side" if species == "Bumble" and rng.randf() < 0.45 else "happy"
		"play":
			anim = "happy"
	target = buddy_pos
	wander = 1.5

func _process(delta: float) -> void:
	clock += delta
	if species.is_empty():
		queue_redraw()
		return
	if anim_left > 0:
		anim_left -= delta
	elif night:
		buddy_pos = Vector2(30, 72)
		target = buddy_pos
		flipped = false
	else:
		wander -= delta
		if wander <= 0:
			wander = rng.randf_range(2.5, 5.5)
			target = Vector2(rng.randf_range(29, 111), rng.randf_range(91, 118))
		if bond_hearts > 1:
			if absf(target.x - buddy_pos.x) > 0.3:
				flipped = target.x < buddy_pos.x
			buddy_pos = buddy_pos.move_toward(target, delta * 14.0)
	queue_redraw()

func buddy_draw_rect(pos: Vector2, jump: float, scale_factor: float) -> Rect2:
	if species == "Bumble":
		# Scale the source foot anchor (32,62) together with its 64px canvas.
		var feet := ((pos - Vector2(0, jump)) * scale_factor).round()
		return Rect2(feet - Vector2(48, 93), Vector2(96, 96))
	return Rect2((pos + Vector2(-16, -31 - roundf(jump))) * scale_factor, Vector2(32,32) * scale_factor)

func _draw() -> void:
	draw_texture_rect(ROOM, Rect2(Vector2.ZERO, size), false)
	var scale_factor := size.x / 160.0
	# A few washable little messes appear when cleanliness gets low.
	if cleanliness < 45:
		for v in [Vector2(57, 110), Vector2(108, 122), Vector2(23, 105)]:
			draw_rect(Rect2(v * scale_factor, Vector2(4, 2) * scale_factor), Color("#88634a"))
	if species.is_empty():
		draw_texture_rect(preload("res://assets/egg.png"), Rect2(Vector2(68,73)*scale_factor, Vector2(24,26)*scale_factor), false)
		if night:
			draw_rect(Rect2(Vector2.ZERO,size), Color(0.10,0.15,0.32,0.25))
		return
	var pos := buddy_pos.round()
	var frame := "idle"
	var jump := 0.0
	var bumble := species == "Bumble"
	if bumble:
		# Snap once in display pixels so the shadow follows one-pixel steps.
		pos = (buddy_pos * scale_factor).round() / scale_factor
	if anim_left > 0:
		frame = Art.eat_pose(2.5 - anim_left) if bumble and anim == "eat" else anim
		if bumble and anim == "happy":
			# Start and finish grounded, independent of the idle clock.
			jump = absf(sin((2.5 - anim_left) * TAU * 2.0)) * 5.0
		elif anim == "happy":
			jump = absf(sin(clock * (15.0 if species == "Dino" else 12.0))) * (7.0 if species == "Dino" else 5.0)
	elif night:
		frame = "sleep"
	else:
		if bond_hearts <= 1:
			frame = "side" if fmod(clock, 5.0) < 1.0 else "back"
		elif species == "Liger" and fmod(clock, 7.0) < 1.0:
			frame = "side"
		elif bond_hearts == 2 and fmod(clock, 4.0) < 1.5:
			frame = "side"
		elif bumble and buddy_pos.distance_to(target) > 1.0:
			frame = Art.run_pose(clock)
		elif bumble and absf(fmod(clock, 4.92) - 2.46) < 0.06:
			frame = "blink"
		elif not bumble and fmod(clock, 3.8) < 0.15:
			frame = "blink"
		if not bumble and buddy_pos.distance_to(target) > 1.0 and bond_hearts > 1:
			jump = absf(sin(clock * 10.0)) * 2.0
	# Shadow and sprite share one center anchor; mirrored frames use the same
	# positive rectangle rather than negative-width drawing offsets.
	var shadow_width := 19 if growth == "Small" else (24 if growth == "Medium" else 29)
	if bumble:
		shadow_width += 6
	draw_rect(Rect2((pos + Vector2(-shadow_width / 2.0, -1)) * scale_factor, Vector2(shadow_width, 3) * scale_factor), Color("#55494a66"))
	draw_rect(Rect2((pos + Vector2(-shadow_width / 2.0 + 3, 2)) * scale_factor, Vector2(shadow_width - 6, 1) * scale_factor), Color("#55494a66"))
	var texture: Texture2D = mirrored_frames[frame] if flipped else frames[frame]
	if bumble:
		texture = bumble_display[frame + ("_left" if flipped else "")]
	draw_texture_rect(texture, buddy_draw_rect(pos,jump,scale_factor), false)
	if night:
		# Dim the entire room, then replace the window panes with night sky.
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.10, 0.15, 0.32, 0.36))
		for pane in [Rect2(65,9,14,13), Rect2(82,9,14,13), Rect2(65,25,14,12), Rect2(82,25,14,12)]:
			draw_rect(Rect2(pane.position * scale_factor, pane.size * scale_factor), Color("#263b61"))
		for star in [Vector2(69,12),Vector2(89,16),Vector2(74,31),Vector2(91,29)]:
			draw_rect(Rect2(star * scale_factor, Vector2.ONE * scale_factor), Color("#f2e9c5"))
		draw_rect(Rect2(Vector2(72,14)*scale_factor, Vector2(4,4)*scale_factor), Color("#e8d8a9"))
		if anim_left <= 0:
			var z := Vector2(39, 45 if bumble else 52)
			z.y -= floorf(fmod(clock, 2.0) * 3.0)
			for i in range(2):
				var q := z + Vector2(i*5,-i*5)
				draw_rect(Rect2(q*scale_factor, Vector2(4,1)*scale_factor), Color("#e4e9db"))
				draw_rect(Rect2((q+Vector2(1,1))*scale_factor, Vector2(2,1)*scale_factor), Color("#e4e9db"))
				draw_rect(Rect2((q+Vector2(0,2))*scale_factor, Vector2(4,1)*scale_factor), Color("#e4e9db"))

