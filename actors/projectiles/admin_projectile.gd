extends Node3D

const ADMIN_EXPLOSION_SCENE = preload("res://actors/projectiles/admin_explosion.tscn")

@export var speed := 28.0
@export var max_lifetime := 4.0

var velocity := Vector3.ZERO
var lifetime := 0.0
var gravity_scale := 0.0
var gravity_strength := 18.0
var bounce_count := 0
var bounce_energy := 0.8
var pierce_count := 0
var stick_on_hit := false
var is_stuck := false
var explosion_radius := 1.35
var explosion_color := Color(1.0, 0.82, 0.28, 0.45)
var explosion_force_mode := ForceGadget.MODE_PUSH
var explosion_force_strength := 8.0
var ignore_rids := []

func launch_from_item(
	item,
	camera: Camera3D,
	extra_excludes := [],
	custom_direction := Vector3.ZERO,
	custom_origin = null,
	charge_multiplier := 1.0
):

	# The equipped item is the recipe card. The projectile is the little stunt
	# double we throw into the world so the real equipped item stays in the
	# hotbar and can be fired again.
	copy_identity_from(item)
	copy_visual_from(item)
	read_projectile_recipe(item)

	var launch_origin = camera.global_position

	if custom_origin != null:
		launch_origin = custom_origin

	global_basis = camera.global_basis

	var direction = custom_direction

	if direction == Vector3.ZERO:
		direction = -camera.global_transform.basis.z

	speed *= charge_multiplier
	velocity = direction.normalized() * speed
	velocity.y += get_meta_or(item, "projectile_up_boost", 0.0) * charge_multiplier
	global_position = launch_origin + direction.normalized() * 1.25
	ignore_rids = build_ignore_rids(extra_excludes)


func _physics_process(delta):

	lifetime += delta

	if lifetime >= max_lifetime:
		explode_and_die()
		return

	if is_stuck:
		return

	# This is intentionally our own tiny gravity system instead of the global
	# Godot project gravity. Projectiles can now be tuned like toys without
	# accidentally changing how the player, coins, or future physics objects
	# behave.
	velocity.y -= gravity_strength * gravity_scale * delta

	var start_position = global_position
	var end_position = global_position + velocity * delta
	var hit = check_for_hit(start_position, end_position)

	if not hit.is_empty():
		handle_hit(hit)
		return

	global_position = end_position


func configure_gravity_delivery(packet: Dictionary):

	var direction = packet.get("direction", velocity.normalized())

	if direction == Vector3.ZERO:
		direction = -global_transform.basis.z

	speed = packet.get("speed", speed)
	gravity_scale = packet.get("gravity_scale", gravity_scale)
	gravity_strength = packet.get("gravity_strength", gravity_strength)
	velocity = direction.normalized() * speed
	velocity.y += packet.get("up_boost", 0.0)


func copy_identity_from(item):

	name = str(get_meta_or(item, "label", item.name), "Projectile").replace(" ", "")

	for meta_key in item.get_meta_list():
		set_meta(meta_key, item.get_meta(meta_key))


func copy_visual_from(item):

	var source_mesh = item.get_node_or_null("MeshInstance3D")

	if source_mesh == null:
		return

	var mesh_copy := MeshInstance3D.new()
	mesh_copy.name = "MeshInstance3D"
	mesh_copy.mesh = source_mesh.mesh
	mesh_copy.material_override = source_mesh.material_override
	mesh_copy.scale = source_mesh.scale
	add_child(mesh_copy)


func read_projectile_recipe(item):

	# These defaults mean a bomb can omit almost everything and still behave like
	# a boring straight shot. Each template only declares the knobs it cares
	# about, which keeps the Template Book readable while we experiment.
	speed = get_meta_or(item, "projectile_speed", speed)
	max_lifetime = get_meta_or(item, "projectile_lifetime", max_lifetime)
	gravity_scale = get_meta_or(item, "projectile_gravity", gravity_scale)
	bounce_count = get_meta_or(item, "projectile_bounce_count", 0)
	bounce_energy = get_meta_or(item, "projectile_bounce_energy", bounce_energy)
	pierce_count = get_meta_or(item, "projectile_pierce_count", 0)
	stick_on_hit = get_meta_or(item, "projectile_stick_on_hit", false)
	explosion_radius = get_meta_or(item, "explosion_radius", explosion_radius)
	explosion_color = get_meta_or(
		item,
		"explosion_color",
		get_meta_or(item, "color", explosion_color)
	)
	explosion_force_mode = get_meta_or(item, "force", explosion_force_mode)
	explosion_force_strength = get_meta_or(item, "force_strength", explosion_force_strength)


func get_meta_or(item, key: String, fallback):

	if item != null and item.has_meta(key):
		return item.get_meta(key)

	return fallback


func handle_hit(hit):

	global_position = hit["position"]
	GoblinConsole.say(str(
		"[ADMIN PROJECTILE] ",
		get_meta_or(self, "label", name),
		" bonked ",
		hit["collider"].name
	))

	if stick_on_hit:
		is_stuck = true
		velocity = Vector3.ZERO
		return

	if bounce_count > 0:
		bounce_count -= 1
		velocity = velocity.bounce(hit["normal"]) * bounce_energy
		global_position += hit["normal"] * 0.08
		return

	if pierce_count > 0:
		pierce_count -= 1
		global_position += velocity.normalized() * 0.12
		return

	explode_and_die()


func explode_and_die():

	spawn_explosion(global_position)
	queue_free()


func spawn_explosion(explosion_position: Vector3):

	var explosion = ADMIN_EXPLOSION_SCENE.instantiate()
	var explosion_parent = get_tree().current_scene

	if explosion_parent == null:
		explosion_parent = get_tree().root

	explosion_parent.add_child(explosion)
	explosion.global_position = explosion_position
	explosion.configure(
		explosion_radius,
		explosion_color,
		explosion_force_mode,
		explosion_force_strength
	)


func check_for_hit(start_position: Vector3, end_position: Vector3):

	var query := PhysicsRayQueryParameters3D.create(
		start_position,
		end_position
	)
	query.exclude = ignore_rids
	query.collide_with_bodies = true
	query.collide_with_areas = true

	return get_world_3d().direct_space_state.intersect_ray(query)


func build_ignore_rids(extra_excludes := []) -> Array:

	var rids := []

	for node in extra_excludes:
		if node is CollisionObject3D:
			rids.append(node.get_rid())

	return rids
