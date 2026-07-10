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

	var target: Node = find_target(
		inspector_gadget,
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

	var request: Dictionary = build_request(actor, target)
	announce_request(request)

	GoblinConsole.say("[QUACKTION] Asking blockers...")
	var blockers: Array = gather_blockers(request, hotbar_gadget)

	if not blockers.is_empty():
		for blocker in blockers:
			GoblinConsole.say(str("[QUACKTION] Blocked: ", blocker))

		return false

	GoblinConsole.say("[QUACKTION] No blockers")
	GoblinConsole.say("[QUACKTION] Asking participants...")
	var participants: Array = gather_participants(request, hotbar_gadget)

	if participants.is_empty():
		return false

	GoblinConsole.say("[QUACKTION] Approved. Please proceed.")

	return fulfill_request(request, hotbar_gadget)


func find_target(
	inspector_gadget,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null
):

	return inspector_gadget.peek(
		camera,
		exclude,
		aim_gadget
	)


func build_request(actor, target) -> Dictionary:

	var action_summary: Dictionary = IdentityGadget.describe_for_action(
		target,
		ItemBook.ACTION_INTERACT
	)

	return {
		"actor": actor,
		"target": target,
		"identity": action_summary,
		"action": ItemBook.ACTION_INTERACT,
		"definition_id": action_summary["definition_id"],
		"intents": action_summary["intents"],
	}


func announce_request(request: Dictionary):

	var identity: Dictionary = request["identity"]

	GoblinConsole.say(str(
		"[QUACKTION] Target found: ",
		identity["label"],
		" | definition=",
		request["definition_id"],
		" | content=",
		identity["content_key"]
	))


func gather_blockers(request: Dictionary, hotbar_gadget) -> Array:

	var blockers: Array = []
	var target: Node = request["target"]

	if (
		request["intents"].has(ItemBook.ACTION_EQUIP)
		or request["intents"].has(ItemBook.ACTION_PICKUP)
	):
		if hotbar_gadget == null:
			blockers.append("No HotbarGadget available")
		elif not hotbar_gadget.can_store_item(target):
			blockers.append(hotbar_gadget.get_store_blocker(target))

	return blockers


func gather_participants(request: Dictionary, hotbar_gadget) -> Array:

	var participants: Array = []
	var identity: Dictionary = request["identity"]
	var intents: Array = request["intents"]
	var target: Node = request["target"]

	if intents.is_empty():
		GoblinConsole.say(str(
			"[",
			identity["label"].to_upper(),
			"] I care, but I do not have a useful intent yet"
		))
		return participants

	GoblinConsole.say(str(
		"[",
		identity["label"].to_upper(),
		"] I care. For this interaction, I can ",
		intents
	))
	participants.append({
		"name": identity["label"],
		"role": "target_item",
		"intents": intents,
	})

	if hotbar_gadget != null and hotbar_gadget.can_store_item(target):
		GoblinConsole.say(str(
			"[HOTBAR GADGET] I care. I can store ",
			identity["label"]
		))
		participants.append({
			"name": "HotbarGadget",
			"role": "storage",
			"intents": [ItemBook.ACTION_EQUIP],
		})
	else:
		GoblinConsole.say("[QUACKTION] No system can fulfill this yet")

	return participants


func fulfill_request(request: Dictionary, hotbar_gadget) -> bool:

	var target: Node = request["target"]

	if hotbar_gadget != null and hotbar_gadget.equip_direct(target):
		GoblinConsole.say("[QUACKTION] Sequence complete")
		return true

	GoblinConsole.say("[QUACKTION] Sequence failed during fulfillment")
	return false


func is_within_interact_distance(target, camera: Camera3D) -> bool:

	if target == null or not (target is Node3D):
		return false

	return (
		camera.global_position.distance_to(target.global_position)
		<= max_interact_distance
	)
