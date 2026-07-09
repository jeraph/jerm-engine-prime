# TEST_ENVIRONMENT

This folder is JermEngine's safe experiment zone.

Use it for:
- weird one-off tests
- vibe coding
- risky prototypes
- isolated scenes before promoting ideas into the real game

Rules:
- Nothing in here should be required by the main game.
- Do not make `project.godot` launch a test scene unless we are intentionally testing.
- If an experiment earns its place, move the useful part into `actors`, `gadgets`, `profiles`, `books`, `ui`, or `scenes`.
- Test files can be messy while exploring, but promoted files should be cleaned up and named clearly.
- `_archive` is for retired experiments that are still useful to inspect later.

Suggested flow:
1. Build the strange version here.
2. Play with it until the idea proves itself or fizzles.
3. Name the actual reusable pattern.
4. Promote only the good part into JermEngine proper.
