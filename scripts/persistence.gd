extends RefCounted
const State = preload("res://scripts/care_state.gd")
static var path_prefix := "user://pocket_buddy_v01"

static func read_snapshot(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"blocked": true}
	var raw := f.get_buffer(f.get_length())
	if raw.size() != f.get_length():
		return {"blocked": true}
	var decoded := raw.get_string_from_utf8()
	if decoded.to_utf8_buffer() != raw:
		return {"damaged": raw}
	var parser := JSON.new()
	if parser.parse(decoded) == OK and parser.data is Dictionary:
		var data: Dictionary = parser.data
		if data.has("version") and not State.Life.integer_in(data.version, 1, State.SAVE_VERSION):
			return {"blocked": true}
		var state := State.new()
		if state.restore(data):
			return {"state": state}
	return {"damaged": raw}

# Never replace a damaged file until its exact contents are safe elsewhere.
static func preserve(path: String, snapshot: Dictionary) -> bool:
	if snapshot.has("blocked"):
		return false
	if not snapshot.has("damaged"):
		return true
	var copy := path + ".corrupt-" + str(Time.get_unix_time_from_system()) + "-" + str(Time.get_ticks_usec())
	if FileAccess.file_exists(copy) or DirAccess.copy_absolute(path, copy) != OK:
		return false
	var check := FileAccess.open(copy, FileAccess.READ)
	return check != null and check.get_length() == snapshot.damaged.size() and check.get_buffer(check.get_length()) == snapshot.damaged

static func load_state():
	var primary := path_prefix + ".json"
	var rejected := {}
	for path in [primary, path_prefix + ".tmp", path_prefix + ".backup.json"]:
		if not FileAccess.file_exists(path):
			continue
		var snapshot := read_snapshot(path)
		if not snapshot.has("state"):
			rejected[path] = snapshot
			continue
		var state = snapshot.state
		for bad in rejected:
			if rejected[bad].has("blocked"):
				state.write_blocked = true
				return state
		if rejected.has(primary):
			if not preserve(primary, rejected[primary]):
				state.write_blocked = true
				return state
		if path == path_prefix + ".tmp":
			if DirAccess.rename_absolute(path, primary) != OK:
				state.write_blocked = true
		elif rejected.has(primary):
			# A verified backup can recover a quarantined primary.
			state.recovered_primary = rejected[primary].damaged
		return state
	var fresh := State.new()
	fresh.start_egg()
	fresh.write_blocked = not rejected.is_empty()
	return fresh

static func save_state(state) -> bool:
	if state.write_blocked:
		return false
	var primary := path_prefix + ".json"
	var tmp := path_prefix + ".tmp"
	var backup := path_prefix + ".backup.json"
	var old := {}
	if FileAccess.file_exists(primary):
		old = read_snapshot(primary)
		if not old.has("state") and (not old.has("damaged") or old.damaged != state.recovered_primary):
			return false
	if FileAccess.file_exists(tmp):
		var pending := read_snapshot(tmp)
		if not preserve(tmp, pending):
			return false
	if DirAccess.dir_exists_absolute(primary) or DirAccess.dir_exists_absolute(backup):
		return false
	if old.has("state") and FileAccess.file_exists(backup):
		if not preserve(backup, read_snapshot(backup)):
			return false
	var payload := JSON.stringify(state.to_dict(), "", true, true)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(payload)
	f.flush()
	var ok := f.get_error() == OK
	f.close()
	ok = ok and FileAccess.get_file_as_string(tmp) == payload and read_snapshot(tmp).has("state")
	if ok and old.has("state"):
		ok = DirAccess.copy_absolute(primary, backup) == OK
	if ok and DirAccess.rename_absolute(tmp, primary) == OK:
		state.recovered_primary = null
		return true
	# A known failed transaction must not be promoted on a later launch.
	DirAccess.remove_absolute(tmp)
	return false
