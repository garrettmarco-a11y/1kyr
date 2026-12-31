# Order 68: Interface: every question of a succession at both window sizes and by keyboard alone

- Type: code
- Maker: builder-1

# Order: Interface: every question of a succession at both window sizes and by keyboard alone

- Type: code
- Spec: hub/specs/play-screen.md (second half of part 9 of the Stage 3 table in section 22; sections 2, 11, 19.1, 23.1 to 23.5, 24, 25 and cases 133 and 134 of 13.2)

## Goal
At every question of a succession the player sees who died, how, who they are now and which step this is, in the smallest window too and with the longest names, and can answer without the mouse. This is mostly tests. A fault they find is mended here if it is in a file of the scope.

The succession is on the screen already. Read the comments at the top of `scripts/ui/play_screen.gd`, `request_area.gd` and `succession_area.gd` first. Look at these helpers before writing new ones, and use them without changing them:
- `tests/test_play_screen_succession.gd`: the class `Line`, `rolled`, `rolled_with_slots`, `on_save`, `at_the_death`.
- `tests/test_play_screen_succession_layout.gd`: two questions of case 94 at both sizes, and Tab at two questions.
- `tests/test_play_screen_succession_cases.gd`: how each question is brought about in the scene.
- `tests/test_request_area_succession.gd`: the same questions in the request area alone.
- `tests/test_play_screen_layout.gd`: measuring with the longest `SaveLine`.

## Scope
- `tests/`: new files whose names begin with `test_play_screen_succession_sizes` or `test_play_screen_succession_keys`
- only to mend a fault: `scripts/ui/request_area.gd`, `succession_area.gd`, `prompt_area.gd`, `record_sheet.gd`, `end_area.gd` and `ui_parts.gd`. Calls that other scripts make keep working as they are
- the `.uid` files Godot makes

Two other orders are being built now. One may change `play_screen.gd`, `start_screen.gd`, `succession_wording.gd`, `wording.gd` and `scripts/sim/saved_game.gd`; the other `launch_options.gd`, `start_wording.gd` and `tests/test_practice_folders.gd`. Do not touch those, nor any existing test. Change nothing in `assets/`, `hub/` or `README.md`.

**A fault in a file outside the scope:** do not mend it. Leave out only the check it breaks, and write a comment beginning `NOT COVERED:` at the top of the new test file, with the case, the shortest way to bring the fault about, and the file it is in. Put the same in the report. The next plan looks for these comments.

## Done when
Names or comments of the tests give the case numbers of section 13.2 of `play-screen.md`. "Every question" is: the Skills 1, 2 and 3; both Encounters and the place of each; `keep_project`; the Experiment and its place; `uncheck_after_completion`; `give_up_container`; `save_entry` and `drop_archived` in step 4 and in step 5; `choose_trait`; and each question of the second succession of case 110.
- **Case 133** passes in the main scene for every question at 1024 x 600 and at 1280 x 720, with and without the longest `SaveLine`, once with the names and texts of 23.9 and once with the long ones that the case gives. Everything in its last column is checked by measuring.
- The sheet with five wizards of 80 letters and the end with two of them are measured at both sizes, with and without the longest `SaveLine`.
- At least one question with the long texts is also measured with names of 80 times the letter W, at both sizes: all four lines of `SuccessionArea` are whole, and the first box or 80 pixels of the first option is in view.
- Where section 23.2 itself says that something is not in view, such as the first line with `SaveLine` in the smallest window, the test follows the spec, and a comment says so.
- **Case 134** passes for every question, at the smallest size: Tab goes once round in the order of 23.5 and Shift+Tab goes back; Up and Down stop at both ends; each option that gets the focus is in view, or its top if it is taller than the area; Esc changes neither the state, the focus nor what was typed; Ctrl+Enter in `WritingBox` sends; Enter and Space do what 23.5 says on radio buttons, options and `SendButton`.
- One test plays a whole succession and the next roll with key presses only, in a window of 1024 x 600. Before each key press the control with the focus is in view, at least in part.
- The report has a table of every question with the test that covers it for sizes and for keys, and gives the measured heights beside those of 23.2. A difference of more than a few pixels is explained.
- The report describes each fault that was found, the test that found it, and what was changed.
- The report gives the time the whole test suite takes before and after. If the new tests add more than about a minute, it says which ones and why.
- All existing tests pass unchanged.
- The checks in the top-level README are run and their output is in the report.
