extends RefCounted
## Pure care simulation. All time advances through advance(), including offline time.
const DAY := 86400.0
const NEEDS := ["food", "play", "rest", "clean"]
const DECAY := {"food": 68.0, "play": 55.0, "rest": 60.0, "clean": 65.0}
const SAVE_VERSION := 5
var sound_enabled := true
const Life = preload("res://scripts/life.gd")
var life = Life.new()
const HOUR := 3600.0
const BEDTIME := 22.0 * HOUR
const WAKE_TIME := 6.0 * HOUR
const SLEEP_GAIN := 100.0 / (8.0 * HOUR)
# Seconds into local day; test shift is persisted but never changes the device clock.
var clock_phase := 12.0 * HOUR
var clock_shift := 0.0
const GAMES := ["snack", "hop"]
var bests := {"snack": 0, "hop": 0}

var needs := {"food": 75.0, "play": 70.0, "rest": 80.0, "clean": 85.0}
var chores := {"food": false, "play": false, "rest": false, "clean": false}
var bond := 60
var elapsed := 0.0
var last_seen := 0.0
var rewarded := false

func _init() -> void:
	# Direct model construction remains a hatched Bumble for compatibility
	# with existing simulation callers. Fresh game saves explicitly start as eggs.
	life.hatch("Bumble")

func start_egg() -> void:
	life.species = ""
	life.variant = 0
	life.nickname = ""
	life.history.clear()
	life.final_bond = -1
	life.legacy = false
	reset_care()

func reset_care() -> void:
	needs = {"food": 75.0, "play": 70.0, "rest": 80.0, "clean": 85.0}
	chores = {"food":false, "play":false, "rest":false, "clean":false}
	bond = 60
	elapsed = 0.0
	rewarded = false

func hatch(chosen: String = "", chosen_variant: int = -1) -> bool:
	if not life.hatch(chosen,chosen_variant):
		return false
	reset_care()
	return true

func retire() -> bool:
	if not life.retire(day(), chores, bond):
		return false
	reset_care()
	return true

func day() -> int:
	return int(elapsed / DAY) + 1

func hearts() -> int:
	return clampi(int(ceil(bond / 20.0)), 0, 5)

func completed() -> int:
	var count := 0
	for key in NEEDS:
		if chores[key]:
			count += 1
	return count

func care(key: String) -> bool:
	if life.is_egg() or not needs.has(key):
		return false
	needs[key] = 100.0
	chores[key] = true
	if completed() == 4 and not rewarded:
		bond = mini(100, bond + 20)
		rewarded = true
		return true
	return false

func advance(seconds: float) -> void:
	seconds = maxf(0.0, seconds)
	if seconds == 0.0:
		return
	if life.is_egg():
		clock_phase = fposmod(clock_phase + seconds, DAY)
		return
	for key in NEEDS:
		if key != "rest":
			needs[key] = maxf(0.0, float(needs[key]) - float(DECAY[key]) * seconds / DAY)
	advance_energy(seconds)
	clock_phase = fposmod(clock_phase + seconds, DAY)
	var crossed := int((elapsed + seconds) / DAY) - int(elapsed / DAY)
	if crossed > 0:
		var first_day := day()
		if not rewarded:
			bond = maxi(0, bond - 20)
		life.record_day(first_day, chores, bond)
		# Write skipped days only within the 14-day scoring window.
		var empty := {"food":false, "play":false, "rest":false, "clean":false}
		for i in range(1, mini(crossed, maxi(1, Life.DAYS - first_day + 1))):
			life.record_day(first_day + i, empty, maxi(0, bond - i * 20))
		bond = maxi(0, bond - mini(crossed - 1, 5) * 20)
		for key in NEEDS:
			chores[key] = false
		rewarded = false
	elapsed += seconds

func is_sleeping() -> bool:
	return clock_phase < WAKE_TIME or clock_phase >= BEDTIME

func clock_text() -> String:
	var minutes := int(clock_phase / 60.0)
	return "%02d:%02d" % [int(minutes / 60.0), minutes % 60]

