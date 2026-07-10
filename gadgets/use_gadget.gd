extends Node

class_name UseGadget


func use_active_item(
	hotbar_gadget,
	inspector_gadget,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null
):

	if hotbar_gadget == null:
		GoblinConsole.say("[USE GADGET] No HotbarGadget available")
		return

	if hotbar_gadget.is_hands_up_to_bat():
		return

	if hotbar_gadget.get_up_to_bat_item() == null:
		return

	hotbar_gadget.use_selected(
		inspector_gadget,
		camera,
		exclude,
		aim_gadget,
		launch_origin
	)
