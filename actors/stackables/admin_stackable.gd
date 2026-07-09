@tool
extends RigidBody3D

@export_group("Workbench")
@export var profile: StackableProfile:
	set(value):
		profile = value
		sync_fields_from_profile()
		apply_workbench_values()

@export var apply_inspector_values := false:
	set(value):
		apply_inspector_values = false
		if value:
			apply_workbench_values()

@export_group("Identity")
@export var stackable_key := "basic_stackable_box"
@export var label := "Basic Stackable Box"
@export var kind := "stackable_world_prop"
@export var category := "world_props"
@export var tags: Array[String] = ["basic", "stackable", "world_prop"]
@export var interactions: Array[String] = ["inspect"]

@export_group("Visual")
@export_enum("box", "sphere", "cylinder", "capsule") var shape := "box"
@export var color := Color(0.46, 0.66, 0.72)
@export var prop_scale := Vector3(0.8, 0.8, 0.8)

@export_group("Physics")
@export_range(0.05, 100.0, 0.05) var prop_mass := 3.0
@export_range(0.0, 10.0, 0.05) var friction := 5.0
@export_range(0.0, 1.0, 0.01) var bounce := 0.0
@export_range(0.0, 20.0, 0.05) var prop_linear_damp := 3.0
@export_range(0.0, 20.0, 0.05) var prop_angular_damp := 8.0
@export_range(0.0, 4.0, 0.05) var prop_gravity_scale := 1.0

func _ready():

	if profile != null:
		sync_fields_from_profile()

	apply_workbench_values()


func sync_fields_from_profile():

	if profile == null:
		return

	stackable_key = profile.key
	label = profile.label
	kind = profile.kind
	category = profile.category
	tags = profile.tags
	interactions = profile.interactions
	shape = profile.shape
	color = profile.color
	prop_scale = profile.prop_scale
	prop_mass = profile.mass
	friction = profile.friction
	bounce = profile.bounce
	prop_linear_damp = profile.linear_damp
	prop_angular_damp = profile.angular_damp
	prop_gravity_scale = profile.gravity_scale


func apply_workbench_values():

	if (
		not is_inside_tree()
		or not has_node("MeshInstance3D")
		or not has_node("CollisionShape3D")
	):
		return

	var entry = build_entry_from_inspector()

	name = entry["label"].replace(" ", "")
	mass = entry["mass"]
	linear_damp = entry["linear_damp"]
	angular_damp = entry["angular_damp"]
	GravityGadget.apply_world_gravity(self)
	gravity_scale *= entry["gravity_scale"]
	physics_material_override = build_physics_material(entry)

	set_identity_meta(entry)
	CollisionGadget.configure_item(self)

	$MeshInstance3D.mesh = build_mesh(entry)
	$MeshInstance3D.material_override = build_visual_material(entry["color"])
	$CollisionShape3D.shape = build_collision_shape(entry)
	$MeshInstance3D.scale = Vector3.ONE
	$CollisionShape3D.scale = Vector3.ONE


func build_entry_from_inspector() -> Dictionary:

	return {
		"key": stackable_key,
		"label": label,
		"kind": kind,
		"category": category,
		"tags": tags,
		"interactions": interactions,
		"shape": shape,
		"color": color,
		"scale": prop_scale,
		"mass": prop_mass,
		"friction": friction,
		"bounce": bounce,
		"linear_damp": prop_linear_damp,
		"angular_damp": prop_angular_damp,
		"gravity_scale": prop_gravity_scale,
	}


func set_identity_meta(entry: Dictionary):

	# This is intentionally inspect-only. These props live in the world, so the
	# hotbar should understand them without trying to pocket them.
	set_meta("stackable_key", entry["key"])
	set_meta("label", entry["label"])
	set_meta("kind", entry["kind"])
	set_meta("category", entry["category"])
	set_meta("tags", entry["tags"])
	set_meta("interactions", entry["interactions"])


func build_mesh(entry: Dictionary):

	var current_scale = entry["scale"]

	match entry["shape"]:

		"sphere":
			var sphere := SphereMesh.new()
			sphere.radius = get_round_radius(current_scale)
			sphere.height = sphere.radius * 2.0
			return sphere

		"cylinder":
			var cylinder := CylinderMesh.new()
			cylinder.top_radius = get_horizontal_radius(current_scale)
			cylinder.bottom_radius = cylinder.top_radius
			cylinder.height = current_scale.y
			return cylinder

		"capsule":
			var capsule := CapsuleMesh.new()
			capsule.radius = get_horizontal_radius(current_scale)
			capsule.height = get_capsule_height(current_scale, capsule.radius)
			return capsule

		_:
			var box := BoxMesh.new()
			box.size = current_scale
			return box


func build_collision_shape(entry: Dictionary):

	var current_scale = entry["scale"]

	match entry["shape"]:

		"sphere":
			var sphere := SphereShape3D.new()
			sphere.radius = get_round_radius(current_scale)
			return sphere

		"cylinder":
			var cylinder := CylinderShape3D.new()
			cylinder.radius = get_horizontal_radius(current_scale)
			cylinder.height = current_scale.y
			return cylinder

		"capsule":
			var capsule := CapsuleShape3D.new()
			capsule.radius = get_horizontal_radius(current_scale)
			capsule.height = get_capsule_height(current_scale, capsule.radius)
			return capsule

		_:
			var box := BoxShape3D.new()
			box.size = current_scale
			return box


func get_round_radius(current_scale: Vector3) -> float:

	return maxf(maxf(current_scale.x, current_scale.y), current_scale.z) * 0.5


func get_horizontal_radius(current_scale: Vector3) -> float:

	return maxf(current_scale.x, current_scale.z) * 0.5


func get_capsule_height(current_scale: Vector3, radius: float) -> float:

	return maxf(current_scale.y, radius * 2.0)


func build_visual_material(material_color: Color):

	var material := StandardMaterial3D.new()
	material.albedo_color = material_color
	return material


func build_physics_material(entry: Dictionary):

	var material := PhysicsMaterial.new()
	material.friction = entry["friction"]
	material.bounce = entry["bounce"]
	return material
