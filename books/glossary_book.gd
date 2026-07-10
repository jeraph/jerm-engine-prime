@tool
extends Object
class_name GlossaryBook

const SHAPE_SPHERE = "sphere"
const SHAPE_BOX = "box"
const SHAPE_CAPSULE = "capsule"

const ENTRIES = {
	"sample_junk_collectible": {
		"label": "Refreshing Poison Squeeze Tube",
		"kind": "collectible",
		"category": "junk",
		"tags": ["junk", "bathroom", "collectible"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_CAPSULE,
		"color": Color(0.92, 0.96, 1.0),
		"scale": Vector3(0.25, 0.75, 0.25),
	},
	"sample_metal_wire_part": {
		"label": "Captured Sky-Fire Hair",
		"kind": "craft_part",
		"category": "parts",
		"tags": ["metal", "wire", "crafting"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_CAPSULE,
		"color": Color(0.95, 0.42, 0.18),
		"scale": Vector3(0.18, 0.9, 0.18),
	},
	"sample_visual_modifier": {
		"label": "Pretty-Maker Marble",
		"kind": "bomb_modifier",
		"category": "parts",
		"tags": ["sample", "visual_modifier", "bomb_modifier"],
		"interactions": ["inspect", "collect", "modify_bomb"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.45, 0.9, 1.0),
		"scale": Vector3(0.55, 0.35, 0.55),
	},
	"sample_bounce_modifier": {
		"label": "Bouncy Curse Pebble",
		"kind": "bomb_modifier",
		"category": "parts",
		"tags": ["sample", "bounce_modifier", "bomb_modifier"],
		"interactions": ["inspect", "collect", "modify_bomb"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.35, 1.0, 0.48),
		"scale": Vector3(0.55, 0.55, 0.55),
	},
	"sample_stick_modifier": {
		"label": "Wall-Hugging Charm",
		"kind": "bomb_modifier",
		"category": "parts",
		"tags": ["sample", "stick_modifier", "bomb_modifier"],
		"interactions": ["inspect", "collect", "modify_bomb"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.86, 0.58, 1.0),
		"scale": Vector3(0.5, 0.35, 0.5),
	},
	"sample_currency_resource": {
		"label": "Coin",
		"kind": "currency",
		"category": "resources",
		"tags": ["coin", "currency", "gold"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.25, 0.72, 1.0),
		"scale": Vector3(0.28, 0.28, 0.28),
	},
	"sample_lore_collectible": {
		"label": "Human Story Tile",
		"kind": "lore",
		"category": "artifacts",
		"tags": ["sample", "lore", "collectible"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_BOX,
		"color": Color(0.7, 0.95, 1.0),
		"scale": Vector3(0.28, 0.48, 0.12),
	},
	"sample_clay_casing_part": {
		"label": "Mud Boom Shell",
		"kind": "bomb_part",
		"category": "parts",
		"tags": ["bomb", "casing", "clay"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.72, 0.38, 0.18),
		"scale": Vector3(0.45, 0.45, 0.45),
	},
	"sample_metal_casing_part": {
		"label": "Shiny Hard Boom Shell",
		"kind": "bomb_part",
		"category": "parts",
		"tags": ["bomb", "casing", "iron"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_BOX,
		"color": Color(0.55, 0.58, 0.62),
		"scale": Vector3(0.5, 0.5, 0.5),
	},
	"sample_crystal_casing_part": {
		"label": "Frozen Sky Shell",
		"kind": "bomb_part",
		"category": "parts",
		"tags": ["bomb", "casing", "crystal"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_BOX,
		"color": Color(0.36, 0.85, 0.95),
		"scale": Vector3(0.35, 0.75, 0.35),
	},
	"sample_timing_part": {
		"label": "Tiny Wait-String",
		"kind": "bomb_part",
		"category": "parts",
		"tags": ["bomb", "fuse", "timing"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_CAPSULE,
		"color": Color(1.0, 0.82, 0.3),
		"scale": Vector3(0.16, 0.55, 0.16),
	},
	"sample_keepsake_artifact": {
		"label": "Pocket Memory Slab",
		"kind": "keepsake",
		"category": "artifacts",
		"tags": ["sample", "keepsake", "artifact"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_BOX,
		"color": Color(0.95, 0.75, 0.32),
		"scale": Vector3(0.45, 0.18, 0.45),
	},
	"sample_metal_junk_collectible": {
		"label": "Toy Pitchfork",
		"kind": "junk",
		"category": "junk",
		"tags": ["junk", "metal", "utensil"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_CAPSULE,
		"color": Color(0.75, 0.78, 0.82),
		"scale": Vector3(0.14, 0.7, 0.14),
	},
	"sample_machine_gear_part": {
		"label": "Clockwork Bite Wheel",
		"kind": "craft_part",
		"category": "parts",
		"tags": ["machine", "gear", "crafting"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.9, 0.8, 0.58),
		"scale": Vector3(0.32, 0.16, 0.32),
	},
	"sample_organic_machine_part": {
		"label": "Meat Machine Seed",
		"kind": "craft_part",
		"category": "parts",
		"tags": ["sample", "organic", "machine", "crafting"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_CAPSULE,
		"color": Color(0.62, 0.88, 0.42),
		"scale": Vector3(0.18, 0.55, 0.18),
	},
	"sample_glass_treasure": {
		"label": "Invisible Wall Shard",
		"kind": "treasure",
		"category": "artifacts",
		"tags": ["shiny", "glass", "treasure"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_BOX,
		"color": Color(0.78, 0.95, 1.0),
		"scale": Vector3(0.18, 0.8, 0.18),
	},
	"sample_organic_craft_part": {
		"label": "Dried Snack Button",
		"kind": "organic_part",
		"category": "parts",
		"tags": ["sample", "organic", "crafting"],
		"interactions": ["inspect", "collect", "craft"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.52, 0.28, 0.12),
		"scale": Vector3(0.38, 0.22, 0.38),
	},
	"sample_magic_craft_part": {
		"label": "Witch Spark Reed",
		"kind": "enchantment_part",
		"category": "parts",
		"tags": ["sample", "magic", "crafting"],
		"interactions": ["inspect", "collect", "enchant"],
		"shape": SHAPE_CAPSULE,
		"color": Color(0.65, 0.42, 1.0),
		"scale": Vector3(0.12, 0.95, 0.12),
	},
	"sample_small_junk_collectible": {
		"label": "Pocket Junk",
		"kind": "resource",
		"category": "junk",
		"tags": ["small", "junk", "resource"],
		"interactions": ["inspect", "collect"],
		"shape": SHAPE_SPHERE,
		"color": Color(0.42, 0.5, 0.34),
		"scale": Vector3(0.34, 0.28, 0.34),
		"gold_value": 1,
	},
	"sample_machine_power_part": {
		"label": "Machine Belly Spark",
		"kind": "power_part",
		"category": "parts",
		"tags": ["sample", "power_part", "machine"],
		"interactions": ["inspect", "collect", "craft", "power_machine"],
		"shape": SHAPE_BOX,
		"color": Color(0.18, 0.9, 0.75),
		"scale": Vector3(0.35, 0.65, 0.35),
	},
}

const KEYS = [
	"sample_junk_collectible",
	"sample_metal_wire_part",
	"sample_visual_modifier",
	"sample_bounce_modifier",
	"sample_stick_modifier",
	"sample_currency_resource",
	"sample_lore_collectible",
	"sample_clay_casing_part",
	"sample_metal_casing_part",
	"sample_crystal_casing_part",
	"sample_timing_part",
	"sample_keepsake_artifact",
	"sample_metal_junk_collectible",
	"sample_machine_gear_part",
	"sample_organic_machine_part",
	"sample_glass_treasure",
	"sample_organic_craft_part",
	"sample_magic_craft_part",
	"sample_small_junk_collectible",
	"sample_machine_power_part",
]

static func get_entry(glossary_key: String):

	if ENTRIES.has(glossary_key):
		return as_current_junk_entry(ENTRIES[glossary_key])

	push_warning("GlossaryBook does not know '%s' yet." % glossary_key)
	return as_current_junk_entry(ENTRIES[KEYS[0]])

static func get_key_by_index(index: int):

	return KEYS[clampi(index, 0, KEYS.size() - 1)]


static func as_current_junk_entry(entry: Dictionary) -> Dictionary:

	var junk_entry = entry.duplicate(true)
	junk_entry["kind"] = "junk"
	junk_entry["category"] = "junk"
	junk_entry["tags"] = ["junk"]
	junk_entry["interactions"] = ["inspect", "collect"]
	return junk_entry
