# Order 67: Interface: "Continue" at every question of a succession, and a save that fails in one

- Type: code
- Maker: builder-1

# Order: Interface: "Continue" at every question of a succession, and a save that fails in one

- Type: code
- Spec: hub/specs/play-screen.md (first half of part 9 of the Stage 3 table in section 22; sections 19.1, 19.3, 23.5 to 23.8 and cases 130 to 132 of 13.2), with hub/specs/succession.md (sections 5 and 9)

## Goal
The player can close the window at any question of a succession, press "Continue", and find the same question with everything around it, then play on as if the game had never been closed. A save that fails during a succession is told and does not stop play. This is mostly tests. A fault they find is mended here if it is in a file of the scope.

The succession is on the screen already. Read the comment at the top of `scripts/ui/play_screen.gd` first. Look at these helpers before writing new ones, and use them without changing them:
- `tests/test_play_screen_succession.gd`: the class `Line`, `rolled`, `rolled_with_slots`, `on_save`, `at_the_death`, and `test_continue_at_a_question_of_both_deaths`, which does two questions of case 130.
- `tests/test_play_screen_succession_cases.gd`: how each question is brought about in the scene.
- `tests/test_saved_succession.gd`: the same questions with the rules only.
- `tests/test_play_screen_failed_save.gd`: how a save is made to fail for real.

## Scope
- `tests/`: new files whose names begin with `test_play_screen_succession_continue` or `test_play_screen_succession_save`
- only to mend a fault: `scripts/ui/play_screen.gd`, `start_screen.gd`, `succession_wording.gd`, `wording.gd`, and `scripts/sim/saved_game.gd`
- the `.uid` files Godot makes

Two other orders are being built now. One may change `request_area.gd`, `succession_area.gd`, `prompt_area.gd`, `record_sheet.gd`, `end_area.gd` and `ui_parts.gd`; the other `launch_options.gd`, `start_wording.gd` and `tests/test_practice_folders.gd`. Do not touch those, nor any existing test. Change nothing in `assets/`, `hub/` or `README.md`.

**A fault in a file outside the scope:** do not mend it. Leave out only the check it breaks, and write a comment beginning `NOT COVERED:` at the top of the new test file, with the case, the shortest way to bring the fault about, and the file it is in. Put the same in the report. The next plan looks for these comments.

## Done when
Names or comments of the tests give the case numbers of section 13.2 of `play-screen.md`. Everything is done with the real controls, each scene has a save folder of its own, and the new scene after closing has a generator of seed 99.
- **Case 130** passes for each of these questions: the Skills 1, 2 and 3; both Encounters and the place of each; `keep_project`; the Experiment and its place; `uncheck_after_completion`; `give_up_container`; `save_entry` and `drop_archived` in step 4 and in step 5; `choose_trait`. The questions that every succession asks are done after an unpaid cost and after "you die"; each of the others after at least one of the two. Each question of the second succession of case 110 is done too.
- At each of them something is typed or chosen first where that is possible, and is gone afterwards. `ContinueLine` names the wizard now playing. `SuccessionArea`, `HappenedLines`, `SuccessionText`, the marks in `PromptArea`, the question, the controls, the top bar and the record sheet read as before. The focus is on the control of 23.5.
- From each of them the same answers are given to the reopened game and to one that was never closed, to the end of the prompt entry. The state of the rules, the texts on the screen and the next roll are then equal.
- After a refused answer, closing and "Continue" show the same question without the error line.
- **Case 131** passes for cases 96, 98, 99, and 105 with "Uncheck nothing".
- **Case 132** passes. The test also closes the scene after the last answer and shows that "Continue" leads to the state after it. A second test closes the scene while saving still fails, and shows that "Continue" opens the last complete save.
- The report has a table of every question with the test that covers it, for both deaths and for the second succession.
- The report describes each fault that was found, the test that found it, and what was changed.
- The report gives the time the whole test suite takes before and after. If the new tests add more than about a minute, it says which ones and why.
- All existing tests pass unchanged.
- The checks in the top-level README are run and their output is in the report.
