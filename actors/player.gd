extends CharacterBody3D
class_name Player

const MOUSE_SENSITIVITY = 0.003

# ==================================================
# SETTINGS
# ==================================================

@export var move_speed = 4.19
@export var time_to_full_speed = 0.066
@export var time_to_stop = 0.15
@export var sprint_multiplier = 2
@export var air_speed = 6.0
@export var air_acceleration = 12.0
@export var standing_camera_height = 0.75
@export var crouched_camera_height = 0.35
@export var crouch_time = 0.15
@export var crouch_multiplier = 0.5
@export var jump_camera_dip := 0.1
@export var jump_camera_dip_time := 0.3
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var jump_camera_easing := "ease_out_cubic"
@export var landing_camera_dip := 0.2
@export var landing_camera_dip_time := 0.3
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var landing_camera_easing := "ease_out_cubic"
@export var jump_height = 2.25
@export var time_to_apex = 0.25
@export var time_to_fall = 0.42
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var jump_rise_easing := "ease_out_cubic"
@export_enum("linear", "auto", "ease_in_cubic", "ease_out_cubic", "ease_in_out_cubic", "ease_out_quint") var jump_fall_easing := "ease_in_cubic"

@export_group("Free Look")
@export var free_look_left_right_degrees := 25.0
@export var free_look_up_down_degrees := 25.0

@export_group("Hand Animation")
@export var hand_hold_time := 0.12
@export var hand_stow_time := 0.16
@export var hand_pickup_time := 0.1
@export var hand_reset_time := 0.14
@export var left_hand_hold_position := Vector3(-0.13, -0.23, -0.52)
@export var right_hand_hold_position := Vector3(0.13, -0.23, -0.52)
@export var left_hand_stow_position := Vector3(-0.08, -0.36, -0.32)
@export var right_hand_stow_position := Vector3(0.08, -0.36, -0.32)
@export var left_hand_pickup_position := Vector3(-0.08, -0.2, -0.82)
@export var right_hand_pickup_position := Vector3(0.08, -0.2, -0.82)
@export var scoop_hand_radius := 0.09
@export var scoop_hand_forward_radius := 0.12
@export var scoop_hand_cycles := 0.65
@export var melee_left_hand_grip_offset := Vector3(-0.08, 0.0, 0.0)
@export var melee_right_hand_grip_offset := Vector3(0.08, 0.0, 0.0)
@export_range(0.0, 40.0, 0.5) var melee_hand_follow_speed := 30.0

@export_group("Equipped View")
@export var equipped_preview_position := Vector3(0.0, -0.29, -0.6)
@export var equipped_preview_rotation_degrees := Vector3.ZERO
@export_range(0.05, 2.0, 0.05) var equipped_preview_scale := 0.58
@export var equipped_movement_offset := Vector3(0.12, 0.0, 0.08)
@export_range(0.0, 40.0, 0.5) var equipped_movement_follow_speed := 18.0
@export_range(0.01, 0.5, 0.01) var equipped_hand_movement_delay := 0.1
@export var equipped_use_charge_time := 2.0
@export var equipped_hip_charge_throw_multiplier := 1.35

# ==================================================
# STATE
# ==================================================

var pitch := 0.0
var gravity = ProjectSettings.get_setting(
	"physics/3d/default_gravity"
)
var is_grounded := false
var was_grounded := false
var is_crouching := false
var rise_gravity : float
var fall_gravity : float
var is_following_jump_arc := false
var jump_arc_timer := 0.0
var previous_jump_arc_height := 0.0
var camera_base_height := 0.75
var camera_dip_offset := 0.0
var camera_dip_timer := 0.0
var camera_dip_duration := 0.0
var camera_dip_amount := 0.0
var camera_dip_easing := EasingGadget.EASE_OUT_CUBIC
var left_hand_rest_position := Vector3.ZERO
var right_hand_rest_position := Vector3.ZERO
var hand_animation_tween: Tween
var pickup_hand_counter := 1
var is_stowing_held_item := false
var equipped_preview_root: Node3D
var equipped_position: Node3D
var equipped_light: OmniLight3D
var equipped_fog_volume: FogVolume
var equipped_fog_material: FogMaterial
var scoop_hand_timer := 0.0
var scoop_hand_duration := 0.16
var scoop_left_hand_base_position := Vector3.ZERO
var scoop_right_hand_base_position := Vector3.ZERO
var equipped_view_movement_offset := Vector3.ZERO
var equipped_hand_movement_offset := Vector3.ZERO
var is_charging_equipped_use := false
var equipped_use_charge_timer := 0.0
var has_reported_max_equipped_charge := false

# ==================================================
# ENGINE
# ==================================================

func _ready():

	CollisionGadget.configure_player(self)
	camera_base_height = $Camera3D.position.y
	remember_hand_rest_positions()
	ensure_equipped_position()
	ensure_equipped_preview_root()
	setup_movement_motor()
	setup_equipped_view_gadget()
	setup_free_look_gadget()
	$HotbarGadget.changed.connect(sync_equipped_view_from_gadget)
	sync_equipped_view_from_gadget()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	setup_fallback_movement_gravity()
	
