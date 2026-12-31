extends Control

const NeedBar = preload("res://scripts/need_bar.gd")
const Sound = preload("res://scripts/sound.gd")
var sfx: Node
var sound_button: Button
var developer_clock := true
var footer_bests: Label
var debug_buttons: Array[Button] = []
var last_growth := ""
var last_species := ""
const State = preload("res://scripts/care_state.gd")
const Storage = preload("res://scripts/persistence.gd")
const Room = preload("res://scripts/room.gd")
const PlayScreen = preload("res://scripts/play_screen.gd")
var active_play: Control
const JournalScreen = preload("res://scripts/journal_screen.gd")
var active_journal: Control
var buddy_label: Label
var hatch_button: Button
var room_focus_modes := {}
const INK := Color("#344c50")
const MUTED := Color("#5d7370")
const PAPER := Color("#f2e9cf")
const DARK := Color("#243b40")
const KEYS := ["food", "play", "rest", "clean"]
const NAMES := ["Feed", "Play", "Rest", "Clean"]
const METER_KEYS := ["food","happiness","energy","cleanliness"]

var state
var room
var day_label: Label
var heart_icons: Array[TextureRect] = []
var mood_label: Label
var chores_label: Label
var message_label: Label
var bars := {}
var save_label: Label
var tick := 0.0
var save_tick := 0.0
var suspended := false
var last_tick_usec := -1
var clock_label: Label

func style(fill: Color, border: Color, radius: int = 8, border_width: int = 1) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(border_width)
	s.set_corner_radius_all(radius)
	return s

func label_at(txt: String, pos: Vector2, s: Vector2, font_size: int, color: Color = INK, centered: bool = false) -> Label:
	var node := Label.new()
	node.text = txt
	node.position = pos
	node.size = s
	node.add_theme_font_size_override("font_size", font_size)
	node.add_theme_color_override("font_color", color)
	if centered:
		node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(node)
	return node

func button_at(txt: String, pos: Vector2, s: Vector2, font_size: int = 16, small: bool = false) -> Button:
	var node := Button.new()
	node.text = txt
	node.position = pos
	node.size = s
	node.add_theme_font_size_override("font_size", font_size)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		node.add_theme_color_override(key, INK)
	var normal := style(Color("#e6dab8") if small else Color("#f5e9c9"), Color("#8a9b87"), 7, 2)
	var hover := style(Color("#fff4d8"), Color("#6f9583"), 7, 2)
	var pressed := style(Color("#b9d1b2"), Color("#4e7e75"), 7, 2)
	node.add_theme_stylebox_override("normal", normal)
	node.add_theme_stylebox_override("hover", hover)
	node.add_theme_stylebox_override("pressed", pressed)
	node.add_theme_stylebox_override("focus", style(Color(0,0,0,0), Color("#668a81"), 7, 2))
	add_child(node)
	return node

const Sheet = preload("res://scripts/bottom_panel.gd")
var sheet: Control
var header: Panel
var settings: Button
var journal_button: Button
var pool: Control
var modal_back: ColorRect
var stat_labels := []
var stat_meters := []
var panel_status: Label

func icon_button(caption: String, texture: Texture2D, callback: Callable) -> Button:
	var b := Button.new()
	b.tooltip_text = caption
	b.flat = true
	b.icon = texture
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.expand_icon = true
	b.custom_minimum_size = Vector2(48,48)
	b.pressed.connect(callback)
	add_child(b)
	return b

func safe_area() -> Rect2:
	var area := Rect2(Vector2.ZERO, size)
	if OS.has_feature("mobile"):
		var display := Rect2(DisplayServer.get_display_safe_area())
		var safe := area.intersection(get_screen_transform().affine_inverse() * display)
		if safe.has_area():
			return safe
	return area

