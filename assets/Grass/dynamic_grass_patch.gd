@tool
extends Node3D

@export_group("Target")
@export var player_path: NodePath

@export_group("Dynamic Grass")
@export_range(2.0, 120.0, 1.0) var active_radius := 28.0:
	set(value):
		active_radius = maxf(value, 2.0)
		refresh_chunks()
@export_range(2.0, 40.0, 1.0) var chunk_size := 10.0:
	set(value):
		chunk_size = maxf(value, 2.0)
		rebuild_all_chunks()
@export_range(0.0, 80.0, 0.5) var blades_per_square_meter := 16.0:
	set(value):
		blades_per_square_meter = maxf(value, 0.0)
		rebuild_all_chunks()
@export_range(0.05, 2.0, 0.05) var blade_width := 0.4:
	set(value):
		blade_width = maxf(value, 0.05)
		rebuild_all_chunks()
@export_range(0.05, 2.0, 0.05) var min_blade_height := 0.28:
	set(value):
		min_blade_height = maxf(value, 0.05)
		max_blade_height = maxf(max_blade_height, min_blade_height)
		rebuild_all_chunks()
@export_range(0.05, 2.0, 0.05) var max_blade_height := 0.55:
	set(value):
		max_blade_height = maxf(value, min_blade_height)
		rebuild_all_chunks()
@export var random_seed := 1337:
	set(value):
		random_seed = value
		rebuild_all_chunks()
@export_range(0.05, 2.0, 0.05) var update_interval := 0.25
@export_range(0.0, 60.0, 0.5) var distance_fade_width := 8.0
@export_group("Surface Bounds")
@export var limit_to_surface := false:
	set(value):
		limit_to_surface = value
		rebuild_all_chunks()
@export_range(0.25, 400.0, 0.25) var surface_length := 40.0:
	set(value):
		surface_length = maxf(value, 0.25)
		rebuild_all_chunks()
@export_range(0.25, 400.0, 0.25) var surface_width := 40.0:
	set(value):
		surface_width = maxf(value, 0.25)
		rebuild_all_chunks()

const GRASS_MATERIAL = preload("res://assets/Grass/src/materials/grass_01/grass_01.tres")

var chunks := {}
var update_timer := 0.0


func _ready():

	force_grass_shadows_off()
	refresh_chunks()


func _process(delta):

	if Engine.is_editor_hint():
		return

	var target := get_target_node()

	if target == null:
		return

	var target_position := to_local(target.global_position)
	update_chunk_distance_fades(target_position)

	update_timer -= delta

	if update_timer > 0.0:
		return

	update_timer = update_interval
	refresh_chunks_around(target_position)


func refresh_chunks():

	if not is_inside_tree():
		return

	var target := get_target_node()

	if target == null:
		return

	refresh_chunks_around(to_local(target.global_position))


func refresh_chunks_around(target_position: Vector3):

	var center := get_chunk_coord(target_position)
	var chunk_range := ceili(active_radius / chunk_size)
	var wanted_chunks := {}

	for x in range(center.x - chunk_range, center.x + chunk_range + 1):
		for z in range(center.y - chunk_range, center.y + chunk_range + 1):
			var coord := Vector2i(x, z)
			var chunk_center := get_chunk_center(coord)

			if chunk_center.distance_to(target_position) > active_radius + chunk_size:
				continue

			if limit_to_surface and not chunk_overlaps_surface(chunk_center):
				continue

			wanted_chunks[coord] = true

			if not chunks.has(coord):
				chunks[coord] = build_chunk(coord)

	for coord in chunks.keys():
		var chunk := chunks[coord] as MultiMeshInstance3D
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		chunk.visible = wanted_chunks.has(coord)

	update_chunk_distance_fades(target_position)


func rebuild_all_chunks():

	if not is_inside_tree():
		return

	for chunk in chunks.values():
		if is_instance_valid(chunk):
			chunk.queue_free()

	chunks.clear()
	refresh_chunks()


func build_chunk(coord: Vector2i) -> MultiMeshInstance3D:

	var chunk := MultiMeshInstance3D.new()
	chunk.name = "GrassChunk_%s_%s" % [coord.x, coord.y]
	chunk.material_override = build_chunk_material()
	chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	chunk.multimesh = build_chunk_multimesh(coord)
	chunk.position = get_chunk_center(coord)
	add_child(chunk)
	return chunk


func force_grass_shadows_off():

	for child in get_children():
		if child is GeometryInstance3D:
			var grass_geometry := child as GeometryInstance3D
			grass_geometry.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func build_chunk_material() -> ShaderMaterial:

	var material := GRASS_MATERIAL.duplicate() as ShaderMaterial
	material.set_shader_parameter("fade_alpha", 0.0)
	return material


