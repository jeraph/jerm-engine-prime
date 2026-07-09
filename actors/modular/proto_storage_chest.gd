@tool
extends Node3D

@export_group("Chest Shape")
@export_range(0.5, 12.0, 0.1) var chest_width := 2.4:
	set(value):
		chest_width = maxf(value, 0.5)
		apply_chest_values()
@export_range(0.5, 12.0, 0.1) var chest_depth := 1.4:
	set(value):
		chest_depth = maxf(value, 0.5)
		apply_chest_values()
@export_range(0.25, 8.0, 0.1) var chest_height := 1.0:
	set(value):
		chest_height = maxf(value, 0.25)
		apply_chest_values()
@export_range(0.05, 1.0, 0.05) var wall_thickness := 0.15:
	set(value):
		wall_thickness = maxf(value, 0.05)
		apply_chest_values()
@export_range(0.05, 0.75, 0.05) var lid_thickness := 0.12:
	set(value):
		lid_thickness = maxf(value, 0.05)
		apply_chest_values()

@export_group("Lid")
@export_range(0.0, 1.0, 0.01) var open_amount := 0.0:
	set(value):
		open_amount = clampf(value, 0.0, 1.0)
		apply_chest_values()
@export_range(0.0, 160.0, 1.0) var open_angle_degrees := 110.0:
	set(value):
		open_angle_degrees = clampf(value, 0.0, 160.0)
		apply_chest_values()
@export_range(0.05, 2.0, 0.05) var lid_toggle_time := 0.35

@export_group("Identity")
@export var label := "Proto Storage Chest"
@export var kind := "proto_storage_chest"
@export var category := "structure"
@export var tags: Array[String] = ["proto_storage_chest", "storage", "structure", "can_stand_on"]
@export var interactions: Array[String] = ["inspect", "walk_on"]
@export var lid_label := "Proto Storage Chest Lid"
@export var lid_interactions: Array[String] = ["inspect", "button"]

var lid_tween: Tween


func _ready():

	apply_chest_values()


func _process(_delta):

	if Engine.is_editor_hint():
		apply_chest_values()


func apply_chest_values():

	if not is_inside_tree():
		return

	if not has_required_nodes():
		return

	var inner_depth: float = maxf(chest_depth - wall_thickness * 2.0, 0.05)
	var half_width: float = chest_width * 0.5
	var half_depth: float = chest_depth * 0.5
	var wall_center_y: float = chest_height * 0.5

	apply_box("Body/FloorCollision", "FloorMesh",
		Vector3(chest_width, wall_thickness, chest_depth),
		Vector3(0.0, wall_thickness * 0.5, 0.0)
	)
	apply_box("Body/FrontCollision", "FrontWallMesh",
		Vector3(chest_width, chest_height, wall_thickness),
		Vector3(0.0, wall_center_y, half_depth - wall_thickness * 0.5)
	)
	apply_box("Body/BackCollision", "BackWallMesh",
		Vector3(chest_width, chest_height, wall_thickness),
		Vector3(0.0, wall_center_y, -half_depth + wall_thickness * 0.5)
	)
	apply_box("Body/LeftCollision", "LeftWallMesh",
		Vector3(wall_thickness, chest_height, inner_depth),
		Vector3(-half_width + wall_thickness * 0.5, wall_center_y, 0.0)
	)
	apply_box("Body/RightCollision", "RightWallMesh",
		Vector3(wall_thickness, chest_height, inner_depth),
		Vector3(half_width - wall_thickness * 0.5, wall_center_y, 0.0)
	)

	var hinge: Node3D = $LidHinge
	hinge.position = Vector3(0.0, chest_height, -half_depth)
	hinge.rotation_degrees = Vector3(-open_angle_degrees * open_amount, 0.0, 0.0)

	apply_lid_box(
		Vector3(chest_width, lid_thickness, chest_depth),
		Vector3(0.0, lid_thickness * 0.5, half_depth)
	)
	update_identity()


func apply_box(collision_path: String, mesh_path: String, size: Vector3, position: Vector3):

	var collision: CollisionShape3D = get_node(collision_path) as CollisionShape3D
	var mesh_instance: MeshInstance3D = get_node(mesh_path) as MeshInstance3D

	collision.position = position
	collision.shape = build_box_shape(size)
	mesh_instance.position = position
	mesh_instance.mesh = build_box_mesh(size)


func apply_lid_box(size: Vector3, position: Vector3):

	var collision: CollisionShape3D = $LidHinge/LidBody/LidCollision as CollisionShape3D
	var mesh_instance: MeshInstance3D = $LidHinge/LidBody/LidMesh as MeshInstance3D

	collision.position = position
	collision.shape = build_box_shape(size)
	mesh_instance.position = position
	mesh_instance.mesh = build_box_mesh(size)


func build_box_shape(size: Vector3) -> BoxShape3D:

	var shape: BoxShape3D = BoxShape3D.new()
	shape.size = size
	return shape


func build_box_mesh(size: Vector3) -> BoxMesh:

	var mesh: BoxMesh = BoxMesh.new()
	mesh.size = size
	return mesh


func has_required_nodes() -> bool:

	return (
		has_node("Body/FloorCollision")
		and has_node("Body/FrontCollision")
		and has_node("Body/BackCollision")
		and has_node("Body/LeftCollision")
		and has_node("Body/RightCollision")
		and has_node("FloorMesh")
		and has_node("FrontWallMesh")
		and has_node("BackWallMesh")
		and has_node("LeftWallMesh")
		and has_node("RightWallMesh")
		and has_node("LidHinge/LidBody/LidCollision")
		and has_node("LidHinge/LidBody/LidMesh")
	)


func hand_activate_target(_target) -> bool:

	toggle_lid()
	return true


func toggle_lid():

	var target_amount: float = 1.0

	if open_amount >= 0.5:
		target_amount = 0.0

	if lid_tween != null and lid_tween.is_valid():
		lid_tween.kill()

	lid_tween = create_tween()
	lid_tween.set_trans(Tween.TRANS_CUBIC)
	lid_tween.set_ease(Tween.EASE_OUT)
	lid_tween.tween_property(
		self,
		"open_amount",
		target_amount,
		lid_toggle_time
	)


func update_identity():

	set_meta("label", label)
	set_meta("kind", kind)
	set_meta("category", category)
	set_meta("tags", tags)
	set_meta("interactions", interactions)
	update_lid_identity()


func update_lid_identity():

	if not has_node("LidHinge/LidBody"):
		return

	var lid_body: StaticBody3D = $LidHinge/LidBody
	lid_body.set_meta("label", lid_label)
	lid_body.set_meta("kind", "storage_lid")
	lid_body.set_meta("category", category)
	lid_body.set_meta("tags", ["storage", "lid", "openable"])
	lid_body.set_meta("interactions", lid_interactions)
