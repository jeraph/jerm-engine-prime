extends Node

signal changed

const SLOT_COUNT = 5
const DROP_DISTANCE = 2.5
const ADMIN_PROJECTILE_SCENE = preload("res://actors/projectiles/admin_projectile.tscn")
const ADMIN_EXPLOSION_SCENE = preload("res://actors/projectiles/admin_explosion.tscn")
const MUSHROOM_TORCH_SCENE = preload("res://actors/toys/mushroom_torch.tscn")

@export var max_interact_distance := 3.1

var up_to_bat_slot := -1
var slots := []

func _ready():

	ensure_slots()

func select_slot(slot_number: int):

	ensure_slots()

	var requested_slot = clampi(
		slot_number - 1,
		0,
		SLOT_COUNT - 1
	)

	if requested_slot == up_to_bat_slot:
		send_up_to_bat_back_on_bench()
		return

	up_to_bat_slot = requested_slot

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Slot ",
		up_to_bat_slot + 1,
		" is UpToBat"
	))
	changed.emit()

func send_up_to_bat_back_on_bench():

	if up_to_bat_slot == -1:
		GoblinConsole.say(str(
			"[HOTBAR GADGET] Hands already UpToBat"
		))
		return

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Slot ",
		up_to_bat_slot + 1,
		" is OnBench"
	))

	up_to_bat_slot = -1
	changed.emit()

func equip_looked_at(inspector_gadget, camera: Camera3D, exclude := [], aim_gadget = null) -> bool:

	ensure_slots()

	var target = inspector_gadget.inspect(
		camera,
		exclude,
		aim_gadget
	)

	if target == null:
		GoblinConsole.say("[HOTBAR GADGET] Nothing to equip")
		return false

	if not is_within_interact_distance(target, camera):
		GoblinConsole.say(str(
			"[HOTBAR GADGET] ",
			IdentityGadget.get_label(target),
			" is out of reach"
		))
		return false

	if IdentityGadget.has_interaction(target, "collect"):
		collect(target)
		return true

	if not IdentityGadget.has_interaction(target, "equip"):
		GoblinConsole.say(str(
			"[HOTBAR GADGET] Cannot pick up ",
			IdentityGadget.get_label(target)
		))
		return false

	return equip_direct(target)


func equip_direct(target) -> bool:

	ensure_slots()

	if target == null:
		return false

	if not IdentityGadget.has_interaction(target, "equip"):
		return false

	if get_meta_or(target, "tool", "") == "mushroom_torch":
		return equip_mushroom_torch(target)

	var empty_slot = find_first_empty_slot()

	if empty_slot == -1:
		GoblinConsole.say("[HOTBAR GADGET] No empty slots")
		return false

	slots[empty_slot] = target
	pick_up(target)

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Equipped slot ",
		empty_slot + 1,
		" | OID ",
		IdentityGadget.get_object_id(target),
		" | ",
		IdentityGadget.get_label(target),
		" | key=",
		IdentityGadget.get_key(target)
	))
	changed.emit()
	return true


func can_store_item(target) -> bool:

	ensure_slots()

	if target == null:
		return false

	if not IdentityGadget.has_interaction(target, "equip"):
		return false

	return find_first_empty_slot() != -1


func get_store_blocker(target) -> String:

	if target == null:
		return "No item was offered to HotbarGadget"

	if not IdentityGadget.has_interaction(target, "equip"):
		return str(
			IdentityGadget.get_label(target),
			" does not support equip"
		)

	if find_first_empty_slot() == -1:
		return "HotbarGadget has no empty slots"

	return "HotbarGadget has no blocker"


func drop_up_to_bat(camera: Camera3D):

	ensure_slots()

	if up_to_bat_slot == -1:
		GoblinConsole.say("[HOTBAR GADGET] Nothing UpToBat to drop")
		return

	var equipped = slots[up_to_bat_slot]

	if equipped == null:
		GoblinConsole.say("[HOTBAR GADGET] UpToBat slot is empty")
		up_to_bat_slot = -1
		changed.emit()
		return

	var drop_parent = camera.get_tree().current_scene

	if drop_parent == null:
		drop_parent = camera.get_tree().root

	drop_parent.add_child(equipped)

	equipped.global_position = (
		camera.global_position
		+ -camera.global_transform.basis.z
		* DROP_DISTANCE
	)
	wake_item_up(equipped)

	slots[up_to_bat_slot] = null

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Dropped slot ",
		up_to_bat_slot + 1,
		" | ",
		IdentityGadget.get_label(equipped),
		" | key=",
		IdentityGadget.get_key(equipped)
	))

	up_to_bat_slot = -1
	changed.emit()

