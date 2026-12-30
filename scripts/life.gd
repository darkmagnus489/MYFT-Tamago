extends RefCounted
const Art = preload("res://scripts/buddy_art.gd")
const SPECIES := ["Bumble", "Liger", "Dino"]
const DAYS := 14
const KEYS := ["food", "play", "rest", "clean"]

var species := ""
var variant := 0
var nickname := ""
var history: Dictionary = {} # day number -> four chore flags
var final_bond := -1
var legacy := false
var journal: Array[Dictionary] = []

func is_egg() -> bool:
	return species.is_empty()

func stage(day: int) -> String:
	if is_egg():
		return "Egg"
	if day <= 4:
		return "Small"
	if day <= 9:
		return "Medium"
	return "Adult"

func display_name() -> String:
	return nickname if not nickname.is_empty() else species

func palette_name() -> String:
	return Art.palette_name(species,variant)

func hatch(chosen: String = "", chosen_variant: int = -1) -> bool:
	if not is_egg():
		return false
	species = chosen if chosen in SPECIES else SPECIES[randi_range(0, SPECIES.size() - 1)]
	variant = clampi(chosen_variant,0,2) if chosen_variant >= 0 else (0 if chosen in SPECIES else randi_range(0,2))
	nickname = ""
	history.clear()
	final_bond = -1
	legacy = false
	return true

func rename_buddy(value: String) -> void:
	if not is_egg():
		nickname = value.strip_edges().left(14).replace("\n", " ").replace("\r", " ")

func record_day(day: int, chores: Dictionary, bond: int) -> void:
	if is_egg() or day < 1 or day > DAYS:
		return
	history[str(day)] = chores.duplicate()
	if day == DAYS:
		final_bond = clampi(bond, 0, 100)

func score(day: int, current: Dictionary, bond: int) -> Dictionary:
	var rows := history.duplicate(true)
	if day <= DAYS:
		rows[str(day)] = current.duplicate()
	var counts := {"food":0, "play":0, "rest":0, "clean":0}
	var tracked := rows.size()
	for row in rows.values():
		for key in KEYS:
			if row.get(key, false):
				counts[key] += 1
	var breakdown := {}
	var total := 0
	for key in KEYS:
		var points := int(round(20.0 * counts[key] / maxi(1, tracked)))
		breakdown[key] = points
		total += points
	breakdown["bond"] = int(round(20.0 * clampi(final_bond if final_bond >= 0 else bond, 0, 100) / 100.0))
	total += breakdown.bond
	return {"total": total, "breakdown": breakdown, "tracked": tracked, "legacy": legacy}

func can_retire(day: int) -> bool:
	return not is_egg() and day >= DAYS

func retire(day: int, chores: Dictionary, bond: int) -> bool:
	if not can_retire(day):
		return false
	var result := score(day, chores, bond)
	result["species"] = species
	result["variant"] = variant
	result["nickname"] = nickname
	result["days"] = day
	journal.append(result)
	species = ""
	variant = 0
	nickname = ""
	history.clear()
	final_bond = -1
	legacy = false
	return true

func to_dict() -> Dictionary:
	return {"species":species, "variant":variant, "nickname":nickname, "history":history.duplicate(true), "final_bond":final_bond, "legacy":legacy, "journal":journal.duplicate(true)}

func restore(data: Dictionary) -> bool:
	var sp = data.get("species")
	if not sp is String or (not sp.is_empty() and sp not in SPECIES):
		return false
	if not data.get("nickname") is String or not data.get("history") is Dictionary or not data.get("journal") is Array:
		return false
	species = sp
	var v = data.get("variant",0)
	if not (v is int or v is float) or int(v) < 0 or int(v) > 2:
		return false
	variant = int(v)
	rename_buddy(data.nickname)
	history.clear()
	for k in data.history:
		if not str(k).is_valid_int() or int(k) < 1 or int(k) > DAYS or not data.history[k] is Dictionary:
			return false
		var flags := {}
		for key in KEYS:
			if not data.history[k].get(key) is bool:
				return false
			flags[key] = data.history[k][key]
		history[str(k)] = flags
	var fb = data.get("final_bond", -1)
	if not (fb is int or fb is float):
		return false
	final_bond = clampi(int(fb), -1, 100)
	legacy = bool(data.get("legacy", false))
	journal.clear()
	for row in data.journal:
		if not row is Dictionary or row.get("species") not in SPECIES or not row.get("nickname") is String or not row.get("breakdown") is Dictionary:
			return false
		for key in ["total","days","tracked"]:
			if not (row.get(key) is int or row.get(key) is float):
				return false
		for key in KEYS + ["bond"]:
			if not (row.breakdown.get(key) is int or row.breakdown.get(key) is float):
				return false
		var record: Dictionary = row.duplicate(true)
		var colour = row.get("variant",0)
		if not (colour is int or colour is float) or int(colour) < 0 or int(colour) > 2:
			return false
		record["variant"] = int(colour)
		journal.append(record)
	return true
