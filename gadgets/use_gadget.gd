extends Node

class_name UseGadget


const USE_ACTION_THROW = ItemBook.ACTION_THROW
const USE_ACTION_PLACE = ItemBook.ACTION_PLACE
const USE_ACTION_USE = ItemBook.ACTION_USE


func use_active_item(
	hotbar_gadget,
	inspector_gadget,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null,
	fire_gadget = null
):

	if hotbar_gadget == null:
		GoblinConsole.say("[USE GADGET] No HotbarGadget available")
		return

	if hotbar_gadget.is_hands_up_to_bat():
		return

	var equipped = hotbar_gadget.get_active_item()

	if equipped == null:
		return

	var use_action: String = get_use_action(equipped)

	if use_action == "none":
		GoblinConsole.say(str(
			"[USE GADGET] ",
			IdentityGadget.get_label(equipped),
			" has no use action"
		))
		return

	GoblinConsole.say(str(
		"[USE] ",
		use_action,
		" ",
		IdentityGadget.format_brief(equipped)
	))

	if use_action == USE_ACTION_THROW and fire_gadget != null:
		fire_gadget.fire_item(
			equipped,
			camera,
			exclude,
			aim_gadget,
			launch_origin
		)
		return

	hotbar_gadget.use_selected(
		inspector_gadget,
		camera,
		exclude,
		aim_gadget,
		launch_origin
	)


func get_use_action(equipped) -> String:

	if IdentityGadget.is_mushroom_torch(equipped):
		return USE_ACTION_PLACE

	var definition_id: String = IdentityGadget.get_definition_id(equipped)
	var primary_action: String = ItemBook.get_primary_use_action(definition_id)

	if primary_action != "none":
		return primary_action

	if IdentityGadget.can(equipped, USE_ACTION_THROW):
		return USE_ACTION_THROW

	if IdentityGadget.can(equipped, USE_ACTION_PLACE):
		return USE_ACTION_PLACE

	if IdentityGadget.can(equipped, USE_ACTION_USE):
		return USE_ACTION_USE

	return "none"
