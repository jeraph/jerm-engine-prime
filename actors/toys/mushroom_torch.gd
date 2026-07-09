@tool
extends RigidBody3D
class_name MushroomTorch

@export var is_planted := false:
	set(value):
		is_planted = value
		apply_torch_values()
@export_range(0, 5, 1) var charges := 1:
	set(value):
		charges = clampi(value, 0, max_charges)
		apply_torch_values()
@export_range(1, 5, 1) var max_charges := 5:
	set(value):
		max_charges = clampi(value, 1, 5)
		charges = clampi(charges, 0, max_charges)
		apply_torch_values()
@export var glow_color := Color(0.45, 1.0, 0.78, 1.0)
@export_group("Fog Clearing")
@export var fog_clear_enabled := true
@export var fog_clear_radius := 40
@export var fog_clear_density := 0.13
@export var fog_clear_edge_fade := 0.85
@export var fog_clear_fade_speed := 1.2

var fog_clear_volume: FogVolume
var fog_clear_material: FogMaterial
var current_fog_clear_strength := 0.0


func _ready():

	apply_torch_values()
	set_process(fog_clear_enabled)


func _process(delta: float):

	if not fog_clear_enabled:
		return

	ensure_fog_clear_volume()
	var target_strength: float = 1.0

	current_fog_clear_strength = lerpf(
		current_fog_clear_strength,
		target_strength,
		1.0 - exp(-fog_clear_fade_speed * delta)
	)
	fog_clear_material.density = -fog_clear_density * current_fog_clear_strength


func apply_torch_values():

	if not is_inside_tree():
		return

	freeze = is_planted
	GravityGadget.apply_world_gravity(self)
	CollisionGadget.configure_item(self)
	set_identity_meta()
	update_visuals()
	update_materials()
	update_fog_clear()


func set_identity_meta():

	set_meta("tool_key", "mushroom_torch")
	set_meta("label", get_torch_label())
	set_meta("kind", "mushroom_torch")
	set_meta("category", "tools")
	set_meta("tags", ["tool", "fog", "mushroom_torch"])
	set_meta("interactions", ["inspect", "equip"])
	set_meta("tool", "mushroom_torch")
	set_meta("charges", charges)
	set_meta("max_charges", max_charges)
	set_meta("held_fog_clear_enabled", fog_clear_enabled)
	set_meta("held_fog_clear_radius", fog_clear_radius)
	set_meta("held_fog_clear_density", fog_clear_density)
	set_meta("held_fog_clear_edge_fade", fog_clear_edge_fade)


func get_torch_label() -> String:

	if is_planted:
		return "Seafoam Glow Mushroom"

	return str("Seafoam Glow Mushroom x", charges)


func update_visuals():

	var visible_count: int = 1

	for index in range(1, 6):
		var cap_path: String = str("Mushroom", index)

		if has_node(cap_path):
			var mushroom: Node3D = get_node(cap_path) as Node3D

			if mushroom != null:
				mushroom.visible = index <= visible_count


func update_materials():

	for index in range(1, 6):
		var cap_path: String = str("Mushroom", index, "/Cap")

		if has_node(cap_path):
			var cap: MeshInstance3D = get_node(cap_path) as MeshInstance3D

			if cap != null:
				cap.material_override = build_cap_material()


func build_cap_material() -> StandardMaterial3D:

	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = glow_color
	return material


func configure_as_planted(surface_normal: Vector3):

	is_planted = true
	charges = 1
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_basis = build_basis_from_y_axis(surface_normal.normalized())
	apply_torch_values()
	set_process(fog_clear_enabled)


func configure_as_carried_stack(new_charges: int):

	is_planted = false
	charges = new_charges
	apply_torch_values()
	set_process(false)


func copy_settings_from(source):

	if source == null:
		return

	glow_color = get_value_or(source, "glow_color", glow_color) as Color
	fog_clear_enabled = bool(get_value_or(source, "fog_clear_enabled", fog_clear_enabled))
	fog_clear_radius = float(get_value_or(source, "fog_clear_radius", fog_clear_radius))
	fog_clear_density = float(get_value_or(source, "fog_clear_density", fog_clear_density))
	fog_clear_edge_fade = float(get_value_or(source, "fog_clear_edge_fade", fog_clear_edge_fade))
	fog_clear_fade_speed = float(get_value_or(source, "fog_clear_fade_speed", fog_clear_fade_speed))
	apply_torch_values()


func get_value_or(source, property_name: String, fallback):

	if has_property(source, property_name):
		return source.get(property_name)

	return fallback


func has_property(source, property_name: String) -> bool:

	if source == null:
		return false

	for property in source.get_property_list():
		if property.get("name", "") == property_name:
			return true

	return false


func configure_as_world_pickup(surface_normal: Vector3):

	is_planted = false
	charges = 1
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_basis = build_basis_from_y_axis(surface_normal.normalized())
	apply_torch_values()
	set_process(fog_clear_enabled)


func update_fog_clear():

	if not fog_clear_enabled:
		if fog_clear_volume != null:
			fog_clear_volume.visible = false
		return

	ensure_fog_clear_volume()
	fog_clear_volume.visible = true
	fog_clear_volume.size = Vector3.ONE * fog_clear_radius


func ensure_fog_clear_volume():

	if (
		fog_clear_volume != null
		and is_instance_valid(fog_clear_volume)
		and fog_clear_material != null
	):
		return

	fog_clear_volume = FogVolume.new()
	fog_clear_volume.name = "SoftFogClearVolume"
	# Godot exposes FogVolume shape enums differently between builds.
	# 0 is the ellipsoid/sphere shape, which gives the mushroom a soft bubble.
	fog_clear_volume.shape = 0
	fog_clear_volume.size = Vector3.ONE * fog_clear_radius
	add_child(fog_clear_volume)

	fog_clear_material = FogMaterial.new()
	fog_clear_material.density = 0.0
	fog_clear_material.edge_fade = fog_clear_edge_fade
	fog_clear_material.albedo = Color.BLACK
	fog_clear_material.emission = Color.BLACK
	fog_clear_volume.material = fog_clear_material


func build_basis_from_y_axis(y_axis: Vector3) -> Basis:

	var up: Vector3 = y_axis.normalized()
	var forward: Vector3 = Vector3.FORWARD

	if absf(up.dot(forward)) > 0.95:
		forward = Vector3.RIGHT

	var right: Vector3 = forward.cross(up).normalized()
	var corrected_forward: Vector3 = up.cross(right).normalized()

	return Basis(
		right,
		up,
		corrected_forward
	)
