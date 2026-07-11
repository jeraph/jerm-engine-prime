@tool
extends RigidBody3D

@export_group("Workbench")
@export var bomb_index := 0:
	set(value):
		bomb_index = clampi(value, 0, BombTemplateBook.get_key_count() - 1)
		bomb_key = BombTemplateBook.get_key_by_index(bomb_index)
		if use_profile:
			profile = BombTemplateBook.get_profile(bomb_key)
			sync_fields_from_profile(profile, true)
		apply_workbench_values()

@export var use_profile := true
@export var profile: BombProfile:
	set(value):
		profile = value
		if use_profile:
			sync_fields_from_profile(profile, true)
		apply_workbench_values()

@export var apply_inspector_values := false:
	set(value):
		apply_inspector_values = false
		if value:
			apply_workbench_values()

@export var reset_from_profile := false:
	set(value):
		reset_from_profile = false
		if value:
			sync_fields_from_profile(profile, true)
			apply_workbench_values()

@export_group("Card Slots")
@export var identity_profile: IdentityProfile
@export var visual_profile: VisualProfile
@export var card_delivery_profile: DeliveryProfile
@export var impact_response_profile: ImpactResponseProfile
@export var card_explosion_profile: ExplosionProfile
@export var card_force_profile: ForceProfile

@export_group("Identity")
@export var bomb_key := "default_bomb"
@export var label := "Default Bomb"
@export var definition_id := "basic_bomb"
@export var kind := "bomb_template"
@export var category := "tools"
@export var tags: Array[String] = ["bomb", "default", "template"]
@export var interactions: Array[String] = ["inspect", "equip", "test_bomb"]

@export_group("Visual")
@export_enum("sphere", "box", "capsule") var shape := "sphere"
@export var color := Color(0.92, 0.72, 0.28)
@export var bomb_scale := Vector3(0.55, 0.55, 0.55)

@export_group("Bomb Flavor")
@export var casing := "default"
@export var delivery := "lob"
@export var modifiers: Array[String] = []
@export var trigger := "impact"
@export var idle := "none"
@export var outcome := "force_volume"
@export var effects: Array[String] = ["pop"]

@export_group("Delivery")
@export_enum("hitscan", "gravity", "velocity") var delivery_motion := "gravity"
@export var delivery_profile: DeliveryProfile
@export var projectile_range := 80.0
@export var projectile_speed := 18.0
@export var projectile_lifetime := 4.0
@export var projectile_up_boost := 9.0
@export var projectile_spread_count := 1
@export var projectile_spread_degrees := 0.0

@export_group("Impact")
@export var projectile_bounce_count := 0
@export var projectile_bounce_energy := 0.8
@export var projectile_pierce_count := 0
@export var projectile_stick_on_hit := false

@export_group("Gravity Overrides")
@export var override_gravity_scale := false
@export var delivery_gravity_scale := 1.0
@export var override_gravity_strength := false
@export var delivery_gravity_strength := 18.0

@export_group("Explosion")
@export var explosion_profile: ExplosionProfile
@export var explosion_radius := 1.35
@export var explosion_color := Color(0.92, 0.72, 0.28, 0.45)

@export_group("Force")
@export var force_profile: ForceProfile
@export_enum("none", "push", "pull", "launch_up", "pull_then_pop", "ping", "pepper", "skewer") var force := "push"
@export var force_strength := 8.0

var is_syncing_profile := false

func _ready():

	# AdminBomb is a real physics object in the world, but HotbarGadget can
	# freeze it while it is "in the pocket." Basically: alive on the floor,
	# asleep in the backpack.
	linear_damp = 4.0
	angular_damp = 8.0
	gravity_scale = 1.0

	if profile == null:
		profile = BombTemplateBook.get_profile(bomb_key)

	if use_profile:
		sync_fields_from_profile(profile, false)

	apply_workbench_values()