func _input(event):

	if Input.is_action_just_pressed("ui_cancel"):

		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

		else:

			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return

	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_RIGHT
	):
		var free_look_gadget: FreeLookGadget = get_free_look_gadget()

		if event.pressed:
			if free_look_gadget != null:
				free_look_gadget.begin_for_current_tool()
		else:
			if free_look_gadget != null:
				free_look_gadget.end_and_commit()

	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_MIDDLE
		and event.pressed
	):
		$InspectorGadget.inspect(
			$Camera3D,
			[self],
			$AimGadget
		)

	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_LEFT
	):
		if not event.pressed:
			if is_charging_equipped_use:
				release_equipped_use_charge()
				return

			var hand_gadget = get_node_or_null("HandGadget")
			var wall_traversal_gadget = get_node_or_null("WallTraversalGadget")

			if wall_traversal_gadget != null:
				wall_traversal_gadget.end_wall_traversal()

			if hand_gadget != null and hand_gadget.is_holding():
				hand_gadget.release_held()
				sync_equipped_view_from_gadget()

			var melee_weapon_gadget = get_node_or_null("MeleeWeaponGadget")

			if melee_weapon_gadget != null:
				melee_weapon_gadget.end_primary()

			return

		var hand_gadget = get_node_or_null("HandGadget")
		
		if $HotbarGadget.is_hands_up_to_bat():
			if (
				hand_gadget != null
				and hand_gadget.try_activate_target(
					$InspectorGadget,
					$Camera3D,
					[self],
					$AimGadget
				)
			):
				$FocusGadget.clear_focus()
				return

			if (
				hand_gadget != null
				and hand_gadget.try_begin_grab(
					$InspectorGadget,
					$Camera3D,
					[self],
					$AimGadget
				)
			):
				animate_hands_to_hold_item()
				return

			var wall_traversal_gadget = get_node_or_null("WallTraversalGadget")

			if (
				wall_traversal_gadget != null
				and has_wall_traversal_glove()
				and wall_traversal_gadget.try_begin_wall_traversal(
					$Camera3D,
					[self],
					$AimGadget
				)
			):
				$FocusGadget.clear_focus()
				return

			return

		var melee_weapon_gadget = get_node_or_null("MeleeWeaponGadget")

		if (
			melee_weapon_gadget != null
			and melee_weapon_gadget.is_melee_weapon($HotbarGadget.get_up_to_bat_item())
		):
			melee_weapon_gadget.begin_primary(equipped_preview_root, $AimGadget)
			return

		begin_equipped_use_charge()

	if event is InputEventMouseButton and event.pressed:
		var hand_gadget = get_node_or_null("HandGadget")

		if hand_gadget != null and hand_gadget.is_holding():
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				hand_gadget.telescope(1.0)
				return

			if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				hand_gadget.telescope(-1.0)
				return

	if (
		event is InputEventMouseButton
		and event.button_index == MOUSE_BUTTON_WHEEL_DOWN
		and event.pressed
	):
		if not has_junk_gather_glove():
			GoblinConsole.say("[SCOOP] Equip a junk gather glove first")
			return

		var junk_scoop_gadget = get_node_or_null("JunkScoopGadget")

		if (
			junk_scoop_gadget != null
			and junk_scoop_gadget.begin_scoop(
				$InspectorGadget,
				$Camera3D,
				[self],
				$AimGadget
			)
		):
			$FocusGadget.clear_focus()
			start_scoop_hand_animation(junk_scoop_gadget.scroll_pull_window)
			return

	if (
		event is InputEventKey
		and event.pressed
		and not event.echo
	):
		handle_interaction_input(event)

	if event is InputEventMouseMotion:

		var free_look_gadget: FreeLookGadget = get_free_look_gadget()

		if (
			free_look_gadget != null
			and free_look_gadget.handle_mouse_motion(event.relative)
		):
			return

		rotate_y(
			-event.relative.x
			* MOUSE_SENSITIVITY
		)

		pitch -= (
			event.relative.y
			* MOUSE_SENSITIVITY
		)

		pitch = clamp(
			pitch,
			deg_to_rad(-89),
			deg_to_rad(89)
		)

		apply_camera_rotation()


func begin_free_aim_for_current_tool():

	var melee_weapon_gadget: MeleeWeaponGadget = (
		get_node_or_null("MeleeWeaponGadget") as MeleeWeaponGadget
	)

	if (
		melee_weapon_gadget != null
		and melee_weapon_gadget.is_melee_weapon($HotbarGadget.get_up_to_bat_item())
	):
		var marker: Node3D = get_equipped_preview_marker("RMB_Position")

		if marker == null:
			marker = get_equipped_preview_marker("RMB_position")

		if marker != null:
			$AimGadget.begin_free_aim_at_screen_position(
				get_viewport(),
				$Camera3D.unproject_position(marker.global_position)
			)
			return

		$AimGadget.begin_free_aim(
			get_viewport(),
			melee_weapon_gadget.rmb_cursor_start_offset
		)
		return

	$AimGadget.begin_free_aim(get_viewport())


func get_melee_strafe_intent() -> float:

	return get_movement_input_dir().x


func get_movement_input_dir() -> Vector2:

	var input_dir := Vector2.ZERO

	if Input.is_action_pressed("move_left"):
		input_dir.x -= 1.0

	if Input.is_action_pressed("move_right"):
		input_dir.x += 1.0

	if Input.is_action_pressed("move_forward"):
		input_dir.y -= 1.0

	if Input.is_action_pressed("move_backward"):
		input_dir.y += 1.0

	if input_dir.length() > 1.0:
		input_dir = input_dir.normalized()

	return input_dir


func get_equipped_preview_marker(marker_name: String) -> Node3D:

	if equipped_preview_root == null:
		return null

	return equipped_preview_root.find_child(marker_name, true, false) as Node3D


func begin_equipped_use_charge():

	if $HotbarGadget.is_hands_up_to_bat():
		return

	if $HotbarGadget.get_up_to_bat_item() == null:
		return

	is_charging_equipped_use = true
	equipped_use_charge_timer = 0.0
	has_reported_max_equipped_charge = false
	GoblinConsole.say("[CHARGE] Charging")


