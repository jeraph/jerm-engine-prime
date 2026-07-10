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

	if node == null:
		return "none"

	return get_meta_or(
		node,
		"definition_id",
		get_meta_or(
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
	)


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

	return get_meta_or(node, "tags", [])


static func get_interactions(node) -> Array:

	if node == null:
		return []

	return get_meta_or(node, "interactions", [])


static func has_interaction(node, interaction: String) -> bool:

	return get_interactions(node).has(interaction)


static func format_identity(node, prefix := "[IDENTITY GADGET]") -> String:

	if node == null:
		return str(prefix, " NONE")

	return str(
		prefix,
		" OID ",
		get_object_id(node),
		" | ",
		get_label(node),
		" | kind=",
		get_kind(node),
		" | category=",
		get_category(node),
		" | key=",
		get_key(node),
		" | can=",
		get_interactions(node),
		" | tags=",
		get_tags(node),
		" | node=",
		node.name
	)


static func get_meta_or(node, key: String, fallback):

	if node != null and node.has_meta(key):
		return node.get_meta(key)

	return fallback
