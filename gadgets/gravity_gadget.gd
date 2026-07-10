@tool
extends Object
class_name GravityGadget

const DEFAULT_GRAVITY_PROFILE = preload("res://profiles/default_gravity_profile.tres")

static func get_world_gravity_strength() -> float:

	if DEFAULT_GRAVITY_PROFILE is GravityProfile:
		return DEFAULT_GRAVITY_PROFILE.projectile_gravity_strength

	return ProjectSettings.get_setting("physics/3d/default_gravity")


static func get_world_gravity_scale() -> float:

	if DEFAULT_GRAVITY_PROFILE is GravityProfile:
		return DEFAULT_GRAVITY_PROFILE.projectile_gravity_scale

	return 1.0


static func get_world_gravity_acceleration() -> float:

	return get_world_gravity_strength() * get_world_gravity_scale()


static func get_rigid_body_gravity_scale() -> float:

	var project_gravity = ProjectSettings.get_setting("physics/3d/default_gravity")

	if is_zero_approx(project_gravity):
		return get_world_gravity_scale()

	return (
		get_world_gravity_acceleration()
	) / project_gravity


static func apply_world_gravity(body):

	if body is RigidBody3D:
		body.gravity_scale = get_rigid_body_gravity_scale()