func set_chunk_fade(chunk: MultiMeshInstance3D, fade_amount: float):

	var material := chunk.material_override as ShaderMaterial

	if material != null:
		material.set_shader_parameter("fade_alpha", fade_amount)


func update_chunk_distance_fades(target_position: Vector3):

	for coord in chunks.keys():
		var chunk := chunks[coord] as MultiMeshInstance3D

		if not is_instance_valid(chunk) or not chunk.visible:
			continue

		var fade_amount := get_distance_fade(chunk.position, target_position)
		set_chunk_fade(chunk, fade_amount)


func get_distance_fade(chunk_position: Vector3, target_position: Vector3) -> float:

	if Engine.is_editor_hint() or distance_fade_width <= 0.0:
		return 1.0

	var chunk_xz := Vector2(chunk_position.x, chunk_position.z)
	var target_xz := Vector2(target_position.x, target_position.z)
	var distance: float = chunk_xz.distance_to(target_xz)
	var solid_radius: float = maxf(active_radius - distance_fade_width, 0.0)

	if distance <= solid_radius:
		return 1.0

	if distance >= active_radius:
		return 0.0

	var fade_progress: float = (distance - solid_radius) / maxf(distance_fade_width, 0.001)
	return 1.0 - smoothstep(0.0, 1.0, fade_progress)


func build_chunk_multimesh(coord: Vector2i) -> MultiMesh:

	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = build_blade_mesh()

	var blade_count := roundi(chunk_size * chunk_size * blades_per_square_meter)
	var rng := RandomNumberGenerator.new()
	rng.seed = get_chunk_seed(coord)
	var transforms: Array[Transform3D] = []
	var chunk_center := get_chunk_center(coord)

	for index in blade_count:
		var position := Vector3(
			rng.randf_range(-chunk_size * 0.5, chunk_size * 0.5),
			0.0,
			rng.randf_range(-chunk_size * 0.5, chunk_size * 0.5)
		)

		if limit_to_surface and not point_is_on_surface(chunk_center + position):
			continue

		var yaw := rng.randf_range(0.0, TAU)
		var height_scale := rng.randf_range(min_blade_height, max_blade_height)
		var width_scale := rng.randf_range(0.8, 1.25)
		var transform := Transform3D(
			Basis(Vector3.UP, yaw).scaled(Vector3(width_scale, height_scale, width_scale)),
			position
		)
		transforms.append(transform)

	multimesh.instance_count = transforms.size()
	multimesh.visible_instance_count = transforms.size()

	for index in transforms.size():
		multimesh.set_instance_transform(index, transforms[index])

	return multimesh


func build_blade_mesh() -> QuadMesh:

	var mesh := QuadMesh.new()
	mesh.size = Vector2(blade_width, 1.0)
	mesh.subdivide_width = 2
	mesh.subdivide_depth = 2
	mesh.center_offset = Vector3(0.0, 0.5, 0.0)
	return mesh


func get_target_node() -> Node3D:

	if player_path != NodePath(""):
		var target := get_node_or_null(player_path) as Node3D

		if target != null:
			return target

	return find_player_node(get_tree().current_scene)


func find_player_node(node: Node) -> Node3D:

	if node == null:
		return null

	if node is Player:
		return node

	for child in node.get_children():
		var result := find_player_node(child)

		if result != null:
			return result

	return null


func get_chunk_coord(local_position: Vector3) -> Vector2i:

	return Vector2i(
		floori(local_position.x / chunk_size),
		floori(local_position.z / chunk_size)
	)


func get_chunk_center(coord: Vector2i) -> Vector3:

	return Vector3(
		(coord.x + 0.5) * chunk_size,
		0.0,
		(coord.y + 0.5) * chunk_size
	)


func get_chunk_seed(coord: Vector2i) -> int:

	return random_seed + coord.x * 928371 + coord.y * 689287


func chunk_overlaps_surface(chunk_center: Vector3) -> bool:

	var half_surface := Vector2(surface_length, surface_width) * 0.5
	var half_chunk := chunk_size * 0.5

	return (
		chunk_center.x >= -half_surface.x - half_chunk
		and chunk_center.x <= half_surface.x + half_chunk
		and chunk_center.z >= -half_surface.y - half_chunk
		and chunk_center.z <= half_surface.y + half_chunk
	)


func point_is_on_surface(local_position: Vector3) -> bool:

	var half_surface := Vector2(surface_length, surface_width) * 0.5

	return (
		local_position.x >= -half_surface.x
		and local_position.x <= half_surface.x
		and local_position.z >= -half_surface.y
		and local_position.z <= half_surface.y
	)
