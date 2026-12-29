# Order 18: Interface: the play screen, the end and starting over, replacing the placeholder

- Type: code
- Maker: builder-1

# Order: Interface: the play screen, the end and starting over, replacing the placeholder

- Type: code
- Spec: hub/specs/play-screen.md (all of it; sections 4 to 7, 9 and 10 are partly built already, see below)

## Goal
The game launches to the play screen. The owner can read the current prompt, carry out its steps, type an entry, see the whole record sheet and roll again, with mouse or keyboard. When the game ends they see everything they wrote, in order, and can start over. The placeholder `Counter`, its test and the placeholder scene are gone.

### Use what is merged
Read the comment at the top of each file first. Do not repeat their work.
- `scripts/sim/game.gd`: the whole game. It has no `class_name`; use `const Game := preload("res://scripts/sim/game.gd")`. Actions return `{"error", "events"}`, plus `"roll"` after a roll. Starting over means making a new `Game` from the same pack and the same generator.
- `scripts/sim/pack_loader.gd`: `PackLoader.new().load_pack(folder)` returns `{"pack", "errors"}`; `describe_error()` gives the line for each mistake.
- `scripts/ui/wording.gd`: the words for rolls, step rows, events, requests, refusals, the character count, the cause of the end and the history headings. `request_words` gives the options in groups, each with its `answer`; `new` is not among them, because it is the form's button.
- `scripts/ui/record_sheet.gd`: `show_record(record, concept, descriptions, is_over)` and `scroll_to_top()`. Use its text and heading size constants.

### Build
- The play screen as the project's main scene, with the node names and `answer` metadata of 13.1. Before it enters the tree a test can give it another pack folder and another generator.
- The layout of section 2, including launch size, smallest window size and scrolling.
- The start and the list of pack mistakes (3), the roll area (4), the prompt area and the death-of-age list (5), the request area with every form and refused answers (6 and 7), the confirmation for `ends_game` (8), the end and starting over (9), and keyboard and focus (11).

Things that are easy to miss:
- `Wording.step_rows` needs all events of the visit so far, so collect them from the roll until the next roll. "What just happened" uses only the events of the last action.
- The outer step passed to `Wording.request_words` is the pack's step at the request's `step`, counted from 1; it is `{}` for a closing entry, whose `step` is 0.
- A roll can end the game at once, with a cost nothing can pay or with no entry left.
- After a refused answer keep everything typed, ticked and chosen, and the focus.
- Text typed by the player is shown as plain text and is never translated.
- The screen decides no rule, never works out what is legal, and draws nothing at random itself.

### Remove the placeholder
- Delete `scripts/counter.gd`, `tests/test_counter.gd` and `scripts/main.gd`, with their `.uid` files. Deleting that test is part of this order.
- Replace or delete `scenes/main.tscn`, and make sure `run/main_scene` in `project.godot` points to the new screen.

## Scope
- `scripts/ui/`: new files. In `wording.gd` and `record_sheet.gd` make only the smallest fix for a fault that blocks this work, with a test in that script's own test file, and say so in the report
- `scenes/`
- `project.godot`: main scene and window settings only
- `scripts/main.gd`, `scripts/counter.gd`, `tests/test_counter.gd`: delete
- `tests/test_play_screen.gd`, and more files named `tests/test_play_screen_<something>.gd` if useful
- the `.uid` files Godot makes for new scripts

Do not change `README.md` (it is corrected separately), `scripts/sim/`, `assets/`, `hub/`, `factory/`, `.github/` or `tests/run_tests.gd`. If a fault in the rules blocks a case, describe it in the report with steps to reproduce it.

## Done when
- Cases 1 to 9 and 11 to 39 of section 13.2 are covered by tests whose names or comments give the case number, and they pass. For case 10, whose wording is already tested in `tests/test_wording.gd`, one test shows that `RollArea` displays the lines of `Wording.roll_lines` in order.
- The tests load the project's main scene, act by pressing buttons, typing and sending key events, and compare what is shown with the state of the rules.
- Case 3 plays the whole of section 12 with the real pack and seed 1. Case 5 covers every request kind in 7.2 and 7.3. Case 9 plays whole games from at least 10 different seeds to the end.
- Case 30 is measured at both sizes, during a request, in `ready_to_roll` and at the end.
- Each keyboard row of section 11 is tested: the Tab order round the whole screen, Up and Down between options, Enter in a name box, Ctrl+Enter in the writing box, scrolling an area that has the focus, and Esc.
- For each error in the table of 7.4 that ordinary use can reach, a test shows that the line appears, that what was typed is still there, that the record is unchanged, and that the line goes away after the next accepted answer.
- After "Start over" the generator has not been seeded again, and nothing of the last game is left in any area.
- Tests free every scene they add, and the test output has no script errors.
- `project.godot` sets a launch size of 1280 x 720, and a test checks that the window's smallest size is set to 1024 x 600.
- Searching `scripts/`, `scenes/` and `tests/` finds no use of the `Counter` class or `counter.gd`, and every other existing test still passes.
- No script in `scripts/ui/` holds prompt text or prompt numbers from the pack, or repeats a limit from `balance.gd`.
- Starting the project headless for a few frames, for example `godot --headless --quit-after 10`, prints no errors.
- The checks in the top-level README are run and their output is in the report. The report also lists the checks for a person in 13.3 as not done, for the owner to do in a window.