func use_selected(
	inspector_gadget,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	ensure_slots()

	if up_to_bat_slot == -1:
		return

	var equipped = slots[up_to_bat_slot]

	if equipped == null:
		return

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Use slot ",
		up_to_bat_slot + 1,
		" | OID ",
		IdentityGadget.get_object_id(equipped),
		" | ",
		IdentityGadget.get_label(equipped),
		" | key=",
		IdentityGadget.get_key(equipped)
	))

	if get_meta_or(equipped, "tool", "") == "mushroom_torch":
		place_mushroom_torch(equipped, camera, exclude, aim_gadget)
		return

	shoot_equipped_item(
		equipped,
		camera,
		exclude,
		aim_gadget,
		launch_origin,
		charge_multiplier,
		delivery_blend
	)


func get_up_to_bat_item():

	ensure_slots()

	if up_to_bat_slot == -1:
		return null

	return slots[up_to_bat_slot]

func find_first_empty_slot():

	ensure_slots()

	for index in SLOT_COUNT:

		if slots[index] == null:
			return index

	return -1

func pick_up(target):

	put_item_to_sleep(target)

	var parent = target.get_parent()

	if parent != null:
		parent.remove_child(target)

func collect(target):

	var gold_value = get_meta_or(target, "gold_value", 0)

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Collected ",
		IdentityGadget.get_label(target),
		" | key=",
		IdentityGadget.get_key(target)
	))

	if gold_value > 0:
		var receipt = str("[RESOURCE] +", gold_value, " gold")
		GoblinConsole.say(receipt)
		print(receipt)

	target.queue_free()


func equip_mushroom_torch(target) -> bool:

	var incoming_charges: int = clampi(
		int(get_meta_or(target, "charges", 1)),
		1,
		int(get_meta_or(target, "max_charges", 5))
	)
	var remaining_charges: int = add_mushroom_torch_charges_to_existing_stacks(incoming_charges)

	if remaining_charges <= 0:
		target.queue_free()
		GoblinConsole.say("[HOTBAR GADGET] Added Seafoam Glow Mushroom to stack")
		changed.emit()
		return true

	var empty_slot: int = find_first_empty_slot()

	if empty_slot == -1:
		GoblinConsole.say("[HOTBAR GADGET] No empty slots")
		return false

	set_mushroom_torch_carried(target, remaining_charges)
	slots[empty_slot] = target
	pick_up(target)

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Equipped slot ",
		empty_slot + 1,
		" | ",
		IdentityGadget.get_label(target)
	))
	changed.emit()
	return true


func add_mushroom_torch_charges_to_existing_stacks(incoming_charges: int) -> int:

	var remaining_charges: int = incoming_charges

	for index in SLOT_COUNT:
		var item: Node = slots[index] as Node

		if item == null:
			continue

		if get_meta_or(item, "tool", "") != "mushroom_torch":
			continue

		var current_charges: int = int(get_meta_or(item, "charges", 0))
		var max_charges: int = int(get_meta_or(item, "max_charges", 5))
		var open_space: int = max_charges - current_charges

		if open_space <= 0:
			continue

		var added_charges: int = mini(open_space, remaining_charges)
		set_mushroom_torch_charges(item, current_charges + added_charges)
		remaining_charges -= added_charges

		if remaining_charges <= 0:
			return 0

	return remaining_charges


func place_mushroom_torch(equipped, camera: Camera3D, exclude := [], aim_gadget = null):

	var charges: int = int(get_meta_or(equipped, "charges", 0))

	if charges <= 0:
		GoblinConsole.say("[HOTBAR GADGET] No seafoam glow mushrooms left in this stack")
		return

	var hit: Dictionary = get_surface_hit(camera, exclude, aim_gadget)

	if hit.is_empty():
		GoblinConsole.say("[HOTBAR GADGET] No surface for glow mushroom")
		return

	var parent: Node = camera.get_tree().current_scene

	if parent == null:
		parent = camera.get_tree().root

	if charges == 1:
		var placed: Node3D = equipped as Node3D
		parent.add_child(placed)
		placed.global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3).normalized() * 0.04

		if placed.has_method("configure_as_world_pickup"):
			placed.configure_as_world_pickup(hit["normal"] as Vector3)
		elif placed.has_method("configure_as_planted"):
			placed.configure_as_planted(hit["normal"] as Vector3)

		if up_to_bat_slot != -1:
			slots[up_to_bat_slot] = null
			up_to_bat_slot = -1

		GoblinConsole.say("[HOTBAR GADGET] Planted glow mushroom | stack x0")
		changed.emit()
		return

	var planted: Node3D = MUSHROOM_TORCH_SCENE.instantiate() as Node3D
	parent.add_child(planted)
	planted.global_position = (hit["position"] as Vector3) + (hit["normal"] as Vector3).normalized() * 0.04

	if planted.has_method("copy_settings_from"):
		planted.copy_settings_from(equipped)

	if planted.has_method("configure_as_world_pickup"):
		planted.configure_as_world_pickup(hit["normal"] as Vector3)
	elif planted.has_method("configure_as_planted"):
		planted.configure_as_planted(hit["normal"] as Vector3)

	var remaining_charges: int = charges - 1
	set_mushroom_torch_charges(equipped, remaining_charges)

	if remaining_charges <= 0 and up_to_bat_slot != -1:
		slots[up_to_bat_slot] = null
		up_to_bat_slot = -1
		equipped.queue_free()

	GoblinConsole.say(str(
		"[HOTBAR GADGET] Planted glow mushroom | stack x",
		maxi(remaining_charges, 0)
	))
	changed.emit()


