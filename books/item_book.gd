@tool
extends Object
class_name ItemBook

const ACTION_INTERACT = "interact"
const ACTION_PICKUP = "pickup"
const ACTION_EQUIP = "equip"
const ACTION_THROW = "throw"
const ACTION_PLACE = "place"
const ACTION_USE = "use"

const DEFINITIONS = {
	"basic_bomb": {
		"display_name": "Basic Bomb",
		"kind": "item",
		"category": "tools",
		"property_tags": [
			"bomb",
			"explosive",
			"throwable",
			"equippable",
			"pickupable",
		],
		"reaction_tags": [
			"explodes_on_impact",
			"uses_delivery_profile",
			"uses_impact_response_profile",
		],
		"actions": [
			ACTION_INTERACT,
			ACTION_PICKUP,
			ACTION_EQUIP,
			ACTION_THROW,
		],
		"quacktion_intents": [
			ACTION_PICKUP,
			ACTION_EQUIP,
		],
	},
}

static func get_definition(definition_id: String) -> Dictionary:

	if DEFINITIONS.has(definition_id):
		return DEFINITIONS[definition_id]

	return {}


static func get_definition_id(node) -> String:

	if node == null:
		return "none"

	if node.has_method("get_definition_id"):
		return node.get_definition_id()

	if node.has_meta("definition_id"):
		return str(node.get_meta("definition_id"))

	return IdentityGadget.get_key(node)


static func get_display_name(definition_id: String) -> String:

	var definition := get_definition(definition_id)

	if definition.has("display_name"):
		return definition["display_name"]

	return definition_id


static func get_property_tags(definition_id: String) -> Array:

	return get_definition(definition_id).get("property_tags", [])


static func get_reaction_tags(definition_id: String) -> Array:

	return get_definition(definition_id).get("reaction_tags", [])


static func get_actions(definition_id: String) -> Array:

	return get_definition(definition_id).get("actions", [])


static func get_quacktion_intents(definition_id: String) -> Array:

	return get_definition(definition_id).get("quacktion_intents", [])


static func has_action(definition_id: String, action: String) -> bool:

	return get_actions(definition_id).has(action)


static func get_primary_use_action(definition_id: String) -> String:

	var actions: Array = get_actions(definition_id)

	if actions.has(ACTION_THROW):
		return ACTION_THROW

	if actions.has(ACTION_PLACE):
		return ACTION_PLACE

	if actions.has(ACTION_USE):
		return ACTION_USE

	return "none"
