@tool
extends Node3D

@export var junk_scene: PackedScene = preload("res://actors/collectibles/admin_collectible.tscn")
@export var junk_count := 20:
	set(value):
		junk_count = max(value, 0)
		update_preview()
@export var junk_glossary_indices: Array[int] = [
	0,
	1,
	2,
	3,
	4,
	6,
	7,
	8,
	9,
	10,
	11,
	12,
	13,
	14,
	15,
	16,
	17,
	18,
	19,
]
@export var spawn_radius_x := 1.2:
	set(value):
		spawn_radius_x = max(value, 0.05)
		update_preview()
@export var spawn_radius_z := 1.2:
	set(value):
		spawn_radius_z = max(value, 0.05)
		update_preview()
@export var spawn_height := 2.0:
	set(value):
		spawn_height = max(value, 0.0)
		update_preview()
@export var scatter_strength := 1.0
@export var lift_strength := 0.65
@export var show_spawn_preview := true:
	set(value):
		show_spawn_preview = value
		update_preview()
@export var preview_visible_in_game := false:
	set(value):
		preview_visible_in_game = value
		update_preview()
@export var preview_dot_limit := 80:
	set(value):
		preview_dot_limit = max(value, 0)
		update_preview()

const PREVIEW_ROOT_NAME = "SpawnPreview"
const AREA_PREVIEW_NAME = "SpawnArea"
const DOTS_PREVIEW_NAME = "SpawnAmountDots"


func _ready():

	if Engine.is_editor_hint():
		update_preview()
		return

	if preview_visible_in_game:
		update_preview()
	else:
		hide_preview()

	spawn_junk()


func spawn_junk():

	if junk_scene == null or junk_glossary_indices.is_empty():
		return

	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for index in junk_count:
		var junk_item = junk_scene.instantiate()
		add_child(junk_item)

		junk_item.glossary_index = junk_glossary_indices[
			rng.randi_range(0, junk_glossary_indices.size() - 1)
		]

		var angle = rng.randf_range(0.0, TAU)
		var radius = rng.randf_range(0.0, 1.0)
		var offset = Vector3(
			cos(angle) * radius * spawn_radius_x,
			spawn_height + rng.randf_range(0.0, 0.75),
			sin(angle) * radius * spawn_radius_z
		)

		junk_item.global_position = global_position + offset

		if junk_item is RigidBody3D:
			junk_item.linear_velocity = Vector3(
				cos(angle) * rng.randf_range(0.0, scatter_strength),
				rng.randf_range(0.0, lift_strength),
				sin(angle) * rng.randf_range(0.0, scatter_strength)
			)
			junk_item.angular_velocity = Vector3(
				rng.randf_range(-6.0, 6.0),
				rng.randf_range(-6.0, 6.0),
				rng.randf_range(-6.0, 6.0)
			)


func update_preview():

	if not is_inside_tree():
		return

	if not Engine.is_editor_hint() and not preview_visible_in_game:
		hide_preview()
		return

	var preview_root := get_or_create_preview_root()
	preview_root.visible = show_spawn_preview

	if not show_spawn_preview:
		return

	update_area_preview(preview_root)
	update_dot_preview(preview_root)


func get_or_create_preview_root() -> Node3D:

	var preview_root := get_node_or_null(PREVIEW_ROOT_NAME) as Node3D

	if preview_root == null:
		preview_root = Node3D.new()
		preview_root.name = PREVIEW_ROOT_NAME
		add_child(preview_root)

	return preview_root


func update_area_preview(preview_root: Node3D):

	var area := preview_root.get_node_or_null(AREA_PREVIEW_NAME) as MeshInstance3D

	if area == null:
		area = MeshInstance3D.new()
		area.name = AREA_PREVIEW_NAME
		preview_root.add_child(area)

	var mesh := CylinderMesh.new()
	mesh.top_radius = 1.0
	mesh.bottom_radius = 1.0
	mesh.height = 0.02
	mesh.radial_segments = 48
	area.mesh = mesh
	area.scale = Vector3(spawn_radius_x, 1.0, spawn_radius_z)
	area.position = Vector3.ZERO
	area.material_override = build_preview_material(Color(1.0, 0.72, 0.12, 0.18))


func update_dot_preview(preview_root: Node3D):

	var dots_root := preview_root.get_node_or_null(DOTS_PREVIEW_NAME) as Node3D

	if dots_root == null:
		dots_root = Node3D.new()
		dots_root.name = DOTS_PREVIEW_NAME
		preview_root.add_child(dots_root)

	for child in dots_root.get_children():
		child.free()

	var dot_count = min(junk_count, preview_dot_limit)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9001

	for index in dot_count:
		var dot := MeshInstance3D.new()
		dot.name = "PreviewJunkDot"
		var dot_mesh := SphereMesh.new()
		dot_mesh.radius = 0.045
		dot_mesh.height = 0.09
		dot.mesh = dot_mesh
		dot.material_override = build_preview_material(Color(1.0, 0.9, 0.35, 0.75))

		var angle = rng.randf_range(0.0, TAU)
		var radius = rng.randf_range(0.0, 1.0)
		dot.position = Vector3(
			cos(angle) * radius * spawn_radius_x,
			0.08 + rng.randf_range(0.0, max(spawn_height, 0.1)),
			sin(angle) * radius * spawn_radius_z
		)

		dots_root.add_child(dot)


func hide_preview():

	var preview_root := get_node_or_null(PREVIEW_ROOT_NAME) as Node3D

	if preview_root != null:
		preview_root.visible = false


func build_preview_material(color: Color) -> StandardMaterial3D:

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material
