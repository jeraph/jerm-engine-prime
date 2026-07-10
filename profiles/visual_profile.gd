@tool
extends Resource
class_name VisualProfile

@export_enum("sphere", "box", "capsule") var shape := "sphere"
@export var color := Color(0.92, 0.72, 0.28)
@export var scale := Vector3(0.55, 0.55, 0.55)
@export var mesh: Mesh
@export var material: Material
