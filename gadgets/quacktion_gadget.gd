extends Node
class_name QuacktionGadget

@export var max_interact_distance := 3.1

func request_interaction(
	actor,
	inspector_gadget,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	hotbar_gadget = null
) -> bool:

	GoblinConsole.say("[QUACKTION] Player pressed E")

	var target = inspector_gadget.peek(
		camera,
		exclude,
		aim_gadget
	)

	if target == null:
		GoblinConsole.say("[QUACKTION] No target found")
		return false

	if not is_within_interact_distance(target, camera):
		GoblinConsole.say(str(
			"[QUACKTION] ",
			IdentityGadget.get_label(target),
			" is out of reach"
		))
		return false

	var request := build_request(actor, target)
	var definition_id: String = request["definition_id"]
	var item_intents: Array = request["item_intents"]
	var identity: Dictionary = request["identity"]

	GoblinConsole.say(str(
		"[QUACKTION] Target found: ",
		identity["label"],
		" | definition=",
		definition_id,
		" | content=",
		identity["content_key"]
	))

	GoblinConsole.say("[QUACKTION] Asking blockers...")
	var blockers := gather_blockers(request, hotbar_gadget)

	if not blockers.is_empty():
		for blocker in blockers:
			GoblinConsole.say(str("[QUACKTION] Blocked: ", blocker))

		return false

	GoblinConsole.say("[QUACKTION] No blockers")
	GoblinConsole.say("[QUACKTION] Asking participants...")

	if item_intents.is_empty():
		GoblinConsole.say(str(
			"[",
			identity["label"].to_upper(),
			"] I care, but I do not have a useful intent yet"
		))
		return false

	GoblinConsole.say(str(
		"[",
		identity["label"].to_upper(),
		"] I care. My definition says I can ",
		item_intents
	))

	if hotbar_gadget != null and hotbar_gadget.can_store_item(target):
		GoblinConsole.say(str(
			"[HOTBAR GADGET] I care. I can store ",
			identity["label"]
		))
	else:
		GoblinConsole.say("[QUACKTION] No system can fulfill this yet")
		return false

	GoblinConsole.say("[QUACKTION] Approved. Please proceed.")

	if hotbar_gadget.equip_direct(target):
		GoblinConsole.say("[QUACKTION] Sequence complete")
		return true

	GoblinConsole.say("[QUACKTION] Sequence failed during fulfillment")
	return false


func build_request(actor, target) -> Dictionary:

	var identity: Dictionary = IdentityGadget.get_identity_packet(target)
	var definition_id: String = identity["definition_id"]

	return {
		"actor": actor,
		"target": target,
		"identity": identity,
		"action": ItemBook.ACTION_INTERACT,
		"definition_id": definition_id,
		"property_tags": identity["tags"],
		"reaction_tags": identity["reaction_tags"],
		"actions": identity["actions"],
		"item_intents": ItemBook.get_quacktion_intents(definition_id),
	}


func gather_blockers(request: Dictionary, hotbar_gadget) -> Array:

	var blockers := []
	var target = request["target"]

	if request["item_intents"].has(ItemBook.ACTION_EQUIP):
		if hotbar_gadget == null:
			blockers.append("No HotbarGadget available")
		elif not hotbar_gadget.can_store_item(target):
			blockers.append(hotbar_gadget.get_store_blocker(target))

	return blockers


func is_within_interact_distance(target, camera: Camera3D) -> bool:

	if target == null or not (target is Node3D):
		return false

	return (
		camera.global_position.distance_to(target.global_position)
		<= max_interact_distance
	)
