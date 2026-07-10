@tool
extends Object
class_name CollisionGadget

const LAYER_WORLD = 1
const LAYER_ITEM = 2
const LAYER_PLAYER = 4
const LAYER_STANDABLE = 8

const TAG_CAN_STAND_ON = "can_stand_on"

const PLAYER_MASK = LAYER_WORLD | LAYER_STANDABLE
const ITEM_MASK = LAYER_WORLD | LAYER_ITEM
const STANDABLE_ITEM_MASK = LAYER_WORLD | LAYER_ITEM | LAYER_PLAYER

static func configure_player(body: CollisionObject3D):

	body.collision_layer = LAYER_PLAYER
	body.collision_mask = PLAYER_MASK


static func configure_item(body: CollisionObject3D):

	body.collision_layer = LAYER_ITEM
	body.collision_mask = ITEM_MASK

	if can_stand_on(body):
		body.collision_layer |= LAYER_STANDABLE
		body.collision_mask = STANDABLE_ITEM_MASK


static func can_stand_on(node) -> bool:

	return IdentityGadget.get_tags(node).has(TAG_CAN_STAND_ON)