func update_equipped_use_charge(delta: float):

	if not is_charging_equipped_use:
		return

	if $HotbarGadget.is_hands_up_to_bat() or $HotbarGadget.get_up_to_bat_item() == null:
		cancel_equipped_use_charge()
		return

	equipped_use_charge_timer = minf(
		equipped_use_charge_timer + delta,
		equipped_use_charge_time
	)

	if (
		not has_reported_max_equipped_charge
		and equipped_use_charge_timer >= equipped_use_charge_time
	):
		has_reported_max_equipped_charge = true
		GoblinConsole.say("[CHARGE] Max Charged")


func release_equipped_use_charge():

	var charge_multiplier := get_equipped_use_charge_multiplier()
	var delivery_blend := get_equipped_delivery_blend()
	is_charging_equipped_use = false
	equipped_use_charge_timer = 0.0
	has_reported_max_equipped_charge = false

	$HotbarGadget.use_selected(
		$InspectorGadget,
		$Camera3D,
		[self],
		$AimGadget,
		get_equipped_launch_origin_from_gadget(),
		charge_multiplier,
		delivery_blend
	)


func cancel_equipped_use_charge(report_cancel := true):

	if not is_charging_equipped_use:
		return

	is_charging_equipped_use = false
	equipped_use_charge_timer = 0.0
	has_reported_max_equipped_charge = false

	if report_cancel:
		GoblinConsole.say("[CHARGE] Cancelled")


func get_equipped_use_charge_multiplier() -> float:

	if $AimGadget.is_free_aim:
		return 1.0

	var charge_ratio := 1.0

	if equipped_use_charge_time > 0.0:
		charge_ratio = clampf(
			equipped_use_charge_timer / equipped_use_charge_time,
			0.0,
			1.0
		)

	return lerpf(
		1.0,
		equipped_hip_charge_throw_multiplier,
		charge_ratio
	)


func get_equipped_delivery_blend() -> float:

	if equipped_use_charge_time <= 0.0:
		return 1.0

	return clampf(
		equipped_use_charge_timer / equipped_use_charge_time,
		0.0,
		1.0
	)


func has_wall_traversal_glove() -> bool:

	var gear_gadget = get_node_or_null("GearGadget")

	return (
		gear_gadget != null
		and gear_gadget.has_glove_tool("wall_traversal")
	)


func has_junk_gather_glove() -> bool:

	var gear_gadget = get_node_or_null("GearGadget")

	return (
		gear_gadget != null
		and gear_gadget.has_glove_tool("junk_scoop")
	)



func handle_interaction_input(event):

	match event.physical_keycode:

		KEY_1:
			cancel_equipped_use_charge()
			$HotbarGadget.select_slot(1)

		KEY_2:
			cancel_equipped_use_charge()
			$HotbarGadget.select_slot(2)

		KEY_3:
			cancel_equipped_use_charge()
			$HotbarGadget.select_slot(3)

		KEY_4:
			cancel_equipped_use_charge()
			$HotbarGadget.select_slot(4)

		KEY_5:
			cancel_equipped_use_charge()
			$HotbarGadget.select_slot(5)

		KEY_E:
			var hand_gadget = get_node_or_null("HandGadget")

			if (
				hand_gadget != null
				and hand_gadget.is_holding()
			):
				if is_stowing_held_item:
					return

				await animate_hands_to_stow_held_item()

				if not hand_gadget.activate_held($HotbarGadget):
					animate_hands_to_hold_item()
					return

				$FocusGadget.clear_focus()
				animate_hands_to_rest()
				return

			var gear_gadget = get_node_or_null("GearGadget")

			if (
				gear_gadget != null
				and gear_gadget.try_equip_looked_at(
					$InspectorGadget,
					$Camera3D,
					[self],
					$AimGadget
				)
			):
				$FocusGadget.clear_focus()
				return

			var quacktion_gadget = get_node_or_null("QuacktionGadget")

			if (
				quacktion_gadget != null
				and quacktion_gadget.request_interaction(
					self,
					$InspectorGadget,
					$Camera3D,
					[self],
					$AimGadget,
					$HotbarGadget
				)
			):
				$FocusGadget.clear_focus()
				animate_one_hand_pickup()
				return

			if $HotbarGadget.equip_looked_at(
				$InspectorGadget,
				$Camera3D,
				[self],
				$AimGadget
			):
				$FocusGadget.clear_focus()
				animate_one_hand_pickup()

		KEY_G:
			cancel_equipped_use_charge()
			$HotbarGadget.drop_up_to_bat($Camera3D)


func _physics_process(delta):

	was_grounded = is_grounded
	update_states()

	var hand_gadget = get_node_or_null("HandGadget")

	if hand_gadget != null:
		hand_gadget.update_hold(
			delta,
			$Camera3D,
			$AimGadget
		)

	var junk_scoop_gadget = get_node_or_null("JunkScoopGadget")

	if junk_scoop_gadget != null:
		junk_scoop_gadget.update_scoop(
			delta,
			$Camera3D,
			$HotbarGadget,
			[self],
			$AimGadget
		)

	update_scoop_hand_animation(delta)
	update_equipped_use_charge(delta)

	var melee_weapon_gadget = get_node_or_null("MeleeWeaponGadget")

	if melee_weapon_gadget != null:
		melee_weapon_gadget.update_melee(
			delta,
			$HotbarGadget,
			$AimGadget,
			$Camera3D,
			get_viewport(),
			equipped_preview_root,
			get_melee_strafe_intent()
		)

	var equipped_view_gadget: EquippedViewGadget = (
		get_node_or_null("EquippedViewGadget") as EquippedViewGadget
	)

	if equipped_view_gadget != null:
		equipped_view_gadget.tick(delta)
	else:
		update_equipped_view_movement_offset(delta)
		update_equipped_fog()
		update_equipped_item_hands(delta)

	var wall_traversal_gadget = get_node_or_null("WallTraversalGadget")

	if (
		wall_traversal_gadget != null
		and has_wall_traversal_glove()
		and hand_gadget != null
		and not hand_gadget.is_holding()
		and $HotbarGadget.is_hands_up_to_bat()
		and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
		and wall_traversal_gadget.try_begin_wall_traversal(
			$Camera3D,
			[self],
			$AimGadget
		)
	):
		$FocusGadget.clear_focus()

	if (
		wall_traversal_gadget != null
		and wall_traversal_gadget.update_wall_traversal(
			delta,
			self,
			$Camera3D
		)
	):
		is_following_jump_arc = false
		update_camera_base_height(delta)
		update_camera_dip(delta)
		update_free_look_camera_rotation_from_gadget()
		apply_camera_height()
		move_and_slide()
		handle_landing()
		return

	var movement_motor: MovementMotorGadget = (
		get_node_or_null("MovementMotorGadget") as MovementMotorGadget
	)

	if movement_motor != null:
		movement_motor.tick(
			delta,
			get_movement_input_dir(),
			Input.is_action_just_pressed("jump"),
			Input.is_action_pressed("crouch"),
			Input.is_action_pressed("sprint")
		)
	else:
		handle_gravity(delta)
		handle_movement(delta)
		handle_jump(delta)
		move_and_slide()
		handle_landing()

	update_camera_base_height(delta)
	update_camera_dip(delta)
	update_free_look_camera_rotation_from_gadget()
	apply_camera_height()