func advance_energy(seconds: float) -> void:
	# Two complete days contain a full eight-hour sleep, sufficient to
	# saturate energy from any starting value. Earlier whole days cannot
	# change the final energy. Keep a bounded loop for years-long absences.
	var remaining := seconds
	if remaining > 3.0 * DAY:
		remaining = 2.0 * DAY + fposmod(remaining, DAY)
	var phase := clock_phase
	var energy: float = needs["rest"]
	while remaining > 0.000001:
		var sleeping := phase < WAKE_TIME or phase >= BEDTIME
		var boundary := WAKE_TIME if phase < WAKE_TIME else (BEDTIME if phase < BEDTIME else DAY)
		var chunk := minf(remaining, boundary - phase)
		var rate := SLEEP_GAIN if sleeping else -float(DECAY["rest"]) / DAY
		energy = clampf(energy + rate * chunk, 0, 100)
		remaining -= chunk
		phase = fposmod(phase + chunk, DAY)
	needs["rest"] = energy

func sync_clock(now: float, offset_minutes: int = 0) -> void:
	# Use the current device offset for this elapsed interval. Clock rollback
	# cannot repeat needs decay or days; real elapsed time is always UTC.
	var offset := float(offset_minutes) * 60.0 + clock_shift
	if last_seen > 0.0:
		clock_phase = fposmod(last_seen + offset, DAY)
		advance(maxf(0.0, now - last_seen))
	last_seen = maxf(last_seen, now)
	clock_phase = fposmod(last_seen + offset, DAY)

func advance_test(seconds: float) -> void:
	seconds = maxf(0.0, seconds)
	advance(seconds)
	clock_shift = fposmod(clock_shift + seconds, DAY)

func record_best(game: String, score: int) -> bool:
	if not bests.has(game) or score <= int(bests[game]):
		return false
	bests[game] = maxi(0, score)
	return true

func to_dict() -> Dictionary:
	return {"version": SAVE_VERSION, "needs": needs.duplicate(), "chores": chores.duplicate(), "bond": bond, "elapsed": elapsed, "last_seen": last_seen, "rewarded": rewarded, "bests": bests.duplicate(), "clock_phase": clock_phase, "clock_shift": clock_shift, "life": life.to_dict(), "sound_enabled": sound_enabled}

func restore(data: Dictionary) -> bool:
	if data.get("version", -1) != 1 and data.get("version", -1) != 2 and data.get("version", -1) != 3 and data.get("version", -1) != 4 and data.get("version", -1) != SAVE_VERSION:
		return false
	if not (data.get("needs") is Dictionary and data.get("chores") is Dictionary):
		return false
	for key in NEEDS:
		var value = data["needs"].get(key)
		if not (value is float or value is int) or not is_finite(float(value)) or not data["chores"].get(key) is bool:
			return false
		needs[key] = clampf(float(value), 0, 100)
		chores[key] = data["chores"][key]
	for key in ["bond", "elapsed", "last_seen"]:
		if not (data.get(key) is float or data.get(key) is int) or not is_finite(float(data[key])):
			return false
	bond = clampi(int(data["bond"]), 0, 100)
	elapsed = maxf(0, float(data["elapsed"]))
	last_seen = maxf(0, float(data["last_seen"]))
	rewarded = bool(data.get("rewarded", false)) and completed() == 4
	for key in ["clock_phase", "clock_shift"]:
		var value = data.get(key)
		if (value is float or value is int) and is_finite(float(value)):
			set(key, fposmod(float(value), DAY))
	if data.get("bests") is Dictionary:
		for key in GAMES:
			var value = data["bests"].get(key, 0)
			if value is int or value is float:
				bests[key] = maxi(0, int(value))
	if data.get("sound_enabled") is bool:
		sound_enabled = data.sound_enabled
	if data.get("version") == 4 or data.get("version") == SAVE_VERSION:
		if not data.get("life") is Dictionary or not life.restore(data.life):
			return false
	else:
		# Older saves are always existing Bumbles. Past care flags were not
		# tracked. Score only observed days; for already-mature legacy pets,
		# preserve one estimated snapshot rather than invent history.
		life.legacy = day() > 1
		if day() > Life.DAYS:
			life.record_day(Life.DAYS, chores, bond)
	return true
