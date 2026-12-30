extends RefCounted
const PALETTES := {
	"Bumble": ["Honey", "Snow", "Cocoa"],
	"Liger": ["Golden", "Frost", "Twilight"],
	"Dino": ["Leaf", "Ember", "Tide"]
}
const POSES := ["idle", "blink", "happy", "side", "back", "eat", "sleep"]

const RUN := ["run_contact", "run_stride", "run", "run_stride"]
const BUMBLE_POSES := POSES + ["hop", "catch_ready", "catch_success", "catch_miss",
	"run", "run_contact", "run_stride", "eat_bite", "eat_chew"]

static func uses_animation_set(species: String) -> bool:
	return species in ["Bumble", "Liger", "Dino"]

# Resample once at stage changes. Drawing 1:1 avoids shifting nearest
# samples when fractional texture coordinates fall on a texel boundary.
static func cache_pair(cache: Dictionary, pose: String, texture: Texture2D, pixels: int) -> void:
	var image: Image = texture.get_image().duplicate()
	image.resize(pixels, pixels, Image.INTERPOLATE_NEAREST)
	cache[pose] = ImageTexture.create_from_image(image)
	image = image.duplicate()
	image.flip_x()
	cache[pose + "_left"] = ImageTexture.create_from_image(image)

static func run_pose(seconds: float) -> String:
	return RUN[int(seconds * 10.0 + 0.000001) % RUN.size()]

static func eat_pose(seconds: float) -> String:
	var phase := fposmod(seconds, 0.74)
	if phase < 0.18:
		return "eat"
	if phase >= 0.36 and phase < 0.56:
		return "eat_chew"
	return "eat_bite"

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
