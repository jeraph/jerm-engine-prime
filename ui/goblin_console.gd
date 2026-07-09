extends Node

signal message_changed(message)

var latest_message := "Spawned"

func _ready():

	say(latest_message)

func say(message):

	latest_message = str(message)
	print(latest_message)
	message_changed.emit(latest_message)
