extends RefCounted
static var path_prefix := "user://pocket_buddy_v01"

static func decode(raw: String):
	var parser := JSON.new()
	if parser.parse(raw) != OK:
		return null
	return parser.data

static func load_state():
	for path in [path_prefix + ".json", path_prefix + ".tmp", path_prefix + ".backup.json"]:
		if not FileAccess.file_exists(path):
			continue
		var f := FileAccess.open(path, FileAccess.READ)
		if f == null:
			continue
		var data = decode(f.get_as_text())
		f.close()
		if data is Dictionary:
			var state = preload("res://scripts/care_state.gd").new()
			if state.restore(data):
				if path == path_prefix + ".tmp":
					var dir := DirAccess.open("user://")
					if dir != null:
						dir.rename(path, path_prefix + ".json")
				return state
	var fresh = preload("res://scripts/care_state.gd").new()
	fresh.start_egg()
	return fresh

static func save_state(state) -> bool:
	var f := FileAccess.open(path_prefix + ".tmp", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(state.to_dict()))
	f.flush()
	var write_ok := f.get_error() == OK
	f.close()
	if not write_ok:
		return false
	var dir := DirAccess.open("user://")
	if dir == null:
		return false
	if FileAccess.file_exists(path_prefix + ".json"):
		# Keep one prior valid snapshot; don't overwrite it with corrupt data.
		var old := FileAccess.open(path_prefix + ".json", FileAccess.READ)
		if old == null:
			return false
		else:
			var old_data = decode(old.get_as_text())
			old.close()
			var check = preload("res://scripts/care_state.gd").new()
			if old_data is Dictionary and check.restore(old_data):
				if dir.copy(path_prefix + ".json", path_prefix + ".backup.json") != OK:
					return false
	return dir.rename(path_prefix + ".tmp", path_prefix + ".json") == OK
