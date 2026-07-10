# JermEngine v00 - Foundation

JermEngine is a reusable Godot 4 base template for building tactile, modular, feel-good game systems.

The long-term game vision is a neurodivergent-friendly playground: a collection, experimentation, and exploration game where players gather strange little things, decorate with trinkets, test weird tools, discover lore, and follow curiosity without the game constantly shoving combat into the center.

This is not being built as a combat-first game. Bombs, tools, physics toys, and interactions are meant to feel expressive, useful, funny, collectible, and satisfying. Combat may exist later, but it should never become the only reason the systems matter.

## Core Philosophy

JermEngine should make new content feel like recombining toys instead of constantly writing brand-new code.

The project is built around:
- **Gadgets** for reusable behavior.
- **Books** for lookup/catalog data.
- **Profiles/Cards** for drag-and-drop tuning.
- **Admin Objects** for reusable workbench scenes.
- **Default Objects** as stable reference templates for future systems.

The goal is simple:

> Build tiny usable systems, test them, name the pattern, then turn the useful parts into modular toys.

## Player Experience

The final game should feel like a safe digital stimulation space.

Players should be encouraged to:
- Collect objects, materials, cosmetics, tools, and odd little artifacts.
- Display and decorate with the things they find.
- Experiment with systems and discover surprising combinations.
- Explore spaces because they feel shiny, tactile, weird, or meaningful.
- Ask "wait, can I do this?" and often find that the game intentionally supports it.
- Engage with lore at their own pace instead of being forced through constant exposition.

The game should avoid:
- Predatory loops.
- Punishing overstimulation.
- Combat as the only meaningful activity.
- Systems that only exist for damage numbers.
- One-off mechanics that cannot be reused.

## Modularity Philosophy

Every major system should try to answer:

- Can this be reused?
- Can this be tuned through a profile/card?
- Can a future item use this without touching unrelated code?
- Can Jerm understand the shape of it from the Inspector?
- Can a modder open this and understand where to start?

The preferred pattern is:

```text
Object exists
-> Identity system understands it
-> Interaction system asks what should happen
-> Gadgets perform behavior
-> Profiles/Cards define the details
-> Books make it callable/reusable
```

If a system gets too specific, it should either become a reusable gadget or stay a tiny prototype until it earns that complexity.

## Modder-Friendly Goals

JermEngine should eventually be comfortable for modders to poke at.

That means:
- Clear naming.
- Funny but readable project language.
- Useful scene templates.
- Data-driven profiles where possible.
- Minimal hidden magic.
- Stable default examples.
- Systems that are easy to duplicate, rename, tweak, and make real.

The code is allowed to have personality. It should not feel sterile. But personality should never make the structure impossible to follow.

## Current Foundation

Current working pieces include:
- Identity / Inspector system.
- Identity contract packets for interactable objects.
- Glossary-driven collectibles.
- Hotbar with UpToBat / OnBench logic.
- Crosshair and console HUD.
- DefaultBomb.
- Sticky Grip Bomb placeholder profile.
- Basic bomb profiles.
- Stackable world prop profiles.
- Basic delivery cards: Lob, Shotgun, Missile, Hitscan, Beam.
- Basic impact response cards: Bounce, Sticky, Pool, Spawn Item, Burst.
- Projectile, explosion, and force basics.

## Build Workflow

Jerm is the designer and creative director.

Codex is the technical collaborator and integration partner.

The working rhythm:
1. Build a small usable system.
2. Test it in Godot.
3. Name the pattern.
4. Turn it into a reusable card/profile/gadget if it earns that.
5. Duplicate the project at milestones before experimenting wildly.
6. Keep the stable path clean enough that future chaos has somewhere safe to return.

## Design Priorities

JermEngine prioritizes:
- Reusability.
- Elegance.
- Simplicity.
- Low-friction content creation.
- Systems that are easy to drag, drop, combine, and tune.
- Designer-readable Inspector workflows.
- Modder-friendly structure.
- Tactile feel.
- Playful experimentation.

## Next Likely Milestone

Tune stackable world props, then make Pool, Spawn Item, and Burst impact response cards real.

After that, the next maturity jump is a polished DefaultBomb golden path:

```text
See DefaultBomb
-> Identify it
-> Pick it up
-> Equip it
-> Use it
-> Delivery card controls travel
-> Impact card controls result
-> Explosion/force resolves cleanly
-> Cleanup is predictable
```

That golden path should become the standardized model for future items.
