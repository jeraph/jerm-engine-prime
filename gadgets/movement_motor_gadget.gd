extends Node
class_name MovementMotorGadget

@export var move_speed = 4.19
@export var time_to_full_speed = 0.066
@export var time_to_stop = 0.15
@export var sprint_multiplier = 2.0
@export var air_speed = 6.0
@export var air_acceleration = 12.0
@export var crouch_multiplier = 0.5
@export var jump_height = 2.25
@export var time_to_apex = 0.25
@export var time_to_fall = 0.42
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var jump_rise_easing := "ease_out_cubic"
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var jump_fall_easing := "ease_in_cubic"

var player: Player
var camera: Camera3D
var is_grounded := false
var was_grounded := false
var is_crouching := false
var is_following_jump_arc := false
var jump_arc_timer := 0.0
var previous_jump_arc_height := 0.0
var rise_gravity: float
var fall_gravity: float


func setup(owner_player: Player, owner_camera: Camera3D):

	player = owner_player
	camera = owner_camera
	recalculate_gravity()


func recalculate_gravity():

	rise_gravity = (
		2.0 * jump_height
	) / (
		time_to_apex
		* time_to_apex
	)

	fall_gravity = (
		2.0 * jump_height
	) / (
		time_to_fall
		* time_to_fall
	)


func tick(
	delta: float,
	input_dir: Vector2,
	jump_pressed: bool,
	crouch_pressed: bool,
	sprint_pressed: bool
):

	if player == null or camera == null:
		return

	was_grounded = is_grounded
	is_grounded = player.is_on_floor()
	is_crouching = crouch_pressed

	handle_gravity(delta)
	handle_movement(delta, input_dir, sprint_pressed)
	handle_jump(delta, jump_pressed)

	player.move_and_slide()
	handle_landing()
	sync_player_state()


func sync_player_state():

	if player == null:
		return

	player.was_grounded = was_grounded
	player.is_grounded = is_grounded
	player.is_crouching = is_crouching
	player.is_following_jump_arc = is_following_jump_arc


func handle_gravity(delta: float):

	if is_grounded:
		return

	if is_following_jump_arc:
		update_jump_arc_velocity(delta)
		return

	if player.velocity.y > 0:
		player.velocity.y -= rise_gravity * delta
	else:
		player.velocity.y -= fall_gravity * delta


func handle_movement(delta: float, input_dir: Vector2, sprint_pressed: bool):

	var direction: Vector3 = get_camera_relative_move_direction(input_dir)
	var current_speed = move_speed

	if is_crouching:
		current_speed *= crouch_multiplier

	if sprint_pressed:
		current_speed *= sprint_multiplier

	var acceleration = current_speed / time_to_full_speed
	var deceleration = current_speed / time_to_stop

	if is_grounded:
		var accel = acceleration

		if direction == Vector3.ZERO:
			accel = deceleration

		player.velocity.x = move_toward(
			player.velocity.x,
			direction.x * current_speed,
			accel * delta
		)
		player.velocity.z = move_toward(
			player.velocity.z,
			direction.z * current_speed,
			accel * delta
		)
	else:
		player.velocity.x = move_toward(
			player.velocity.x,
			direction.x * air_speed,
			air_acceleration * delta
		)
		player.velocity.z = move_toward(
			player.velocity.z,
			direction.z * air_speed,
			air_acceleration * delta
		)


func handle_jump(delta: float, jump_pressed: bool):

	if jump_pressed and is_grounded:
		if player.has_method("start_jump_camera_dip"):
			player.start_jump_camera_dip()

		begin_jump_arc(delta)


func begin_jump_arc(delta: float):

	is_following_jump_arc = true
	jump_arc_timer = maxf(delta, 0.001)
	previous_jump_arc_height = get_jump_rise_height(jump_arc_timer)
	player.velocity.y = previous_jump_arc_height / maxf(delta, 0.001)


func update_jump_arc_velocity(delta: float):

	jump_arc_timer += delta

	if jump_arc_timer <= time_to_apex:
		var current_height = get_jump_rise_height(jump_arc_timer)
		player.velocity.y = (
			current_height
			- previous_jump_arc_height
		) / maxf(delta, 0.001)
		previous_jump_arc_height = current_height
		return

	var fall_time = jump_arc_timer - time_to_apex

	if fall_time <= time_to_fall:
		var current_height = get_jump_fall_height(fall_time)
		player.velocity.y = (
			current_height
			- previous_jump_arc_height
		) / maxf(delta, 0.001)
		previous_jump_arc_height = current_height
		return

	is_following_jump_arc = false


func handle_landing():

	is_grounded = player.is_on_floor()

	if player.is_on_ceiling():
		is_following_jump_arc = false

	if is_grounded:
		is_following_jump_arc = false

	if is_grounded and not was_grounded:
		if player.has_method("start_landing_camera_dip"):
			player.start_landing_camera_dip()

	sync_player_state()


func get_camera_relative_move_direction(input_dir: Vector2) -> Vector3:

	if input_dir == Vector2.ZERO:
		return Vector3.ZERO

	var camera_basis: Basis = camera.global_transform.basis
	var camera_right: Vector3 = camera_basis.x
	var camera_forward: Vector3 = -camera_basis.z

	camera_right.y = 0.0
	camera_forward.y = 0.0
	camera_right = camera_right.normalized()
	camera_forward = camera_forward.normalized()

	return (
		camera_right * input_dir.x
		+ camera_forward * -input_dir.y
	).normalized()


func get_jump_rise_height(time: float) -> float:

	var progress = time / maxf(time_to_apex, 0.001)
	return jump_height * EasingGadget.apply(
		progress,
		jump_rise_easing
	)


func get_jump_fall_height(time: float) -> float:

	var progress = time / maxf(time_to_fall, 0.001)
	return jump_height * (
		1.0
		- EasingGadget.apply(progress, jump_fall_easing)
	)