func layout_room() -> void:
	var area := safe_area()
	var mid := area.get_center().x
	var start := area.position.y
	var end := area.end.y
	# Preserve target sizes on tall phones and center the authored HUD on tablets.
	var x := mid - 180
	header.position = Vector2(x,start)
	header.size = Vector2(360,104)
	buddy_label.position = Vector2(x+14,start+5)
	mood_label.position = Vector2(x+14,start+29)
	day_label.position = Vector2(x+261,start+8)
	clock_label.position = Vector2(x+261,start+26)
	for i in 5:
		heart_icons[i].position = Vector2(x+140+i*24,start+5)
	for i in 4:
		bars[KEYS[i]].position = Vector2(x+14+i*56,start+47)
	chores_button.position = Vector2(x+8,end-88)
	info_button.position = Vector2(x+182,end-88)
	journal_button.position = Vector2(x+237,start+47)
	settings.position = Vector2(x+294,start+47)
	message_label.position = Vector2(x+5,end-39)
	chores_label.position = Vector2(x+6,end-21)
	save_label.position = Vector2(x+139,end-21)
	for label in [day_label, clock_label, mood_label, chores_label, message_label, save_label]:
		label.clip_text = true
		label.size.y = 18
	var height := end-start-196
	var available := height
	if is_instance_valid(sheet):
		var panel_height := sheet_height
		if sheet.tabs.visible:
			panel_height = 282 if sheet.selected == 1 else 258
		sheet.layout(area,panel_height)
		available = sheet.surface.position.y - start - 104
	# Leave at least the upper 90% of the scene visible above the sheet.
	var factor := minf(area.size.x/320, minf(height,available/0.9)/room.size.y)
	room.scale = Vector2.ONE * factor
	var extra: float = height - room.size.y * factor
	var above := roundf(maxf(0, available - room.size.y * factor) * 0.37)
	room.position = Vector2(mid - 160*factor, start+103+above)
	room.upper = above/factor
	room.lower = (extra-above)/factor
	room.layout_depth(maxf(0,available - room.size.y * factor - above) / factor)
	room.layout_targets()
	room.queue_redraw()
	hatch_button.position = Vector2(mid-78, end-88)
	for screen in [active_journal, active_play]:
		if is_instance_valid(screen):
			var ratio := minf(area.size.x/360, area.size.y/640)
			screen.scale = Vector2.ONE * ratio
			screen.position = area.get_center() - Vector2(180,320)*ratio

func show_legacy(screen: Control) -> void:
	modal_back = ColorRect.new()
	modal_back.color = DARK
	add_child(modal_back)
	modal_back.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(screen)
	layout_room()

var sheet_height := 0
var checklist: Label
var chores_button: Button
var info_button: Button
const TINTS := [Color.WHITE, Color("#aad9ff"), Color("#d7adff")]

func begin_sheet(title: String, height: int) -> void:
	if not active_play:
		lock_room_focus()
	sheet = Sheet.new()
	add_child(sheet)
	sheet.heading.text = title
	sheet_height = height
	sheet.dismissed.connect(close_play if active_play else close_sheet)

func present_sheet() -> void:
	layout_room()
	sheet.slide_in()

func caption(text: String) -> Label:
	var line := Label.new()
	line.text = text
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",14)
	line.add_theme_color_override("font_color",Sheet.INK)
	sheet.body.add_child(line)
	return line

func choice(text: String, action: Callable, primary := true) -> Button:
	var button := Sheet.button(text,primary)
	sheet.body.add_child(button)
	button.pressed.connect(action)
	return button

func game_menu() -> void:
	modal_back.color = PlayScreen.BACKDROP
	active_play.hide()
	modal_back.hide()
	begin_sheet("Playtime",268)
	game_choice("snack","Snack Catch","Catch apples · 30 seconds",PlayScreen.SUMMER)
	game_choice("hop","Buddy Hop","Jump over bushes · Endless",PlayScreen.SUMMER_LOOP)
	present_sheet()

