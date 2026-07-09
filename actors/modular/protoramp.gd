@tool
extends StaticBody3D

@export_group("Ramp Shape")
@export_range(0.25, 64.0, 0.25) var ramp_length := 6.0:
	set(value):
		ramp_length = maxf(value, 0.25)
		apply_ramp_values()
@export_range(0.0, 32.0, 0.25) var ramp_height := 2.0:
	set(value):
		ramp_height = maxf(value, 0.0)
		apply_ramp_values()
@export_range(0.25, 32.0, 0.25) var ramp_width := 3.0:
	set(value):
		ramp_width = maxf(value, 0.25)
		apply_ramp_values()
@export_range(0.0, 8.0, 0.05) var bottom_lip_length := 0.35:
	set(value):
		bottom_lip_length = maxf(value, 0.0)
		apply_ramp_values()
@export_range(0.0, 8.0, 0.05) var top_lip_length := 0.45:
	set(value):
		top_lip_length = maxf(value, 0.0)
		apply_ramp_values()
@export_range(0.0, 4.0, 0.05) var platform_overlap := 0.25:
	set(value):
		platform_overlap = maxf(value, 0.0)
		apply_ramp_values()
@export var live_update_in_editor := true

@export_group("Identity")
@export var label := "ProtoRamp"
@export var kind := "protoramp"
@export var category := "structure"
@export var tags: Array[String] = ["protoramp", "ramp", "structure", "can_stand_on"]
@export var interactions: Array[String] = ["inspect", "walk_on"]


func _ready():

	apply_ramp_values()


func _process(_delta):

	if Engine.is_editor_hint() and live_update_in_editor:
		apply_ramp_values()


func apply_ramp_values():

	if (
		not is_inside_tree()
		or not has_node("CollisionShape3D")
		or not has_node("RampMesh")
	):
		return

	var vertices: Array[Vector3] = build_ramp_vertices()
	var mesh: ArrayMesh = build_ramp_mesh(vertices)
	var shape := ConvexPolygonShape3D.new()

	shape.points = PackedVector3Array(vertices)
	$RampMesh.mesh = mesh
	$CollisionShape3D.shape = shape
	update_identity()


func build_ramp_vertices() -> Array[Vector3]:

	var half_width: float = ramp_width * 0.5
	var low_z: float = bottom_lip_length
	var high_z: float = -(ramp_length + top_lip_length + platform_overlap)
	var high_slope_z: float = -ramp_length
	var floor_y := 0.0

	return [
		Vector3(-half_width, floor_y, low_z),
		Vector3(half_width, floor_y, low_z),
		Vector3(-half_width, floor_y, high_z),
		Vector3(half_width, floor_y, high_z),
		Vector3(-half_width, ramp_height, high_slope_z),
		Vector3(half_width, ramp_height, high_slope_z),
		Vector3(-half_width, ramp_height, high_z),
		Vector3(half_width, ramp_height, high_z),
	]


func build_ramp_mesh(vertices: Array[Vector3]) -> ArrayMesh:

	var low_left: Vector3 = vertices[0]
	var low_right: Vector3 = vertices[1]
	var floor_high_left: Vector3 = vertices[2]
	var floor_high_right: Vector3 = vertices[3]
	var slope_high_left: Vector3 = vertices[4]
	var slope_high_right: Vector3 = vertices[5]
	var top_back_left: Vector3 = vertices[6]
	var top_back_right: Vector3 = vertices[7]
	var triangle_vertices := PackedVector3Array([
		# Walkable slope, including the small flat bottom lip.
		low_left, slope_high_left, slope_high_right,
		low_left, slope_high_right, low_right,

		# Flat top lip/overlap for easier platform handoff.
		slope_high_left, top_back_left, top_back_right,
		slope_high_left, top_back_right, slope_high_right,

		# Tall back face.
		floor_high_left, floor_high_right, top_back_right,
		floor_high_left, top_back_right, top_back_left,

		# Bottom face.
		low_left, floor_high_right, floor_high_left,
		low_left, low_right, floor_high_right,

		# Side caps.
		low_left, floor_high_left, top_back_left,
		low_left, top_back_left, slope_high_left,
		low_right, slope_high_right, top_back_right,
		low_right, top_back_right, floor_high_right,
	])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = triangle_vertices

	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func update_identity():

	set_meta("label", label)
	set_meta("kind", kind)
	set_meta("category", category)
	set_meta("tags", tags)
	set_meta("interactions", interactions)
