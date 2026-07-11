@tool
extends Object
class_name ImpactGadget

const KIND_EXPLODE = "explode"
const KIND_BOUNCE = "bounce"
const KIND_STICKY = "sticky"
const KIND_POOL = "pool"
const KIND_SPAWN_ITEM = "spawn_item"
const KIND_BURST = "burst"

const ADMIN_EXPLOSION_SCENE = preload("res://actors/projectiles/admin_explosion.tscn")
const POISON_MUSHROOM_SCENE = preload("res://actors/toys/poison_mushroom.tscn")

static func resolve_projectile_hit(projectile, hit: Dictionary) -> void:

	projectile.global_position = hit["position"]
	GoblinConsole.say(str(
		"[IMPACT] ",
		IdentityGadget.format_brief(projectile),
		" -> ",
		hit["collider"].name,
		" | impact=",
		get_impact_kind(projectile)
	))

	if should_stick(projectile):
		stick_projectile(projectile)
		return

	if should_bounce(projectile):
		bounce_projectile(projectile, hit)
		return

	if should_pierce(projectile):
		pierce_projectile(projectile)
		return

	if should_pool(projectile):
		spawn_fungal_patch_from_item(projectile, hit, projectile.get_tree())
		projectile.queue_free()
		return

	if should_explode(projectile):
		explode_projectile(projectile, projectile.global_position)
		return

	GoblinConsole.say(str(
		"[IMPACT GADGET] ",
		get_impact_kind(projectile),
		" has no finished resolver yet, using pop fallback"
	))
	explode_projectile(projectile, projectile.global_position)


static func resolve_timeout(projectile) -> void:

	explode_projectile(projectile, projectile.global_position)


static func resolve_hitscan_hit(item, hit: Dictionary, tree: SceneTree) -> void:

	GoblinConsole.say(str(
		"[IMPACT] ",
		IdentityGadget.format_brief(item),
		" -> ",
		hit["collider"].name,
		" | impact=",
		get_impact_kind(item)
	))
	if get_impact_kind(item) == KIND_POOL:
		spawn_fungal_patch_from_item(item, hit, tree)
		return

	spawn_explosion_from_item(item, hit["position"], tree)


static func should_stick(projectile) -> bool:

	return projectile.stick_on_hit


static func should_bounce(projectile) -> bool:

	return projectile.bounce_count > 0


static func should_pierce(projectile) -> bool:

	return projectile.pierce_count > 0


static func should_pool(projectile) -> bool:

	return get_impact_kind(projectile) == KIND_POOL


static func should_explode(projectile) -> bool:

	return projectile.explode_on_impact


static func stick_projectile(projectile) -> void:

	projectile.is_stuck = true
	projectile.velocity = Vector3.ZERO


static func bounce_projectile(projectile, hit: Dictionary) -> void:

	projectile.bounce_count -= 1
	projectile.velocity = projectile.velocity.bounce(hit["normal"]) * projectile.bounce_energy
	projectile.global_position += hit["normal"] * 0.08


static func pierce_projectile(projectile) -> void:

	projectile.pierce_count -= 1
	projectile.global_position += projectile.velocity.normalized() * 0.12


static func explode_projectile(projectile, explosion_position: Vector3) -> void:

	spawn_explosion_from_item(projectile, explosion_position, projectile.get_tree())
	projectile.queue_free()


static func spawn_explosion_from_item(item, explosion_position: Vector3, tree: SceneTree) -> void:

	var explosion = ADMIN_EXPLOSION_SCENE.instantiate()
	var explosion_parent = tree.current_scene

	if explosion_parent == null:
		explosion_parent = tree.root

	explosion_parent.add_child(explosion)
	explosion.global_position = explosion_position
	explosion.configure(
		get_meta_or(item, "explosion_radius", 1.35),
		get_meta_or(
			item,
			"explosion_color",
			get_meta_or(item, "color", Color(1.0, 0.82, 0.28, 0.45))
		),
		get_meta_or(item, "force", ForceGadget.MODE_PUSH),
		get_meta_or(item, "force_strength", 8.0)
	)


static func spawn_fungal_patch_from_item(item, hit: Dictionary, tree: SceneTree) -> void:

	var patch_parent = tree.current_scene

	if patch_parent == null:
		patch_parent = tree.root

	var impact_position: Vector3 = hit["position"]
	var surface_normal: Vector3 = (hit["normal"] as Vector3).normalized()
	var patch_count: int = int(get_meta_or(item, "patch_count", 12))
	var patch_radius: float = float(get_meta_or(
		item,
		"patch_radius",
		get_meta_or(item, "zone_radius", 2.25)
	))
	var tangent_basis: Basis = build_surface_tangent_basis(surface_normal)
	var spawned := 0

	for index in patch_count:
		var angle := TAU * float(index) / maxf(float(patch_count), 1.0)
		var ring := 0.25 + 0.75 * float((index % 5) + 1) / 5.0
		var local_offset := Vector3(cos(angle), 0.0, sin(angle)) * patch_radius * ring
		var offset := tangent_basis * local_offset
		var sample_origin := impact_position + offset + surface_normal * 0.65
		var sample_end := impact_position + offset - surface_normal * 1.25
		var surface_hit := raycast_surface(tree, sample_origin, sample_end)

		if surface_hit.is_empty():
			continue

		var mushroom = POISON_MUSHROOM_SCENE.instantiate()
		patch_parent.add_child(mushroom)
		mushroom.global_position = (
			(surface_hit["position"] as Vector3)
			+ (surface_hit["normal"] as Vector3).normalized() * 0.03
		)

		if mushroom.has_method("configure_as_poison_patch"):
			mushroom.configure_as_poison_patch(surface_hit["normal"] as Vector3)

		spawned += 1

	GoblinConsole.say(str(
		"[IMPACT] fungal patch spawned mushrooms x",
		spawned
	))


static func raycast_surface(tree: SceneTree, origin: Vector3, end: Vector3) -> Dictionary:

	var world: World3D = null

	if tree.current_scene is Node3D:
		world = (tree.current_scene as Node3D).get_world_3d()
	else:
		world = tree.root.get_world_3d()

	if world == null:
		return {}

	var query := PhysicsRayQueryParameters3D.create(origin, end)
	query.collide_with_bodies = true
	query.collide_with_areas = false
	return world.direct_space_state.intersect_ray(query)


static func build_surface_tangent_basis(surface_normal: Vector3) -> Basis:

	var up := surface_normal.normalized()
	var forward := Vector3.FORWARD

	if absf(up.dot(forward)) > 0.95:
		forward = Vector3.RIGHT

	var right := forward.cross(up).normalized()
	var corrected_forward := up.cross(right).normalized()

	return Basis(
		right,
		up,
		corrected_forward
	)


static func get_impact_kind(item) -> String:

	var profile = get_impact_response_profile(item)

	if profile is ImpactResponseProfile:
		return profile.response_kind

	if item != null and item.get("impact_kind") != null:
		return item.get("impact_kind")

	if item != null and item.get("response_kind") != null:
		return item.get("response_kind")

	return get_meta_or(
		item,
		"impact_kind",
		get_meta_or(item, "response_kind", KIND_EXPLODE)
	)


static func get_impact_response_profile(item):

	if item == null:
		return null

	if item.has_meta("impact_response_profile"):
		return item.get_meta("impact_response_profile")

	if item.has_meta("impact_profile"):
		return item.get_meta("impact_profile")

	return null


static func get_meta_or(item, key: String, fallback):

	if item != null and item.has_meta(key):
		return item.get_meta(key)

	return fallback