func sync_fields_from_profile(source_profile: BombProfile, overwrite_cards := false):

	if source_profile == null or is_syncing_profile:
		return

	is_syncing_profile = true

	bomb_key = source_profile.key
	if overwrite_cards or identity_profile == null:
		identity_profile = source_profile.identity_profile
	if overwrite_cards or visual_profile == null:
		visual_profile = source_profile.visual_profile
	if overwrite_cards or card_delivery_profile == null:
		card_delivery_profile = source_profile.delivery_profile
	if overwrite_cards or impact_response_profile == null:
		impact_response_profile = source_profile.impact_response_profile
	if overwrite_cards or card_explosion_profile == null:
		card_explosion_profile = source_profile.explosion_profile
	if overwrite_cards or card_force_profile == null:
		card_force_profile = source_profile.force_profile
	label = source_profile.get_label()
	kind = source_profile.get_kind()
	category = source_profile.get_category()
	tags = source_profile.get_tags()
	interactions = source_profile.get_interactions()
	casing = source_profile.casing
	delivery = get_delivery_kind()
	modifiers = source_profile.modifiers
	trigger = source_profile.trigger
	idle = source_profile.idle
	outcome = source_profile.outcome
	shape = source_profile.get_shape()
	effects = source_profile.effects
	color = source_profile.get_color()
	bomb_scale = source_profile.get_scale()
	projectile_range = get_projectile_range()
	projectile_speed = get_projectile_speed()
	projectile_lifetime = get_projectile_lifetime()
	projectile_up_boost = get_projectile_up_boost()
	projectile_bounce_count = get_projectile_bounce_count()
	projectile_bounce_energy = get_projectile_bounce_energy()
	projectile_pierce_count = get_projectile_pierce_count()
	projectile_stick_on_hit = get_projectile_stick_on_hit()
	projectile_spread_count = get_projectile_spread_count()
	projectile_spread_degrees = get_projectile_spread_degrees()
	delivery_motion = get_delivery_motion()
	delivery_profile = source_profile.delivery_profile
	override_gravity_scale = source_profile.override_gravity_scale
	delivery_gravity_scale = source_profile.delivery_gravity_scale
	override_gravity_strength = source_profile.override_gravity_strength
	delivery_gravity_strength = source_profile.delivery_gravity_strength
	explosion_profile = source_profile.explosion_profile
	explosion_radius = source_profile.get_explosion_radius()
	explosion_color = source_profile.get_explosion_color()
	force_profile = source_profile.force_profile
	force = source_profile.get_force_mode()
	force_strength = source_profile.get_force_strength()

	is_syncing_profile = false


func apply_workbench_values():

	if (
		not is_inside_tree()
		or not has_node("MeshInstance3D")
		or not has_node("CollisionShape3D")
	):
		return

	var entry = build_entry_from_inspector()

	name = get_label().replace(" ", "")
	set_identity_meta(entry)
	CollisionGadget.configure_item(self)
	clear_projectile_meta()
	set_projectile_meta(entry)

	$MeshInstance3D.mesh = build_mesh(entry)
	$MeshInstance3D.material_override = build_material(entry["color"], entry.get("material", null))
	$CollisionShape3D.shape = build_collision_shape(entry)
	$MeshInstance3D.scale = Vector3.ONE
	$CollisionShape3D.scale = Vector3.ONE


