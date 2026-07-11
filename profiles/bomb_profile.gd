@tool
extends Resource
class_name BombProfile

@export var key := "default_bomb"
@export var label := "Default Bomb"
@export var kind := "bomb_template"
@export var category := "tools"
@export var tags: Array[String] = ["bomb", "default", "template"]
@export var interactions: Array[String] = ["inspect", "equip", "test_bomb"]

@export_group("Card Slots")
@export var identity_profile: IdentityProfile
@export var visual_profile: VisualProfile
@export var delivery_profile: DeliveryProfile
@export var impact_response_profile: ImpactResponseProfile
@export var explosion_profile: ExplosionProfile
@export var force_profile: ForceProfile

@export_group("Raw Identity")
@export var casing := "default"
@export var delivery := "lob"
@export var modifiers: Array[String] = []
@export var trigger := "impact"
@export var idle := "none"
@export var outcome := "force_volume"

@export_group("Raw Visual")
@export_enum("sphere", "box", "capsule") var shape := "sphere"
@export var effects: Array[String] = []
@export var color := Color(0.82, 0.42, 0.2)
@export var scale := Vector3(0.55, 0.55, 0.55)

@export_group("Raw Delivery")
@export var projectile_range := 80.0
@export var projectile_speed := 18.0
@export var projectile_lifetime := 4.0
@export var projectile_up_boost := 0.0

@export_group("Raw Impact")
@export var projectile_bounce_count := 0
@export var projectile_bounce_energy := 0.8
@export var projectile_pierce_count := 0
@export var projectile_stick_on_hit := false
@export var projectile_spread_count := 1
@export var projectile_spread_degrees := 0.0

@export_enum("hitscan", "gravity", "velocity") var delivery_motion := "gravity"
@export var override_gravity_scale := false
@export var delivery_gravity_scale := 1.0
@export var override_gravity_strength := false
@export var delivery_gravity_strength := 18.0

@export_group("Raw Explosion")
@export var explosion_radius := 1.35
@export var explosion_color := Color(1.0, 0.82, 0.28, 0.45)

@export_group("Raw Force")
@export_enum("none", "push", "pull", "launch_up", "pull_then_pop", "ping", "pepper", "skewer") var force := "push"
@export var force_strength := 8.0

func to_entry_dictionary() -> Dictionary:

	var entry = {
		"label": get_label(),
		"kind": get_kind(),
		"category": get_category(),
		"tags": get_tags(),
		"interactions": get_interactions(),
		"casing": casing,
		"delivery": get_delivery_kind(),
		"modifiers": modifiers,
		"trigger": trigger,
		"idle": idle,
		"outcome": outcome,
		"impact_kind": get_impact_kind(),
		"explode_on_impact": get_explode_on_impact(),
		"shape": get_shape(),
		"force": get_force_mode(),
		"force_strength": get_force_strength(),
		"effects": effects,
		"color": get_color(),
		"scale": get_scale(),
		"mesh": get_mesh(),
		"material": get_material(),
		"explosion_radius": get_explosion_radius(),
		"explosion_color": get_explosion_color(),
	}

	if get_delivery_kind() == "hitscan":
		entry["projectile_range"] = get_projectile_range()
	else:
		entry["projectile_speed"] = get_projectile_speed()
		entry["projectile_lifetime"] = get_projectile_lifetime()
		entry["delivery_motion"] = get_delivery_motion()

	if not is_zero_approx(get_projectile_up_boost()):
		entry["projectile_up_boost"] = get_projectile_up_boost()

	if get_projectile_bounce_count() > 0:
		entry["projectile_bounce_count"] = get_projectile_bounce_count()
		entry["projectile_bounce_energy"] = get_projectile_bounce_energy()

	if get_projectile_pierce_count() > 0:
		entry["projectile_pierce_count"] = get_projectile_pierce_count()

	if get_projectile_stick_on_hit():
		entry["projectile_stick_on_hit"] = get_projectile_stick_on_hit()

	if impact_response_profile != null:
		entry["impact_response_profile"] = impact_response_profile
		entry["zone_radius"] = impact_response_profile.zone_radius
		entry["zone_lifetime"] = impact_response_profile.zone_lifetime
		entry["zone_color"] = impact_response_profile.zone_color
		entry["patch_count"] = impact_response_profile.patch_count
		entry["patch_radius"] = impact_response_profile.patch_radius

	if get_projectile_spread_count() > 1:
		entry["projectile_spread_count"] = get_projectile_spread_count()
		entry["projectile_spread_degrees"] = get_projectile_spread_degrees()

	if delivery_profile != null:
		entry["delivery_profile"] = delivery_profile

	if override_gravity_scale:
		entry["delivery_gravity_scale"] = delivery_gravity_scale

	if override_gravity_strength:
		entry["delivery_gravity_strength"] = delivery_gravity_strength

	return entry


