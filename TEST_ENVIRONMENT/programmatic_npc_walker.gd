@tool
extends CharacterBody3D

@export_group("Wander")
@export var auto_walk := true
@export var walk_speed := 0.5
@export var turn_smoothing := 1.0
@export var wander_radius := 3.5
@export var target_arrival_distance := 1.0
@export var pause_after_arrival := 0.35

@export_group("Physics")
@export var use_gravity := true
@export var floor_snap_distance := 0.25

@export_group("Body")
@export var hip_height := 0.66
@export var hip_bob_amount := 0.02
@export var hip_bob_speed := 1.0
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var hip_bob_easing := "auto"
@export var body_height := 0.65
@export var body_width := 0.45

@export_group("Feet")
@export var foot_spacing := 0.52
@export var foot_forward_offset := 0.0
@export var foot_stride_lead := 0.24
@export var hip_turn_step_bias := 0.3
@export var step_trigger_distance := 0.34
@export var step_duration := 0.52
@export var step_cadence_distance := 0.0
@export var step_cadence_min_time := 0.0
@export var step_cadence_max_time := 0.0
@export var forced_step_distance_multiplier := 0.0
@export_range(0.0, 1.0, 0.05) var forced_step_cadence_ratio := 0.0
@export var foot_ground_height := 0.01
@export var foot_lift_height := 0.11
@export var foot_width := 0.28
@export var foot_height := 0.08
@export var foot_length := 0.42
@export var foot_yaw_offset_degrees := 0.0
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var step_easing := "ease_in_out_cubic"
@export var foot_lift_template: AIAnimationTemplate = preload("res://profiles/animation/default_foot_lift_template.tres")

var rng := RandomNumberGenerator.new()
var home_position := Vector3.ZERO
var wander_target := Vector3.ZERO
var pause_timer := 0.0
var previous_global_position := Vector3.ZERO
var desired_planar_velocity := Vector3.ZERO
var planar_velocity := Vector3.ZERO
var last_move_direction := Vector3.FORWARD
var next_step_side := "left"
var step_cooldown := 0.0
var current_step_cadence_time := 0.0

var left_foot_planted := Vector3.ZERO
var right_foot_planted := Vector3.ZERO
var left_foot_forward := Vector3.FORWARD
var right_foot_forward := Vector3.FORWARD
var stepping_side := ""
var step_timer := 0.0
var step_from := Vector3.ZERO
var step_to := Vector3.ZERO
var step_from_forward := Vector3.FORWARD
var step_to_forward := Vector3.FORWARD
var hip_bob_timer := 0.0

@onready var hips := $Hips
@onready var body_mesh := $Hips/BodyMesh
@onready var left_foot := $LeftFoot
@onready var right_foot := $RightFoot
@onready var left_foot_mesh := $LeftFoot/FootMesh
@onready var right_foot_mesh := $RightFoot/FootMesh

func _ready():

	if Engine.is_editor_hint():
		return

	CollisionGadget.configure_player(self)
	floor_snap_length = floor_snap_distance
	rng.randomize()
	home_position = global_position
	previous_global_position = global_position
	choose_new_wander_target()
	initialize_body_parts()
	plant_both_feet()


func _physics_process(delta):

	if Engine.is_editor_hint():
		return

	desired_planar_velocity = Vector3.ZERO
	update_wander(delta)
	apply_physics(delta)
	update_planar_velocity(delta)
	update_hips(delta)
	update_feet(delta)


func initialize_body_parts():

	hips.position = Vector3.UP * hip_height
	body_mesh.scale = Vector3(body_width, body_height, body_width)
	left_foot_mesh.scale = Vector3(foot_width, foot_height, foot_length)
	right_foot_mesh.scale = Vector3(foot_width, foot_height, foot_length)


func update_wander(delta):

	if not auto_walk:
		return

	if pause_timer > 0.0:
		pause_timer = maxf(pause_timer - delta, 0.0)

		if stepping_side != "":
			finish_step_now()

		return

	var offset_to_target = wander_target - global_position
	offset_to_target.y = 0.0

	if offset_to_target.length() <= target_arrival_distance:
		pause_timer = pause_after_arrival
		choose_new_wander_target()
		return

	var move_direction = offset_to_target.normalized()
	last_move_direction = move_direction
	desired_planar_velocity = move_direction * walk_speed
	look_toward_flat(move_direction)


