extends Node
class_name HandGadget

@export var min_hold_distance := 1.1
@export var max_interact_distance := 3
@export var hold_distance_scroll_step := 0.25
@export var grab_dead_zone_radius := 0.18
@export var free_aim_drag_sensitivity := 1.0
@export var follow_strength := 18.0
@export var follow_smoothing := 16.0
@export var max_hold_speed := 16.0
@export var held_linear_damp := 6.0
@export var held_angular_damp := 10.0
@export var drop_down_speed := 0.5
@export var release_throw_threshold := 1.25
@export var throw_velocity_multiplier := 1.0
@export var max_throw_speed := 13.0
@export var base_lob_speed := 11.0
@export var base_lob_up_boost := 3.0
@export var wheel_up_windup_step := 0.125
@export var min_wheel_throw_multiplier := 0.35
@export var max_wheel_throw_multiplier := 1.5
@export var max_wheel_throw_multiplier_from_min := 2.0
@export var max_windup_release_window := 0.5
@export var reorient_action := "crouch"
@export var reorient_duration := 1.0
@export var reorient_delay_ratio := 0.15
@export_range(1.0, 8.0, 0.1) var reorient_curve_power := 5.0
@export var reorient_vibration_strength := 0.035
@export var reorient_vibration_speed := 42.0

var held_body: RigidBody3D
var hold_distance := 2.5
var hold_anchor_position := Vector3.ZERO
var hold_start_ray_position := Vector3.ZERO
var placement_column: RayCast3D
var placement_column_anchor := Vector3.ZERO
var placement_column_start_screen := Vector2.ZERO
var was_using_free_aim := false
var hold_dead_zone_active := false
var previous_target_position := Vector3.ZERO
var carried_velocity := Vector3.ZERO
var previous_gravity_scale := 1.0
var previous_linear_damp := 0.0
var previous_angular_damp := 0.0
var reorient_timer := 0.0
var reorient_start_basis := Basis.IDENTITY
var reorient_target_basis := Basis.IDENTITY
var is_reorienting := false
var wheel_throw_windup := 0.0
var wheel_throw_started_from_min := false
var max_windup_timer := 0.0
var current_aim_direction := Vector3.FORWARD

func try_begin_grab(inspector_gadget, camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	if held_body != null:
		return true

	var target = inspector_gadget.peek(
		camera,
		exclude,
		aim_gadget
	)

	if not can_hold(target):
		return false

	held_body = target
	hold_distance = get_body_ray_distance(camera, held_body, aim_gadget)
	hold_anchor_position = held_body.global_position
	create_placement_column(camera)
	hold_start_ray_position = get_hold_position(camera, aim_gadget)
	hold_dead_zone_active = true

	previous_gravity_scale = held_body.gravity_scale
	previous_linear_damp = held_body.linear_damp
	previous_angular_damp = held_body.angular_damp

	held_body.freeze = false
	held_body.sleeping = false
	held_body.gravity_scale = 0.0
	held_body.linear_damp = held_linear_damp
	held_body.angular_damp = held_angular_damp
	held_body.angular_velocity = Vector3.ZERO
	reset_reorientation_state()
	reset_wheel_throw_windup()

	previous_target_position = hold_anchor_position
	carried_velocity = Vector3.ZERO

	GoblinConsole.say(str(
		"[HAND GADGET] Holding ",
		IdentityGadget.get_label(held_body),
		" | key=",
		IdentityGadget.get_key(held_body)
	))
	return true


func try_activate_target(inspector_gadget, camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	var target = inspector_gadget.peek(
		camera,
		exclude,
		aim_gadget
	)

	if not can_activate_with_hand(target):
		return false

	var receiver: Node = find_hand_activation_receiver(target)

	if receiver == null:
		return false

	if not receiver.hand_activate_target(target):
		return false

	GoblinConsole.say(str(
		"[HAND GADGET] Activated ",
		IdentityGadget.get_label(target)
	))
	return true


func update_hold(delta: float, camera: Camera3D, aim_gadget = null):

	if held_body == null:
		return

	if not is_instance_valid(held_body):
		held_body = null
		reset_reorientation_state()
		remove_placement_column()
		return

	var target_position = get_hold_position(camera, aim_gadget)
	current_aim_direction = get_aim_direction(camera, aim_gadget).normalized()

	if hold_dead_zone_active:
		if target_position.distance_to(hold_start_ray_position) <= grab_dead_zone_radius:
			target_position = hold_anchor_position
		else:
			hold_dead_zone_active = false

	carried_velocity = carried_velocity.lerp(
		(target_position - previous_target_position) / maxf(delta, 0.001),
		clampf(follow_smoothing * delta, 0.0, 1.0)
	)
	previous_target_position = target_position

	var desired_velocity = (
		target_position
		- held_body.global_position
	) * follow_strength

	if desired_velocity.length() > max_hold_speed:
		desired_velocity = desired_velocity.normalized() * max_hold_speed

	var blend = clampf(follow_smoothing * delta, 0.0, 1.0)
	held_body.linear_velocity = held_body.linear_velocity.lerp(
		desired_velocity,
		blend
	)
	update_reorientation(delta)
	update_wheel_throw_windup_timeout(delta)
	held_body.sleeping = false


func release_held():

	if held_body == null:
		return

	if is_instance_valid(held_body):
		GravityGadget.apply_world_gravity(held_body)
		held_body.linear_damp = previous_linear_damp
		held_body.angular_damp = previous_angular_damp
		held_body.linear_velocity = get_release_velocity()
		held_body.sleeping = false

		GoblinConsole.say(str(
			"[HAND GADGET] Dropped ",
			IdentityGadget.get_label(held_body)
		))

	held_body = null
	reset_reorientation_state()
	reset_wheel_throw_windup()
	remove_placement_column()


func activate_held(hotbar_gadget) -> bool:

	if held_body == null or not is_instance_valid(held_body):
		held_body = null
		remove_placement_column()
		return false

	var target = held_body

	if IdentityGadget.has_interaction(target, "equip"):
		held_body = null
		reset_reorientation_state()
		reset_wheel_throw_windup()
		remove_placement_column()
		restore_held_physics(target)
		return hotbar_gadget.equip_direct(target)

	if IdentityGadget.has_interaction(target, "collect"):
		GoblinConsole.say(str(
			"[HAND GADGET] Collected held ",
			IdentityGadget.get_label(target)
		))
		held_body = null
		reset_reorientation_state()
		reset_wheel_throw_windup()
		remove_placement_column()
		target.queue_free()
		return true

	GoblinConsole.say(str(
		"[HAND GADGET] ",
		IdentityGadget.get_label(target),
		" has no held E action yet"
	))
	return false


func is_holding() -> bool:

	return held_body != null


func is_reorient_modifier_pressed() -> bool:

	return (
		reorient_action != ""
		and InputMap.has_action(reorient_action)
		and Input.is_action_pressed(reorient_action)
	)


func get_focus_body():

	if held_body != null and is_instance_valid(held_body):
		return held_body

	return null


func is_busy() -> bool:

	return held_body != null


func can_hold(target) -> bool:

	return (
		target is RigidBody3D
		and is_instance_valid(target)
		and not target.is_queued_for_deletion()
		and target.is_inside_tree()
		and (
			IdentityGadget.has_interaction(target, "inspect")
			or IdentityGadget.can(target, ItemBook.ACTION_PICKUP)
		)
		and is_within_interact_distance(target)
	)


func can_activate_with_hand(target) -> bool:

	return (
		target is Node3D
		and is_instance_valid(target)
		and not target.is_queued_for_deletion()
		and target.is_inside_tree()
		and IdentityGadget.has_interaction(target, "button")
		and is_within_interact_distance(target)
		and find_hand_activation_receiver(target) != null
	)


func find_hand_activation_receiver(target) -> Node:

	var node: Node = target as Node

	while node != null:
		if node.has_method("hand_activate_target"):
			return node

		node = node.get_parent()

	return null


func is_within_interact_distance(target) -> bool:

	var parent = get_parent()

	if parent == null or not parent.has_node("Camera3D"):
		return true

	var camera = parent.get_node("Camera3D")

	return (
		camera.global_position.distance_to(target.global_position)
		<= max_interact_distance
	)


func get_hold_position(camera: Camera3D, aim_gadget = null) -> Vector3:

	var aim_direction = get_aim_direction(camera, aim_gadget)

	if aim_direction.length() <= 0.01:
		aim_direction = -camera.global_transform.basis.z

	aim_direction = aim_direction.normalized()

	if aim_gadget != null and aim_gadget.is_free_aim:
		return get_free_aim_hold_position(camera, aim_gadget)

	was_using_free_aim = false
	var target_position = camera.global_position + aim_direction * hold_distance

	return target_position


func get_free_aim_hold_position(camera: Camera3D, aim_gadget) -> Vector3:

	if not was_using_free_aim:
		begin_placement_column(camera, aim_gadget)

	var camera_right := camera.global_transform.basis.x.normalized()
	var cursor_delta := get_placement_column_cursor_delta(camera, aim_gadget)
	var viewport_size := camera.get_viewport().get_visible_rect().size
	var world_scale := get_screen_world_scale(camera, viewport_size)
	var horizontal_offset: float = cursor_delta.x * world_scale.x * free_aim_drag_sensitivity
	var vertical_offset: float = -cursor_delta.y * world_scale.y * free_aim_drag_sensitivity
	var target_position := (
		placement_column_anchor
		+ camera_right * horizontal_offset
		+ Vector3.UP * vertical_offset
	)

	update_placement_column(target_position)
	return placement_column.global_position


func create_placement_column(camera: Camera3D):

	remove_placement_column()

	placement_column = RayCast3D.new()
	placement_column.name = "HandPlacementColumn"
	placement_column.enabled = true
	placement_column.target_position = Vector3.DOWN * 40.0
	placement_column.collide_with_bodies = true
	placement_column.collide_with_areas = false

	var holder_parent = camera.get_tree().current_scene

	if holder_parent == null:
		holder_parent = camera.get_tree().root

	holder_parent.add_child(placement_column)
	update_placement_column(hold_anchor_position)


func begin_placement_column(camera: Camera3D, aim_gadget):

	was_using_free_aim = true

	if placement_column == null or not is_instance_valid(placement_column):
		create_placement_column(camera)

	if held_body != null and is_instance_valid(held_body):
		placement_column_anchor = held_body.global_position
	else:
		placement_column_anchor = hold_anchor_position

	placement_column_start_screen = get_aim_screen_position(camera, aim_gadget)
	update_placement_column(placement_column_anchor)


func update_placement_column(target_position: Vector3):

	if placement_column == null or not is_instance_valid(placement_column):
		return

	placement_column.global_position = target_position
	placement_column.global_basis = Basis.IDENTITY
	placement_column.target_position = Vector3.DOWN * 40.0
	placement_column.force_raycast_update()


func remove_placement_column():

	was_using_free_aim = false

	if placement_column != null and is_instance_valid(placement_column):
		placement_column.queue_free()

	placement_column = null


func get_placement_column_cursor_delta(camera: Camera3D, aim_gadget) -> Vector2:

	return get_aim_screen_position(camera, aim_gadget) - placement_column_start_screen


func get_aim_screen_position(camera: Camera3D, aim_gadget = null) -> Vector2:

	if aim_gadget != null:
		return aim_gadget.get_aim_screen_position(camera.get_viewport())

	return camera.get_viewport().get_visible_rect().size * 0.5


func get_screen_world_scale(camera: Camera3D, viewport_size: Vector2) -> Vector2:

	var safe_viewport_size := Vector2(
		maxf(viewport_size.x, 1.0),
		maxf(viewport_size.y, 1.0)
	)
	var half_height: float = tan(deg_to_rad(camera.fov) * 0.5) * hold_distance
	var half_width: float = half_height * safe_viewport_size.x / safe_viewport_size.y

	return Vector2(
		half_width * 2.0 / safe_viewport_size.x,
		half_height * 2.0 / safe_viewport_size.y
	)


func telescope(direction: float):

	if held_body == null:
		return

	update_wheel_throw_windup(direction)

	if was_using_free_aim and placement_column != null and is_instance_valid(placement_column):
		telescope_placement_column(direction)
		return

	hold_distance = clampf(
		hold_distance + direction * hold_distance_scroll_step,
		min_hold_distance,
		max_interact_distance
	)
	hold_dead_zone_active = false


func telescope_placement_column(direction: float):

	var camera := get_parent_camera()

	if camera == null:
		return

	var current_position := placement_column.global_position
	var player_position := camera.global_position
	var flat_from_player := Vector3(
		current_position.x - player_position.x,
		0.0,
		current_position.z - player_position.z
	)

	if flat_from_player.length() <= 0.001:
		flat_from_player = -camera.global_transform.basis.z
		flat_from_player.y = 0.0

	if flat_from_player.length() <= 0.001:
		return

	var flat_direction := flat_from_player.normalized()
	var current_distance: float = flat_from_player.length()
	var new_distance: float = clampf(
		current_distance + direction * hold_distance_scroll_step,
		min_hold_distance,
		max_interact_distance
	)
	var new_position := Vector3(
		player_position.x,
		current_position.y,
		player_position.z
	) + flat_direction * new_distance
	var column_delta := new_position - current_position

	placement_column_anchor += column_delta
	hold_anchor_position += column_delta
	hold_distance = new_distance
	hold_dead_zone_active = false
	update_placement_column(new_position)


func update_wheel_throw_windup(direction: float):

	if direction < 0.0:
		wheel_throw_windup = 0.0
		wheel_throw_started_from_min = false
		return

	if direction <= 0.0:
		return

	if wheel_throw_windup <= 0.0:
		wheel_throw_started_from_min = hold_distance <= min_hold_distance + 0.01

	wheel_throw_windup = clampf(
		wheel_throw_windup + wheel_up_windup_step,
		0.0,
		1.0
	)

	if is_equal_approx(wheel_throw_windup, 1.0):
		max_windup_timer = max_windup_release_window
		GoblinConsole.say(str(
			"[HAND GADGET] Throw windup max x",
			get_wheel_throw_multiplier()
		))


func reset_wheel_throw_windup():

	wheel_throw_windup = 0.0
	wheel_throw_started_from_min = false
	max_windup_timer = 0.0


func update_wheel_throw_windup_timeout(delta: float):

	if wheel_throw_windup < 1.0:
		return

	max_windup_timer = maxf(max_windup_timer - delta, 0.0)

	if max_windup_timer > 0.0:
		return

	GoblinConsole.say("[HAND GADGET] Throw windup reset")
	reset_wheel_throw_windup()


func get_wheel_throw_multiplier() -> float:

	var max_multiplier: float = max_wheel_throw_multiplier

	if wheel_throw_started_from_min:
		max_multiplier = max_wheel_throw_multiplier_from_min

	return lerpf(
		min_wheel_throw_multiplier,
		max_multiplier,
		wheel_throw_windup
	)


func get_parent_camera() -> Camera3D:

	var parent = get_parent()

	if parent == null or not parent.has_node("Camera3D"):
		return null

	return parent.get_node("Camera3D") as Camera3D


func get_body_ray_distance(camera: Camera3D, body: Node3D, aim_gadget = null) -> float:

	var ray_origin = get_aim_origin(camera, aim_gadget)
	var ray_direction = get_aim_direction(camera, aim_gadget)
	var projected_distance = (
		body.global_position
		- ray_origin
	).dot(ray_direction)

	return clampf(
		projected_distance,
		min_hold_distance,
		max_interact_distance
	)


func update_reorientation(delta: float):

	if held_body == null or not is_instance_valid(held_body):
		return

	if not is_reorient_modifier_pressed():
		is_reorienting = false
		reorient_timer = 0.0
		return

	if not is_reorienting:
		begin_reorientation()

	reorient_timer = minf(reorient_timer + delta, reorient_duration)

	var alpha = get_reorient_alpha()
	var target_basis = get_vibrating_reorient_basis(alpha)

	held_body.global_basis = reorient_start_basis.slerp(
		target_basis,
		alpha
	).orthonormalized()
	held_body.angular_velocity = Vector3.ZERO

	if alpha >= 1.0:
		held_body.global_basis = reorient_target_basis


func begin_reorientation():

	is_reorienting = true
	reorient_timer = 0.0
	reorient_start_basis = held_body.global_basis.orthonormalized()
	var held_yaw = get_player_facing_yaw(held_body)
	reorient_target_basis = Basis(Vector3.UP, held_yaw).orthonormalized()


func get_player_facing_yaw(body: Node3D) -> float:

	var camera := get_parent_camera()

	if camera == null:
		return get_body_yaw(body)

	var to_player := camera.global_position - body.global_position
	to_player.y = 0.0

	if to_player.length() <= 0.01:
		return get_body_yaw(body)

	to_player = to_player.normalized()
	return atan2(
		-to_player.x,
		-to_player.z
	)


func reset_reorientation_state():

	is_reorienting = false
	reorient_timer = 0.0
	reorient_start_basis = Basis.IDENTITY
	reorient_target_basis = Basis.IDENTITY


func get_reorient_alpha() -> float:

	return pow(get_reorient_progress(), reorient_curve_power)


func get_reorient_progress() -> float:

	var delayed_time = reorient_duration * reorient_delay_ratio

	if reorient_timer <= delayed_time:
		return 0.0

	return clampf(
		(reorient_timer - delayed_time)
		/ maxf(reorient_duration - delayed_time, 0.001),
		0.0,
		1.0
	)


func get_vibrating_reorient_basis(alpha: float) -> Basis:

	var fade = 1.0 - alpha
	var x_wobble = (
		sin(reorient_timer * reorient_vibration_speed)
		* reorient_vibration_strength
		* fade
	)
	var z_wobble = (
		cos(reorient_timer * reorient_vibration_speed * 0.77)
		* reorient_vibration_strength
		* fade
	)

	return reorient_target_basis.rotated(
		reorient_target_basis.x.normalized(),
		x_wobble
	).rotated(
		reorient_target_basis.z.normalized(),
		z_wobble
	).orthonormalized()


func get_body_yaw(body: Node3D) -> float:

	var forward = -body.global_transform.basis.z
	forward.y = 0.0

	if forward.length() <= 0.01:
		return 0.0

	forward = forward.normalized()
	return atan2(
		-forward.x,
		-forward.z
	)


func get_release_velocity() -> Vector3:

	if wheel_throw_windup > 0.0:
		return get_wheel_lob_velocity()

	var toss_velocity = carried_velocity * throw_velocity_multiplier

	if toss_velocity.length() > max_throw_speed:
		toss_velocity = toss_velocity.normalized() * max_throw_speed

	if toss_velocity.length() >= release_throw_threshold:
		return toss_velocity

	return Vector3.DOWN * drop_down_speed


func get_wheel_lob_velocity() -> Vector3:

	var direction := current_aim_direction

	if direction.length() <= 0.01:
		direction = Vector3.FORWARD

	direction = direction.normalized()
	var multiplier: float = get_wheel_throw_multiplier()
	var velocity: Vector3 = direction * base_lob_speed * multiplier
	velocity.y += base_lob_up_boost * multiplier

	return velocity


func restore_held_physics(target):

	if target is RigidBody3D:
		GravityGadget.apply_world_gravity(target)
		target.linear_damp = previous_linear_damp
		target.angular_damp = previous_angular_damp


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z
