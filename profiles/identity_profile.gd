@tool
extends Resource
class_name IdentityProfile

@export var key := "none"
@export var label := "Unknown Thing"
@export var kind := "unknown"
@export var category := "unknown"
@export var tags: Array[String] = []
@export var interactions: Array[String] = ["inspect"]