func apply_physics(delta):

	velocity.x = desired_planar_velocity.x
	velocity.z = desired_planar_velocity.z

	if use_gravity and not is_on_floor():
		velocity.y -= GravityGadget.get_world_gravity_acceleration() * delta
	elif velocity.y < 0.0:
		velocity.y = 0.0

	move_and_slide()


func choose_new_wander_target():

	var angle = rng.randf_range(0.0, TAU)
	var radius = rng.randf_range(wander_radius * 0.35, wander_radius)
	wander_target = home_position + Vector3(
		cos(angle) * radius,
		0.0,
		sin(angle) * radius
	)


func update_planar_velocity(delta):

	planar_velocity = (global_position - previous_global_position) / maxf(delta, 0.001)
	planar_velocity.y = 0.0

	if planar_velocity.length() > 0.02:
		last_move_direction = planar_velocity.normalized()

	previous_global_position = global_position


func update_hips(delta: float):

	var bob_offset = 0.0

	if planar_velocity.length() > 0.02:
		hip_bob_timer += delta * hip_bob_speed
		var raw_bob = (sin(hip_bob_timer * TAU) + 1.0) * 0.5
		var eased_bob = EasingGadget.apply(raw_bob, hip_bob_easing)
		bob_offset = (eased_bob - 0.5) * 2.0 * hip_bob_amount

	hips.position = Vector3.UP * (hip_height + bob_offset)


func plant_both_feet():

	left_foot_planted = get_ideal_foot_position("left")
	right_foot_planted = get_ideal_foot_position("right")
	left_foot_forward = get_current_foot_forward()
	right_foot_forward = left_foot_forward
	apply_planted_foot_positions()


func update_feet(delta):

	if planar_velocity.length() <= 0.02:
		if stepping_side != "":
			finish_step_now()

		step_cooldown = 0.0
		apply_planted_foot_positions()
		return

	step_cooldown = maxf(step_cooldown - delta, 0.0)

	if stepping_side != "":
		update_step(delta)
		apply_planted_foot_positions()
		return

	var side_to_step = get_side_that_needs_step(false)

	if side_to_step == "" and forced_step_distance_multiplier > 0.0:
		side_to_step = get_side_that_needs_step(true)

	if side_to_step != "":
		begin_step(side_to_step)

	apply_planted_foot_positions()


func get_side_that_needs_step(allow_forced_step := false) -> String:

	var left_distance = get_planar_distance(
		left_foot_planted,
		get_ideal_foot_position("left")
	)
	var right_distance = get_planar_distance(
		right_foot_planted,
		get_ideal_foot_position("right")
	)
	var trigger_distance = step_trigger_distance

	if allow_forced_step:
		trigger_distance *= forced_step_distance_multiplier
		if step_cooldown > current_step_cadence_time * forced_step_cadence_ratio:
			return ""
	elif step_cooldown > 0.0:
		return ""

	if next_step_side == "left" and left_distance > trigger_distance:
		return "left"

	if next_step_side == "right" and right_distance > trigger_distance:
		return "right"

	if left_distance > trigger_distance and right_distance > trigger_distance:
		return next_step_side

	return ""


func begin_step(side: String):

	stepping_side = side
	step_timer = 0.0
	step_from = get_planted_position(side)
	step_to = get_ideal_foot_position(side)
	step_from_forward = get_foot_forward(side)
	step_to_forward = get_current_foot_forward()


func update_step(delta):

	step_timer = minf(step_timer + delta, step_duration)
	var progress = step_timer / maxf(step_duration, 0.001)
	var eased_progress = EasingGadget.apply(progress, step_easing)
	var planted_position = step_from.lerp(step_to, eased_progress)
	var lift_progress = sin(progress * PI)

	if foot_lift_template != null:
		lift_progress = foot_lift_template.sample_channel_progress(
			progress,
			"y",
			lift_progress
		)

	planted_position.y = (
		foot_ground_height
		+ lift_progress * foot_lift_height
	)
	var planted_forward = step_from_forward.slerp(
		step_to_forward,
		eased_progress
	).normalized()

	set_planted_position(stepping_side, planted_position)
	set_foot_forward(stepping_side, planted_forward)

	if progress >= 1.0:
		finish_step_now()


func finish_step_now():

	if stepping_side == "":
		return

	set_planted_position(stepping_side, step_to)
	set_foot_forward(stepping_side, step_to_forward)
	next_step_side = get_opposite_side(stepping_side)
	current_step_cadence_time = get_step_cadence_time()
	step_cooldown = current_step_cadence_time
	stepping_side = ""
	step_timer = 0.0


