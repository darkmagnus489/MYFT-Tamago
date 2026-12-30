extends Control

signal exited
var host
var state
var page := 0
var shown_day := -1
var retire_button: Button
var stage_label: Label
var portrait: TextureRect
var preview: Dictionary
var status: Label
var name_field: LineEdit
var view_mode := "browse"
const Art = preload("res://scripts/buddy_art.gd")
const PAPER := Color("#f2e9cf")
const DARK := Color("#243b40")
const INK := Color("#344c50")

func _ready() -> void:
	size = Vector2(360,640)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	show_list()

func wipe() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	queue_redraw()

func title(txt: String, pos: Vector2, extent: Vector2, fs: int = 16, color: Color = PAPER, centered: bool = true) -> Label:
	var l: Label = host.label_at(txt, pos, extent, fs, color, centered)
	host.remove_child(l)
	add_child(l)
	l.clip_text = true
	return l

func button(txt: String, pos: Vector2, extent: Vector2, cb: Callable, fs: int = 16) -> Button:
	var b: Button = host.button_at(txt, pos, extent, fs)
	host.remove_child(b)
	add_child(b)
	b.pressed.connect(cb)
	return b

func picture(species: String, pos: Vector2, extent: Vector2, variant: int = 0, stage: String = "Adult") -> TextureRect:
	var image := TextureRect.new()
	image.texture = Art.trimmed(species,variant,stage,"idle")
	image.position = pos
	image.size = extent
	image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	image.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	image.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(image)
	return image

func show_list() -> void:
	wipe()
	view_mode = "browse"
	title("Buddy Journal", Vector2(16,12), Vector2(328,38), 26)
	var life = state.life
	var species_seen := {}
	for entry in life.journal:
		species_seen["%s-%d" % [entry.species,int(entry.get("variant",0))]] = true
	title("%d retired  •  %d/9 appearances" % [life.journal.size(),species_seen.size()], Vector2(16,52), Vector2(328,24), 15)
	title("Current Buddy", Vector2(20,84), Vector2(320,24), 17, PAPER, false)
	shown_day = state.day()
	portrait = picture(life.species, Vector2(20,112), Vector2(65,70),life.variant,life.stage(state.day()))
	if life.is_egg():
		title("A mysterious egg", Vector2(96,118), Vector2(240,30), 18,PAPER,false)
		title("Hatch it in your room.", Vector2(96,150), Vector2(240,25), 14,PAPER,false)
	else:
		stage_label = title("%s %s • %s" % [life.palette_name(),life.species,life.stage(state.day())], Vector2(96,108), Vector2(240,25), 15,PAPER,false)
		name_field = LineEdit.new()
		name_field.position = Vector2(96,140)
		name_field.size = Vector2(166,39)
		name_field.max_length = 14
		name_field.placeholder_text = life.species
		name_field.text = life.nickname
		add_child(name_field)
		button("Save",Vector2(268,140),Vector2(72,39),save_name,14)
		var can: bool = life.can_retire(state.day())
		retire_button = button("Retire Buddy" if can else "Retirement opens on day 14", Vector2(20,193),Vector2(320,44),show_retire,15)
		retire_button.disabled = not can
	title("Game bests: Catch %d  •  Hop %d" % [state.bests.snack,state.bests.hop],Vector2(20,238),Vector2(320,23),13)
	title("Retired Buddies", Vector2(20,262),Vector2(320,23),17,PAPER,false)
	var count: int = life.journal.size()
	var pages := maxi(1, int(ceil(count/3.0)))
	page = clampi(page,0,pages-1)
	if count == 0:
		title("Your collection is empty.",Vector2(20,306),Vector2(320,35),16)
	else:
		for i in range(3):
			var idx := count - 1 - page*3 - i
			if idx < 0:
				break
			var entry: Dictionary = life.journal[idx]
			var y := 285 + i*76
			var display: String = entry.nickname if not entry.nickname.is_empty() else entry.species
			var suffix := "  •  %d/100" % int(entry.total)
			var label := display + suffix
			var entry_button := button(label,Vector2(80,y),Vector2(260,43),show_entry.bind(idx),14)
			var font := entry_button.get_theme_font("font")
			while not display.is_empty() and font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x > 244:
				display = display.left(-1)
				label = display + "…" + suffix
			entry_button.text = label
			entry_button.clip_text = true
			entry_button.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			entry_button.size.x = 260
			picture(entry.species,Vector2(22,y),Vector2(50,55),int(entry.get("variant",0)))
			title("%s %s · Day %d%s" % [Art.palette_name(entry.species,int(entry.get("variant",0))),entry.species,int(entry.days)," · Legacy" if entry.get("legacy",false) else ""],Vector2(88,y+45),Vector2(250,22),12,PAPER,false)
		var prev := button("Previous",Vector2(20,517),Vector2(98,39),move_page.bind(-1),13)
		prev.disabled = page == 0
		title("%d / %d" % [page+1,pages],Vector2(123,517),Vector2(114,39),14)
		var next := button("Next",Vector2(242,517),Vector2(98,39),move_page.bind(1),13)
		next.disabled = page >= pages-1
	button("Back to room",Vector2(20,572),Vector2(320,49),close_screen)

