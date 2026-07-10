# Identity Contract

Every interactable thing in JermEngine should be readable through `IdentityGadget`.

The contract is intentionally small:

```text
definition_id
content_key
instance_id
label
kind
category
tags
reaction_tags
actions/interactions
source_keys
```

## Meaning

`definition_id` is the broad behavior family.

Example:
```text
basic_bomb
```

`content_key` is the specific authored thing.

Example:
```text
sticky_grip_bomb
```

`instance_id` is the individual object instance in the world.

Example:
```text
123456789
```

This means a Sticky Grip Bomb can be:

```text
definition_id = basic_bomb
content_key = sticky_grip_bomb
```

So systems can say:

```text
This behaves like a bomb.
This specific bomb recipe is Sticky Grip Bomb.
```

## Preferred Flow

```text
InspectorGadget finds a node
-> IdentityGadget creates an identity packet
-> QuacktionGadget builds an interaction request from that packet
-> Gadgets decide if they care
-> Outcomes happen
```

## Rule

New systems should ask `IdentityGadget.get_identity_packet(node)` before making decisions about an object.

Avoid directly reaching into random metadata unless you are inside the object that owns that metadata.
