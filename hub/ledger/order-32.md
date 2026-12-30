# Order 32: Rules: refuse saved data that does not fit

- Type: code
- Maker: builder-1

# Order: Rules: refuse saved data that does not fit

- Type: code
- Spec: hub/specs/save-and-resume.md (section 8.2, with the tables of 2.2 to 2.8 and 4.3, and case 61 of section 12)

## Goal
A headless `RefCounted` script `scripts/sim/save_check.gd` is given the data of a save and says whether it fits. It is the `Callable` that `SaveFiles` takes as `fits`: it takes the data and returns true or false. With it, a file with a right checksum and wrong contents gives `damaged`, never a crash, a script error or a game that is partly restored.

How it fits with the rest:
- The data comes from `save_files_format.gd`: dictionaries, lists, text, ints, true, false and null, at any depth. Nothing else may be assumed about it, so check that a value is there and has the right type before using it.
- What fits is in 8.2, and the fields and types are in 2.2 to 2.8. `scripts/sim/game.gd` (`to_data()`), `traits.gd`, `containers.gd` and `movement.gd` show the state as it is made. The forms of requests and events are at the top of `game.gd` and in `prompts-and-movement.md`, 10.2.
- Values left over from a finished step or visit are saved as they stand (2.4), so do not refuse a state that real play can reach.
- In `pack` only what 8.2 names is looked at. The numbers in `limits` are not compared with `balance.gd`, and the record is not judged by them.
- The draft is checked by `Creation.from_draft()`, given the saved pack's creation data and the saved limits. Check first that it can be called safely: `pack.creation` must not be `null` in the phase `creation`, and `limits` must be complete.
- Another order is building `scripts/sim/saved_game.gd`, which puts the data together. Do not wait for it or use it. Tests put the data together by hand from `Game.to_data()`, `Creation.draft()`, the loaded pack and all 14 limits.

It changes nothing it is given, makes no `Game`, and draws nothing.

## Scope
- new `scripts/sim/save_check.gd`, and helpers named `scripts/sim/save_check_<something>.gd` if needed
- new `tests/test_save_check.gd`, and more files named `tests/test_save_check_<something>.gd` if useful
- the `.uid` files Godot makes

Change no other file. If the spec's tables and the real state disagree, accept the real state and name the difference in the report.

## Done when
- **Everything real fits.** With the real pack and seeds 1 to 10, the data after every action of a whole game fits, the ending included, with the ready-made wizard and with the created wizard of `wizard-creation.md`, section 12. So does the data at each of the 17 questions of creation and at the look over, and at every request kind of `prompts-and-movement.md`, 10.2. Each is checked after being turned into the bytes of a save and back.
- **Case 61**, each change on its own, through a real file and `SaveFiles.look()` with this check: `damaged` each time, and the file is the same byte by byte afterwards.
- **For every field in the tables of 2.2 to 2.8**, a test takes it out, and gives it a value of another type, one at a time, and the data does not fit. Another adds an unknown field to each object the tables describe.
- Tests also cover each remaining rule of 8.2: `draft`, `wizard` and `game` being `null` in the wrong phase; `used` with too few numbers, a negative one and one above the number of entries; an id that is repeated; an unknown id in a container's `entries` and in each working field of 2.7; `request` and `lists` empty or filled in the wrong `state`; `ending` the same; `visit.entry` out of range; `prompts` empty; `random.seed` and `random.state` as `""`, `"1.5"`, `"x"` and one past each end of the 64-bit range, with both ends themselves fitting.
- A save with limits that differ from `balance.gd` fits, and so does a record that is over a limit.
- The data given is unchanged after every check, and no test leaves a script error in the output.
- The script uses no scene, does not contain `user://`, and uses neither `Balance` nor `PackLoader`.
- Every test uses a folder of its own under `user://` and removes it. None uses `user://saves`.
- The checks in the top-level README are run and their output is in the report.