func game_choice(key: String, name_text: String, hint: String, scenery: Texture2D) -> void:
	var item := choice(name_text,active_play.start_round.bind(key),key == "snack")
	item.custom_minimum_size.y = 66
	item.add_theme_font_size_override("font_size",18)
	var preview := TextureRect.new()
	var crop := AtlasTexture.new()
	crop.atlas = scenery
	crop.region = Rect2(0,38,144,104)
	preview.texture = crop
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.size = Vector2(72,52)
	preview.position = Vector2(10,7)
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(preview)
	var icon := TextureRect.new()
	icon.texture = PlayScreen.APPLES[0] if key == "snack" else PlayScreen.BUSH
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	item.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	icon.offset_left = -56
	icon.offset_right = -24
	icon.offset_top = -icon.texture.get_height()
	icon.offset_bottom = icon.texture.get_height()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	caption("%s · Best %d" % [hint,state.bests[key]])

func leave_game_menu() -> void:
	if sheet:
		remove_child(sheet)
		sheet.queue_free()
		sheet = null
		layout_room()
	active_play.show()
	modal_back.show()

func select_care(key: String) -> void:
	close_sheet()
	do_care(key)

func interact(key: String) -> void:
	if sheet or active_play or active_journal or state.life.is_egg():
		return
	match key:
		"food":
			begin_sheet("Feeding",202)
			var meal := TextureRect.new()
			meal.texture = Room.DISHES[2]
			meal.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
			sheet.body.add_child(meal)
			choice("Serve meal",select_care.bind("food"))
		"rest","clean":
			do_care(key)
			return
		"pet":
			if room.anim_left <= 0 and not room.night:
				room.react("play")
				room.anim_left = 1.0
			message_label.text = "%s enjoys a gentle pat." % state.life.display_name()
			return
		"records":
			begin_sheet("Records & collection",220)
			footer_bests.reparent(sheet.body,false)
			caption("%d retired Buddies" % state.life.journal.size())
			for species in state.life.SPECIES:
				var seen := {}
				for entry in state.life.journal:
					if entry.species == species:
						seen[int(entry.variant)] = true
				if species == state.life.species:
					seen[state.life.variant] = true
				caption("%s   ·   %d / 3 variants seen" % [species,seen.size()])
		"dresser":
			begin_sheet("Room preview",224)
			caption("Rug and bed · Preview only")
			var row := HBoxContainer.new()
			sheet.body.add_child(row)
			var previews := []
			for i in TINTS.size():
				var button := Sheet.button(["Original","Sky","Lilac"][i],i==0)
				button.pressed.connect(preview_colors.bind(i,row,previews))
				row.add_child(button)
			var samples := HBoxContainer.new()
			sheet.body.add_child(samples)
			for texture in [room.rug,room.bed]:
				var art := TextureRect.new()
				art.texture = texture
				art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				sheet.slot(art,"Rug" if texture == room.rug else "Bed",samples)
				art.custom_minimum_size.x = 126
				previews.append(art)
		"chores":
			begin_sheet("Daily chores",190)
			checklist = caption("")
			update_panel()
			choice("Clean room",select_care.bind("clean"))
		"info":
			begin_sheet("Buddy stats",258)
			show_stats()
			sheet.slide_in()
			return
		_:
			return
	present_sheet()

func preview_colors(index: int, row: HBoxContainer, previews: Array) -> void:
	for i in row.get_child_count():
		Sheet.skin(row.get_child(i),Sheet.PRIMARY if i == index else Sheet.SECONDARY,i == index)
	for art in previews:
		art.modulate = TINTS[index]