func setup_movement_motor():

	var movement_motor: MovementMotorGadget = (
		get_node_or_null("MovementMotorGadget") as MovementMotorGadget
	)

	if movement_motor == null:
		return

	movement_motor.move_speed = move_speed
	movement_motor.time_to_full_speed = time_to_full_speed
	movement_motor.time_to_stop = time_to_stop
	movement_motor.sprint_multiplier = sprint_multiplier
	movement_motor.air_speed = air_speed
	movement_motor.air_acceleration = air_acceleration
	movement_motor.crouch_multiplier = crouch_multiplier
	movement_motor.jump_height = jump_height
	movement_motor.time_to_apex = time_to_apex
	movement_motor.time_to_fall = time_to_fall
	movement_motor.jump_rise_easing = jump_rise_easing
	movement_motor.jump_fall_easing = jump_fall_easing
	movement_motor.setup(self, $Camera3D)


func setup_equipped_view_gadget():

	var equipped_view_gadget: EquippedViewGadget = (
		get_node_or_null("EquippedViewGadget") as EquippedViewGadget
	)

	if equipped_view_gadget == null:
		return

	equipped_view_gadget.setup(self)


func setup_free_look_gadget():

	var free_look_gadget: FreeLookGadget = get_free_look_gadget()

	if free_look_gadget == null:
		return

	free_look_gadget.left_right_degrees = free_look_left_right_degrees
	free_look_gadget.up_down_degrees = free_look_up_down_degrees
	free_look_gadget.setup(self, $Camera3D, $AimGadget)


func get_free_look_gadget() -> FreeLookGadget:

	return get_node_or_null("FreeLookGadget") as FreeLookGadget


func update_free_look_camera_rotation_from_gadget():

	var free_look_gadget: FreeLookGadget = get_free_look_gadget()

	if free_look_gadget != null:
		free_look_gadget.tick()
		return

	update_free_look_camera_rotation()


func get_up_to_bat_item():

	return $HotbarGadget.get_up_to_bat_item()


func sync_equipped_view_from_gadget():

	var equipped_view_gadget: EquippedViewGadget = (
		get_node_or_null("EquippedViewGadget") as EquippedViewGadget
	)

	if equipped_view_gadget != null:
		equipped_view_gadget.sync()
		return

	sync_equipped_view()


func get_equipped_launch_origin_from_gadget():

	var equipped_view_gadget: EquippedViewGadget = (
		get_node_or_null("EquippedViewGadget") as EquippedViewGadget
	)

	if equipped_view_gadget != null:
		return equipped_view_gadget.get_launch_origin()

	return get_equipped_launch_origin()


func setup_fallback_movement_gravity():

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


func start_jump_camera_dip():

	start_camera_dip(
		jump_camera_dip,
		jump_camera_dip_time,
		jump_camera_easing
	)


func start_landing_camera_dip():

	start_camera_dip(
		landing_camera_dip,
		landing_camera_dip_time,
		landing_camera_easing
	)


func update_camera_base_height(delta):

	var target_height = (
		standing_camera_height
	)

	if is_crouching:

		target_height = (
			crouched_camera_height
		)

	camera_base_height = move_toward(
		camera_base_height,
		target_height,
		abs(
			standing_camera_height
			- crouched_camera_height
		) / crouch_time * delta
	)


func update_camera_dip(delta):

	if camera_dip_timer <= 0.0:
		camera_dip_offset = 0.0
		return

	camera_dip_timer = maxf(camera_dip_timer - delta, 0.0)

	var progress = 1.0 - (
		camera_dip_timer / maxf(camera_dip_duration, 0.001)
	)
	var recovery = EasingGadget.apply(progress, camera_dip_easing)
	camera_dip_offset = -camera_dip_amount * (1.0 - recovery)


func apply_camera_height():

	$Camera3D.position.y = camera_base_height + camera_dip_offset


func start_camera_dip(amount: float, duration: float, easing := EasingGadget.EASE_OUT_CUBIC):

	camera_dip_amount = amount
	camera_dip_duration = maxf(duration, 0.001)
	camera_dip_easing = easing
	camera_dip_timer = camera_dip_duration


func update_free_look_camera_rotation():

	if $AimGadget.is_free_aim:
		var free_look_offset: Vector2 = (
			$AimGadget.get_free_cursor_offset_from_ghost_cursor(get_viewport())
		)
		apply_camera_rotation(free_look_offset)
		return

	apply_camera_rotation()


