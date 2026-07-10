@tool
extends Resource
class_name GravityProfile

# The universal gravity recipe for JermEngine toys.
# Change this resource in the editor, and every gravity-delivered object that
# has not explicitly overridden gravity will inherit the new feel.
@export var projectile_gravity_strength := 18.0
@export var projectile_gravity_scale := 1.0
