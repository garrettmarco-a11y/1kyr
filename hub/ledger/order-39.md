# Order 39: Interface: the start screen when the saved game has changed or cannot be put aside

- Type: code
- Maker: builder-1

# Order: Interface: the start screen when the saved game has changed or cannot be put aside

- Type: code
- Spec: hub/specs/play-screen.md (the start screen's half of part 3 of section 22; rows 7 to 13 of 16.2; sections 17.2 to 17.5), with hub/specs/save-and-resume.md (sections 9.1 to 9.3)

## Goal
The start screen tells the player why a button did nothing. Until now it only showed itself again.

- **`ChangedLine`** (17.2, and row 13 of 16.2): when a button finds that the saved game is no longer the file that was seen, nothing is done but showing the start screen as it is now, with this line. That holds for every button of the start screen and of both questions, "Go back" and Esc included. The line goes with the next button pressed.
- **`AsideFailed`** (17.4): when `set_aside()` gives `set_aside_failed`, this takes the place of `StartQuestion`. "Go back" and Esc lead to the start screen.
- **"Start without saving"**: if the saved game is still the one that was seen, call `start_without_saving()` of the save rules with what was seen, then start the chosen game through the signal that is used now. The save rules do the rest at each save.

The words exist in `scripts/ui/start_wording.gd` (`CHANGED`, `ASIDE_FAILED_TITLE`, `ASIDE_FAILED_TEXT`, `START_UNSAVED`, `GO_BACK`) and the rules in `scripts/sim/save_files.gd`. Read the comments at the top of both. The signals and the constructor of `StartScreen` stay as they are, because `play_screen.gd` uses them and is being changed by another order now.

Left for later orders: `NewWizardButton`, going on with a saved creation, and `SaveLine`, which another order is building now.

## Scope
- `scripts/ui/start_screen.gd`
- `tests/test_start_screen.gd`, `tests/test_start_screen_layout.gd`, new files named `tests/test_start_screen_aside*.gd`, and the `.uid` files Godot makes

Change no other file. `play_screen.gd`, `end_area.gd`, `tests/test_play_screen*.gd` and `tests/test_start_screen_continue.gd` belong to an order being built at the same time, and the creation screen to another. If one of them has a fault that is in the way, describe it in the report.

## Done when
Tests use the class `Play` in `tests/test_play_screen.gd` as it is, with a save folder of their own. Names or comments give the case numbers of section 13.2 of `play-screen.md`.

- Cases 50, 52, 53 and 54 pass whole. They take the place of `test_an_old_game_that_cannot_be_put_aside` and `test_a_file_changed_by_another_scene`, which tested what the screen did in the meantime.
- Case 51 passes without what it says about `SaveLine`: after "Start without saving" the game is played, the old file is byte by byte as it was for as long as renaming refuses, and after the first answer once renaming works `old-game-1.sav` has the old bytes and `game.sav` the new game.
- The same is tested for an old file that cannot be read when the question is asked, and can be read and renamed later.
- Case 55 passes for every control there is now, the two of `AsideFailed` included.
- Tests show `ChangedLine` after each button that can find a changed file: "Continue", "Play the ready-made wizard", "Go back" and Esc in both questions, "Put it aside and start", and "Start without saving". Each time nothing is started, moved or written, and the first control has the focus. The line is gone after the next button that finds no change.
- A test covers a saved game that was there and is gone when the button is pressed.
- One key press presses one button: holding Enter on "Put it aside and start" while renaming refuses does not press a button of `AsideFailed`.
- `ChangedLine` and `AsideFailed` are measured at 1024 x 600 and 1280 x 720 with a long save path: every button is inside the window, nothing overlaps, and nothing is wider than the column.
- The checks in the top-level README are run and their output is in the report.

## README.md is not part of this order
The factory's file rules forbid code orders to change `README.md`. The sentence "Games can't be saved yet." is corrected by a separate pull request, so do not change that file, and do not count it as a fault that this branch leaves it as it is, although section 22 of the play screen spec mentions it.
