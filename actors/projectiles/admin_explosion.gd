extends Node3D

@export var radius := 1.35
@export var lifetime := 0.28
@export var color := Color(1.0, 0.82, 0.28, 0.45)
@export var force_mode := ForceGadget.MODE_PUSH
@export var force_strength := 8.0

var age := 0.0
var mesh_instance: MeshInstance3D
var material: StandardMaterial3D
var has_applied_force := false

func _ready():

	# This is only the visual "pop receipt" for now. Later this same actor can
	# become the actual area-of-effect brain: query bodies in a sphere, apply
	# forces, deal damage, feed essence, whatever the bomb ID says.
	mesh_instance = MeshInstance3D.new()
	mesh_instance.mesh = SphereMesh.new()
	mesh_instance.name = "ExplosionSphere"
	add_child(mesh_instance)

	material = StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	mesh_instance.material_override = material

	scale = Vector3.ZERO


func _process(delta):

	age += delta

	var progress = clampf(age / lifetime, 0.0, 1.0)
	var eased_progress = EasingGadget.ease_out_cubic(progress)

	scale = Vector3.ONE * radius * eased_progress

	var faded_color = color
	faded_color.a = color.a * (1.0 - progress)
	material.albedo_color = faded_color

	if progress >= 1.0:
		queue_free()


func configure(
	explosion_radius: float,
	explosion_color: Color,
	explosion_force_mode := ForceGadget.MODE_PUSH,
	explosion_force_strength := 8.0
):

	radius = explosion_radius
	color = explosion_color
	force_mode = explosion_force_mode
	force_strength = explosion_force_strength

	if material != null:
		material.albedo_color = color

	apply_force_once()


func apply_force_once():

	if has_applied_force:
		return

	if not is_inside_tree():
		return

	has_applied_force = true

	ForceGadget.apply_sphere(
		global_position,
		radius,
		{
			"mode": force_mode,
			"strength": force_strength,
		},
		get_world_3d()
	)
