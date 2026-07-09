@tool
extends Node3D

@export_range(0.0, 1.0, 0.01) var grass_density := 1.0:
	set(value):
		grass_density = clampf(value, 0.0, 1.0)
		apply_grass_density()


func _ready():

	apply_grass_density()


func apply_grass_density():

	if not is_inside_tree() or not has_node("Grass"):
		return

	var grass := $Grass as MultiMeshInstance3D

	if grass.multimesh == null:
		return

	var max_blades := grass.multimesh.instance_count
	grass.multimesh.visible_instance_count = roundi(max_blades * grass_density)
