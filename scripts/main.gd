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
const COLORS := [Color("#d7a35b"), Color("#d28185"), Color("#8ca5c9"), Color("#75ac99")]

var state
var room
var day_label: Label
var heart_icons: Array[TextureRect] = []
var mood_label: Label
var chores_label: Label
var message_label: Label
var bars := {}
var action_buttons := {}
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

func panel(pos: Vector2, s: Vector2, fill: Color, border: Color, radius: int = 8) -> Panel:
	var node := Panel.new()
	node.position = pos
	node.size = s
	node.add_theme_stylebox_override("panel", style(fill, border, radius))
	add_child(node)
	return node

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

func _ready() -> void:
	state = Storage.load_state()
	developer_clock = ((OS.is_debug_build() and not OS.has_feature("android")) or OS.has_feature("tamago_test")) and not "--release-ui" in OS.get_cmdline_user_args()
	if not developer_clock:
		state.clock_shift = 0.0
	sfx = Sound.new()
	add_child(sfx)
	sfx.set_enabled(state.sound_enabled)
	sync_device_clock()
	panel(Vector2.ZERO, Vector2(360, 640), DARK, DARK, 0)
	label_at("MYFT-Tamago", Vector2(16, 7), Vector2(224, 36), 24, Color("#f2e9cf"))
	day_label = label_at("", Vector2(246, 6), Vector2(98, 19), 13, Color("#e0d8b8"), true)
	clock_label = label_at("", Vector2(246, 24), Vector2(98, 18), 12, Color("#e0d8b8"), true)
	panel(Vector2(12, 48), Vector2(336, 87), PAPER, Color("#94a48f"))
	for i in range(4):
		var x := 24 + (i % 2) * 164
		var y := 53 + int(i / 2.0) * 39
		var key: String = KEYS[i]
		var names := ["Food", "Happiness", "Energy", "Cleanliness"]
		label_at(names[i], Vector2(x, y), Vector2(145, 18), 13)
		var bar := NeedBar.new()
		bar.position = Vector2(x, y + 21)
		bar.size = Vector2(148,10)
		bar.fill_color = COLORS[i]
		add_child(bar)
		bars[key] = bar
	panel(Vector2(12, 143), Vector2(336, 280), Color("#a2b99c"), Color("#c6d7b6"), 6)
	room = Room.new()
	room.position = Vector2(20, 151)
	room.size = Vector2(320, 264)
	add_child(room)
	room.exit_requested.connect(open_play)
	panel(Vector2(12, 430), Vector2(336, 70), PAPER, Color("#94a48f"))
	buddy_label = label_at("", Vector2(24, 436), Vector2(155, 24), 16)
	buddy_label.clip_text = true
	hatch_button = button_at("Hatch egg",Vector2(104,365),Vector2(152,44),17)
	hatch_button.pressed.connect(hatch_buddy)
	for i in range(5):
		var icon := TextureRect.new()
		icon.position = Vector2(184 + i * 29, 438)
		icon.size = Vector2(26, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(icon)
		heart_icons.append(icon)
	mood_label = label_at("", Vector2(24, 464), Vector2(310, 19), 12, MUTED)
	mood_label.clip_text = true
	message_label = label_at("", Vector2(24, 480), Vector2(310, 17), 12, MUTED)
	for i in range(4):
		var button := button_at(NAMES[i], Vector2(12 + i * 85, 510), Vector2(81, 49), 15)
		if KEYS[i] == "play":
			button.pressed.connect(open_play)
		else:
			button.pressed.connect(do_care.bind(KEYS[i]))
		action_buttons[KEYS[i]] = button
	chores_label = label_at("", Vector2(12, 562), Vector2(232, 28), 13, Color("#e8e1c8"), true)
	var journal_button := button_at("Journal",Vector2(246,562),Vector2(102,28),13,true)
	journal_button.pressed.connect(open_journal)
	# Test-time controls are absent from the normal release build.
	if developer_clock:
		var advance_button := button_at("+24h test", Vector2(12, 591), Vector2(100, 27), 13, true)
		advance_button.pressed.connect(advance_test)
		debug_buttons.append(advance_button)
		var hour_button := button_at("+1h test", Vector2(118, 591), Vector2(100, 27), 13, true)
		hour_button.pressed.connect(advance_hour)
		debug_buttons.append(hour_button)
	else:
		footer_bests = label_at("",Vector2(12,591),Vector2(206,27),13,Color("#e8e1c8"),true)
	sound_button = button_at("Sound: On",Vector2(224,591),Vector2(124,27),13,true)
	sound_button.pressed.connect(toggle_sound)
	save_label = label_at("Local save",Vector2(12,617),Vector2(336,23),10,Color("#c7d6bf"),true)
	message_label.text = "Tap Hatch to meet your Buddy." if state.life.is_egg() else "Tap a chore to care for your Buddy."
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
		heart_icons[i].texture = preload("res://assets/heart_full.png") if i < hearts else preload("res://assets/heart_empty.png")
	for key in KEYS:
		bars[key].value = state.needs[key]
		var idx := KEYS.find(key)
		action_buttons[key].text = NAMES[idx] + (" +" if state.chores[key] else "")
		action_buttons[key].disabled = egg
	var moods := ["Sulking", "Distant", "Grumpy", "Content", "Friendly", "Affectionate"]
	mood_label.text = "Hatch to begin day 1." if egg else ("%s%s • %s" % [state.life.stage(state.day())," / Sleeping" if state.is_sleeping() else "",moods[hearts]])
	# Keep species identifiable if the player gave it a nickname.
	if not egg:
		mood_label.text = state.life.palette_name() + " • " + mood_label.text
		if not state.life.nickname.is_empty():
			mood_label.text = state.life.species + " • " + mood_label.text
	chores_label.text = "No chores until hatching" if egg else "Daily chores: %d / 4%s" % [state.completed(), "  •  Done!" if state.completed() == 4 else ""]
	var stage: String = state.life.stage(state.day())
	if not egg and last_species == state.life.species and not last_growth.is_empty() and last_growth != stage:
		play_sound("growth")
	last_growth = stage
	last_species = state.life.species
	room.set_buddy(state.life.species,stage,state.life.variant)
	room.bond_hearts = hearts
	room.cleanliness = state.needs["clean"]
	room.set_night(state.is_sleeping())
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
	if is_instance_valid(active_journal) or is_instance_valid(active_play):
		return
	sync_device_clock()
	lock_room_focus()
	active_journal = JournalScreen.new()
	active_journal.host = self
	active_journal.state = state
	active_journal.exited.connect(close_journal)
	add_child(active_journal)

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
	for b in room_focus_modes:
		if is_instance_valid(b):
			b.focus_mode = room_focus_modes[b]
	room_focus_modes.clear()

func open_play() -> void:
	if state.life.is_egg() or is_instance_valid(active_journal) or is_instance_valid(active_play):
		return
	lock_room_focus()
	active_play = PlayScreen.new()
	active_play.host = self
	active_play.bests = state.bests.duplicate()
	active_play.exited.connect(close_play)
	add_child(active_play)

func close_play() -> void:
	if is_instance_valid(active_play):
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
