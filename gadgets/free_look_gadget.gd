extends Node
class_name FreeLookGadget

@export var left_right_degrees := 25.0
@export var up_down_degrees := 25.0

var player: Player
var camera: Camera3D
var aim_gadget: AimGadget


func setup(owner_player: Player, owner_camera: Camera3D, owner_aim_gadget: AimGadget):

	player = owner_player
	camera = owner_camera
	aim_gadget = owner_aim_gadget


func begin_for_current_tool():

	if player == null or camera == null or aim_gadget == null:
		return

	var melee_weapon_gadget: MeleeWeaponGadget = (
		player.get_node_or_null("MeleeWeaponGadget") as MeleeWeaponGadget
	)

	if (
		melee_weapon_gadget != null
		and melee_weapon_gadget.is_melee_weapon(player.get_up_to_bat_item())
	):
		var marker: Node3D = player.get_equipped_preview_marker("RMB_Position")

		if marker == null:
			marker = player.get_equipped_preview_marker("RMB_position")

		if marker != null:
			aim_gadget.begin_free_aim_at_screen_position(
				player.get_viewport(),
				camera.unproject_position(marker.global_position)
			)
			return

		aim_gadget.begin_free_aim(
			player.get_viewport(),
			melee_weapon_gadget.rmb_cursor_start_offset
		)
		return

	aim_gadget.begin_free_aim(player.get_viewport())


func end_and_commit():

	commit_camera_rotation()

	if aim_gadget != null:
		aim_gadget.end_free_aim()

	apply_camera_rotation()


func handle_mouse_motion(relative: Vector2) -> bool:

	if (
		aim_gadget == null
		or player == null
		or not aim_gadget.is_free_aim
	):
		return false

	aim_gadget.move_free_aim(
		relative,
		player.get_viewport()
	)
	return true


func tick():

	if aim_gadget == null or player == null:
		return

	if aim_gadget.is_free_aim:
		var free_look_offset: Vector2 = (
			aim_gadget.get_free_cursor_offset_from_ghost_cursor(
				player.get_viewport()
			)
		)
		apply_camera_rotation(free_look_offset)
		return

	apply_camera_rotation()


func commit_camera_rotation():

	if (
		aim_gadget == null
		or camera == null
		or player == null
		or not aim_gadget.is_free_aim
	):
		return

	var committed_yaw: float = camera.rotation.y
	var committed_pitch: float = camera.rotation.x

	player.rotate_y(committed_yaw)
	player.pitch = clamp(
		committed_pitch,
		deg_to_rad(-89),
		deg_to_rad(89)
	)


func apply_camera_rotation(free_look_offset := Vector2.ZERO):

	if player == null or camera == null:
		return

	camera.rotation.x = player.pitch - deg_to_rad(
		free_look_offset.y * up_down_degrees
	)
	camera.rotation.y = -deg_to_rad(
		free_look_offset.x * left_right_degrees
	)