func get_label() -> String:

	if identity_profile != null:
		return identity_profile.label

	return label


func get_kind() -> String:

	if identity_profile != null:
		return identity_profile.kind

	return kind


func get_category() -> String:

	if identity_profile != null:
		return identity_profile.category

	return category


func get_tags() -> Array:

	if identity_profile != null:
		return identity_profile.tags

	return tags


func get_interactions() -> Array:

	if identity_profile != null:
		return identity_profile.interactions

	return interactions


func get_shape() -> String:

	if visual_profile != null:
		return visual_profile.shape

	return shape


func get_color() -> Color:

	if visual_profile != null:
		return visual_profile.color

	return color


func get_scale() -> Vector3:

	if visual_profile != null:
		return visual_profile.scale

	return scale


func get_mesh():

	if visual_profile != null:
		return visual_profile.mesh

	return null


func get_material():

	if visual_profile != null:
		return visual_profile.material

	return null


func get_delivery_kind() -> String:

	if delivery_profile != null:
		return delivery_profile.delivery_kind

	return delivery


func get_projectile_range() -> float:

	if delivery_profile != null:
		return delivery_profile.range

	return projectile_range


func get_projectile_speed() -> float:

	if delivery_profile != null:
		return delivery_profile.speed

	return projectile_speed


func get_projectile_lifetime() -> float:

	if delivery_profile != null:
		return delivery_profile.lifetime

	return projectile_lifetime


func get_projectile_up_boost() -> float:

	if delivery_profile != null:
		return delivery_profile.up_boost

	return projectile_up_boost


func get_delivery_motion() -> String:

	if delivery_profile != null:
		if delivery_profile.use_gravity_delivery:
			return "gravity"

		return "velocity"

	return delivery_motion


func get_projectile_spread_count() -> int:

	if delivery_profile != null:
		return delivery_profile.spread_count

	return projectile_spread_count


func get_projectile_spread_degrees() -> float:

	if delivery_profile != null:
		return delivery_profile.spread_degrees

	return projectile_spread_degrees


func get_projectile_bounce_count() -> int:

	if impact_response_profile != null:
		return impact_response_profile.bounce_count

	return projectile_bounce_count


func get_projectile_bounce_energy() -> float:

	if impact_response_profile != null:
		return impact_response_profile.bounce_energy

	return projectile_bounce_energy


func get_projectile_pierce_count() -> int:

	if impact_response_profile != null:
		return impact_response_profile.pierce_count

	return projectile_pierce_count


func get_projectile_stick_on_hit() -> bool:

	if impact_response_profile != null:
		return impact_response_profile.stick_on_hit

	return projectile_stick_on_hit


func get_impact_kind() -> String:

	if impact_response_profile != null:
		return impact_response_profile.response_kind

	return ImpactGadget.KIND_EXPLODE


func get_explode_on_impact() -> bool:

	if impact_response_profile != null:
		return impact_response_profile.explode_on_impact

	return true


func get_force_mode() -> String:

	if force_profile != null:
		return force_profile.mode

	if explosion_profile != null and explosion_profile.force_profile != null:
		return explosion_profile.force_profile.mode

	return force


func get_force_strength() -> float:

	if force_profile != null:
		return force_profile.strength

	if explosion_profile != null and explosion_profile.force_profile != null:
		return explosion_profile.force_profile.strength

	return force_strength


func get_explosion_radius() -> float:

	if explosion_profile != null:
		return explosion_profile.radius

	return explosion_radius


func get_explosion_color() -> Color:

	if explosion_profile != null:
		return explosion_profile.color

	return explosion_color