func refresh_day() -> void:
	if view_mode != "browse" or state.life.is_egg() or shown_day == state.day():
		return
	shown_day = state.day()
	var life = state.life
	var stage: String = life.stage(shown_day)
	stage_label.text = "%s %s • %s" % [life.palette_name(), life.species, stage]
	portrait.texture = Art.trimmed(life.species, life.variant, stage, "idle")
	retire_button.disabled = not life.can_retire(shown_day)
	if not retire_button.disabled:
		retire_button.text = "Retire Buddy"

func save_name() -> void:
	var before: Dictionary = state.to_dict()
	state.life.rename_buddy(name_field.text)
	if not host.commit_action(before):
		stage_label.text = "Save failed. Retry."
		return
	host.refresh()
	show_list()

func move_page(delta: int) -> void:
	page += delta
	show_list()

func show_score(row: Dictionary, species: String, display_name: String, is_retire: bool, variant: int = 0) -> void:
	picture(species,Vector2(139,76),Vector2(82,90),variant)
	title(display_name,Vector2(20,174),Vector2(320,37),24)
	title("%d / 100" % int(row.total),Vector2(20,213),Vector2(320,51),36)
	var labels := ["Food", "Play", "Rest", "Clean", "Bond"]
	var keys := ["food","play","rest","clean","bond"]
	for i in range(5):
		var y := 273 + i*31
		title(labels[i],Vector2(44,y),Vector2(166,28),16,PAPER,false)
		title("%d / 20" % int(row.breakdown[keys[i]]),Vector2(220,y),Vector2(94,28),16)
	var legacy_note := "Legacy score: %d tracked day(s)." % int(row.tracked) if row.get("legacy",false) else "Care from the first 14 days."
	title(legacy_note,Vector2(12,433),Vector2(336,26),13)
	if is_retire:
		status = title("Keep your Buddy or hatch a new egg?",Vector2(12,461),Vector2(336,25),14)
		button("Retire & start a new egg",Vector2(20,502),Vector2(320,49),confirm_retire,16)
	else:
		title("%s %s · Retired on day %d" % [Art.palette_name(species,variant),species,int(row.days)],Vector2(20,472),Vector2(320,30),15)
	button("Back to journal",Vector2(20,572),Vector2(320,49),show_list)

func show_entry(idx: int) -> void:
	wipe()
	view_mode = "detail"
	var entry: Dictionary = state.life.journal[idx]
	title("Retired Buddy",Vector2(16,12),Vector2(328,38),25)
	show_score(entry,entry.species,entry.nickname if not entry.nickname.is_empty() else entry.species,false,int(entry.get("variant",0)))

func show_retire() -> void:
	host.sync_device_clock()
	if not state.life.can_retire(state.day()):
		return
	wipe()
	view_mode = "retire"
	title("Ready to retire?",Vector2(16,12),Vector2(328,38),25)
	preview = state.life.score(state.day(),state.chores,state.bond)
	show_score(preview,state.life.species,state.life.display_name(),true,state.life.variant)

func confirm_retire() -> void:
	host.sync_device_clock()
	if view_mode != "retire" or state.life.is_egg():
		return
	if state.life.score(state.day(), state.chores, state.bond) != preview:
		show_retire()
		status.text = "Score changed. Review and confirm again."
		return
	var before: Dictionary = state.to_dict()
	if state.retire():
		if not host.commit_action(before):
			status.text = "Save failed. Retry retirement."
			return
		host.play_sound("retire")
		host.refresh()
		host.message_label.text = "A new egg is waiting!"
		close_screen()

func close_screen() -> void:
	exited.emit()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO,Vector2(360,640)),DARK)
