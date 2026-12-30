extends Node

const EFFECTS := {
	"feed":preload("res://assets/sfx/feed.wav"),
	"clean":preload("res://assets/sfx/clean.wav"),
	"rest":preload("res://assets/sfx/rest.wav"),
	"play":preload("res://assets/sfx/play.wav"),
	"bond":preload("res://assets/sfx/bond.wav"),
	"hatch":preload("res://assets/sfx/hatch.wav"),
	"growth":preload("res://assets/sfx/growth.wav"),
	"catch":preload("res://assets/sfx/catch.wav"),
	"jump":preload("res://assets/sfx/jump.wav"),
	"point":preload("res://assets/sfx/point.wav"),
	"finish":preload("res://assets/sfx/finish.wav"),
	"best":preload("res://assets/sfx/best.wav"),
	"retire":preload("res://assets/sfx/retire.wav"),
	"toggle":preload("res://assets/sfx/toggle.wav")
}
var enabled := true
var players: Dictionary = {}
var played_count := 0
var last_effect := ""

func set_enabled(value: bool) -> void:
	enabled = value
	if not enabled:
		stop_all()

func stop_all() -> void:
	for player in players.values():
		player.stop()

func _exit_tree() -> void:
	for player in players.values():
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	players.clear()

func play_effect(effect: String) -> void:
	if not enabled or not EFFECTS.has(effect):
		return
	if not players.has(effect):
		var player := AudioStreamPlayer.new()
		player.stream = EFFECTS[effect]
		player.volume_db = -4.0 if effect == "catch" else (-6.0 if effect == "jump" else -12.0)
		add_child(player)
		players[effect] = player
	players[effect].play()
	played_count += 1
	last_effect = effect