func build_entry_from_inspector() -> Dictionary:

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
		"scale": get_bomb_scale(),
		"mesh": get_visual_mesh(),
		"material": get_visual_material(),
		"explosion_radius": get_explosion_radius(),
		"explosion_color": get_explosion_color(),
	}

	if get_delivery_kind() == BombTemplateBook.DELIVERY_HITSCAN:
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

	if get_impact_response_profile() != null:
		entry["impact_response_profile"] = get_impact_response_profile()
		entry["zone_radius"] = get_impact_response_profile().zone_radius
		entry["zone_lifetime"] = get_impact_response_profile().zone_lifetime
		entry["zone_color"] = get_impact_response_profile().zone_color
		entry["patch_count"] = get_impact_response_profile().patch_count
		entry["patch_radius"] = get_impact_response_profile().patch_radius

	if get_projectile_spread_count() > 1:
		entry["projectile_spread_count"] = get_projectile_spread_count()
		entry["projectile_spread_degrees"] = get_projectile_spread_degrees()

	if get_delivery_profile() != null:
		entry["delivery_profile"] = get_delivery_profile()

	if override_gravity_scale:
		entry["delivery_gravity_scale"] = delivery_gravity_scale

	if override_gravity_strength:
		entry["delivery_gravity_strength"] = delivery_gravity_strength

	return entry


func set_identity_meta(entry: Dictionary):

	set_meta("definition_id", definition_id)
	set_meta("bomb_key", bomb_key)
	set_meta("label", entry["label"])
	set_meta("kind", entry["kind"])
	set_meta("category", entry["category"])
	set_meta("tags", entry["tags"])
	set_meta("interactions", entry["interactions"])
	set_meta("bomb_index", bomb_index)
	set_meta("casing", entry["casing"])
	set_meta("delivery", entry["delivery"])
	set_meta("modifiers", entry["modifiers"])
	set_meta("trigger", entry["trigger"])
	set_meta("idle", entry["idle"])
	set_meta("outcome", entry["outcome"])
	set_meta("impact_kind", entry["impact_kind"])
	set_meta("explode_on_impact", entry["explode_on_impact"])
	set_meta("force", entry["force"])
	set_meta("force_strength", entry.get("force_strength", 8.0))
	set_meta("effects", entry["effects"])
	set_meta("color", entry["color"])


func get_definition_id() -> String:

	return definition_id


func build_mesh(entry):

	if entry.get("mesh", null) != null:
		return entry["mesh"]

	var current_scale = entry["scale"]

	match entry["shape"]:

		BombTemplateBook.SHAPE_BOX:
			var box := BoxMesh.new()
			box.size = current_scale
			return box

		BombTemplateBook.SHAPE_CAPSULE:
			var capsule := CapsuleMesh.new()
			capsule.radius = get_horizontal_radius(current_scale)
			capsule.height = get_capsule_height(current_scale, capsule.radius)
			return capsule

		_:
			var sphere := SphereMesh.new()
			sphere.radius = get_round_radius(current_scale)
			sphere.height = sphere.radius * 2.0
			return sphere


func build_collision_shape(entry):

	var current_scale = entry["scale"]

	match entry["shape"]:

		BombTemplateBook.SHAPE_BOX:
			var box := BoxShape3D.new()
			box.size = current_scale
			return box

		BombTemplateBook.SHAPE_CAPSULE:
			var capsule := CapsuleShape3D.new()
			capsule.radius = get_horizontal_radius(current_scale)
			capsule.height = get_capsule_height(current_scale, capsule.radius)
			return capsule

		_:
			var sphere := SphereShape3D.new()
			sphere.radius = get_round_radius(current_scale)
			return sphere


func get_round_radius(current_scale: Vector3) -> float:

	return maxf(maxf(current_scale.x, current_scale.y), current_scale.z) * 0.5


func get_horizontal_radius(current_scale: Vector3) -> float:

	return maxf(current_scale.x, current_scale.z) * 0.5


func get_capsule_height(current_scale: Vector3, radius: float) -> float:

	return maxf(current_scale.y, radius * 2.0)


func build_material(material_color, material_override = null):

	if material_override != null:
		return material_override

	var material := StandardMaterial3D.new()
	material.albedo_color = material_color
	return material


