@tool
extends RigidBody3D
class_name AdminMeleeWeapon

@export var label := "Basic Morningstar":
	set(value):
		label = value
		apply_workbench_values()
@export var tool_key := "basic_morningstar":
	set(value):
		tool_key = value
		apply_workbench_values()
@export var color_handle := Color(0.46, 0.31, 0.18, 1.0):
	set(value):
		color_handle = value
		apply_workbench_values()
@export var color_head := Color(0.52, 0.54, 0.58, 1.0):
	set(value):
		color_head = value
		apply_workbench_values()


func _ready():

	apply_workbench_values()
	play_world_animation()


func apply_workbench_values():

	if not is_inside_tree():
		return

	name = label.replace(" ", "")
	CollisionGadget.configure_item(self)
	set_identity_meta()
	apply_materials()


func set_identity_meta():

	set_meta("tool_key", tool_key)
	set_meta("label", label)
	set_meta("kind", "melee_weapon")
	set_meta("category", "tools")
	set_meta("tags", ["tool", "melee", "weapon", "morningstar"])
	set_meta("interactions", ["inspect", "equip"])
	set_meta("tool", "melee_weapon")
	set_meta("melee_style", "morningstar")


func apply_materials():

	if has_node("Handle"):
		var handle: MeshInstance3D = $Handle as MeshInstance3D
		handle.material_override = build_material(color_handle)

	if has_node("Head"):
		var head: MeshInstance3D = $Head as MeshInstance3D
		head.material_override = build_material(color_head)


func build_material(color: Color) -> StandardMaterial3D:

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.68
	return material


func play_world_animation():

	var animation_player := get_node_or_null("AnimationPlayer") as AnimationPlayer

	if (
		animation_player != null
		and animation_player.has_animation("World")
	):
		animation_player.play("World")
