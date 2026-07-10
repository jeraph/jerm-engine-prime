@tool
extends Resource
class_name ForceProfile

@export_enum("none", "push", "pull", "launch_up", "pull_then_pop", "ping", "pepper", "skewer") var mode := "push"
@export var strength := 8.0
