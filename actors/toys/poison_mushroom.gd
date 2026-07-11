extends MushroomTorch

class_name PoisonMushroom

@export var min_lifetime := 4.5
@export var max_lifetime := 5.5

var lifetime := 5.0
var age := 0.0


func _ready():

	lifetime = randf_range(min_lifetime, max_lifetime)
	glow_color = Color(0.55, 0.2, 0.95, 1.0)
	fog_clear_enabled = false
	is_planted = true
	charges = 1
	apply_torch_values()


func _process(delta: float):

	age += delta

	if age >= lifetime:
		queue_free()


func set_identity_meta():

	set_meta("tool_key", "poison_mushroom")
	set_meta("label", "Poison Mushroom")
	set_meta("kind", "hazard_mushroom")
	set_meta("category", "hazards")
	set_meta("tags", ["fungal", "poison", "hazard", "zone_piece"])
	set_meta("interactions", ["inspect"])
	set_meta("tool", "poison_mushroom")


func get_torch_label() -> String:

	return "Poison Mushroom"


func build_cap_material() -> StandardMaterial3D:

	var material := StandardMaterial3D.new()
	material.albedo_color = glow_color
	material.roughness = 0.8
	return material


func update_fog_clear():

	if fog_clear_volume != null:
		fog_clear_volume.visible = false


func configure_as_poison_patch(surface_normal: Vector3):

	is_planted = true
	charges = 1
	fog_clear_enabled = false
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_basis = build_basis_from_y_axis(surface_normal.normalized())
	apply_torch_values()