func commit_free_look_camera_rotation():

	if not $AimGadget.is_free_aim:
		return

	var committed_yaw: float = $Camera3D.rotation.y
	var committed_pitch: float = $Camera3D.rotation.x

	rotate_y(committed_yaw)
	pitch = clamp(
		committed_pitch,
		deg_to_rad(-89),
		deg_to_rad(89)
	)


func apply_camera_rotation(free_look_offset := Vector2.ZERO):

	$Camera3D.rotation.x = pitch - deg_to_rad(
		free_look_offset.y * free_look_up_down_degrees
	)
	$Camera3D.rotation.y = -deg_to_rad(
		free_look_offset.x * free_look_left_right_degrees
	)


# ==================================================
# HAND ANIMATION
# ==================================================

func remember_hand_rest_positions():

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()

	if left_hand != null:
		left_hand_rest_position = left_hand.position

	if right_hand != null:
		right_hand_rest_position = right_hand.position


func animate_hands_to_hold_item():

	if not has_hand_nodes():
		return

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()
	var tween = begin_hand_animation_tween()
	tween.parallel().tween_property(
		left_hand,
		"position",
		left_hand_hold_position,
		hand_hold_time
	)
	tween.parallel().tween_property(
		right_hand,
		"position",
		right_hand_hold_position,
		hand_hold_time
	)


func start_scoop_hand_animation(duration: float):

	if not has_hand_nodes():
		return

	scoop_hand_duration = maxf(duration, 0.05)
	scoop_hand_timer = scoop_hand_duration
	scoop_left_hand_base_position = get_default_left_hand_position()
	scoop_right_hand_base_position = get_default_right_hand_position()

	if hand_animation_tween != null and hand_animation_tween.is_valid():
		hand_animation_tween.kill()


func update_scoop_hand_animation(delta: float):

	if scoop_hand_timer <= 0.0:
		return

	scoop_hand_timer = maxf(scoop_hand_timer - delta, 0.0)

	var progress: float = 1.0 - (
		scoop_hand_timer / maxf(scoop_hand_duration, 0.001)
	)
	var fade: float = sin(progress * PI)
	var angle: float = progress * TAU * scoop_hand_cycles

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()

	if left_hand == null or right_hand == null:
		return

	left_hand.position = get_scoop_hand_position(
		scoop_left_hand_base_position,
		angle,
		fade
	)
	right_hand.position = get_scoop_hand_position(
		scoop_right_hand_base_position,
		angle + PI,
		fade
	)

	if scoop_hand_timer <= 0.0:
		left_hand.position = scoop_left_hand_base_position
		right_hand.position = scoop_right_hand_base_position


func get_scoop_hand_position(
	rest_position: Vector3,
	angle: float,
	fade: float
) -> Vector3:

	return rest_position + Vector3(
		sin(angle) * scoop_hand_radius * fade,
		0.0,
		cos(angle) * scoop_hand_forward_radius * fade
	)


func get_default_left_hand_position() -> Vector3:

	if $HotbarGadget.is_hands_up_to_bat():
		return left_hand_rest_position

	return left_hand_hold_position


func get_default_right_hand_position() -> Vector3:

	if $HotbarGadget.is_hands_up_to_bat():
		return right_hand_rest_position

	return right_hand_hold_position


func update_equipped_item_hands(delta: float):

	if not has_hand_nodes():
		return

	if scoop_hand_timer > 0.0:
		return

	if equipped_preview_root == null or not equipped_preview_root.visible:
		return

	var melee_weapon_gadget: MeleeWeaponGadget = (
		get_node_or_null("MeleeWeaponGadget") as MeleeWeaponGadget
	)
	var equipped: Node = $HotbarGadget.get_up_to_bat_item() as Node
	var is_melee_weapon := (
		melee_weapon_gadget != null
		and melee_weapon_gadget.is_melee_weapon(equipped)
	)

	if hand_animation_tween != null and hand_animation_tween.is_valid():
		hand_animation_tween.kill()

	var follow_t: float = 1.0

	if melee_hand_follow_speed > 0.0:
		follow_t = 1.0 - exp(-melee_hand_follow_speed * delta)

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()

	if left_hand == null or right_hand == null:
		return

	left_hand.position = left_hand.position.lerp(
		get_left_equipped_hand_grip_position(is_melee_weapon),
		follow_t
	)
	right_hand.position = right_hand.position.lerp(
		get_right_equipped_hand_grip_position(is_melee_weapon),
		follow_t
	)


func update_equipped_view_movement_offset(delta: float):

	var target_offset := Vector3.ZERO

	if equipped_preview_root != null and equipped_preview_root.visible:
		target_offset = get_equipped_view_target_offset()

	var follow_t := 1.0

	if equipped_movement_follow_speed > 0.0:
		follow_t = 1.0 - exp(-equipped_movement_follow_speed * delta)

	equipped_view_movement_offset = equipped_view_movement_offset.lerp(
		target_offset,
		follow_t
	)

	var hand_follow_t := 1.0

	if equipped_hand_movement_delay > 0.0:
		hand_follow_t = 1.0 - exp(-(1.0 / equipped_hand_movement_delay) * delta)

	equipped_hand_movement_offset = equipped_hand_movement_offset.lerp(
		equipped_view_movement_offset,
		hand_follow_t
	)

	apply_equipped_preview_socket()


func get_equipped_view_target_offset() -> Vector3:

	if $AimGadget.is_free_aim:
		var cursor_offset: Vector2 = $AimGadget.get_centered_screen_percent(
			get_viewport()
		)
		return Vector3(
			cursor_offset.x * equipped_movement_offset.x,
			0.0,
			cursor_offset.y * equipped_movement_offset.z
		)

	var input_dir := get_movement_input_dir()
	return Vector3(
		input_dir.x * equipped_movement_offset.x,
		0.0,
		input_dir.y * equipped_movement_offset.z
	)


