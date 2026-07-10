@tool
extends Object
class_name IdentityGadget

static var next_object_id := 1
static var object_ids_by_instance_id := {}

static func find_identity_node(start):

	# Lots of useful things have collision/mesh children that are not the actual
	# "identity card" node. This walks upward until it finds the closest node
	# wearing recognizable ID metadata.
	var node = start as Node

	while node != null:

		if has_identity(node):
			return node

		node = node.get_parent()

	return start


static func has_identity(node) -> bool:

	if node == null:
		return false

	return (
		node.has_meta("label")
		or node.has_meta("kind")
		or node.has_meta("category")
		or node.has_meta("interactions")
		or node.has_meta("definition_id")
		or node.has_meta("glossary_key")
		or node.has_meta("bomb_key")
		or node.has_meta("stackable_key")
		or node.has_meta("gear_key")
		or node.has_meta("tool_key")
	)


static func get_object_id(node) -> int:

	if node == null:
		return 0

	var instance_id = node.get_instance_id()

	if object_ids_by_instance_id.has(instance_id):
		return object_ids_by_instance_id[instance_id]

	var object_id = next_object_id
	object_ids_by_instance_id[instance_id] = object_id
	next_object_id += 1

	return object_id


static func get_key(node) -> String:

	var definition_id: String = get_definition_id(node)

	if definition_id != "none":
		return definition_id

	return get_content_key(node)


static func get_definition_id(node) -> String:

	if node == null:
		return "none"

	if node.has_method("get_definition_id"):
		return str(node.get_definition_id())

	return str(get_meta_or(node, "definition_id", "none"))


static func get_content_key(node) -> String:

	if node == null:
		return "none"

	return get_meta_or(
		node,
		"glossary_key",
		get_meta_or(
			node,
			"bomb_key",
			get_meta_or(
				node,
				"stackable_key",
				get_meta_or(
					node,
					"gear_key",
					get_meta_or(node, "tool_key", "none")
				)
			)
		)
	)


static func get_instance_id_string(node) -> String:

	if node == null:
		return "none"

	if node.has_method("get_instance_id_string"):
		return str(node.get_instance_id_string())

	return str(get_meta_or(node, "instance_id", node.get_instance_id()))


static func get_source_keys(node) -> Dictionary:

	if node == null:
		return {}

	return {
		"definition_id": get_definition_id(node),
		"glossary_key": get_meta_or(node, "glossary_key", "none"),
		"bomb_key": get_meta_or(node, "bomb_key", "none"),
		"stackable_key": get_meta_or(node, "stackable_key", "none"),
		"gear_key": get_meta_or(node, "gear_key", "none"),
		"tool_key": get_meta_or(node, "tool_key", "none"),
	}


static func get_label(node) -> String:

	if node == null:
		return "Nothing"

	return get_meta_or(node, "label", node.name)


static func get_kind(node) -> String:

	if node == null:
		return "unknown"

	return get_meta_or(node, "kind", "unknown")


static func get_category(node) -> String:

	if node == null:
		return "unknown"

	return get_meta_or(node, "category", "unknown")


static func get_tags(node) -> Array:

	if node == null:
		return []

	var definition_id: String = get_definition_id(node)
	var definition_tags: Array = ItemBook.get_property_tags(definition_id)

	if not definition_tags.is_empty():
		return definition_tags

	return get_meta_or(node, "tags", [])


static func get_interactions(node) -> Array:

	if node == null:
		return []

	var definition_id: String = get_definition_id(node)
	var actions: Array = ItemBook.get_actions(definition_id)

	if not actions.is_empty():
		return actions

	return get_meta_or(node, "interactions", [])


static func get_reaction_tags(node) -> Array:

	if node == null:
		return []

	var definition_id: String = get_definition_id(node)
	var reaction_tags: Array = ItemBook.get_reaction_tags(definition_id)

	if not reaction_tags.is_empty():
		return reaction_tags

	return get_meta_or(node, "reaction_tags", [])


static func get_tool_key(node) -> String:

	if node == null:
		return "none"

	return str(get_meta_or(node, "tool", get_content_key(node)))


static func get_gear_slot(node) -> String:

	return str(get_meta_or(node, "gear_slot", ""))


