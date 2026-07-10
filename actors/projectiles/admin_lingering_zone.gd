extends Area3D

@export var radius := 2.25
@export var lifetime := 5.0
@export var zone_color := Color(0.0, 0.0, 0.0, 0.5)
@export var footprint_color := Color(0.0, 0.0, 0.0, 0.5)

var age := 0.0
var dome_mesh: MeshInstance3D
var footprint_mesh: MeshInstance3D
var zone_material: StandardMaterial3D
var footprint_material: StandardMaterial3D
var collision_shape: CollisionShape3D


func _ready():

	name = "AdminLingeringZone"
	monitoring = true
	monitorable = true
	body_entered.connect(on_body_entered)
	area_entered.connect(on_area_entered)

	collision_shape = CollisionShape3D.new()
	collision_shape.name = "ZoneShape"
	var sphere_shape := SphereShape3D.new()
	sphere_shape.radius = radius
	collision_shape.shape = sphere_shape
	add_child(collision_shape)

	dome_mesh = MeshInstance3D.new()
	dome_mesh.name = "ZoneDome"
	var dome := SphereMesh.new()
	dome.radius = radius
	dome.height = radius * 2.0
	dome_mesh.mesh = dome
	add_child(dome_mesh)

	zone_material = make_zone_material(zone_color)
	dome_mesh.material_override = zone_material

	footprint_mesh = MeshInstance3D.new()
	footprint_mesh.name = "ZoneFootprint"
	var footprint := CylinderMesh.new()
	footprint.top_radius = radius
	footprint.bottom_radius = radius
	footprint.height = 0.018
	footprint.radial_segments = 48
	footprint_mesh.mesh = footprint
	footprint_mesh.position = Vector3(0.0, 0.012, 0.0)
	add_child(footprint_mesh)

	footprint_material = make_zone_material(footprint_color)
	footprint_mesh.material_override = footprint_material


func _process(delta):

	age += delta

	var progress := clampf(age / lifetime, 0.0, 1.0)
	var alpha_scale := 1.0 - EasingGadget.ease_in_cubic(progress)

	set_material_alpha(zone_material, zone_color.a * alpha_scale)
	set_material_alpha(footprint_material, footprint_color.a * alpha_scale)

	if progress >= 1.0:
		queue_free()


func configure(
	zone_radius: float,
	zone_lifetime: float,
	color := Color(0.0, 0.0, 0.0, 0.5)
):

	radius = zone_radius
	lifetime = zone_lifetime
	zone_color = color
	footprint_color = color

	if collision_shape != null and collision_shape.shape is SphereShape3D:
		collision_shape.shape.radius = radius

	if dome_mesh != null and dome_mesh.mesh is SphereMesh:
		dome_mesh.mesh.radius = radius
		dome_mesh.mesh.height = radius * 2.0

	if footprint_mesh != null and footprint_mesh.mesh is CylinderMesh:
		footprint_mesh.mesh.top_radius = radius
		footprint_mesh.mesh.bottom_radius = radius

	if zone_material != null:
		zone_material.albedo_color = zone_color

	if footprint_material != null:
		footprint_material.albedo_color = footprint_color


func on_body_entered(body: Node):

	var identity_node = IdentityGadget.find_identity_node(body)

	GoblinConsole.say(str(
		"[ZONE] touched ",
		IdentityGadget.format_brief(identity_node)
	))


func on_area_entered(area: Area3D):

	var identity_node = IdentityGadget.find_identity_node(area)

	GoblinConsole.say(str(
		"[ZONE] touched ",
		IdentityGadget.format_brief(identity_node)
	))


func make_zone_material(color: Color) -> StandardMaterial3D:

	var material := StandardMaterial3D.new()
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	return material


func set_material_alpha(material: StandardMaterial3D, alpha: float):

	if material == null:
		return

	var faded_color := material.albedo_color
	faded_color.a = alpha
	material.albedo_color = faded_color