func get_left_equipped_hand_grip_position(allow_melee_fallback: bool) -> Vector3:

	var left_marker: Node3D = get_equipped_preview_marker("LH_Position")
	var left_hand := get_left_hand_node()

	if left_marker != null and left_hand != null:
		return get_preview_marker_position_with_hand_delay(left_marker, left_hand)

	if allow_melee_fallback and left_hand != null:
		return get_equipped_preview_point_with_hand_delay(
			melee_left_hand_grip_offset,
			left_hand
		)

	return left_hand_hold_position + equipped_hand_movement_offset


func get_right_equipped_hand_grip_position(allow_melee_fallback: bool) -> Vector3:

	var right_marker: Node3D = get_equipped_preview_marker("RH_Position")
	var right_hand := get_right_hand_node()

	if right_marker != null and right_hand != null:
		return get_preview_marker_position_with_hand_delay(right_marker, right_hand)

	if allow_melee_fallback and right_hand != null:
		return get_equipped_preview_point_with_hand_delay(
			melee_right_hand_grip_offset,
			right_hand
		)

	return right_hand_hold_position + equipped_hand_movement_offset


func get_preview_marker_position_with_hand_delay(
	marker: Node3D,
	hand_node: Node3D
) -> Vector3:

	var delayed_global_position := (
		marker.global_position
		+ equipped_preview_root.global_transform.basis
		* (equipped_hand_movement_offset - equipped_view_movement_offset)
	)

	return get_global_point_in_hand_space(delayed_global_position, hand_node)


func get_equipped_preview_point_with_hand_delay(
	preview_point: Vector3,
	hand_node: Node3D
) -> Vector3:

	var delayed_global_position := (
		equipped_preview_root.to_global(preview_point)
		+ equipped_preview_root.global_transform.basis
		* (equipped_hand_movement_offset - equipped_view_movement_offset)
	)

	return get_global_point_in_hand_space(delayed_global_position, hand_node)


func get_global_point_in_hand_space(
	global_point: Vector3,
	hand_node: Node3D
) -> Vector3:

	var hand_parent := hand_node.get_parent() as Node3D

	if hand_parent == null:
		return global_point

	return hand_parent.to_local(global_point)


func sync_equipped_view():

	ensure_equipped_position()
	ensure_equipped_preview_root()
	ensure_equipped_light()
	ensure_equipped_fog()
	clear_equipped_preview()

	var equipped = $HotbarGadget.get_up_to_bat_item()

	if equipped == null:
		equipped_preview_root.visible = false
		equipped_light.visible = false
		equipped_fog_volume.visible = false
		equipped_view_movement_offset = Vector3.ZERO
		equipped_hand_movement_offset = Vector3.ZERO
		animate_hands_to_rest()
		return

	equipped_preview_root.visible = true
	copy_visuals_into_equipped_preview(equipped, equipped_preview_root)
	apply_equipped_preview_socket()
	sync_equipped_light(equipped)
	sync_equipped_fog(equipped)

	var melee_weapon_gadget = get_node_or_null("MeleeWeaponGadget")

	if (
		melee_weapon_gadget != null
		and melee_weapon_gadget.is_melee_weapon(equipped)
	):
		melee_weapon_gadget.reset_pose(equipped_preview_root)

	animate_hands_to_hold_item()


func ensure_equipped_position():

	if equipped_position != null and is_instance_valid(equipped_position):
		return

	if has_node("Camera3D/Equipped_Position"):
		equipped_position = $Camera3D/Equipped_Position
		return

	equipped_position = Node3D.new()
	equipped_position.name = "Equipped_Position"
	equipped_position.position = equipped_preview_position
	equipped_position.rotation_degrees = equipped_preview_rotation_degrees
	$Camera3D.add_child(equipped_position)


func apply_equipped_preview_socket():

	if equipped_preview_root == null:
		return

	ensure_equipped_position()

	if equipped_position == null:
		equipped_preview_root.position = equipped_preview_position + equipped_view_movement_offset
		equipped_preview_root.rotation_degrees = equipped_preview_rotation_degrees
	else:
		equipped_preview_root.position = equipped_position.position + equipped_view_movement_offset
		equipped_preview_root.rotation = equipped_position.rotation

	equipped_preview_root.scale = Vector3.ONE * equipped_preview_scale

	var anchor: Node3D = get_equipped_preview_marker("RMB_Position")

	if anchor == null:
		anchor = get_equipped_preview_marker("RMB_position")

	if anchor == null:
		return

	equipped_preview_root.position -= (
		equipped_preview_root.transform.basis * anchor.position
	)


func get_equipped_launch_origin():

	if equipped_preview_root == null or not equipped_preview_root.visible:
		return null

	var launch_marker: Node3D = get_equipped_preview_marker("Launch_Position")

	if launch_marker == null:
		launch_marker = get_equipped_preview_marker("RMB_Position")

	if launch_marker == null:
		launch_marker = get_equipped_preview_marker("RMB_position")

	if launch_marker != null:
		return launch_marker.global_position

	return equipped_preview_root.global_position


func ensure_equipped_preview_root():

	if equipped_preview_root != null and is_instance_valid(equipped_preview_root):
		return

	if has_node("Camera3D/EquippedPreview"):
		equipped_preview_root = $Camera3D/EquippedPreview
		return

	equipped_preview_root = Node3D.new()
	equipped_preview_root.name = "EquippedPreview"
	$Camera3D.add_child(equipped_preview_root)


func ensure_equipped_light():

	if equipped_light != null and is_instance_valid(equipped_light):
		return

	if has_node("Camera3D/EquippedLight"):
		equipped_light = $Camera3D/EquippedLight as OmniLight3D
		return

	equipped_light = OmniLight3D.new()
	equipped_light.name = "EquippedLight"
	equipped_light.position = Vector3(0.0, -0.16, -0.42)
	equipped_light.visible = false
	$Camera3D.add_child(equipped_light)


