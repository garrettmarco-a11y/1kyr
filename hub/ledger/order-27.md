# Order 27: Rules: start a game from any wizard, and hand out and restore its whole state

- Type: code
- Maker: builder-1

# Order: Rules: start a game from any wizard, and hand out and restore its whole state

- Type: code
- Spec: hub/specs/save-and-resume.md (sections 2.1, 2.3 to 2.7 and 8.3) and hub/specs/wizard-creation.md (sections 9.2 to 9.4)

## Goal
1. A `Game` can start from a created wizard with its starting lines, and with limits that are passed in.
2. A `Game` can hand out its whole state between two actions as plain data. A new `Game` made from that data goes on exactly like the first. No file is written here: that is another order, being built now.

### Starting a game
- `Game.new(pack, rng)` works as now. Add an optional way to give a wizard to use in place of `pack["wizard"]`, the starting lines (none by default), and limits (from `Balance` by default).
- The history begins with the starting lines. They do not raise the count, and the first line written in play has turn 1. Check how the turn of a line is worked out now.
- Limits are a dictionary keyed by constant name. The game uses those of section 2.3 that concern play, among them `COMPLETION_UNCHECKS` and both dice. Keys it does not need, such as `CONCEPT_MAX_LENGTH`, are kept or ignored without an error. `balance.gd` is being changed by another order, so do not edit it, and do not use the two concept constants.
- The pack, wizard, lines and limits passed in are copied and never changed.

### The state
- `Traits`, `Containers` and `Movement` each hand out their own part (2.6, 2.7, 2.5) and can be made again from it. `Game` puts them together with its own fields as the object `game` of 2.4, with exactly those field names and types.
- A game is restored from pack, generator, wizard, limits and state. **No step is run, no question is asked anew and nothing is drawn.** The generator's own seed and state are set by the caller, not here.
- The summary is made again from `ending`, `history` and the record.
- Watch the types: lists that come back from a file are untyped, while several variables are `Array[String]` or `Array[int]`. Use `assign()`.
- The state given is trusted. Refusing data that does not fit (8.2) is a later order.
- Everything handed out or taken in is a full copy.

Describe the new calls in the comment at the top of each script, because the next orders build on them.

## Scope
- `scripts/sim/game.gd`, `scripts/sim/traits.gd`, `scripts/sim/containers.gd`, `scripts/sim/movement.gd`, and helpers named `scripts/sim/game_<something>.gd` if needed
- `tests/test_game.gd`, `tests/test_traits.gd`, `tests/test_containers.gd`, `tests/test_movement.gd`: additions only
- new files `tests/test_game_state.gd` and `tests/test_game_created_wizard.gd`
- the `.uid` files Godot makes for new scripts

Change no other file. `pack_loader.gd`, `balance.gd`, `creation.gd`, `save_files.gd` and `assets/` belong to orders being built now.

## Done when
In these cases "reload" means: take the state; turn it into JSON text and back, with every number made an int again; drop the game; restore it with a new generator that is given the old seed and then the old state. "All equal" covers state, request with its options in order, record, history, marker, used prompts, count, who can die of age, summary, and generator seed and state; and the state taken again equals the first.

- Cases 1 to 25, 27, 28 and 71 of `save-and-resume.md` section 12 are covered in this sense by tests whose names or comments give the case number, and they pass. In cases 1 to 14 the same answer is then given to the restored game and to one never closed, and the results and states are equal.
- Case 27 reloads after every action, with the real pack and seeds 1 to 10.
- Case 78 is covered without a file: 6 slots, entry texts of up to 600 letters, a d10 with 4 sides, still in force after a reload. A test also changes `COMPLETION_UNCHECKS`.
- Cases 3 and 69 to 76 of `wizard-creation.md` section 13 pass. Use the created wizard and starting lines printed in its section 12, and wizards written out by hand for cases 4 to 7, because the creation rules are not merged yet.
- A test walks through the whole state at any depth and finds only dictionaries, lists, text, ints, true, false and null.
- A test shows that changing the state handed out, or the state a game was restored from, changes neither game.
- A test compares the field names of the state with the tables in 2.4 to 2.7, so that a field added later is noticed.
- Every existing test passes unchanged, and the play screen works without a change.
- The checks in the top-level README are run and their output is in the report.
