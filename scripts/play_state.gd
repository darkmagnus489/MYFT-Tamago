extends RefCounted
## Game space is 320x320 logical pixels, independent of device size.
const WIDTH := 320.0
const FLOOR := 285.0
const SNACK_DURATION := 30.0
const JUMP_VELOCITY := -315.0
const GRAVITY := 820.0

var mode := ""
var running := false
var score := 0
var elapsed := 0.0
var player_x := 160.0
var jump_y := 0.0
var velocity := 0.0
var spawn_in := 0.0
var objects: Array[Dictionary] = []
var rng := RandomNumberGenerator.new()

func start(game: String, seed_value: int = -1) -> void:
	mode = game
	running = game in ["snack", "hop"]
	score = 0
	elapsed = 0.0
	player_x = 160.0 if game == "snack" else 58.0
	jump_y = 0.0
	velocity = 0.0
	spawn_in = 0.45 if game == "snack" else 1.0
	objects.clear()
	if seed_value < 0:
		rng.randomize()
	else:
		rng.seed = seed_value

func aim(x: float) -> void:
	if running and mode == "snack":
		player_x = clampf(x, 20.0, WIDTH - 20.0)

func jump() -> void:
	if running and mode == "hop" and jump_y == 0.0:
		velocity = JUMP_VELOCITY

func step(delta: float) -> void:
	# Fixed small substeps prevent tunnelling during slow frames.
	var remaining := minf(maxf(delta, 0.0), 0.25)
	while running and remaining > 0.00001:
		var dt := minf(remaining, 1.0 / 120.0)
		remaining -= dt
		elapsed += dt
		spawn_in -= dt
		if mode == "snack":
			snack_step(dt)
		else:
			hop_step(dt)

func snack_step(dt: float) -> void:
	if spawn_in <= 0.0:
		objects.append({"x":rng.randf_range(15, 305), "y":-10.0, "kind":rng.randi_range(0, 2)})
		spawn_in = maxf(0.32, 0.73 - elapsed * 0.011)
	for i in range(objects.size() - 1, -1, -1):
		var obj := objects[i]
		obj.y += (100.0 + elapsed * 2.35) * dt
		if absf(obj.x - player_x) <= 26.0 and obj.y >= FLOOR - 39.0 and obj.y <= FLOOR:
			score += 1
			objects.remove_at(i)
		elif obj.y > 330.0:
			objects.remove_at(i)
	if elapsed >= SNACK_DURATION - 0.00001:
		elapsed = SNACK_DURATION
		running = false

func hop_step(dt: float) -> void:
	if jump_y < 0.0 or velocity < 0.0:
		velocity += GRAVITY * dt
		jump_y += velocity * dt
		if jump_y >= 0.0:
			jump_y = 0.0
			velocity = 0.0
	var speed := minf(230.0, 122.0 + elapsed * 2.5)
	if spawn_in <= 0.0:
		objects.append({"x":330.0, "height":rng.randf_range(13.0, 22.0), "width":rng.randf_range(16.0, 22.0), "passed":false})
		spawn_in = maxf(0.95, 1.95 - elapsed * 0.023) + rng.randf_range(0.0, 0.26)
	for i in range(objects.size() - 1, -1, -1):
		var obj := objects[i]
		obj.x -= speed * dt
		var left: float = obj.x
		var right: float = obj.x + obj.width
		# Forgiving body hit box, centered on the Buddy.
		if right > player_x - 12.0 and left < player_x + 12.0 and -jump_y < obj.height - 2.0:
			running = false
			return
		if not obj.passed and right < player_x - 12.0:
			obj.passed = true
			score += 1
		if right < 0.0:
			objects.remove_at(i)