func ensure_equipped_fog():

	if (
		equipped_fog_volume != null
		and is_instance_valid(equipped_fog_volume)
		and equipped_fog_material != null
	):
		return

	if has_node("EquippedFogClearVolume"):
		equipped_fog_volume = $EquippedFogClearVolume as FogVolume
	else:
		equipped_fog_volume = FogVolume.new()
		equipped_fog_volume.name = "EquippedFogClearVolume"
		add_child(equipped_fog_volume)

	# 0 is Godot's ellipsoid/sphere fog shape in this project version.
	equipped_fog_volume.shape = 0
	equipped_fog_volume.visible = false

	equipped_fog_material = FogMaterial.new()
	equipped_fog_material.density = 0.0
	equipped_fog_volume.material = equipped_fog_material


func sync_equipped_light(equipped):

	ensure_equipped_light()

	var energy: float = float(get_meta_or(equipped, "held_light_energy", 0.0))

	if energy <= 0.0:
		equipped_light.visible = false
		return

	equipped_light.light_color = get_meta_or(
		equipped,
		"held_light_color",
		Color(0.455, 1.0, 1.0, 1.0)
	) as Color
	equipped_light.light_energy = energy
	equipped_light.omni_range = float(get_meta_or(equipped, "held_light_range", 9.0))
	equipped_light.omni_attenuation = float(get_meta_or(equipped, "held_light_attenuation", 1.0))
	equipped_light.light_volumetric_fog_energy = float(get_meta_or(
		equipped,
		"held_light_volumetric_fog_energy",
		0.0
	))
	equipped_light.visible = true


func sync_equipped_fog(equipped):

	ensure_equipped_fog()

	if not bool(get_meta_or(equipped, "held_fog_clear_enabled", false)):
		equipped_fog_volume.visible = false
		equipped_fog_material.density = 0.0
		return

	var radius: float = float(get_meta_or(equipped, "held_fog_clear_radius", 0.0))

	if radius <= 0.0:
		equipped_fog_volume.visible = false
		equipped_fog_material.density = 0.0
		return

	equipped_fog_volume.size = Vector3.ONE * radius
	equipped_fog_volume.visible = true
	equipped_fog_material.albedo = Color.BLACK
	equipped_fog_material.emission = Color.BLACK
	equipped_fog_material.edge_fade = float(get_meta_or(equipped, "held_fog_clear_edge_fade", 0.85))
	equipped_fog_material.density = -float(get_meta_or(equipped, "held_fog_clear_density", 0.08))
	update_equipped_fog()


func update_equipped_fog():

	if equipped_fog_volume == null or not is_instance_valid(equipped_fog_volume):
		return

	if not equipped_fog_volume.visible:
		return

	equipped_fog_volume.global_position = global_position + Vector3.UP * 0.5


func get_meta_or(node, key: String, fallback):

	if node != null and node.has_meta(key):
		return node.get_meta(key)

	return fallback


func clear_equipped_preview():

	if equipped_preview_root == null:
		return

	for child in equipped_preview_root.get_children():
		equipped_preview_root.remove_child(child)
		child.queue_free()


func copy_visuals_into_equipped_preview(source: Node, destination: Node3D):

	if source == null:
		return

	if source is MeshInstance3D:
		copy_visual_node(source, destination, Transform3D.IDENTITY)
		return

	for child in source.get_children():
		copy_visual_node(child, destination, Transform3D.IDENTITY)


func copy_visual_node(source: Node, destination: Node3D, parent_transform: Transform3D):

	if source is AnimationPlayer:
		var animation_player: AnimationPlayer = source.duplicate() as AnimationPlayer
		animation_player.root_node = NodePath("..")
		destination.add_child(animation_player)
		return

	var source_3d: Node3D = source as Node3D

	if source_3d != null and not source_3d.visible:
		return

	if source_3d != null and source.name in ["LH_Position", "RH_Position", "RMB_Position", "RMB_position"]:
		var marker: Node3D = Node3D.new()
		marker.name = source.name
		marker.transform = parent_transform * source_3d.transform
		destination.add_child(marker)
		return

	if source is MeshInstance3D:
		var preview_mesh := MeshInstance3D.new()
		preview_mesh.name = source.name
		preview_mesh.mesh = source.mesh
		preview_mesh.material_override = source.material_override
		preview_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		preview_mesh.transform = parent_transform * source.transform
		destination.add_child(preview_mesh)

	var next_transform: Transform3D = parent_transform

	if source is Node3D:
		next_transform = parent_transform * source.transform

	for child in source.get_children():
		copy_visual_node(child, destination, next_transform)


func animate_hands_to_stow_held_item():

	if not has_hand_nodes():
		return

	if is_stowing_held_item:
		return

	is_stowing_held_item = true
	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()
	var tween = begin_hand_animation_tween()
	tween.parallel().tween_property(
		left_hand,
		"position",
		left_hand_stow_position,
		hand_stow_time
	)
	tween.parallel().tween_property(
		right_hand,
		"position",
		right_hand_stow_position,
		hand_stow_time
	)

	var hand_gadget = get_node_or_null("HandGadget")

	if hand_gadget != null and hand_gadget.is_holding():
		tween.parallel().tween_property(
			hand_gadget,
			"hold_distance",
			hand_gadget.min_hold_distance,
			hand_stow_time
		)

	await tween.finished
	is_stowing_held_item = false