func open_settings() -> void:
	if sheet or active_journal or active_play:
		return
	begin_sheet("Settings",212 if developer_clock else 158)
	var row := HBoxContainer.new()
	sheet.body.add_child(row)
	sound_button.reparent(row,false)
	var details := Sheet.button("Buddy stats",false)
	details.pressed.connect(show_stats)
	row.add_child(details)
	details.visible = not state.life.is_egg()
	if developer_clock:
		var dev := HBoxContainer.new()
		sheet.body.add_child(dev)
		for b in debug_buttons:
			b.reparent(dev,false)
	panel_status = Label.new()
	panel_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel_status.add_theme_color_override("font_color",Sheet.INK)
	panel_status.add_theme_font_size_override("font_size",13)
	sheet.body.add_child(panel_status)
	update_panel()
	present_sheet()

func show_stats() -> void:
	sound_button.reparent(pool,false)
	for b in debug_buttons:
		b.reparent(pool,false)
	for node in sheet.body.get_children() + sheet.actions.get_children():
		node.hide()
		node.queue_free()
	panel_status = null
	sheet.heading.text = "Buddy stats"
	sheet.tab_selected.connect(show_tab)
	sheet.set_tabs(["Needs","Records"])
	var back := Sheet.button("Back",false)
	back.pressed.connect(func(): close_sheet(); open_settings())
	sheet.actions.add_child(back)
	sheet.close_button.grab_focus()
	layout_room()

func show_tab(index: int) -> void:
	if footer_bests.get_parent() != pool:
		footer_bests.reparent(pool,false)
	stat_labels.clear()
	stat_meters.clear()
	for child in sheet.body.get_children():
		child.hide()
		child.queue_free()
	if index == 0:
		var row := HBoxContainer.new()
		sheet.body.add_child(row)
		for key in KEYS:
			var meter := NeedBar.new()
			meter.setup(METER_KEYS[KEYS.find(key)])
			var label: Label = sheet.slot(meter,"",row)
			stat_meters.append(meter)
			stat_labels.append(label)
		update_panel()
	else:
		footer_bests.reparent(sheet.body,false)
		var trophy := TextureRect.new()
		trophy.texture = preload("res://assets/ui/hud/records.png")
		trophy.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		trophy.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		sheet.slot(trophy,"%d retired Buddies" % state.life.journal.size(),sheet.body)
	layout_room()

func update_panel() -> void:
	if is_instance_valid(checklist):
		var items := []
		for key in KEYS:
			items.append("%s %s" % [NAMES[KEYS.find(key)],"✓" if state.chores[key] else "–"])
		checklist.text = "   ".join(items) + "\nDish · Door · Bed · Mess"

	if is_instance_valid(panel_status):
		panel_status.text = save_label.text
	for i in stat_labels.size():
		stat_meters[i].value = bars[KEYS[i]].value
		stat_labels[i].text = "%d%%" % roundi(bars[KEYS[i]].value)

func close_sheet() -> void:
	for child in [sound_button,footer_bests] + debug_buttons:
		if child.get_parent() != pool:
			child.reparent(pool,false)
	panel_status = null
	checklist = null
	stat_labels.clear()
	stat_meters.clear()
	remove_child(sheet)
	sheet.queue_free()
	sheet = null
	unlock_room_focus()
	settings.grab_focus()
	layout_room()

