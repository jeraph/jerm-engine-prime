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

	GoblinConsole.say(IdentityGadget.format_identity(
		identity_node,
		"[INSPECTOR GADGET]"
	))

	return identity_node

func peek(camera: Camera3D, exclude := [], aim_gadget = null):

	var origin = get_aim_origin(camera, aim_gadget)
	var target = origin + get_aim_direction(camera, aim_gadget) * inspect_distance

	var query = PhysicsRayQueryParameters3D.create(
		origin,
		target
	)
	query.exclude = exclude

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