func animate_one_hand_pickup():

	if not has_hand_nodes():
		return

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()
	var hand := left_hand
	var pickup_position = left_hand_pickup_position
	var rest_position = left_hand_rest_position

	if pickup_hand_counter == 2:
		hand = right_hand
		pickup_position = right_hand_pickup_position
		rest_position = right_hand_rest_position

	pickup_hand_counter += 1

	if pickup_hand_counter > 2:
		pickup_hand_counter = 1

	var tween = begin_hand_animation_tween()
	left_hand.position = left_hand_rest_position
	right_hand.position = right_hand_rest_position
	tween.tween_property(
		hand,
		"position",
		pickup_position,
		hand_pickup_time
	)
	tween.tween_property(
		hand,
		"position",
		rest_position,
		hand_reset_time
	)


func animate_hands_to_rest():

	is_stowing_held_item = false

	if not has_hand_nodes():
		return

	var left_hand := get_left_hand_node()
	var right_hand := get_right_hand_node()
	var tween = begin_hand_animation_tween()
	tween.parallel().tween_property(
		left_hand,
		"position",
		left_hand_rest_position,
		hand_reset_time
	)
	tween.parallel().tween_property(
		right_hand,
		"position",
		right_hand_rest_position,
		hand_reset_time
	)


func begin_hand_animation_tween() -> Tween:

	if hand_animation_tween != null and hand_animation_tween.is_valid():
		hand_animation_tween.kill()

	hand_animation_tween = create_tween()
	hand_animation_tween.set_trans(Tween.TRANS_CUBIC)
	hand_animation_tween.set_ease(Tween.EASE_OUT)
	return hand_animation_tween


func get_left_hand_node() -> Node3D:

	if has_node("Camera3D/LeftHand"):
		return $Camera3D/LeftHand as Node3D

	if has_node("Camera3D/Equipped_Position/LeftHand"):
		return $Camera3D/Equipped_Position/LeftHand as Node3D

	return null


func get_right_hand_node() -> Node3D:

	if has_node("Camera3D/RightHand"):
		return $Camera3D/RightHand as Node3D

	if has_node("Camera3D/Equipped_Position/RightHand"):
		return $Camera3D/Equipped_Position/RightHand as Node3D

	return null


func has_hand_nodes() -> bool:

	return (
		get_left_hand_node() != null
		and get_right_hand_node() != null
	)


# ==================================================
# STATE
# ==================================================

func update_states():

	is_grounded = is_on_floor()

	is_crouching = Input.is_action_pressed("crouch")


func handle_landing():

	is_grounded = is_on_floor()

	if is_on_ceiling():
		is_following_jump_arc = false

	if is_grounded:
		is_following_jump_arc = false

	if is_grounded and not was_grounded:
		start_camera_dip(
			landing_camera_dip,
			landing_camera_dip_time,
			landing_camera_easing
		)

# ==================================================
# GROUND TECH
# ==================================================

func handle_gravity(delta):

	if is_grounded:
		return

	if is_following_jump_arc:
		update_jump_arc_velocity(delta)
		return

	if velocity.y > 0:

		velocity.y -= (
			rise_gravity
			* delta
		)

	else:

		velocity.y -= (
			fall_gravity
			* delta
		)

func handle_movement(delta):

	var input_dir := get_movement_input_dir()

	var direction: Vector3 = get_camera_relative_move_direction(input_dir)

	var current_speed = move_speed

	if is_crouching:
		current_speed *= crouch_multiplier

	if Input.is_action_pressed("sprint"):
		current_speed *= sprint_multiplier

	var acceleration = (
		current_speed
		/ time_to_full_speed
	)

	var deceleration = (
		current_speed
		/ time_to_stop
	)

	if is_grounded:

		var accel = acceleration

		if direction == Vector3.ZERO:
			accel = deceleration

		velocity.x = move_toward(
			velocity.x,
			direction.x * current_speed,
			accel * delta
		)

		velocity.z = move_toward(
			velocity.z,
			direction.z * current_speed,
			accel * delta
		)

	else:

		velocity.x = move_toward(
			velocity.x,
			direction.x * air_speed,
			air_acceleration * delta
		)

		velocity.z = move_toward(
			velocity.z,
			direction.z * air_speed,
			air_acceleration * delta
		)


func get_camera_relative_move_direction(input_dir: Vector2) -> Vector3:

	if input_dir == Vector2.ZERO:
		return Vector3.ZERO

	var camera_basis: Basis = $Camera3D.global_transform.basis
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


# ==================================================
# JUMP TECH
# ==================================================

func handle_jump(delta: float):

	if (
		Input.is_action_just_pressed("jump")
		and is_grounded
	):
		start_camera_dip(
			jump_camera_dip,
			jump_camera_dip_time,
			jump_camera_easing
		)
		begin_jump_arc(delta)


func begin_jump_arc(delta: float):

	is_following_jump_arc = true
	jump_arc_timer = maxf(delta, 0.001)
	previous_jump_arc_height = get_jump_rise_height(jump_arc_timer)
	velocity.y = previous_jump_arc_height / maxf(delta, 0.001)


func update_jump_arc_velocity(delta: float):

	jump_arc_timer += delta

	if jump_arc_timer <= time_to_apex:
		var current_height = get_jump_rise_height(jump_arc_timer)
		velocity.y = (
			current_height
			- previous_jump_arc_height
		) / maxf(delta, 0.001)
		previous_jump_arc_height = current_height
		return

	var fall_time = jump_arc_timer - time_to_apex

	if fall_time <= time_to_fall:
		var current_height = get_jump_fall_height(fall_time)
		velocity.y = (
			current_height
			- previous_jump_arc_height
		) / maxf(delta, 0.001)
		previous_jump_arc_height = current_height
		return

	is_following_jump_arc = false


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


# ==================================================
# SPRINT TECH
# ==================================================

# handle_slide()

# handle_long_jump()

# ==================================================
# SLIDE TECH
# ==================================================

# handle_big_jump()