func _ready() -> void:
	state = Storage.load_state()
	developer_clock = ((OS.is_debug_build() and not OS.has_feature("android")) or OS.has_feature("tamago_test")) and not "--release-ui" in OS.get_cmdline_user_args()
	if not developer_clock:
		state.clock_shift = 0.0
	sfx = Sound.new()
	add_child(sfx)
	sfx.set_enabled(state.sound_enabled)
	sync_device_clock()
	if DisplayServer.get_name() != "headless":
		get_window().content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	texture_filter = TEXTURE_FILTER_NEAREST
	room = Room.new()
	room.size = Vector2(320, 320 * 280.0 / 336)
	add_child(room)
	room.exit_requested.connect(open_play)
	room.interacted.connect(interact)
	header = Panel.new()
	header.add_theme_stylebox_override("panel", Sheet.patch(Sheet.FRAME))
	add_child(header)
	buddy_label = label_at("", Vector2.ZERO, Vector2(126,24), 17, Sheet.INK)
	buddy_label.clip_text = true
	day_label = label_at("", Vector2.ZERO, Vector2(91,19), 13, Sheet.INK,true)
	clock_label = label_at("", Vector2.ZERO, Vector2(91,18),12,Sheet.INK,true)
	mood_label = label_at("", Vector2.ZERO, Vector2(246,18),12,Sheet.INK)
	mood_label.clip_text = true
	for i in 5:
		var icon := TextureRect.new()
		icon.size = Vector2(24,24)
		icon.mouse_filter = MOUSE_FILTER_IGNORE
		heart_icons.append(icon)
		add_child(icon)
	for i in 4:
		var meter := NeedBar.new()
		meter.setup(METER_KEYS[i])
		meter.size = Vector2(48,48)
		add_child(meter)
		bars[KEYS[i]] = meter
	chores_button = Sheet.button("Daily chores",true)
	info_button = Sheet.button("Buddy stats",false)
	for button in [chores_button,info_button]:
		button.size = Vector2(170,48)
		add_child(button)
	chores_button.pressed.connect(interact.bind("chores"))
	info_button.pressed.connect(interact.bind("info"))
	journal_button = icon_button("Journal",preload("res://assets/ui/hud/journal.png"), open_journal)
	settings = icon_button("Settings",preload("res://assets/ui/hud/settings.png"), open_settings)
	hatch_button = Sheet.button("Hatch egg", true)
	hatch_button.size = Vector2(156,48)
	add_child(hatch_button)
	hatch_button.pressed.connect(hatch_buddy)
	chores_label = label_at("",Vector2.ZERO,Vector2(133,18),12,Sheet.CREAM,true)
	message_label = label_at("",Vector2.ZERO,Vector2(350,18),12,Sheet.CREAM,true)
	save_label = label_at("",Vector2.ZERO,Vector2(218,18),10,Sheet.CREAM,true)
	# Panel content lives in a hidden pool between visits.
	pool = Control.new()
	add_child(pool)
	pool.hide()
	sound_button = Sheet.button("",true)
	sound_button.pressed.connect(toggle_sound)
	pool.add_child(sound_button)
	footer_bests = Label.new()
	footer_bests.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer_bests.add_theme_color_override("font_color",Sheet.INK)
	pool.add_child(footer_bests)
	if developer_clock:
		for hours in [1,24]:
			var b := Sheet.button("+%dh test" % hours,false)
			b.pressed.connect(advance_hour if hours == 1 else advance_test)
			pool.add_child(b)
			debug_buttons.append(b)
	resized.connect(layout_room)
	layout_room()
	message_label.text = "Tap Hatch to meet your Buddy." if state.life.is_egg() else "Tap your Buddy or an object in the room."
	refresh()
	save_game()

func _process(delta: float) -> void:
	if suspended:
		return
	tick += delta
	save_tick += delta
	if tick >= 1.0:
		tick = 0.0
		sync_device_clock()
		refresh()
	if save_tick >= 15.0:
		save_tick = 0.0
		save_game()

func refresh() -> void:
	var egg: bool = state.life.is_egg()
	day_label.text = "Egg" if egg else "Day %d" % state.day()
	buddy_label.text = "Mystery Egg" if egg else state.life.display_name()
	hatch_button.visible = egg
	for icon in heart_icons:
		icon.visible = not egg
	clock_label.text = state.clock_text() + (" • Test" if developer_clock and state.clock_shift != 0.0 else "")
	sound_button.text = "Sound: On" if state.sound_enabled else "Sound: Off"
	if footer_bests != null:
		footer_bests.text = "Best: Catch %d  •  Hop %d" % [state.bests.snack,state.bests.hop]
	var hearts: int = state.hearts()
	for i in range(5):
		heart_icons[i].texture = preload("res://assets/ui/hud/trust_full.png") if i < hearts else preload("res://assets/ui/hud/trust_empty.png")
	for key in KEYS:
		bars[key].visible = not egg
		bars[key].value = state.needs[key]
	chores_button.visible = not egg
	info_button.visible = not egg
	var moods := ["Sulking", "Distant", "Grumpy", "Content", "Friendly", "Affectionate"]
	mood_label.text = "Hatch to begin day 1." if egg else ("%s%s • %s" % [state.life.stage(state.day())," / Sleeping" if state.is_sleeping() else "",moods[hearts]])
	# Keep species identifiable if the player gave it a nickname.
	if not egg:
		mood_label.text = state.life.palette_name() + " • " + mood_label.text
		if not state.life.nickname.is_empty():
			mood_label.text = state.life.species + " • " + mood_label.text
	chores_label.text = "Hatch to start" if egg else "Chores: %d / 4%s" % [state.completed(), "  •  Done!" if state.completed() == 4 else ""]
	var stage: String = state.life.stage(state.day())
	if not egg and last_species == state.life.species and not last_growth.is_empty() and last_growth != stage:
		play_sound("growth")
	last_growth = stage
	last_species = state.life.species
	# Fit a saved nickname and the longest sleeping status without truncation.
	for label in [buddy_label, mood_label, save_label, message_label]:
		var font: Font = label.get_theme_font("font")
		var fs := 17 if label == buddy_label else (10 if label == save_label else 12)
		while fs > 8 and font.get_string_size(label.text,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x > label.size.x:
			fs -= 1
		label.add_theme_font_size_override("font_size",fs)
	room.set_buddy(state.life.species,stage,state.life.variant)
	room.bond_hearts = hearts
	room.cleanliness = state.needs["clean"]
	room.layout_targets()
	room.queue_redraw()
	room.set_night(state.is_sleeping())
	update_panel()
	if is_instance_valid(active_journal):
		active_journal.refresh_day()
	if is_instance_valid(active_play):
		active_play.refresh_stage()

func do_care(key: String, game: String = "", score: int = 0) -> bool:
	if state.life.is_egg():
		return false
	sync_device_clock()
	var before: Dictionary = state.to_dict()
	if not game.is_empty():
		state.record_best(game, score)
	var earned: bool = state.care(key)
	if not commit_action(before):
		return false
	room.react(key)
	if earned:
		play_sound("bond")
	elif key != "play" or not is_instance_valid(active_play):
		play_sound("feed" if key == "food" else key)
	var responses := {"food":"Nom nom nom.", "play":"Bumble does a little happy hop.", "rest":"A cozy little nap.", "clean":"Clean room. Still judging you."}
	if state.life.species == "Liger":
		responses = {"food":"A royal snack, naturally.", "play":"Liger proudly demands applause.", "rest":"A dignified little nap.", "clean":"Liger approves of the tidy room."}
	elif state.life.species == "Dino":
		responses = {"food":"Dino is VERY excited about food.", "play":"Dino hops and nearly tumbles!", "rest":"Big yawn, little nap.", "clean":"Dino happily stomps around."}
	message_label.text = "Daily care complete! Bond improved." if earned else responses[key]
	refresh()
	return true

func hatch_buddy(chosen: String = "", chosen_variant: int = -1) -> void:
	sync_device_clock()
	var before: Dictionary = state.to_dict()
	if state.hatch(chosen,chosen_variant) and commit_action(before):
		play_sound("hatch")
		message_label.text = "%s %s hatched!" % [state.life.palette_name(),state.life.species]
		refresh()

func open_journal() -> void:
	if sheet or is_instance_valid(active_journal) or is_instance_valid(active_play):
		return
	sync_device_clock()
	lock_room_focus()
	active_journal = JournalScreen.new()
	active_journal.host = self
	active_journal.state = state
	active_journal.exited.connect(close_journal)
	show_legacy(active_journal)

func close_journal() -> void:
	if is_instance_valid(active_journal):
		remove_child(active_journal)
		active_journal.queue_free()
		active_journal = null
	unlock_room_focus()
	refresh()

func lock_room_focus() -> void:
	room_focus_modes.clear()
	for child in get_children():
		if child is Button:
			room_focus_modes[child] = child.focus_mode
			child.release_focus()
			child.focus_mode = Control.FOCUS_NONE

func unlock_room_focus() -> void:
	if is_instance_valid(modal_back):
		remove_child(modal_back)
		modal_back.queue_free()
		modal_back = null
	for b in room_focus_modes:
		if is_instance_valid(b):
			b.focus_mode = room_focus_modes[b]
	room_focus_modes.clear()

func open_play() -> void:
	if sheet or state.life.is_egg() or is_instance_valid(active_journal) or is_instance_valid(active_play):
		return
	lock_room_focus()
	active_play = PlayScreen.new()
	active_play.host = self
	active_play.bests = state.bests.duplicate()
	active_play.exited.connect(close_play)
	show_legacy(active_play)

func close_play() -> void:
	if is_instance_valid(active_play):
		leave_game_menu()
		remove_child(active_play)
		active_play.queue_free()
		active_play = null
	unlock_room_focus()
	refresh()

func sync_device_clock() -> void:
	var ticks := Time.get_ticks_usec()
	var active := (ticks - last_tick_usec) / 1000000.0 if last_tick_usec >= 0 else -1.0
	last_tick_usec = ticks
	state.sync_clock(Time.get_unix_time_from_system(), int(Time.get_time_zone_from_system().get("bias", 0)), active)

func advance_test() -> void:
	advance_debug(State.DAY, "Test clock advanced one day.")

func advance_hour() -> void:
	advance_debug(State.HOUR, "Test clock advanced one hour.")

func advance_debug(seconds: float, message: String) -> void:
	if not developer_clock:
		return
	sync_device_clock()
	var before: Dictionary = state.to_dict()
	state.advance_test(seconds)
	if not commit_action(before):
		return
	message_label.text = message
	refresh()

func play_sound(effect: String) -> void:
	if not suspended and sfx != null:
		sfx.play_effect(effect)

func toggle_sound() -> void:
	var before: Dictionary = state.to_dict()
	state.sound_enabled = not state.sound_enabled
	if not commit_action(before):
		return
	sfx.set_enabled(state.sound_enabled)
	if state.sound_enabled:
		play_sound("toggle")
	refresh()

# All action feedback follows the synchronous write. Restore the same model
# object on failure so open overlays keep their references and drafts.
func commit_action(before: Dictionary) -> bool:
	if save_game():
		return true
	state.restore(before)
	message_label.text = save_label.text
	refresh()
	return false

func save_game() -> bool:
	var ok := Storage.save_state(state)
	save_label.text = "Saved locally" if ok else "Save failed. Retry."
	if state.write_blocked:
		save_label.text = "Save protected. Check files before retrying."
	update_panel()
	return ok

func _notification(what: int) -> void:
	if state == null:
		return
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		suspended = true
		if sfx != null:
			sfx.stop_all()
		if is_instance_valid(active_play):
			active_play.set_suspended(true)
		sync_device_clock()
		save_game()
	elif what == NOTIFICATION_APPLICATION_RESUMED:
		if suspended:
			last_tick_usec = -1
		sync_device_clock()
		suspended = false
		if is_instance_valid(active_play):
			active_play.set_suspended(false)
		refresh()
		save_game()

func _unhandled_key_input(event: InputEvent) -> void:
	if developer_clock and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F6:
		var modes := [""] + Room.WINDOWS.keys()
		room.preview = modes[(modes.find(room.preview) + 1) % modes.size()]
		room.queue_redraw()
		print("Room preview: ", room.preview if room.preview else "automatic")
		get_viewport().set_input_as_handled()
