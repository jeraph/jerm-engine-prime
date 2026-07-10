extends Node

@export var inspect_distance = 100.0

func inspect(camera: Camera3D, exclude := [], aim_gadget = null):

	var identity_node = peek(
		camera,
		exclude,
		aim_gadget
	)

	if identity_node == null:
		GoblinConsole.say("[INSPECTOR GADGET] MISS")
		return null

	GoblinConsole.say(str(
		"[INSPECTOR] ",
		IdentityGadget.format_brief(identity_node),
		" | can=",
		IdentityGadget.format_action_list(IdentityGadget.get_interactions(identity_node))
	))

	return identity_node

func peek(camera: Camera3D, exclude := [], aim_gadget = null):

	var origin = get_aim_origin(camera, aim_gadget)
	var target = origin + get_aim_direction(camera, aim_gadget) * inspect_distance

	var query = PhysicsRayQueryParameters3D.create(
		origin,
		target
	)
	query.exclude = build_ignore_rids(exclude)

	var hit = (
		camera
		.get_world_3d()
		.direct_space_state
		.intersect_ray(query)
	)

	if hit.is_empty():
		return null

	var collider = hit["collider"]
	return IdentityGadget.find_identity_node(collider)


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z


func build_ignore_rids(exclude := []) -> Array:

	var rids := []

	for node in exclude:
		if node is RID:
			rids.append(node)
		elif node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids
