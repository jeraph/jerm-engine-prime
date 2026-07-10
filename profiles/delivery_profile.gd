@tool
extends Resource
class_name DeliveryProfile

@export_enum("lob", "shotgun", "missile", "hitscan", "beam") var delivery_kind := "lob"
@export var use_gravity_delivery := true
@export var speed := 18.0
@export var up_boost := 9.0
@export var range := 80.0
@export var lifetime := 4.0
@export var spread_count := 1
@export var spread_degrees := 0.0
@export var override_gravity_scale := false
@export var gravity_scale := 1.0
@export var override_gravity_strength := false
@export var gravity_strength := 18.0
