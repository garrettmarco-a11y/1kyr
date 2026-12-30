# Order 31: Rules: put a whole save together, and go on from one

- Type: code
- Maker: builder-1

# Order: Rules: put a whole save together, and go on from one

- Type: code
- Spec: hub/specs/save-and-resume.md (sections 2.1 to 2.4, 2.8, 4.3, 5, 8.3, 9.1 and 11), with the first three rows of section 21 of hub/specs/play-screen.md

## Goal
A headless `RefCounted` script `scripts/sim/saved_game.gd` turns a running game or creation into the saved data of section 2.2, and goes on from such data. With `save_files.gd` this is everything the screens need in order to save and continue.

### `scripts/sim/saved_game.gd`
- **The limits for a new game:** all 14 of section 2.3, copied from `Balance`. The caller gives them to `Creation` and to `Game`.
- **Data of a game:** from pack, game, generator and the `screen` object. **Data of a creation:** from pack, limits, creation, generator and `screen`. Both have exactly the fields of 2.2. The generator's seed and state are decimal text.
- **Go on from data:** given the data and the program's generator, it makes the `Game` or the `Creation` again and hands back the phase, pack, limits and `screen` with it. It sets the seed first and the state second, on the generator passed in. No step is run and nothing is drawn. It trusts the data: refusing data that does not fit is another order, being built now in `scripts/sim/save_check.gd`. If the creation rules refuse the draft all the same, report it so that a caller cannot overlook it, and leave the generator unchanged.
- **What the start screen says about a save:** from the data alone, without touching any generator, a dictionary that always has exactly these keys: `{"kind": "creation" | "game" | "finished", "position": int, "positions": int, "name": text, "count": int, "limit": int or null}`. The two positions are those of the open question of the creation made again from the draft, 0 at the look over and outside creation. `name` is `""` for a wizard without one. `count` is 0 and `limit` is `null` in creation. It holds no wording: another order words it.

### `scripts/sim/save_files.gd`
Two readings are added, and nothing it does now changes:
- whether the saved game is still the one that was seen, given the `sha256` that `look()` returned. No saved game (`""`) and one that cannot be read count as the same for as long as that stays so.
- whether the present game has ever been saved. It is true after `continue_game()` worked, and after a `save()` that gave no error. It is false for a new object, and again after `set_aside()` worked or `start_without_saving()` was called.

Everything handed out is a copy. Describe the calls at the top of each script, because the screens are built on them.

## Scope
- new `scripts/sim/saved_game.gd`; `scripts/sim/save_files.gd`, additions only
- new files `tests/test_saved_game.gd` and `tests/test_saved_game_<something>.gd`; `tests/test_save_files.gd` and `tests/test_save_files_folder.gd`, additions only
- the `.uid` files Godot makes

Change no other file. `scripts/ui/` and `scripts/sim/save_check.gd` belong to orders being built at the same time. If `game.gd` or `creation.gd` has a fault that is in the way, describe it in the report.

## Done when
"Reload" is that of section 12: through a real file in a folder of the test's own under `user://`, with new objects and a generator that had another seed. After every reload all is equal, and saving again gives the same bytes.

- These cases of `save-and-resume.md`, section 12, pass in tests whose names or comments give the case number: 1 to 17, 27, 29, 30 to 32, 34 to 37, 40, 41, 71, 74, 75, 77 and 78. Tests may reuse helpers of the existing test files.
- Case 88 is covered for the dictionary above, with every kind of saved game it names.
- For case 26, the `screen` data comes back equal in the middle of a prompt with a skipped step. The words on the screen are a later order.
- A test compares the field names of the data with the tables of 2.2 and 2.3, in both phases, so that a field added later is noticed.
- Changing the data handed out, or the data a game was made from, changes neither the game nor the creation.
- The two new readings of `save_files.gd` are tested for: no saved game; a good one; one changed by a second object; one that cannot be read, then can; a new game whose first save fails and whose second works; a continued game whose save fails; and a game set aside.
- `saved_game.gd` uses no scene, does not contain `user://`, reads no clock and draws nothing.
- No test touches `user://saves`, and every test removes its folder.
- The checks in the top-level README are run and their output is in the report.
