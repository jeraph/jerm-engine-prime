@tool
extends Resource
class_name ExplosionProfile

@export var radius := 1.35
@export var lifetime := 0.28
@export var color := Color(1.0, 0.82, 0.28, 0.45)
@export var force_profile: ForceProfile
