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
# Session-only storage guards. Never trust these fields from a save.
var write_blocked := false
var recovered_primary = null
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

func sync_clock(now: float, offset_minutes: int = 0, active_seconds: float = -1.0) -> void:
	if not is_finite(now) or now <= 0.0:
		return
	var offset := float(offset_minutes) * 60.0 + clock_shift
	if last_seen > 0.0:
		# Only startup/resume use wall time. While active, count monotonic
		# seconds even during rollback, and reserve them against future credit.
		var seconds := active_seconds if active_seconds >= 0.0 else maxf(0.0, now - last_seen)
		clock_phase = fposmod(now - seconds + offset, DAY)
		advance(seconds)
		last_seen = maxf(now, last_seen + seconds)
	else:
		last_seen = now
	clock_phase = fposmod(now + offset, DAY)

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
	var version = data.get("version")
	if not Life.integer_in(version, 1, SAVE_VERSION):
		return false
	if not (data.get("needs") is Dictionary and data.get("chores") is Dictionary):
		return false
	for key in NEEDS:
		var value = data["needs"].get(key)
		if not (value is float or value is int) or not is_finite(float(value)) or not data["chores"].get(key) is bool:
			return false
		if value < 0 or value > 100:
			return false
		needs[key] = float(value)
		chores[key] = data["chores"][key]
	for key in ["bond", "elapsed", "last_seen"]:
		if not (data.get(key) is float or data.get(key) is int) or not is_finite(float(data[key])):
			return false
	if not Life.integer_in(data.bond, 0, 100) or data.elapsed < 0 or data.last_seen < 0:
		return false
	if data.elapsed > 1e12 or data.last_seen > 1e12:
		return false
	bond = int(data.bond)
	elapsed = float(data.elapsed)
	last_seen = float(data.last_seen)
	rewarded = completed() == 4
	if version == SAVE_VERSION:
		if not data.get("rewarded") is bool or data.rewarded != rewarded:
			return false
		if not data.get("sound_enabled", true) is bool or not data.get("bests") is Dictionary:
			return false
		if not data.get("life") is Dictionary or not data.life.has("variant"):
			return false
	for key in ["clock_phase", "clock_shift"]:
		var value = data.get(key)
		if version == SAVE_VERSION and (not (value is float or value is int) or not is_finite(value) or value < 0 or value >= DAY):
			return false
		if (value is float or value is int) and is_finite(float(value)):
			set(key, fposmod(float(value), DAY))
	if data.get("bests") is Dictionary:
		for key in GAMES:
			var value = data["bests"].get(key, null if version == SAVE_VERSION else 0)
			if not Life.integer_in(value, 0, 2147483647):
				return false
			bests[key] = int(value)
	# v0.5 already used schema 5 but had no mute preference.
	sound_enabled = data.get("sound_enabled", true) if data.get("sound_enabled", true) is bool else true
	if data.get("version") == 4 or data.get("version") == SAVE_VERSION:
		if not data.get("life") is Dictionary or not life.restore(data.life, version == SAVE_VERSION):
			return false
		if not life.consistent(day()) or (life.is_egg() and (elapsed != 0 or completed() != 0 or bond != 60)):
			return false
	else:
		# Older saves are always existing Bumbles. Past care flags were not
		# tracked. Score only observed days; for already-mature legacy pets,
		# preserve one estimated snapshot rather than invent history.
		life.legacy = day() > 1
		if day() > Life.DAYS:
			life.record_day(Life.DAYS, chores, bond)
	return true
