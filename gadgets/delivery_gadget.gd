@tool
extends Object
class_name DeliveryGadget

const DEFAULT_GRAVITY_PROFILE = preload("res://profiles/default_gravity_profile.tres")
const DEFAULT_DELIVERY_PROFILE = preload("res://profiles/default_delivery_profile.tres")

const MODE_AUTHORED = "authored"
const MODE_GRAVITY = "gravity"
const MODE_VELOCITY = "velocity"
const MISSILE_BLEND_SPEED_MULTIPLIER = 1.55

static func launch(
	projectile,
	item,
	camera: Camera3D,
	exclude := [],
	direction := Vector3.ZERO,
	origin = null,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
):

	# DeliveryGadget is the motion choreographer. It does not care if the thing
	# being moved is a bomb, pebble, dart, coin, or future nonsense shard. It
	# reads the recipe, tells the projectile how to start, and the projectile
	# performs that motion until impact, timeout, or handoff.
	var launch_origin = camera.global_position

	if origin != null:
		launch_origin = origin

	var launch_direction = direction

	if launch_direction == Vector3.ZERO:
		launch_direction = -camera.global_transform.basis.z

	projectile.launch_from_item(
		item,
		camera,
		exclude,
		launch_direction,
		launch_origin,
		charge_multiplier
	)

	if should_use_gravity_delivery(item) or delivery_blend > 0.0:
		projectile.configure_gravity_delivery(
			build_delivery_packet(
				item,
				launch_direction,
				charge_multiplier,
				delivery_blend
			)
		)


static func should_use_gravity_delivery(item) -> bool:

	if item.has_meta("delivery_profile"):
		var profile = item.get_meta("delivery_profile")

		if profile is DeliveryProfile:
			return profile.use_gravity_delivery

	var delivery_motion = get_meta_or(item, "delivery_motion", MODE_VELOCITY)

	# "authored" stays as a temporary old-key alias for any saved scene or item
	# that has not caught up with today's simpler gravity delivery.
	return delivery_motion == MODE_GRAVITY or delivery_motion == MODE_AUTHORED


static func build_delivery_packet(
	item,
	direction: Vector3,
	charge_multiplier := 1.0,
	delivery_blend := 0.0
) -> Dictionary:

	var profile = get_meta_or(item, "delivery_profile", null)
	var blend: float = clampf(delivery_blend, 0.0, 1.0)

	if profile is DeliveryProfile:
		var profile_speed: float = lerpf(
			profile.speed,
			profile.speed * MISSILE_BLEND_SPEED_MULTIPLIER,
			blend
		)
		var profile_up_boost: float = lerpf(profile.up_boost, 0.0, blend)
		var profile_gravity_scale: float = lerpf(
			get_profile_gravity_scale(profile),
			0.0,
			blend
		)
		return {
			"direction": get_aim_direction(direction),
			"speed": profile_speed * charge_multiplier,
			"up_boost": profile_up_boost * charge_multiplier,
			"gravity_scale": profile_gravity_scale,
			"gravity_strength": get_profile_gravity_strength(profile),
		}

	var base_speed: float = get_meta_or(
		item,
		"delivery_speed",
		get_meta_or(item, "projectile_speed", get_default_delivery_speed())
	)
	var base_up_boost: float = get_meta_or(
		item,
		"delivery_up_boost",
		get_meta_or(item, "projectile_up_boost", get_default_delivery_up_boost())
	)
	var base_gravity_scale: float = get_meta_or(
		item,
		"delivery_gravity_scale",
		get_default_gravity_scale()
	)

	return {
		"direction": get_aim_direction(direction),
		"speed": lerpf(
			base_speed,
			base_speed * MISSILE_BLEND_SPEED_MULTIPLIER,
			blend
		) * charge_multiplier,
		"up_boost": lerpf(base_up_boost, 0.0, blend) * charge_multiplier,
		"gravity_scale": lerpf(base_gravity_scale, 0.0, blend),
		"gravity_strength": get_meta_or(
			item,
			"delivery_gravity_strength",
			get_default_gravity_strength()
		),
	}


static func get_meta_or(item, key: String, fallback):

	# Godot logs an error when get_meta asks for a missing key. Optional bomb
	# recipe knobs should feel absent, not broken, so we check the receipt first.
	if item != null and item.has_meta(key):
		return item.get_meta(key)

	return fallback


static func get_aim_direction(direction: Vector3) -> Vector3:

	if direction == Vector3.ZERO:
		return Vector3.FORWARD

	return direction.normalized()


static func get_profile_gravity_scale(profile: DeliveryProfile) -> float:

	if profile.override_gravity_scale:
		return profile.gravity_scale

	return get_default_gravity_scale()


static func get_profile_gravity_strength(profile: DeliveryProfile) -> float:

	if profile.override_gravity_strength:
		return profile.gravity_strength

	return get_default_gravity_strength()


static func get_default_gravity_scale() -> float:

	if DEFAULT_GRAVITY_PROFILE is GravityProfile:
		return DEFAULT_GRAVITY_PROFILE.projectile_gravity_scale

	return 1.0


static func get_default_gravity_strength() -> float:

	if DEFAULT_GRAVITY_PROFILE is GravityProfile:
		return DEFAULT_GRAVITY_PROFILE.projectile_gravity_strength

	return 18.0


static func get_default_delivery_speed() -> float:

	if DEFAULT_DELIVERY_PROFILE is DeliveryProfile:
		return DEFAULT_DELIVERY_PROFILE.speed

	return 18.0


static func get_default_delivery_up_boost() -> float:

	if DEFAULT_DELIVERY_PROFILE is DeliveryProfile:
		return DEFAULT_DELIVERY_PROFILE.up_boost

	return 9.0
