extends Control

@export var empty_label := "-"
@export var up_to_bat_color := Color(1.0, 1.0, 1.0, 1.0)
@export var on_bench_color := Color(0.78, 0.82, 0.86, 0.9)
@export var empty_color := Color(0.45, 0.48, 0.52, 0.75)

@onready var slot_labels := [
	$Bar/Slot1,
	$Bar/Slot2,
	$Bar/Slot3,
	$Bar/Slot4,
	$Bar/Slot5,
]

var hotbar_gadget

func _ready():

	# This HUD is just the scoreboard, not the coach. It asks HotbarGadget what
	# is true, then draws that truth at the bottom of the screen.
	hotbar_gadget = get_tree().current_scene.find_child(
		"HotbarGadget",
		true,
		false
	)

	if hotbar_gadget == null:
		return

	if hotbar_gadget.has_signal("changed"):
		hotbar_gadget.changed.connect(refresh)

	refresh()


func refresh():

	if hotbar_gadget == null:
		return

	var up_to_bat_slot = hotbar_gadget.get_up_to_bat_slot()

	for index in slot_labels.size():
		var slot_label: Label = slot_labels[index]
		var item_label = hotbar_gadget.get_slot_label(index)

		if item_label.is_empty():
			item_label = empty_label

		slot_label.text = str(index + 1, "  ", item_label)

		if index == up_to_bat_slot:
			slot_label.modulate = up_to_bat_color
		elif item_label == empty_label:
			slot_label.modulate = empty_color
		else:
			slot_label.modulate = on_bench_color
