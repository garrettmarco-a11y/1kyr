# Order 35: Interface: the start screen, saving after every action, and "Continue"

- Type: code
- Maker: builder-1

# Order: Interface: the start screen, saving after every action, and "Continue"

- Type: code
- Spec: hub/specs/play-screen.md (part 2 of section 22; sections 3, 9, 13.1, 16, 17.1 to 17.3, 17.5, 19.2, 19.3 and 20), with hub/specs/save-and-resume.md (sections 2.8, 5, 8.3, 8.4 and 9)

## Goal
The program opens on the start screen. The ready-made wizard's game is saved after every accepted action, and after closing the program "Continue" leads back to the same place.

The rules and the words exist already. Read the comments at the top of these files and use them; work out nothing again in the interface:
- `scripts/sim/save_files.gd`: `look()`, `is_still()`, `continue_game()`, `next_aside_name()`, `set_aside()`, `save()`. Make one object with `SaveCheck.fits` as its check and keep it as long as the scene.
- `scripts/sim/saved_game.gd`: `new_limits()`, `of_game()`, `go_on()`, `about()`.
- `scripts/ui/start_wording.gd`: every text of the start screen, and `SAVE_NOTE`.
- `show_game()` in `scripts/ui/play_screen.gd`: shows a new game or one that goes on.

To build:
- **`StartScreen`**, in the states of 17.2, with the question of 17.3 and the keyboard of 17.5. The pack on disk is read each time it opens. Exactly one screen is in the tree at a time.
- **Saving** after starting the ready-made wizard and after every accepted roll, answer and death of age, before the result is shown. A refused action saves nothing. New games use `SavedGame.new_limits()`.
- **"Continue"** as in 19.3, for a game before its first roll, between prompts, in a prompt, and finished.
- **"Start over"** goes to the start screen and writes nothing.
- **Section 20:** `pack_folder`, `rng`, `save_folder`, `saves` and `start_with`; `game` and `creation` to read; `NoSaveFolder`. The owner's folder `user://saves` stands in one place in `scripts/ui/`, and is used only when the scene is the one the program was started with.
- `NOT_SAVED` goes; `SAVE_NOTE` takes its place.

For now, because later orders build the rest:
- There is no `NewWizardButton`. Where a case expects it, `ReadyMadeButton` is the first control after "Continue". `start_with` set to `"new_wizard"` opens the start screen and presses nothing. `creation` is always `null`.
- A saved creation, which this version cannot make itself, shows "Continue" with its line. Pressing it shows the start screen again and changes no file.
- A button that finds a changed file, or cannot set the old one aside, only shows the start screen again. Nothing is moved or started.
- A save that fails shows no message, and the game goes on. Keep its error where the next order can read it. `SaveLine`, `AsideFailed`, `ChangedLine` and `LeaveQuestion` are not part of this order.

## Scope
- new `scripts/ui/start_screen.gd`; `scripts/ui/play_screen.gd`; `scripts/ui/end_area.gd` and `scenes/main.tscn` if needed
- `tests/test_play_screen*.gd`, new files named `tests/test_start_screen*.gd`, and the `.uid` files Godot makes

Change no other file. `ui_parts.gd`, `request_area.gd`, and new files for creation in `scripts/ui/` belong to orders being built at the same time. You may use what is in `ui_parts.gd` now. If a rules script has a fault that is in the way, describe it in the report.

## Done when
- Every test that makes the main scene gives it a save folder of its own under `user://`, with the process id and a number in the name, and removes it at the end. The class `Play` in `tests/test_play_screen.gd` does this in one place, and starts with `start_with` set to `"ready_made"` unless a test says otherwise.
- Cases 1 to 39 of section 13.2 pass, with 1, 36, 37 and 38 as they are worded now, apart from what they say about `NewWizardButton`.
- Cases 40 to 48, 78 to 81, 87, 88 and 91 to 93 pass, except for what needs creation. Test names or comments give the case numbers. The report names each part of a case left for a later order.
- In case 42 the lines for saved creations are tested too, with files made through the save rules.
- A test plays the real pack with a fixed seed twice with the same answers: once without a break, and once freeing the scene and continuing in a new one, with another seed, after every action. The rolls, the ending, the history and the final record are the same.
- A test makes a save fail during play by putting a folder named `game.sav.new` in the save folder: the answer stands and the game goes on. After the folder is removed, the next answer is saved.
- A test shows that a file changed by a second scene is neither opened, moved nor overwritten from the start screen.
- A test measures the start screen and its question at 1024 x 600 and 1280 x 720 with a long save path: every button is inside the window, nothing overlaps, and nothing is wider than the column.
- `NOT_SAVED` is gone. A search finds `user://` in `scripts/ui/` in one place only.
- Running the whole test suite leaves `user://saves` byte by byte as it was, or absent if it was absent. The report says how this was checked.
- The checks in the top-level README are run and their output is in the report.
