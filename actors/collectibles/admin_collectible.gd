@tool
extends RigidBody3D

@export_range(0, 19, 1) var glossary_index := 0:
	set(value):
		glossary_index = clampi(value, 0, GlossaryBook.KEYS.size() - 1)
		glossary_key = GlossaryBook.get_key_by_index(glossary_index)
		apply_glossary_entry()

var glossary_key := "sample_junk_collectible"

func _ready():

	mass = 1.0
	linear_damp = 3.0
	angular_damp = 7.0
	GravityGadget.apply_world_gravity(self)
	apply_glossary_entry()

func apply_glossary_entry():

	if (
		not is_inside_tree()
		or not has_node("MeshInstance3D")
		or not has_node("CollisionShape3D")
	):
		return

	var entry = GlossaryBook.get_entry(glossary_key)

	name = entry["label"].replace(" ", "")
	set_meta("glossary_key", glossary_key)
	set_meta("label", entry["label"])
	set_meta("kind", entry["kind"])
	set_meta("category", entry["category"])
	set_meta("tags", entry["tags"])
	set_meta("interactions", entry["interactions"])
	set_meta("glossary_index", glossary_index)

	if entry.has("gold_value"):
		set_meta("gold_value", entry["gold_value"])
	elif has_meta("gold_value"):
		remove_meta("gold_value")

	CollisionGadget.configure_item(self)

	$MeshInstance3D.mesh = build_mesh(entry)
	$MeshInstance3D.material_override = build_material(entry["color"])
	$CollisionShape3D.shape = build_collision_shape(entry)
	$MeshInstance3D.scale = Vector3.ONE
	$CollisionShape3D.scale = Vector3.ONE

func build_mesh(entry):

	var item_scale = entry["scale"]

	match entry["shape"]:

		GlossaryBook.SHAPE_BOX:
			var box := BoxMesh.new()
			box.size = item_scale
			return box

		GlossaryBook.SHAPE_CAPSULE:
			var capsule := CapsuleMesh.new()
			capsule.radius = get_horizontal_radius(item_scale)
			capsule.height = get_capsule_height(item_scale, capsule.radius)
			return capsule

		_:
			var sphere := SphereMesh.new()
			sphere.radius = get_round_radius(item_scale)
			sphere.height = sphere.radius * 2.0
			return sphere

func build_collision_shape(entry):

	var item_scale = entry["scale"]

	match entry["shape"]:

		GlossaryBook.SHAPE_BOX:
			var box := BoxShape3D.new()
			box.size = item_scale
			return box

		GlossaryBook.SHAPE_CAPSULE:
			var capsule := CapsuleShape3D.new()
			capsule.radius = get_horizontal_radius(item_scale)
			capsule.height = get_capsule_height(item_scale, capsule.radius)
			return capsule

		_:
			var sphere := SphereShape3D.new()
			sphere.radius = get_round_radius(item_scale)
			return sphere


func get_round_radius(item_scale: Vector3) -> float:

	return maxf(maxf(item_scale.x, item_scale.y), item_scale.z) * 0.5


func get_horizontal_radius(item_scale: Vector3) -> float:

	return maxf(item_scale.x, item_scale.z) * 0.5


func get_capsule_height(item_scale: Vector3, radius: float) -> float:

	return maxf(item_scale.y, radius * 2.0)

func build_material(color):

	var material := StandardMaterial3D.new()
	material.albedo_color = color
	return material
