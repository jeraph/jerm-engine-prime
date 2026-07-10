@tool
extends Object
class_name ForceGadget

const MODE_NONE = "none"
const MODE_PUSH = "push"
const MODE_PULL = "pull"
const MODE_LAUNCH_UP = "launch_up"
const MODE_PULL_THEN_POP = "pull_then_pop"

static func apply_sphere(origin: Vector3, radius: float, packet := {}, world: World3D = null) -> Array:

	# ForceGadget is the borrowed hand. The explosion, trap, spell, bumper, or
	# future enemy attack describes what kind of shove it wants, and this gadget
	# handles the boring "who is nearby and can physics touch them?" work.
	if world == null:
		return []

	var affected_nodes = find_bodies_in_sphere(origin, radius, world)

	for node in affected_nodes:
		apply_packet_to_node(node, origin, radius, packet, false)

	print_force_summary(affected_nodes, packet)

	return affected_nodes


static func find_bodies_in_sphere(origin: Vector3, radius: float, world: World3D) -> Array:

	var sphere := SphereShape3D.new()
	sphere.radius = radius

	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = sphere
	query.transform = Transform3D(Basis(), origin)
	query.collide_with_bodies = true
	query.collide_with_areas = true

	var hits = world.direct_space_state.intersect_shape(query)
	var unique_nodes := []
	var seen_instance_ids := {}

	for hit in hits:
		var collider = hit.get("collider")
		var identity_node = IdentityGadget.find_identity_node(collider)

		if identity_node == null:
			continue

		var instance_id = identity_node.get_instance_id()

		if seen_instance_ids.has(instance_id):
			continue

		seen_instance_ids[instance_id] = true
		unique_nodes.append(identity_node)

	return unique_nodes


static func apply_packet_to_node(node, origin: Vector3, radius: float, packet := {}, should_log := true):

	var mode = packet.get("mode", MODE_PUSH)
	var strength = packet.get("strength", 8.0)

	if should_log:
		GoblinConsole.say(str(
			"[FORCE] ",
			mode,
			" -> ",
			IdentityGadget.format_brief(node)
		))

	if mode == MODE_NONE:
		return

	var body = find_force_body(node)

	if body == null:
		return

	var direction = get_force_direction(
		body.global_position,
		origin,
		mode
	)
	var falloff = get_linear_falloff(
		body.global_position,
		origin,
		radius
	)

	body.apply_central_impulse(direction * strength * falloff)


static func print_force_summary(affected_nodes: Array, packet := {}):

	if affected_nodes.is_empty():
		return

	var mode = packet.get("mode", MODE_PUSH)
	var grouped := {}
	var singles := []

	for node in affected_nodes:
		var stack_key := get_force_stack_key(node)

		if stack_key == "":
			singles.append(IdentityGadget.format_brief(node))
			continue

		if not grouped.has(stack_key):
			grouped[stack_key] = {
				"label": get_force_stack_label(node),
				"count": 0,
			}

		var group_entry: Dictionary = grouped[stack_key]
		group_entry["count"] = int(group_entry["count"]) + 1
		grouped[stack_key] = group_entry

	var parts: Array[String] = []

	for stack_key in grouped.keys():
		var entry: Dictionary = grouped[stack_key]
		parts.append(str(entry["label"], " x", entry["count"]))

	for single in singles:
		parts.append(single)

	GoblinConsole.say(str(
		"[FORCE] ",
		mode,
		" -> ",
		"; ".join(parts)
	))


static func get_force_stack_key(node) -> String:

	var tags: Array = IdentityGadget.get_tags(node)
	var category := IdentityGadget.get_category(node)
	var kind := IdentityGadget.get_kind(node)

	if tags.has("coin") or tags.has("currency") or category == "resources" or kind == "currency":
		return "currency"

	if tags.has("junk") or category == "junk" or kind == "junk":
		return "junk"

	return ""


static func get_force_stack_label(node) -> String:

	var stack_key := get_force_stack_key(node)

	match stack_key:
		"currency":
			return "Coins"
		"junk":
			return "Junk"
		_:
			return IdentityGadget.get_label(node)


static func find_force_body(node):

	var current = node

	while current != null:

		if current is RigidBody3D:
			return current

		current = current.get_parent()

	return null


static func get_force_direction(target_position: Vector3, origin: Vector3, mode: String) -> Vector3:

	match mode:

		MODE_PULL:
			return (origin - target_position).normalized()

		MODE_LAUNCH_UP:
			return Vector3.UP

		MODE_PULL_THEN_POP:
			var pull = (origin - target_position).normalized()
			return (pull + Vector3.UP * 1.4).normalized()

		_:
			var push = (target_position - origin).normalized()

			if push == Vector3.ZERO:
				return Vector3.UP

			return push


static func get_linear_falloff(target_position: Vector3, origin: Vector3, radius: float) -> float:

	if radius <= 0.0:
		return 1.0

	var distance = target_position.distance_to(origin)
	return clampf(1.0 - (distance / radius), 0.15, 1.0)
