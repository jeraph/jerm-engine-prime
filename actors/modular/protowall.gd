@tool
extends StaticBody3D

@export_group("Wall Size")
@export_range(0.25, 128.0, 0.25) var wall_length := 20.0:
	set(value):
		wall_length = maxf(value, 0.25)
		apply_wall_values()
@export_range(0.25, 128.0, 0.25) var wall_height := 8.0:
	set(value):
		wall_height = maxf(value, 0.25)
		apply_wall_values()
@export_range(0.05, 32.0, 0.05) var wall_thickness := 0.5:
	set(value):
		wall_thickness = maxf(value, 0.05)
		apply_wall_values()

@export_group("Identity")
@export var label := "ProtoWall"
@export var kind := "protowall"
@export var category := "structure"
@export var tags: Array[String] = ["protowall", "wall", "structure", "can_stand_on"]
@export var interactions: Array[String] = ["inspect", "walk_on"]


func _ready():

	apply_wall_values()


func apply_wall_values():

	if (
		not is_inside_tree()
		or not has_node("CollisionShape3D")
		or not has_node("MeshInstance3D")
	):
		return

	var wall_scale := Vector3(wall_length, wall_height, wall_thickness)
	var wall_center := Vector3(0.0, wall_height * 0.5, 0.0)

	$CollisionShape3D.position = wall_center
	$CollisionShape3D.scale = wall_scale
	$MeshInstance3D.position = wall_center
	$MeshInstance3D.scale = wall_scale

	set_meta("label", label)
	set_meta("kind", kind)
	set_meta("category", category)
	set_meta("tags", tags)
	set_meta("interactions", interactions)
