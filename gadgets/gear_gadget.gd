extends Node
class_name GearGadget

@export var max_gear_pickup_distance := 3.1

var glove_item: Node
var glove_items_by_key := {}


func try_equip_looked_at(inspector_gadget, camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	var target = inspector_gadget.inspect(
		camera,
		exclude,
		aim_gadget
	)

	if target == null:
		return false

	if not is_gear_item(target):
		return false

	if not is_within_gear_pickup_distance(target, camera):
		GoblinConsole.say(str(
			"[GEAR GADGET] ",
			IdentityGadget.get_label(target),
			" is out of reach"
		))
		return true

	if get_gear_slot(target) == "glove":
		equip_glove(target)
		return true

	return false


func equip_glove(target):

	var tool_key := get_tool_key(target)

	if tool_key == "":
		tool_key = IdentityGadget.get_key(target)

	if (
		glove_items_by_key.has(tool_key)
		and is_instance_valid(glove_items_by_key[tool_key])
	):
		GoblinConsole.say(str(
			"[GEAR GADGET] Glove tool already equipped | ",
			tool_key
		))
		return

	glove_item = target
	glove_items_by_key[tool_key] = target

	var parent: Node = target.get_parent()

	if parent != null:
		parent.remove_child(target)

	GoblinConsole.say(str(
		"[GEAR GADGET] Equipped Glove | ",
		IdentityGadget.get_label(target),
		" | key=",
		IdentityGadget.get_key(target)
	))


func has_glove() -> bool:

	if glove_item != null and is_instance_valid(glove_item):
		return true

	for item in glove_items_by_key.values():
		if is_instance_valid(item):
			return true

	return false


func has_glove_tool(tool_key: String) -> bool:

	if glove_items_by_key.has(tool_key) and is_instance_valid(glove_items_by_key[tool_key]):
		return true

	for item in glove_items_by_key.values():
		if not is_instance_valid(item):
			continue

		if get_tool_key(item) == tool_key:
			return true

		var unlocks: Array = IdentityGadget.get_meta_or(item, "unlocks", [])

		if unlocks.has(tool_key):
			return true

	return false


func is_gear_item(target) -> bool:

	return (
		IdentityGadget.has_interaction(target, "equip")
		and get_gear_slot(target) != ""
	)


func get_gear_slot(target) -> String:

	return str(IdentityGadget.get_meta_or(target, "gear_slot", ""))


func get_tool_key(target) -> String:

	return str(IdentityGadget.get_meta_or(target, "tool", IdentityGadget.get_key(target)))


func is_within_gear_pickup_distance(target, camera: Camera3D) -> bool:

	if not (target is Node3D):
		return true

	return (
		camera.global_position.distance_to(target.global_position)
		<= max_gear_pickup_distance
	)
