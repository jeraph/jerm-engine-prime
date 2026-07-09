@tool
extends StaticBody3D
class_name AdminGloveSlotItem

const DEFINITIONS = {
	"wall_glove": {
		"label": "Wall Glove",
		"tags": ["gear", "glove", "wall_traversal", "movement", "can_be_picked_up"],
		"unlocks": ["wall_traversal"],
		"color": Color(0.72, 0.36, 0.12, 1.0),
	},
	"junk_gather_glove": {
		"label": "Junk Gather Glove",
		"tags": ["gear", "glove", "junk_gathering", "scoop", "can_be_picked_up"],
		"unlocks": ["junk_scoop"],
		"color": Color(1.0, 0.78, 0.18, 1.0),
	},
}

@export_enum("wall_glove", "junk_gather_glove") var glove_id := "junk_gather_glove":
	set(value):
		glove_id = value
		apply_glove_definition()

@export var apply_definition := false:
	set(value):
		apply_definition = false
		if value:
			apply_glove_definition()


func _ready():

	apply_glove_definition()


func apply_glove_definition():

	if not is_inside_tree():
		return

	var definition: Dictionary = DEFINITIONS.get(glove_id, {})
	var label: String = definition.get("label", glove_id)
	var tags: Array = definition.get("tags", ["gear", "glove", "can_be_picked_up"])
	var unlocks: Array = definition.get("unlocks", [])

	name = label.replace(" ", "")
	set_meta("gear_key", glove_id)
	set_meta("tool_key", glove_id)
	set_meta("definition_id", glove_id)
	set_meta("label", label)
	set_meta("kind", "gear")
	set_meta("category", "gear")
	set_meta("tags", tags)
	set_meta("interactions", ["inspect", "equip"])
	set_meta("gear_slot", "glove")
	set_meta("tool", glove_id)
	set_meta("unlocks", unlocks)

	var palm: MeshInstance3D = get_node_or_null("Palm") as MeshInstance3D

	if palm == null:
		return

	var material: StandardMaterial3D = palm.material_override as StandardMaterial3D

	if material == null:
		material = StandardMaterial3D.new()
		palm.material_override = material

	material.albedo_color = definition.get("color", Color.WHITE)
