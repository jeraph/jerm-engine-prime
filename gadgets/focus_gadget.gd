extends Node

@export var outline_color := Color(1.0, 1.0, 1.0, 1.0)
@export var hand_outline_color := Color(0.25, 0.62, 1.0, 1.0)
@export var button_outline_color := Color(0.35, 1.0, 0.45, 1.0)
@export var equippable_outline_color := Color(0.72, 0.36, 1.0, 1.0)
@export var collectible_outline_color := Color(1.0, 1.0, 1.0, 1.0)
@export var currency_outline_color := Color(1.0, 0.62, 0.12, 1.0)
@export var outline_scale := 1.08
@export var drop_line_radius := 0.018
@export var drop_line_surface_lift := 0.025
@export var drop_line_ray_distance := 30.0
@export var focus_loss_grace_frames := 2

var focused_target = null
var focused_color := Color.TRANSPARENT
var focus_miss_frames := 0
var outline_nodes := []
var drop_line: MeshInstance3D

func _process(_delta):

	if should_clear_stale_focus():
		clear_focus()

	var inspector = get_parent().get_node("InspectorGadget")
	var aim_gadget = get_parent().get_node_or_null("AimGadget")
	var camera = get_parent().get_node("Camera3D")
	var hotbar_gadget = get_parent().get_node("HotbarGadget")
	var hand_gadget = get_parent().get_node_or_null("HandGadget")
	var target = inspector.peek(
		camera,
		[get_parent()],
		aim_gadget
	)
	var hand_focus_target = get_hand_focus_target(hand_gadget)

	if hand_focus_target != null:
		target = hand_focus_target

	if not can_focus(target, hotbar_gadget, hand_gadget, camera):
		handle_focus_miss()
		return

	focus_miss_frames = 0
	var focus_color = get_focus_color(target, hotbar_gadget, hand_gadget)

	if target == focused_target and focus_color == focused_color:
		update_drop_line()
		return

	set_focus(target, focus_color)
	update_drop_line()

func can_focus(target, hotbar_gadget, hand_gadget, camera: Camera3D):

	if not is_valid_focus_target(target):
		return false

	if is_hand_focus_target(target, hotbar_gadget, hand_gadget):
		return true

	if is_hand_activation_target(target, hotbar_gadget, hand_gadget):
		return true

	if (
		not is_within_focus_distance(
			target,
			hotbar_gadget,
			hand_gadget,
			camera
		)
	):
		return false

	return (
		IdentityGadget.has_interaction(target, "collect")
		or IdentityGadget.has_interaction(target, "equip")
	)


func is_within_focus_distance(target, hotbar_gadget, hand_gadget, camera: Camera3D) -> bool:

	var max_distance: float = get_shared_interaction_range(hotbar_gadget, hand_gadget)

	if max_distance <= 0.0:
		return true

	return camera.global_position.distance_to(target.global_position) <= max_distance


func get_shared_interaction_range(hotbar_gadget, hand_gadget) -> float:

	if hand_gadget != null and hand_gadget.get("max_interact_distance") != null:
		return float(hand_gadget.get("max_interact_distance"))

	if hotbar_gadget != null and hotbar_gadget.get("max_interact_distance") != null:
		return float(hotbar_gadget.get("max_interact_distance"))

	return 0.0


func is_valid_focus_target(target) -> bool:

	return (
		target != null
		and is_instance_valid(target)
		and not target.is_queued_for_deletion()
		and target.is_inside_tree()
	)


func set_focus(target, focus_color: Color):

	clear_focus()
	focused_target = target
	focused_color = focus_color

	# Prototype outline: each visible mesh gets a slightly larger white
	# shell. The real object stays itself, while the shell peeks around
	# the edges like a sticker backing.
	for mesh in find_meshes(target):

		var outline := MeshInstance3D.new()
		outline.name = "FocusOutline"
		outline.mesh = mesh.mesh
		outline.material_override = build_outline_material(
			focus_color
		)
		outline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		outline.scale = Vector3.ONE * outline_scale

		mesh.add_child(outline)
		outline_nodes.append(outline)

	drop_line = build_drop_line(focus_color)
	get_tree().current_scene.add_child(drop_line)


func handle_focus_miss():

	if focused_target == null:
		return

	focus_miss_frames += 1

	if focus_miss_frames > focus_loss_grace_frames:
		clear_focus()
		return

	update_drop_line()


func should_clear_stale_focus() -> bool:

	if focused_target == null:
		return false

	if not is_instance_valid(focused_target):
		return true

	if focused_target.is_queued_for_deletion():
		return true

	return not focused_target.is_inside_tree()


func clear_focus():

	for outline in outline_nodes:

		if is_instance_valid(outline):
			outline.visible = false
			outline.queue_free()

	outline_nodes.clear()
	focused_target = null
	focused_color = Color.TRANSPARENT
	focus_miss_frames = 0

	if drop_line != null:
		drop_line.visible = false
		drop_line.queue_free()
		drop_line = null

func find_meshes(target):

	var meshes := []
	collect_meshes(target, meshes)
	return meshes

func collect_meshes(node, meshes):

	if (
		node is MeshInstance3D
		and not str(node.name).begins_with("Focus")
	):
		meshes.append(node)

	for child in node.get_children():
		collect_meshes(child, meshes)

func build_outline_material(color: Color):

	var material := StandardMaterial3D.new()

	# Cull front faces so the enlarged shell mainly shows around the
	# silhouette instead of painting directly over the object.
	material.cull_mode = BaseMaterial3D.CULL_FRONT
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = color
	material.no_depth_test = false

	return material


func get_focus_color(target, hotbar_gadget, hand_gadget) -> Color:

	if IdentityGadget.has_interaction(target, "equip"):
		return equippable_outline_color

	if is_hand_activation_target(target, hotbar_gadget, hand_gadget):
		return button_outline_color

	if IdentityGadget.get_tags(target).has("currency"):
		return currency_outline_color

	if IdentityGadget.has_interaction(target, "collect"):
		return collectible_outline_color

	if is_hand_focus_target(target, hotbar_gadget, hand_gadget):
		return hand_outline_color

	return outline_color


func is_hand_focus_target(target, hotbar_gadget, hand_gadget) -> bool:

	return (
		hotbar_gadget != null
		and hand_gadget != null
		and hotbar_gadget.is_hands_up_to_bat()
		and hand_gadget.can_hold(target)
	)


func is_hand_activation_target(target, hotbar_gadget, hand_gadget) -> bool:

	return (
		hotbar_gadget != null
		and hand_gadget != null
		and hotbar_gadget.is_hands_up_to_bat()
		and hand_gadget.can_activate_with_hand(target)
	)


func get_hand_focus_target(hand_gadget):

	if hand_gadget == null:
		return null

	return hand_gadget.get_focus_body()


func build_drop_line(color: Color) -> MeshInstance3D:

	var line := MeshInstance3D.new()
	line.name = "FocusDropLine"

	var mesh := CylinderMesh.new()
	mesh.top_radius = drop_line_radius
	mesh.bottom_radius = drop_line_radius
	mesh.height = 1.0
	mesh.radial_segments = 12
	line.mesh = mesh
	line.material_override = build_drop_line_material(color)
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

	return line


func build_drop_line_material(color: Color):

	var material := StandardMaterial3D.new()
	material.albedo_color = Color(
		color.r,
		color.g,
		color.b,
		0.34
	)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = false
	return material


func update_drop_line():

	if focused_target == null or drop_line == null:
		return

	if not is_valid_focus_target(focused_target):
		clear_focus()
		return

	var world = focused_target.get_world_3d()
	var start_position = focused_target.global_position
	var end_position = start_position + Vector3.DOWN * drop_line_ray_distance
	var query := PhysicsRayQueryParameters3D.create(
		start_position,
		end_position
	)
	query.exclude = [focused_target.get_rid()]

	var hit = world.direct_space_state.intersect_ray(query)

	if hit.is_empty():
		drop_line.visible = false
		return

	var surface_position = hit["position"] + hit["normal"] * drop_line_surface_lift
	var line_vector = surface_position - start_position
	var line_length = line_vector.length()

	if line_length <= 0.01:
		drop_line.visible = false
		return

	var mesh = drop_line.mesh as CylinderMesh
	mesh.height = line_length

	drop_line.visible = true
	drop_line.global_position = start_position + line_vector * 0.5
	drop_line.global_basis = build_basis_from_y_axis(line_vector.normalized())


func build_basis_from_y_axis(y_axis: Vector3) -> Basis:

	var up = y_axis.normalized()
	var forward = Vector3.FORWARD

	if abs(up.dot(forward)) > 0.95:
		forward = Vector3.RIGHT

	var right = forward.cross(up).normalized()
	var corrected_forward = up.cross(right).normalized()

	return Basis(
		right,
		up,
		corrected_forward
	)