func apply_planted_foot_positions():

	left_foot.global_position = left_foot_planted
	right_foot.global_position = right_foot_planted
	apply_foot_basis(left_foot, left_foot_forward)
	apply_foot_basis(right_foot, right_foot_forward)


func get_ideal_foot_position(side: String) -> Vector3:

	var side_sign = -1.0

	if side == "right":
		side_sign = 1.0

	var forward = get_hip_step_forward()
	var right = forward.cross(Vector3.UP).normalized()
	var position = get_hip_ground_center()

	position += right * side_sign * foot_spacing * 0.5
	position += forward * get_foot_stride_offset(side)
	position.y = foot_ground_height

	return position


func get_hip_ground_center() -> Vector3:

	var center = hips.global_position
	center.y = foot_ground_height
	return center


func get_hip_step_forward() -> Vector3:

	var hip_forward = -global_transform.basis.z
	hip_forward.y = 0.0

	if hip_forward.length() <= 0.01:
		hip_forward = get_current_foot_forward()

	hip_forward = hip_forward.normalized()

	if planar_velocity.length() <= 0.02:
		return hip_forward

	var move_forward = planar_velocity.normalized()
	return hip_forward.slerp(move_forward, 0.35).normalized()


func get_foot_stride_offset(side: String) -> float:

	var stride_offset = foot_forward_offset

	if planar_velocity.length() <= 0.02:
		return stride_offset

	if side == next_step_side:
		stride_offset += foot_stride_lead
		stride_offset += get_turn_step_bias(side)
	else:
		stride_offset -= foot_stride_lead

	return stride_offset


func get_turn_step_bias(side: String) -> float:

	var planted_offset = get_planted_position(side) - get_hip_ground_center()
	planted_offset.y = 0.0

	if planted_offset.length() <= 0.01:
		return 0.0

	var forward = get_hip_step_forward()
	var behind_hips = -planted_offset.normalized().dot(forward)
	return maxf(behind_hips, 0.0) * hip_turn_step_bias


func get_planted_position(side: String) -> Vector3:

	if side == "right":
		return right_foot_planted

	return left_foot_planted


func set_planted_position(side: String, position: Vector3):

	if stepping_side != side:
		position.y = foot_ground_height

	if side == "right":
		right_foot_planted = position
		return

	left_foot_planted = position


func get_current_foot_forward() -> Vector3:

	if planar_velocity.length() > 0.02:
		return planar_velocity.normalized()

	if last_move_direction.length() > 0.02:
		return last_move_direction.normalized()

	return -global_transform.basis.z.normalized()


func get_foot_forward(side: String) -> Vector3:

	if side == "right":
		return right_foot_forward

	return left_foot_forward


func set_foot_forward(side: String, forward: Vector3):

	forward.y = 0.0

	if forward.length() <= 0.01:
		forward = get_current_foot_forward()

	forward = forward.normalized()

	if side == "right":
		right_foot_forward = forward
		return

	left_foot_forward = forward


func apply_foot_basis(foot: Node3D, forward: Vector3):

	forward.y = 0.0

	if forward.length() <= 0.01:
		forward = -global_transform.basis.z

	foot.global_basis = Basis.looking_at(
		forward.normalized(),
		Vector3.UP
	).rotated(
		Vector3.UP,
		deg_to_rad(foot_yaw_offset_degrees)
	).orthonormalized()


func get_opposite_side(side: String) -> String:

	if side == "right":
		return "left"

	return "right"


func get_step_cadence_time() -> float:

	if step_cadence_distance <= 0.0:
		return 0.0

	var speed = planar_velocity.length()

	if speed <= 0.01:
		speed = walk_speed

	return clampf(
		step_cadence_distance / maxf(speed, 0.001),
		step_cadence_min_time,
		step_cadence_max_time
	)


func get_planar_distance(a: Vector3, b: Vector3) -> float:

	a.y = 0.0
	b.y = 0.0
	return a.distance_to(b)


func look_toward_flat(direction: Vector3):

	if direction.length() <= 0.01:
		return

	var target_basis = Basis.looking_at(direction.normalized(), Vector3.UP)
	global_basis = global_basis.slerp(
		target_basis,
		clampf(turn_smoothing, 0.0, 1.0)
	).orthonormalized()
