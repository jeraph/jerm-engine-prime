@tool
extends Resource
class_name ImpactResponseProfile

@export_enum("explode", "bounce", "sticky", "pool", "spawn_item", "burst") var response_kind := "explode"
@export var explode_on_impact := true
@export var bounce_count := 0
@export var bounce_energy := 0.8
@export var pierce_count := 0
@export var stick_on_hit := false
@export var zone_radius := 2.25
@export var zone_lifetime := 5.0
@export var zone_color := Color(0.0, 0.0, 0.0, 0.5)
@export var patch_count := 12
@export var patch_radius := 2.25
