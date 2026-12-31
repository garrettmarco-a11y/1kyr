# Order 62: Interface: the practice pack and its launch option in the main scene

- Type: code
- Maker: builder-1

# Order: Interface: the practice pack and its launch option in the main scene

- Type: code
- Spec: hub/specs/practice-pack.md (sections 2, 3.1, 4 and 6 to 10), with hub/specs/play-screen.md (sections 17.2 to 17.5, 20 and 26) and hub/specs/succession.md (section 4.2)

## Goal
Started with `--practice`, the program opens the practice pack with its own save folder, says so on the start screen, and never comes near the real game. Without the option nothing about the game changes. With an option that is not known nothing opens.

This comes before the last succession orders, so **the practice game cannot be played through its first death yet**. The rules for a succession are being built by another order now, and the screens follow. Write no test here that plays past the first prompt of the practice pack, because its result would change when those orders are merged.

To build:
- **`assets/packs/practice/`:** `pack.json`, `prompts.json` and `wizard.json` exactly as in 2.1 to 2.3, and `succession.json` with exactly the content of `succession.md`, 4.2. The Ritual pack does not have that file yet. A later order copies it from here, byte for byte, so write it in the style of the other pack files, and do not add it to the Ritual pack.
- **`play_screen.gd`:** the properties `launch_options` and `data_folder` (section 9), choosing the folders in `_ready()` with `LaunchOptions.given_options()` and `what_opens()`, and `UnknownOption` (play-screen 26.2). Only the scene the program was started with reads Godot's two lists. A given `save_folder` wins, and then the options are not looked at. A given `pack_folder` wins over the pack of the option.
- **The paths** of the Ritual pack and of the owner's data folder move out of `play_screen.gd` into `launch_options.gd`, so that everything section 9 names stands in that one file. Bring the comments at the top of both scripts up to date.
- **`start_screen.gd`:** `PracticeLine` (26.1), right under `StartHeading`, first if the pack has mistakes, and first in both questions about the old game. It comes from the launch option and not from the pack.

The words exist in `scripts/ui/start_wording.gd`: `PRACTICE_LINE` and `unknown_option_text()`.

## Scope
- new `assets/packs/practice/` with its four files
- `scripts/ui/play_screen.gd`, `scripts/ui/start_screen.gd`, `scripts/ui/launch_options.gd`; `scripts/ui/start_wording.gd` only for a fault
- new files named `tests/test_practice*.gd`; `tests/test_launch_options.gd`, `tests/test_play_screen*.gd` and `tests/test_start_screen*.gd` where they must change
- the `.uid` files Godot makes

Other orders are changing `scripts/sim/`, `request_area.gd`, `succession_wording.gd` and `ui_parts.gd` now, so do not touch those. The class `Play` in `tests/test_play_screen.gd` keeps its functions as they are; new ones may be added. Change nothing in `assets/packs/ritual/`, `project.godot`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 10 of `practice-pack.md`.
- **The pack:** cases 1, 2, 4, 5 and 6 pass. In place of case 3, a test shows that the loaded `succession` equals the data of `succession.md`, 4.2; the comparison with the Ritual file waits until that file is there.
- **The option:** cases 18 to 22, 25 and 26 pass in the scene, with a `data_folder` of the test's own. Cases 23, 24 and 35 still pass.
- **Two folders:** cases 28, 31, 32, 33 and 34 pass. Case 27 passes without "play to the end" and "Start over": the scene is freed after the first prompt and opened again, and another game is started that puts the old one aside. Case 29 passes as written. Case 30 passes after that shorter case 27.
- A practice game is started, its first prompt is answered, the scene is freed, and "Continue" in a new scene with `--practice` leads back to the same place.
- "The old game could not be put aside." shows `PracticeLine` first, brought about by a refused rename.
- Case 137 of `play-screen.md` passes at 1024 x 600 and 1280 x 720. With `UnknownOption` there is no other control and no focus, and no key does anything.
- Freeing the scene while it shows `UnknownOption` leaves no node behind.
- A search finds `user://`, the two pack folders, `practice-saves` and `--practice` as values in one file of `scripts/ui/` only; the texts of `start_wording.gd` may name the option.
- The report shows that the program itself was started headless with `-- --practice`, with `-- --pratice` and with no option, and what each opened. This must not write to the owner's folders. It also says how it was checked that the whole suite leaves `user://saves` and `user://practice-saves` byte by byte as they were, or absent if they were absent.
- All existing tests pass. The report lists each one that was changed, with the reason. None is removed, and none expects less than before.
- The report names each case of section 10 left for a later order: 3, 7 to 17, 36 and 37, and the parts of 27 and 30 named above.
- The checks in the top-level README are run and their output is in the report.

## README.md is not part of this order
Section 14 of the spec says that `README.md` should tell how to open the practice game. The owner does that once a succession can be played on the screen, so its absence is not a fault of this branch.