func set_projectile_meta(entry):

	# These are the "behavior knobs" HotbarGadget/AdminProjectile read. The
	# workbench can expose cozy inspector fields, while the runtime still gets a
	# simple metadata receipt to follow.
	for key in entry.keys():
		if (
			str(key).begins_with("projectile_")
			or str(key).begins_with("explosion_")
			or str(key).begins_with("delivery_")
			or str(key).begins_with("impact_")
			or str(key).begins_with("zone_")
			or str(key).begins_with("patch_")
			or key == "explode_on_impact"
		):
			set_meta(key, entry[key])


func clear_projectile_meta():

	# If a designer changes this AdminBomb from "bouncy thing" to "hitscan
	# thing" in the inspector, we clear the old delivery knobs first. Otherwise
	# stale metadata can haunt the new ID like leftover sauce in a clean bowl.
	for key in get_meta_list():
		if (
			str(key).begins_with("projectile_")
			or str(key).begins_with("explosion_")
			or str(key).begins_with("delivery_")
			or str(key).begins_with("impact_")
			or str(key).begins_with("zone_")
			or str(key).begins_with("patch_")
			or key == "explode_on_impact"
		):
			remove_meta(key)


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


func get_bomb_scale() -> Vector3:

	if visual_profile != null:
		return visual_profile.scale

	return bomb_scale


func get_visual_mesh():

	if visual_profile != null:
		return visual_profile.mesh

	return null


func get_visual_material():

	if visual_profile != null:
		return visual_profile.material

	return null


func get_delivery_profile():

	if card_delivery_profile != null:
		return card_delivery_profile

	return delivery_profile


func get_delivery_kind() -> String:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.delivery_kind

	return delivery


func get_projectile_range() -> float:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.range

	return projectile_range


func get_projectile_speed() -> float:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.speed

	return projectile_speed


func get_projectile_lifetime() -> float:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.lifetime

	return projectile_lifetime


func get_projectile_up_boost() -> float:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.up_boost

	return projectile_up_boost


func get_delivery_motion() -> String:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		if active_delivery_profile.use_gravity_delivery:
			return "gravity"

		return "velocity"

	return delivery_motion


func get_projectile_spread_count() -> int:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.spread_count

	return projectile_spread_count


func get_projectile_spread_degrees() -> float:

	var active_delivery_profile = get_delivery_profile()

	if active_delivery_profile is DeliveryProfile:
		return active_delivery_profile.spread_degrees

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


func get_impact_response_profile():

	return impact_response_profile


func get_impact_kind() -> String:

	var active_impact_response_profile = get_impact_response_profile()

	if active_impact_response_profile is ImpactResponseProfile:
		return active_impact_response_profile.response_kind

	return ImpactGadget.KIND_EXPLODE


func get_explode_on_impact() -> bool:

	var active_impact_response_profile = get_impact_response_profile()

	if active_impact_response_profile is ImpactResponseProfile:
		return active_impact_response_profile.explode_on_impact

	return true


func get_explosion_profile():

	if card_explosion_profile != null:
		return card_explosion_profile

	return explosion_profile


func get_force_profile():

	if card_force_profile != null:
		return card_force_profile

	return force_profile


func get_force_mode() -> String:

	var active_force_profile = get_force_profile()
	var active_explosion_profile = get_explosion_profile()

	if active_force_profile != null:
		return active_force_profile.mode

	if active_explosion_profile != null and active_explosion_profile.force_profile != null:
		return active_explosion_profile.force_profile.mode

	return force


func get_force_strength() -> float:

	var active_force_profile = get_force_profile()
	var active_explosion_profile = get_explosion_profile()

	if active_force_profile != null:
		return active_force_profile.strength

	if active_explosion_profile != null and active_explosion_profile.force_profile != null:
		return active_explosion_profile.force_profile.strength

	return force_strength


func get_explosion_radius() -> float:

	var active_explosion_profile = get_explosion_profile()

	if active_explosion_profile != null:
		return active_explosion_profile.radius

	return explosion_radius


func get_explosion_color() -> Color:

	var active_explosion_profile = get_explosion_profile()

	if active_explosion_profile != null:
		return active_explosion_profile.color

	return explosion_color
