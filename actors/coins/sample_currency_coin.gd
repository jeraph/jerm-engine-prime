extends RigidBody3D

func _ready():

	# Each spawned coin is still a tiny world object with a name tag.
	# InspectorGadget reads these tags the same way it reads bombs,
	# collectibles, and future sample resources.
	set_meta("glossary_key", "sample_currency_coin")
	set_meta("label", "Coin")
	set_meta("kind", "currency")
	set_meta("category", "resources")
	set_meta("tags", ["coin", "currency", "gold"])
	set_meta("interactions", ["inspect", "collect"])
	set_meta("gold_value", 1)
	CollisionGadget.configure_item(self)
	GravityGadget.apply_world_gravity(self)
