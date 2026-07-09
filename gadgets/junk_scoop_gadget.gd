extends Node
class_name JunkScoopGadget

@export var scoop_radius := 0.85
@export var scoop_cast_distance := 30.0
@export var pull_target_distance := 0.65
@export var pull_strength := 28.0
@export var initial_pull_speed := 4.0
@export var pull_acceleration := 85.0
@export var max_pull_speed := 22.0
@export var collect_distance := 0.75
@export_range(1, 64, 1) var max_scooped_items := 12
@export var scroll_pull_window := 0.16
@export var show_scoop_visual := true

var active_items: Array[RigidBody3D] = []
var pull_timer := 0.0
var current_pull_speed := 0.0
var current_scoop_center := Vector3.ZERO
var scoop_visual: MeshInstance3D


func begin_scoop(_inspector_gadget, camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	var scoop_center: Vector3 = get_scoop_center(camera, exclude, aim_gadget)

	pull_timer = scroll_pull_window
	current_scoop_center = scoop_center
	current_pull_speed = maxf(current_pull_speed, initial_pull_speed)
	add_scoopables_near(scoop_center, camera, exclude)
	update_scoop_visual(current_scoop_center)

	if active_items.is_empty():
		GoblinConsole.say("[SCOOP] No junk/currency in scoop area")
		return true

	GoblinConsole.say(str(
		"[SCOOP] Pulling ",
		active_items.size(),
		" item(s)"
	))
	return true


func update_scoop(delta: float, camera: Camera3D, hotbar_gadget, exclude := [], aim_gadget = null):

	pull_timer = maxf(pull_timer - delta, 0.0)

	if pull_timer <= 0.0:
		hide_scoop_visual()
		return

	current_scoop_center = get_scoop_center(camera, exclude, aim_gadget)
	update_scoop_visual(current_scoop_center)
	add_scoopables_near(current_scoop_center, camera, exclude)

	if active_items.is_empty():
		return

	current_pull_speed = minf(
		current_pull_speed + pull_acceleration * delta,
		max_pull_speed
	)

	var pull_target: Vector3 = (
		camera.global_position
		+ -camera.global_transform.basis.z.normalized() * pull_target_distance
	)

	for index in range(active_items.size() - 1, -1, -1):
		var item: RigidBody3D = active_items[index]

		if not is_instance_valid(item) or item.is_queued_for_deletion():
			active_items.remove_at(index)
			continue

		if item.global_position.distance_to(pull_target) <= collect_distance:
			active_items.remove_at(index)
			hotbar_gadget.collect(item)
			continue

		pull_item_toward(item, pull_target, delta)


func add_scoopables_near(center: Vector3, camera: Camera3D, exclude := []):

	if active_items.size() >= max_scooped_items:
		return

	var nearby_items: Array[RigidBody3D] = find_scoopables_near(center, camera, exclude)

	for item in nearby_items:
		if active_items.size() >= max_scooped_items:
			return

		if not active_items.has(item):
			active_items.append(item)


func pull_item_toward(item: RigidBody3D, pull_target: Vector3, delta: float):

	item.freeze = false
	item.sleeping = false

	var desired_velocity: Vector3 = (
		pull_target
		- item.global_position
	) * pull_strength

	if desired_velocity.length() > current_pull_speed:
		desired_velocity = desired_velocity.normalized() * current_pull_speed

	item.linear_velocity = item.linear_velocity.lerp(
		desired_velocity,
		clampf(delta * 12.0, 0.0, 1.0)
	)


func get_scoop_center(camera: Camera3D, exclude := [], aim_gadget = null) -> Vector3:

	var origin: Vector3 = get_aim_origin(camera, aim_gadget)
	var direction: Vector3 = get_aim_direction(camera, aim_gadget)
	var cast_distance: float = get_interaction_range()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction * cast_distance
	)
	query.exclude = build_ignore_rids(exclude)
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		return origin + direction * cast_distance

	return hit["position"] as Vector3


func find_scoopables_near(center: Vector3, camera: Camera3D, exclude := []) -> Array[RigidBody3D]:

	var shape: SphereShape3D = SphereShape3D.new()
	shape.radius = scoop_radius

	var query: PhysicsShapeQueryParameters3D = PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.transform = Transform3D(Basis.IDENTITY, center)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	query.exclude = build_ignore_rids(exclude)

	var hits: Array = camera.get_world_3d().direct_space_state.intersect_shape(
		query,
		max_scooped_items
	)
	var scoopable_items: Array[RigidBody3D] = []

	for hit in hits:
		var node: Node = IdentityGadget.find_identity_node(hit["collider"])

		if is_scoopable(node) and node is RigidBody3D and not scoopable_items.has(node as RigidBody3D):
			scoopable_items.append(node as RigidBody3D)

	return scoopable_items


func get_interaction_range() -> float:

	var parent: Node = get_parent()

	if parent != null:
		var hand_gadget: Node = parent.get_node_or_null("HandGadget")

		if hand_gadget != null and hand_gadget.get("max_interact_distance") != null:
			return float(hand_gadget.get("max_interact_distance"))

		var hotbar_gadget: Node = parent.get_node_or_null("HotbarGadget")

		if hotbar_gadget != null and hotbar_gadget.get("max_interact_distance") != null:
			return float(hotbar_gadget.get("max_interact_distance"))

	return scoop_cast_distance


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z.normalized()


func update_scoop_visual(center: Vector3):

	if not show_scoop_visual:
		hide_scoop_visual()
		return

	if scoop_visual == null or not is_instance_valid(scoop_visual):
		scoop_visual = MeshInstance3D.new()
		scoop_visual.name = "JunkScoopVisual"
		scoop_visual.mesh = build_scoop_visual_mesh()
		scoop_visual.material_override = build_scoop_visual_material()

		var visual_parent: Node = get_tree().current_scene

		if visual_parent == null:
			visual_parent = get_tree().root

		visual_parent.add_child(scoop_visual)

	scoop_visual.global_position = center
	scoop_visual.scale = Vector3.ONE * scoop_radius
	scoop_visual.visible = true


func hide_scoop_visual():

	if scoop_visual != null and is_instance_valid(scoop_visual):
		scoop_visual.visible = false


func build_scoop_visual_mesh() -> SphereMesh:

	var mesh: SphereMesh = SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	return mesh


func build_scoop_visual_material() -> StandardMaterial3D:

	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.78, 0.18, 0.18)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func build_ignore_rids(exclude := []) -> Array:

	var rids: Array = []

	for node in exclude:
		if node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids


func is_scoopable(node) -> bool:

	return (
		node != null
		and is_instance_valid(node)
		and IdentityGadget.has_interaction(node, "collect")
		and (
			IdentityGadget.get_tags(node).has("junk")
			or IdentityGadget.get_tags(node).has("currency")
		)
	)
