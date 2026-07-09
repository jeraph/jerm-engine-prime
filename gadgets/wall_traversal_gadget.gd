extends Node
class_name WallTraversalGadget

@export_group("Grab")
@export var max_grab_distance := 2.75
@export_range(0.0, 0.95, 0.05) var max_wall_up_dot := 0.35
@export var wall_hold_distance := 0.55
@export var wall_stick_strength := 18.0
@export var wall_stick_max_speed := 8.0

@export_group("Movement")
@export var wall_move_speed := 4.2
@export var wall_sprint_multiplier := 1.35
@export var wall_acceleration := 24.0
@export var wall_friction := 18.0

@export_group("Jump Release")
@export var release_dash_speed := 15.0
@export var release_up_boost := 10

var is_wall_traversing := false
var wall_point := Vector3.ZERO
var wall_normal := Vector3.ZERO


func try_begin_wall_traversal(camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	var hit: Dictionary = find_wall_hit(camera, exclude, aim_gadget)

	if hit.is_empty():
		return false

	wall_point = hit["position"] as Vector3
	wall_normal = (hit["normal"] as Vector3).normalized()
	is_wall_traversing = true
	GoblinConsole.say("[WALL TRAVERSAL] Grabbed wall")
	return true


func update_wall_traversal(
	delta: float,
	player: CharacterBody3D,
	camera: Camera3D
) -> bool:

	if not is_wall_traversing:
		return false

	if not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		end_wall_traversal()
		return false

	if Input.is_action_just_pressed("jump"):
		release_with_dash(player, camera)
		return true

	var desired_velocity: Vector3 = (
		get_wall_movement_direction(camera)
		* get_wall_speed()
	)
	var stick_velocity: Vector3 = get_wall_stick_velocity(player)
	var target_velocity: Vector3 = desired_velocity + stick_velocity
	var blend: float = clampf(wall_acceleration * delta, 0.0, 1.0)

	if desired_velocity.length() <= 0.01:
		blend = clampf(wall_friction * delta, 0.0, 1.0)

	player.velocity = player.velocity.lerp(target_velocity, blend)
	return true


func end_wall_traversal():

	if not is_wall_traversing:
		return

	is_wall_traversing = false
	GoblinConsole.say("[WALL TRAVERSAL] Released wall")


func release_with_dash(player: CharacterBody3D, camera: Camera3D):

	var dash_direction: Vector3 = -camera.global_transform.basis.z.normalized()
	player.velocity = dash_direction * release_dash_speed
	player.velocity.y += release_up_boost
	end_wall_traversal()
	GoblinConsole.say("[WALL TRAVERSAL] Wall dash")


func find_wall_hit(camera: Camera3D, exclude := [], aim_gadget = null) -> Dictionary:

	var origin: Vector3 = get_aim_origin(camera, aim_gadget)
	var direction: Vector3 = get_aim_direction(camera, aim_gadget)
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction * max_grab_distance
	)
	query.exclude = build_ignore_rids(exclude)
	query.collide_with_bodies = true
	query.collide_with_areas = false

	var hit: Dictionary = camera.get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		return {}

	var normal: Vector3 = (hit["normal"] as Vector3).normalized()

	if absf(normal.dot(Vector3.UP)) > max_wall_up_dot:
		return {}

	if not is_valid_wall_traversal_target(hit["collider"]):
		return {}

	return hit


func is_valid_wall_traversal_target(collider) -> bool:

	var identity_node: Node = IdentityGadget.find_identity_node(collider)
	var tags: Array = IdentityGadget.get_tags(identity_node)

	return (
		tags.has("wall")
		or tags.has("protowall")
	)


func get_wall_movement_direction(camera: Camera3D) -> Vector3:

	var forward_input := 0.0
	var sideways_input := 0.0
	var vertical_input := 0.0

	if Input.is_action_pressed("move_forward"):
		forward_input += 1.0

	if Input.is_action_pressed("move_backward"):
		forward_input -= 1.0

	if Input.is_action_pressed("move_left"):
		sideways_input -= 1.0

	if Input.is_action_pressed("move_right"):
		sideways_input += 1.0

	if Input.is_action_pressed("crouch"):
		vertical_input -= 1.0

	if (
		is_zero_approx(forward_input)
		and is_zero_approx(sideways_input)
		and is_zero_approx(vertical_input)
	):
		return Vector3.ZERO

	var camera_forward: Vector3 = -camera.global_transform.basis.z
	var camera_right: Vector3 = camera.global_transform.basis.x
	var wall_forward: Vector3 = camera_forward.slide(wall_normal).normalized()
	var wall_right: Vector3 = camera_right.slide(wall_normal).normalized()
	var direction: Vector3 = (
		wall_forward * forward_input
		+ wall_right * sideways_input
		+ Vector3.UP * vertical_input
	)

	if direction.length() <= 0.01:
		return Vector3.ZERO

	return direction.normalized()


func get_wall_speed() -> float:

	if Input.is_action_pressed("sprint"):
		return wall_move_speed * wall_sprint_multiplier

	return wall_move_speed


func get_wall_stick_velocity(player: CharacterBody3D) -> Vector3:

	var plane_distance: float = (
		player.global_position
		- wall_point
	).dot(wall_normal)
	var correction_speed: float = clampf(
		(wall_hold_distance - plane_distance) * wall_stick_strength,
		-wall_stick_max_speed,
		wall_stick_max_speed
	)

	return wall_normal * correction_speed


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z.normalized()


func build_ignore_rids(exclude := []) -> Array:

	var rids: Array = []

	for node in exclude:
		if node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids
