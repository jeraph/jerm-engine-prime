extends Node
class_name AimGadget

@export var free_aim_sensitivity := 1.0
@export var screen_padding := 8.0

var is_free_aim := false
var screen_position := Vector2.ZERO
var show_ghost_cursor := true

func begin_free_aim(viewport: Viewport, screen_offset: Vector2 = Vector2.ZERO):

	is_free_aim = true
	screen_position = clamp_to_viewport(
		get_screen_center(viewport) + screen_offset,
		viewport
	)


func begin_free_aim_at_screen_position(viewport: Viewport, start_screen_position: Vector2):

	is_free_aim = true
	screen_position = clamp_to_viewport(start_screen_position, viewport)


func end_free_aim():

	is_free_aim = false
	show_ghost_cursor = true


func set_ghost_cursor_visible(value: bool):

	show_ghost_cursor = value


func move_free_aim(mouse_delta: Vector2, viewport: Viewport):

	if not is_free_aim:
		return

	screen_position += mouse_delta * free_aim_sensitivity
	screen_position = clamp_to_viewport(screen_position, viewport)


func get_aim_screen_position(viewport: Viewport) -> Vector2:

	if is_free_aim:
		return clamp_to_viewport(screen_position, viewport)

	return get_screen_center(viewport)


func get_free_cursor_offset_from_ghost_cursor(viewport: Viewport) -> Vector2:

	var viewport_size: Vector2 = viewport.get_visible_rect().size
	var center: Vector2 = get_screen_center(viewport)
	var aim_position: Vector2 = get_aim_screen_position(viewport)
	var half_size: Vector2 = viewport_size * 0.5

	return Vector2(
		clampf((aim_position.x - center.x) / maxf(half_size.x, 0.001), -1.0, 1.0),
		clampf((aim_position.y - center.y) / maxf(half_size.y, 0.001), -1.0, 1.0)
	)


func get_centered_screen_percent(viewport: Viewport) -> Vector2:

	return get_free_cursor_offset_from_ghost_cursor(viewport)


func get_aim_origin(camera: Camera3D) -> Vector3:

	return camera.project_ray_origin(
		get_aim_screen_position(camera.get_viewport())
	)


func get_aim_direction(camera: Camera3D) -> Vector3:

	return camera.project_ray_normal(
		get_aim_screen_position(camera.get_viewport())
	).normalized()


func get_screen_center(viewport: Viewport) -> Vector2:

	return viewport.get_visible_rect().size * 0.5


func clamp_to_viewport(position: Vector2, viewport: Viewport) -> Vector2:

	var viewport_size = viewport.get_visible_rect().size

	return Vector2(
		clampf(position.x, screen_padding, viewport_size.x - screen_padding),
		clampf(position.y, screen_padding, viewport_size.y - screen_padding)
	)
