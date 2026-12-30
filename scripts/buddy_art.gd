extends RefCounted
const PALETTES := {
	"Bumble": ["Honey", "Snow", "Cocoa"],
	"Liger": ["Amber", "Frost", "Dusk"],
	"Dino": ["Leaf", "Ember", "Tide"]
}
const POSES := ["idle", "blink", "happy", "side", "back", "eat", "sleep"]

static func palette_name(species: String, variant: int) -> String:
	if not PALETTES.has(species):
		return ""
	return PALETTES[species][clampi(variant,0,2)]

static func sprite(species: String, variant: int, stage: String, pose: String, mirrored: bool = false) -> Texture2D:
	if species.is_empty():
		return preload("res://assets/egg.png")
	return load("res://assets/buddies/%s_%d_%s_%s%s.png" % [species.to_lower(),clampi(variant,0,2),stage.to_lower(),pose,"_left" if mirrored else ""])

static func trimmed(species: String, variant: int, stage: String, pose: String) -> Texture2D:
	var source := sprite(species,variant,stage,pose)
	if source == null:
		return null
	var result := AtlasTexture.new()
	result.atlas = source
	result.region = source.get_image().get_used_rect()
	return result
