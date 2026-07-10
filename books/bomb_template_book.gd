@tool
extends Object
class_name BombTemplateBook

const SHAPE_SPHERE = "sphere"
const SHAPE_BOX = "box"
const SHAPE_CAPSULE = "capsule"

const DELIVERY_HITSCAN = "hitscan"
const DELIVERY_MISSILE = "missile"
const DELIVERY_LOB = "lob"
const DELIVERY_SHOTGUN = "shotgun"
const DELIVERY_BEAM = "beam"

const PROFILE_FOLDER = "res://profiles/bombs"

# These are the always-official bombs. Anything else in PROFILE_FOLDER that
# loads as a BombProfile gets picked up too, so Jerm can make a thing, name it,
# and Codex can make it real without maintaining a giant hand-written list.
const PROFILE_PATHS = {
	"default_bomb": "res://profiles/bombs/default_bomb.tres",
	"basic_lob": "res://profiles/bombs/basic_lob.tres",
	"basic_hitscan": "res://profiles/bombs/basic_hitscan.tres",
	"basic_shotgun": "res://profiles/bombs/basic_shotgun.tres",
	"basic_missile": "res://profiles/bombs/basic_missile.tres",
	"basic_bounce": "res://profiles/bombs/basic_bounce.tres",
}

static func get_entry(bomb_key: String):

	var profile = get_profile(bomb_key)

	if profile is BombProfile:
		return profile.to_entry_dictionary()

	push_warning("BombTemplateBook does not know '%s' yet." % bomb_key)
	return get_entry(get_key_by_index(0))


static func get_profile(bomb_key: String):

	var profile_paths = get_profile_paths()

	if not profile_paths.has(bomb_key):
		return null

	var profile = load(profile_paths[bomb_key])

	if profile is BombProfile:
		return profile

	push_warning("BombTemplateBook profile '%s' did not load as BombProfile." % bomb_key)
	return null


static func get_key_by_index(index: int):

	var keys = get_keys()

	return keys[clampi(index, 0, keys.size() - 1)]


static func get_index_by_key(bomb_key: String) -> int:

	var keys = get_keys()

	return maxi(keys.find(bomb_key), 0)


static func get_key_count() -> int:

	return get_keys().size()


static func get_keys() -> Array:

	return get_profile_paths().keys()


static func get_profile_paths() -> Dictionary:

	var profile_paths = PROFILE_PATHS.duplicate()
	var files = DirAccess.get_files_at(PROFILE_FOLDER)

	files.sort()

	for file_name in files:
		if not file_name.ends_with(".tres"):
			continue

		var path = str(PROFILE_FOLDER, "/", file_name)
		var loaded_profile = load(path)

		if loaded_profile is BombProfile:
			profile_paths[loaded_profile.key] = path

	return profile_paths
