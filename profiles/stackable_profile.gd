@tool
extends Resource
class_name StackableProfile

@export_group("Identity")
@export var key := "basic_stackable_box"
@export var label := "Basic Stackable Box"
@export var kind := "stackable_world_prop"
@export var category := "world_props"
@export var tags: Array[String] = ["basic", "stackable", "world_prop", "can_stand_on"]
@export var interactions: Array[String] = ["inspect"]

@export_group("Visual")
@export_enum("box", "sphere", "cylinder", "capsule") var shape := "box"
@export var color := Color(0.46, 0.66, 0.72)
@export var prop_scale := Vector3(0.8, 0.8, 0.8)

@export_group("Physics")
@export_range(0.05, 100.0, 0.05) var mass := 3.0
@export_range(0.0, 10.0, 0.05) var friction := 5.0
@export_range(0.0, 1.0, 0.01) var bounce := 0.0
@export_range(0.0, 20.0, 0.05) var linear_damp := 3.0
@export_range(0.0, 20.0, 0.05) var angular_damp := 8.0
@export_range(0.0, 4.0, 0.05) var gravity_scale := 1.0

func to_entry_dictionary() -> Dictionary:

	return {
		"key": key,
		"label": label,
		"kind": kind,
		"category": category,
		"tags": tags,
		"interactions": interactions,
		"shape": shape,
		"color": color,
		"scale": prop_scale,
		"mass": mass,
		"friction": friction,
		"bounce": bounce,
		"linear_damp": linear_damp,
		"angular_damp": angular_damp,
		"gravity_scale": gravity_scale,
	}
