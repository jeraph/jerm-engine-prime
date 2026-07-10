extends Node

class_name FireGadget

const ADMIN_PROJECTILE_SCENE = preload("res://actors/projectiles/admin_projectile.tscn")


func fire_item(
	item,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	# FireGadget turns an item recipe into world motion. Bombs, shrapnel,
	# pebbles, enemy spit, and future nonsense can all ask this same little
	# launcher to send something outward.
	if item == null:
		return

	if get_meta_or(item, "delivery", "") == BombTemplateBook.DELIVERY_HITSCAN:
		perform_hitscan(item, camera, exclude, aim_gadget, launch_origin)
		return

	var spread_count: int = int(get_meta_or(item, "projectile_spread_count", 1))
	var spread_degrees: float = float(get_meta_or(item, "projectile_spread_degrees", 0.0))
	var origin: Vector3 = get_launch_origin(camera, aim_gadget, launch_origin)
	var base_direction: Vector3 = get_launch_direction_to_crosshair(
		item,
		camera,
		aim_gadget,
		origin
	)

	for index in spread_count:
		var direction: Vector3 = get_spread_direction(
			base_direction,
			index,
			spread_count,
			spread_degrees
		)
		spawn_projectile(
			item,
			camera,
			exclude,
			direction,
			origin,
			charge_multiplier,
			delivery_blend
		)


func spawn_projectile(
	item,
	camera: Camera3D,
	exclude := [],
	direction := Vector3.ZERO,
	origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	var projectile = ADMIN_PROJECTILE_SCENE.instantiate()
	var projectile_parent = camera.get_tree().current_scene

	if projectile_parent == null:
		projectile_parent = camera.get_tree().root

	projectile_parent.add_child(projectile)
	DeliveryGadget.launch(
		projectile,
		item,
		camera,
		exclude,
		direction,
		origin,
		charge_multiplier,
		delivery_blend
	)


func perform_hitscan(
	item,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null
):

	var range: float = float(get_meta_or(item, "projectile_range", 80.0))
	var start_position: Vector3 = get_launch_origin(camera, aim_gadget, launch_origin)
	var end_position: Vector3 = get_aim_origin(camera, aim_gadget) + get_aim_direction(camera, aim_gadget) * range
	var query := PhysicsRayQueryParameters3D.create(
		start_position,
		end_position
	)
	query.exclude = build_ignore_rids(exclude)
	query.collide_with_bodies = true
	query.collide_with_areas = true

	var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		GoblinConsole.say(str(
			"[FIRE] ",
			IdentityGadget.format_brief(item),
			" snapped through empty air"
		))
		return

	ImpactGadget.resolve_hitscan_hit(item, hit, camera.get_tree())


func get_spread_direction(
	base_direction: Vector3,
	index: int,
	count: int,
	degrees: float
) -> Vector3:

	if count <= 1 or degrees == 0.0:
		return base_direction

	var middle: float = (count - 1) / 2.0
	var step: float = deg_to_rad(degrees) / maxf(count - 1, 1.0)
	var yaw: float = (index - middle) * step

	return Basis(Vector3.UP, yaw) * base_direction


func get_launch_origin(camera: Camera3D, aim_gadget = null, launch_origin = null) -> Vector3:

	if launch_origin is Vector3:
		return launch_origin

	return get_aim_origin(camera, aim_gadget)


func get_launch_direction_to_crosshair(
	item,
	camera: Camera3D,
	aim_gadget,
	launch_origin: Vector3
) -> Vector3:

	var range: float = float(get_meta_or(item, "projectile_range", 80.0))
	var aim_target: Vector3 = (
		get_aim_origin(camera, aim_gadget)
		+ get_aim_direction(camera, aim_gadget) * range
	)
	var direction: Vector3 = aim_target - launch_origin

	if direction.length() <= 0.01:
		return get_aim_direction(camera, aim_gadget)

	return direction.normalized()


func build_ignore_rids(exclude := []) -> Array:

	var rids := []

	for node in exclude:
		if node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z


func get_meta_or(node, key: String, fallback):

	if node != null and node.has_meta(key):
		return node.get_meta(key)

	return fallback
