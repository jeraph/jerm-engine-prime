@tool
extends StaticBody3D

@export_group("Surface")
@export_range(0.25, 400.0, 0.25) var surface_length := 40.0:
	set(value):
		surface_length = maxf(value, 0.25)
		apply_surface_values()
		apply_grass_values()
@export_range(0.25, 400.0, 0.25) var surface_width := 40.0:
	set(value):
		surface_width = maxf(value, 0.25)
		apply_surface_values()
		apply_grass_values()
@export var show_ground := true:
	set(value):
		show_ground = value
		apply_surface_values()
@export_range(0.05, 2.0, 0.05) var floor_thickness := 0.25:
	set(value):
		floor_thickness = maxf(value, 0.05)
		apply_surface_values()

@export_group("Grass Target")
@export var player_path: NodePath:
	set(value):
		player_path = value
		apply_grass_values()

@export_group("Dynamic Grass")
@export_range(2.0, 120.0, 1.0) var active_radius := 28.0:
	set(value):
		active_radius = maxf(value, 2.0)
		apply_grass_values()
@export_range(2.0, 40.0, 1.0) var chunk_size := 10.0:
	set(value):
		chunk_size = maxf(value, 2.0)
		apply_grass_values()
@export_range(0.0, 80.0, 0.5) var blades_per_square_meter := 16.0:
	set(value):
		blades_per_square_meter = maxf(value, 0.0)
		apply_grass_values()
@export_range(0.05, 2.0, 0.05) var blade_width := 0.4:
	set(value):
		blade_width = maxf(value, 0.05)
		apply_grass_values()
@export_range(0.05, 2.0, 0.05) var min_blade_height := 0.28:
	set(value):
		min_blade_height = maxf(value, 0.05)
		max_blade_height = maxf(max_blade_height, min_blade_height)
		apply_grass_values()
@export_range(0.05, 2.0, 0.05) var max_blade_height := 0.55:
	set(value):
		max_blade_height = maxf(value, min_blade_height)
		apply_grass_values()
@export var random_seed := 1337:
	set(value):
		random_seed = value
		apply_grass_values()
@export_range(0.0, 60.0, 0.5) var distance_fade_width := 8.0:
	set(value):
		distance_fade_width = maxf(value, 0.0)
		apply_grass_values()


func _ready():

	apply_surface_values()
	apply_grass_values()


func apply_surface_values():

	if not is_inside_tree() or not has_node("Ground"):
		return

	var ground := $Ground as MeshInstance3D
	ground.visible = show_ground
	ground.position = Vector3.ZERO

	var mesh := PlaneMesh.new()
	mesh.size = Vector2(surface_length, surface_width)
	ground.mesh = mesh

	if has_node("CollisionShape3D"):
		var collision := $CollisionShape3D as CollisionShape3D
		var shape := collision.shape as BoxShape3D
		if shape == null:
			shape = BoxShape3D.new()
			collision.shape = shape
		shape.size = Vector3(surface_length, floor_thickness, surface_width)
		collision.position = Vector3(0.0, -floor_thickness * 0.5, 0.0)
		collision.scale = Vector3.ONE

	if has_node("MeshInstance3D"):
		var floor_visual := $MeshInstance3D as MeshInstance3D
		floor_visual.position = Vector3(0.0, -floor_thickness * 0.5, 0.0)
		floor_visual.scale = Vector3(surface_length, floor_thickness, surface_width)


func apply_grass_values():

	if not is_inside_tree() or not has_node("DynamicGrassPatch"):
		return

	var grass := $DynamicGrassPatch
	grass.player_path = player_path
	grass.limit_to_surface = true
	grass.surface_length = surface_length
	grass.surface_width = surface_width
	grass.active_radius = active_radius
	grass.chunk_size = chunk_size
	grass.blades_per_square_meter = blades_per_square_meter
	grass.blade_width = blade_width
	grass.min_blade_height = min_blade_height
	grass.max_blade_height = max_blade_height
	grass.random_seed = random_seed
	grass.distance_fade_width = distance_fade_width