static func get_unlocks(node) -> Array:

	return get_meta_or(node, "unlocks", [])


static func is_tool(node, tool_key: String) -> bool:

	return get_tool_key(node) == tool_key


static func is_mushroom_torch(node) -> bool:

	return is_tool(node, "mushroom_torch")


static func is_melee_weapon(node) -> bool:

	return is_tool(node, "melee_weapon")


static func can_collect(node) -> bool:

	return has_interaction(node, "collect")


static func can_equip(node) -> bool:

	return can(node, ItemBook.ACTION_EQUIP)


static func can_pickup(node) -> bool:

	return can(node, ItemBook.ACTION_PICKUP) or can_equip(node)


static func get_identity_packet(node) -> Dictionary:

	if node == null:
		return {
			"object_id": 0,
			"instance_id": "none",
			"definition_id": "none",
			"content_key": "none",
			"key": "none",
			"label": "Nothing",
			"kind": "unknown",
			"category": "unknown",
			"tags": [],
			"reaction_tags": [],
			"actions": [],
			"source_keys": {},
			"node": null,
		}

	return {
		"object_id": get_object_id(node),
		"instance_id": get_instance_id_string(node),
		"definition_id": get_definition_id(node),
		"content_key": get_content_key(node),
		"key": get_key(node),
		"label": get_label(node),
		"kind": get_kind(node),
		"category": get_category(node),
		"tags": get_tags(node),
		"reaction_tags": get_reaction_tags(node),
		"actions": get_interactions(node),
		"source_keys": get_source_keys(node),
		"node": node,
	}


static func has_interaction(node, interaction: String) -> bool:

	return get_interactions(node).has(interaction)


static func can(node, action: String) -> bool:

	if node == null:
		return false

	if get_interactions(node).has(action):
		return true

	var tags: Array = get_tags(node)

	return tags.has(action) or tags.has(str(action, "able"))


static func get_quacktion_intents(node) -> Array:

	if node == null:
		return []

	var definition_id: String = get_definition_id(node)
	var definition_intents: Array = ItemBook.get_quacktion_intents(definition_id)

	if not definition_intents.is_empty():
		return definition_intents

	var intents: Array = []

	for action in get_interactions(node):
		if action != ItemBook.ACTION_INTERACT:
			intents.append(action)

	return intents


static func describe_for_action(node, action: String) -> Dictionary:

	var packet: Dictionary = get_identity_packet(node)

	return {
		"node": node,
		"action": action,
		"label": packet["label"],
		"definition_id": packet["definition_id"],
		"content_key": packet["content_key"],
		"can_do": can(node, action),
		"intents": get_quacktion_intents(node),
	}


static func format_identity(node, prefix := "[IDENTITY GADGET]") -> String:

	if node == null:
		return str(prefix, " NONE")

	var packet: Dictionary = get_identity_packet(node)

	return str(
		prefix,
		" OID ",
		packet["object_id"],
		" | ",
		packet["label"],
		" | kind=",
		packet["kind"],
		" | category=",
		packet["category"],
		" | key=",
		packet["key"],
		" | content=",
		packet["content_key"],
		" | can=",
		packet["actions"],
		" | tags=",
		packet["tags"],
		" | node=",
		node.name
	)


static func format_brief(node) -> String:

	if node == null:
		return "Nothing #0"

	var packet: Dictionary = get_identity_packet(node)
	var signature := str(packet["definition_id"], "/", packet["content_key"])

	if packet["definition_id"] == "none":
		signature = str(packet["content_key"])

	if packet["content_key"] == "none":
		signature = str(packet["definition_id"])

	if signature == "none":
		return str(packet["label"], " #", packet["object_id"])

	return str(
		packet["label"],
		" #",
		packet["object_id"],
		" | ",
		signature
	)


static func format_action_list(actions: Array) -> String:

	if actions.is_empty():
		return "none"

	var action_names: Array[String] = []

	for action in actions:
		action_names.append(str(action))

	return ",".join(action_names)


static func get_meta_or(node, key: String, fallback):

	if node != null and node.has_meta(key):
		return node.get_meta(key)

	return fallback
