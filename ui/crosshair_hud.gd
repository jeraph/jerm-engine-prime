@tool
extends Control

@export var dot_size := 4.0:
	set(value):
		dot_size = maxf(value, 1.0)
		update_crosshair()

@export var dot_color := Color(1.0, 1.0, 1.0, 0.9):
	set(value):
		dot_color = value
		update_crosshair()

@export var ghost_dot_size := 6.0:
	set(value):
		ghost_dot_size = maxf(value, 1.0)
		update_crosshair()

@export var ghost_dot_color := Color(1.0, 1.0, 1.0, 0.28):
	set(value):
		ghost_dot_color = value
		update_crosshair()

func _ready():

	update_crosshair()


func _process(_delta):

	update_crosshair_position()


func update_crosshair():

	if (
		not is_inside_tree()
		or not has_node("Center/Dot")
	):
		return

	var dot = $Center/Dot
	dot.custom_minimum_size = Vector2(
		dot_size,
		dot_size
	)
	dot.size = Vector2(
		dot_size,
		dot_size
	)
	dot.color = dot_color

	if has_node("GhostCenter/GhostDot"):
		var ghost_dot = $GhostCenter/GhostDot
		ghost_dot.custom_minimum_size = Vector2(
			ghost_dot_size,
			ghost_dot_size
		)
		ghost_dot.size = Vector2(
			ghost_dot_size,
			ghost_dot_size
		)
		ghost_dot.color = ghost_dot_color


func update_crosshair_position():

	if (
		not is_inside_tree()
		or not has_node("Center")
	):
		return

	var aim_gadget = get_aim_gadget()
	var center = $Center
	var ghost_center = get_node_or_null("GhostCenter")

	if aim_gadget == null or not aim_gadget.is_free_aim:
		center.set_anchors_preset(Control.PRESET_FULL_RECT)
		center.offset_left = 0.0
		center.offset_top = 0.0
		center.offset_right = 0.0
		center.offset_bottom = 0.0

		if ghost_center != null:
			ghost_center.visible = false

		return

	if ghost_center != null:
		ghost_center.visible = aim_gadget.show_ghost_cursor

	var aim_position = aim_gadget.get_aim_screen_position(get_viewport())
	center.set_anchors_preset(Control.PRESET_TOP_LEFT)
	center.position = aim_position - Vector2(dot_size, dot_size) * 0.5
	center.size = Vector2(dot_size, dot_size)


func get_aim_gadget():

	var current_scene = get_tree().current_scene

	if current_scene == null:
		return null

	return current_scene.find_child("AimGadget", true, false)
