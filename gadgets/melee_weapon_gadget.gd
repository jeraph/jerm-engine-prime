extends Node
class_name MeleeWeaponGadget

const STATE_HIP = "Hip"
const STATE_FREE_LOOK = "FreeLook"
const STATE_CHARGING = "Charging"
const STATE_CHARGED = "Charged"
const STATE_RELEASED = "Released"

@export var animation_player_name := "AnimationPlayer"
@export var charged_state_delay := 0.35
@export var released_state_delay := 0.25

var current_state := STATE_HIP
var lmb_is_down := false
var state_timer := 0.0


func begin_primary(preview_root: Node3D, _aim_gadget = null):

	if lmb_is_down:
		return

	lmb_is_down = true
	state_timer = 0.0
	play_state(preview_root, STATE_CHARGING)


func end_primary():

	if not lmb_is_down:
		return

	lmb_is_down = false
	state_timer = 0.0


func update_melee(
	delta: float,
	hotbar_gadget,
	aim_gadget,
	_camera: Camera3D,
	_viewport: Viewport,
	preview_root: Node3D,
	_strafe_intent: float = 0.0
):

	if preview_root == null:
		return

	var equipped: Node = hotbar_gadget.get_up_to_bat_item() as Node

	if not is_melee_weapon(equipped):
		reset_runtime_state()
		return

	state_timer += delta

	if lmb_is_down:
		if (
			current_state == STATE_CHARGING
			and state_timer >= charged_state_delay
		):
			play_state(preview_root, STATE_CHARGED)
		return

	if current_state == STATE_CHARGING or current_state == STATE_CHARGED:
		play_state(preview_root, STATE_RELEASED)
		state_timer = 0.0
		return

	if (
		current_state == STATE_RELEASED
		and state_timer >= released_state_delay
	):
		play_resting_state(preview_root, aim_gadget)
		return

	if current_state != STATE_RELEASED:
		play_resting_state(preview_root, aim_gadget)


func play_resting_state(preview_root: Node3D, aim_gadget):

	if aim_gadget != null and aim_gadget.is_free_aim:
		play_state(preview_root, STATE_FREE_LOOK)
		return

	play_state(preview_root, STATE_HIP)


func play_state(preview_root: Node3D, next_state: String):

	if current_state == next_state:
		return

	current_state = next_state
	state_timer = 0.0

	var animation_player: AnimationPlayer = get_animation_player(preview_root)

	if animation_player == null:
		return

	if animation_player.has_animation(next_state):
		animation_player.play(next_state)


func get_animation_player(preview_root: Node3D) -> AnimationPlayer:

	if preview_root == null:
		return null

	return preview_root.get_node_or_null(animation_player_name) as AnimationPlayer


func reset_pose(preview_root: Node3D):

	reset_runtime_state()
	current_state = ""
	play_state(preview_root, STATE_HIP)


func reset_runtime_state():

	lmb_is_down = false
	state_timer = 0.0
	current_state = STATE_HIP


func is_melee_weapon(equipped) -> bool:

	return (
		equipped != null
		and equipped.has_meta("tool")
		and equipped.get_meta("tool") == "melee_weapon"
	)
