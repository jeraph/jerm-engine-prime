extends Node
class_name EquippedViewGadget

var player: Player


func setup(owner_player: Player):

	player = owner_player


func sync():

	if player == null:
		return

	player.sync_equipped_view()


func tick(delta: float):

	if player == null:
		return

	player.update_equipped_view_movement_offset(delta)
	player.update_equipped_fog()
	player.update_equipped_item_hands(delta)


func get_launch_origin():

	if player == null:
		return null

	return player.get_equipped_launch_origin()


func get_preview_root() -> Node3D:

	if player == null:
		return null

	return player.equipped_preview_root
