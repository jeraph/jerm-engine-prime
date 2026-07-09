@tool
extends RigidBody3D
class_name AdminItem

@export var definition_id := "basic_bomb":
	set(value):
		definition_id = value
		apply_definition()

@export var instance_id := "":
	set(value):
		instance_id = value
		apply_definition()

@export var apply_item_definition := false:
	set(value):
		apply_item_definition = false
		if value:
			apply_definition()


func _ready():

	ensure_instance_id()
	apply_definition()


func ensure_instance_id():

	if instance_id != "":
		return

	instance_id = str(get_instance_id())


func apply_definition():

	if not is_inside_tree():
		return

	ensure_instance_id()

	var definition := ItemBook.get_definition(definition_id)

	set_meta("definition_id", definition_id)
	set_meta("instance_id", instance_id)

	if definition.is_empty():
		return

	set_meta("label", definition.get("display_name", definition_id))
	set_meta("kind", definition.get("kind", "item"))
	set_meta("category", definition.get("category", "items"))
	set_meta("tags", definition.get("property_tags", []))
	set_meta("property_tags", definition.get("property_tags", []))
	set_meta("reaction_tags", definition.get("reaction_tags", []))
	set_meta("interactions", definition.get("actions", []))


func get_definition_id() -> String:

	return definition_id


func get_instance_id_string() -> String:

	ensure_instance_id()
	return instance_id


func has_property_tag(tag: String) -> bool:

	return ItemBook.get_property_tags(definition_id).has(tag)


func has_reaction_tag(tag: String) -> bool:

	return ItemBook.get_reaction_tags(definition_id).has(tag)


func can_participate(action: String) -> bool:

	return ItemBook.has_action(definition_id, action)


func get_quacktion_intents() -> Array:

	return ItemBook.get_quacktion_intents(definition_id)
