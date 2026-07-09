extends Node3D

@export var currency_scene: PackedScene = preload("res://actors/coins/sample_currency_coin.tscn")
@export var currency_count := 60
@export var pile_radius := 1.2
@export var spawn_height := 2.0
@export var scatter_strength := 1.2
@export var lift_strength := 0.75

func _ready():

	spawn_currency()

func spawn_currency():

	# CurrencySpawner is a little fountain that immediately becomes a pile.
	# It gives each spawned currency item a slightly different starting spot
	# and shove, like dumping a handful of change onto the floor instead of
	# placing every piece in a perfect, suspicious little grid.
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	for index in currency_count:

		var currency_item = currency_scene.instantiate()
		add_child(currency_item)

		var angle = rng.randf_range(0.0, TAU)
		var radius = rng.randf_range(0.0, pile_radius)
		var offset = Vector3(
			cos(angle) * radius,
			spawn_height + rng.randf_range(0.0, 0.75),
			sin(angle) * radius
		)

		currency_item.global_position = global_position + offset

		# Keep the toss gentle. Currency items should settle into a pile,
		# not flee the scene like they remembered an appointment.
		currency_item.linear_velocity = Vector3(
			cos(angle) * rng.randf_range(0.0, scatter_strength),
			rng.randf_range(0.0, lift_strength),
			sin(angle) * rng.randf_range(0.0, scatter_strength)
		)
		currency_item.angular_velocity = Vector3(
			rng.randf_range(-8.0, 8.0),
			rng.randf_range(-8.0, 8.0),
			rng.randf_range(-8.0, 8.0)
		)
