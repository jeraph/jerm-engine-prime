extends Label

func _ready():

	text = GoblinConsole.latest_message
	GoblinConsole.message_changed.connect(update_message)

func update_message(message):

	text = message