func get_surface_hit(camera: Camera3D, exclude := [], aim_gadget = null) -> Dictionary:

	var origin: Vector3 = get_aim_origin(camera, aim_gadget)
	var direction: Vector3 = get_aim_direction(camera, aim_gadget).normalized()
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		origin,
		origin + direction * max_interact_distance
	)
	query.exclude = build_ignore_rids(exclude)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return camera.get_world_3d().direct_space_state.intersect_ray(query)


func set_mushroom_torch_charges(item, new_charges: int):

	if item.has_method("configure_as_carried_stack"):
		item.configure_as_carried_stack(new_charges)
	else:
		item.set_meta("charges", new_charges)


func set_mushroom_torch_carried(item, new_charges: int):

	if item.has_method("configure_as_carried_stack"):
		item.configure_as_carried_stack(new_charges)
	else:
		set_mushroom_torch_charges(item, new_charges)


func is_within_interact_distance(target, camera: Camera3D) -> bool:

	if target == null:
		return false

	return (
		camera.global_position.distance_to(target.global_position)
		<= max_interact_distance
	)


func shoot_equipped_item(
	equipped,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	# The equipped item is data. The launcher reads its delivery recipe and then
	# creates one or more stunt doubles to do the messy world-touching part.
	if get_meta_or(equipped, "delivery", "") == BombTemplateBook.DELIVERY_HITSCAN:
		perform_hitscan(equipped, camera, exclude, aim_gadget, launch_origin)
		return

	var spread_count = get_meta_or(equipped, "projectile_spread_count", 1)
	var spread_degrees = get_meta_or(equipped, "projectile_spread_degrees", 0.0)
	var origin = get_launch_origin(camera, aim_gadget, launch_origin)
	var base_direction = get_launch_direction_to_crosshair(
		equipped,
		camera,
		aim_gadget,
		origin
	)

	for index in spread_count:
		var direction = get_spread_direction(
			base_direction,
			index,
			spread_count,
			spread_degrees
		)
		spawn_projectile(
			equipped,
			camera,
			exclude,
			direction,
			origin,
			charge_multiplier,
			delivery_blend
		)


func spawn_projectile(
	equipped,
	camera: Camera3D,
	exclude := [],
	direction := Vector3.ZERO,
	origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	var projectile = ADMIN_PROJECTILE_SCENE.instantiate()
	var projectile_parent = camera.get_tree().current_scene

	if projectile_parent == null:
		projectile_parent = camera.get_tree().root

	projectile_parent.add_child(projectile)
	DeliveryGadget.launch(
		projectile,
		equipped,
		camera,
		exclude,
		direction,
		origin,
		charge_multiplier,
		delivery_blend
	)


func perform_hitscan(
	equipped,
	camera: Camera3D,
	exclude := [],
	aim_gadget = null,
	launch_origin = null
):

	var range = get_meta_or(equipped, "projectile_range", 80.0)
	var start_position = get_launch_origin(camera, aim_gadget, launch_origin)
	var end_position = get_aim_origin(camera, aim_gadget) + get_aim_direction(camera, aim_gadget) * range
	var query := PhysicsRayQueryParameters3D.create(
		start_position,
		end_position
	)
	query.exclude = build_ignore_rids(exclude)
	query.collide_with_bodies = true
	query.collide_with_areas = true

	var hit = camera.get_world_3d().direct_space_state.intersect_ray(query)

	if hit.is_empty():
		GoblinConsole.say(str(
			"[HOTBAR GADGET] ",
			IdentityGadget.get_label(equipped),
			" snapped through empty air"
		))
		return

	GoblinConsole.say(str(
		"[HOTBAR GADGET] ",
		IdentityGadget.get_label(equipped),
		" hitscan bonked ",
		hit["collider"].name
	))
	spawn_hitscan_explosion(equipped, hit["position"])


func get_spread_direction(
	base_direction: Vector3,
	index: int,
	count: int,
	degrees: float
) -> Vector3:

	if count <= 1 or degrees == 0.0:
		return base_direction

	var middle = (count - 1) / 2.0
	var step = deg_to_rad(degrees) / maxf(count - 1, 1.0)
	var yaw = (index - middle) * step

	return Basis(Vector3.UP, yaw) * base_direction


func get_launch_origin(camera: Camera3D, aim_gadget = null, launch_origin = null) -> Vector3:

	if launch_origin is Vector3:
		return launch_origin

	return get_aim_origin(camera, aim_gadget)


func get_launch_direction_to_crosshair(
	equipped,
	camera: Camera3D,
	aim_gadget,
	launch_origin: Vector3
) -> Vector3:

	var range = get_meta_or(equipped, "projectile_range", 80.0)
	var aim_target = (
		get_aim_origin(camera, aim_gadget)
		+ get_aim_direction(camera, aim_gadget) * range
	)
	var direction = aim_target - launch_origin

	if direction.length() <= 0.01:
		return get_aim_direction(camera, aim_gadget)

	return direction.normalized()


func spawn_hitscan_explosion(equipped, explosion_position: Vector3):

	# Hitscan has no traveling projectile body, so the hotbar spawns the pop
	# receipt directly at the ray hit. Same explosion actor, different delivery.
	var explosion = ADMIN_EXPLOSION_SCENE.instantiate()
	var explosion_parent = get_tree().current_scene

	if explosion_parent == null:
		explosion_parent = get_tree().root

	explosion_parent.add_child(explosion)
	explosion.global_position = explosion_position
	explosion.configure(
		get_meta_or(equipped, "explosion_radius", 1.35),
		get_meta_or(
			equipped,
			"explosion_color",
			get_meta_or(equipped, "color", Color(1.0, 0.82, 0.28, 0.45))
		),
		get_meta_or(equipped, "force", ForceGadget.MODE_PUSH),
		get_meta_or(equipped, "force_strength", 8.0)
	)


func build_ignore_rids(exclude := []) -> Array:

	var rids := []

	for node in exclude:
		if node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids


func get_aim_origin(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_origin(camera)

	return camera.global_position


func get_aim_direction(camera: Camera3D, aim_gadget = null) -> Vector3:

	if aim_gadget != null:
		return aim_gadget.get_aim_direction(camera)

	return -camera.global_transform.basis.z


func get_slot_label(slot_index: int) -> String:

	ensure_slots()

	# The hotbar HUD only needs the goblin-readable name, not the whole identity
	# receipt. Think of the item node as the wallet, and "label" as the name on
	# the little card we actually show on screen.
	if slot_index < 0 or slot_index >= SLOT_COUNT:
		return ""

	var equipped = slots[slot_index]

	if equipped == null:
		return ""

	return IdentityGadget.get_label(equipped)


func get_up_to_bat_slot() -> int:

	return up_to_bat_slot


func get_slot_count() -> int:

	return SLOT_COUNT


func ensure_slots():

	# Godot does not promise that sibling nodes wake up in the order our brains
	# politely expect. This makes the hotbar keep five little cubbies ready
	# whether the HUD asks immediately, later, or after some future scene shuffle.
	if slots.size() == SLOT_COUNT:
		return

	slots.resize(SLOT_COUNT)

	for index in SLOT_COUNT:
		if slots[index] == null:
			slots[index] = null


func put_item_to_sleep(target):

	# The hotbar is a pocket, not a tiny physics universe. If the item can use
	# physics, we freeze it before removing it from the scene so it does not keep
	# imaginary falling/rolling energy while carried.
	if target is RigidBody3D:
		target.freeze = true
		target.linear_velocity = Vector3.ZERO
		target.angular_velocity = Vector3.ZERO


func wake_item_up(target):

	# Dropped items should rejoin the world calmly: gravity works, but the item
	# does not inherit a weird spin from whatever it was doing before pickup.
	if target is RigidBody3D:
		GravityGadget.apply_world_gravity(target)
		target.linear_velocity = Vector3.ZERO
		target.angular_velocity = Vector3.ZERO
		target.freeze = false


func is_hands_up_to_bat() -> bool:

	ensure_slots()

	return (
		up_to_bat_slot == -1
		or slots[up_to_bat_slot] == null
	)


func get_meta_or(node, key: String, fallback):

	if node != null and node.has_meta(key):
		return node.get_meta(key)

	return fallback
