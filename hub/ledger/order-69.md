# Order 69: Interface: the practice game played to its end in the main scene, and closed after every answer

- Type: code
- Maker: builder-1

# Order: Interface: the practice game played to its end in the main scene, and closed after every answer

- Type: code
- Spec: hub/specs/practice-pack.md (sections 3, 5, 7 to 11; what is left of section 10), with hub/specs/play-screen.md (part 10 of the Stage 3 table in section 22, and case 138 of 13.2)

## Goal
It is shown that the owner can start the game with `--practice`, lose two wizards, answer every question as each heir, close the window anywhere, carry on, and reach the end, while the real game stays untouched. The pack, the option and the screens are built, so this is mostly tests. A fault they find is mended here if it is in a file of the scope.

Look at these helpers before writing new ones:
- `tests/test_practice_option.gd`: `open`, `again`, `below`, `owners` and `answer_first_prompt`.
- `tests/test_practice_folders.gd`: cases 27 and 30 as far as they went before a succession could be played on the screen.
- `tests/test_play_screen_succession.gd`: the class `Line`.
- `tests/test_play_screen_succession_whole.gd`: `test_the_first_succession_of_the_practice_game`.
- `tests/test_practice_rules.gd`: the usual answers and the rolls of case 7, with the rules only.

## Scope
- `tests/`: new files whose names begin with `test_practice_game`, and `tests/test_practice_folders.gd`, for the rest of cases 27 and 30 and its comments
- only to mend a fault: `scripts/ui/launch_options.gd` and `scripts/ui/start_wording.gd`
- the `.uid` files Godot makes

Two other orders are being built now and may change every other script in `scripts/ui/` and `scripts/sim/saved_game.gd`. Do not touch those, nor any other existing test. Change nothing in `assets/`, `project.godot`, `hub/` or `README.md`.

**A fault in a file outside the scope:** do not mend it. Leave out only the check it breaks, and write a comment beginning `NOT COVERED:` at the top of the new test file, with the case, the shortest way to bring the fault about, and the file it is in. Put the same in the report. The next plan looks for these comments.

## Done when
Names or comments of the tests give the case numbers and say which spec they are from. Each scene is opened with `launch_options` and a `data_folder` of the test's own, and played with its real controls and the usual answers of `practice-pack.md`, section 10.
- **Case 138 of `play-screen.md`** passes with seed 1. The test also checks the prompt entries 1a to 1e in order, the prices of both successions, and that the record sheet and the end list the three wizards.
- **Case 36 of `practice-pack.md`** passes: the scene is freed after every accepted action, rolls included, and a new one with a generator of another seed goes on with "Continue". Each time the question, its options, the record and the line are the same. The end, the history and the rolls are those of case 7 for seed 1.
- **Case 37** passes, and "Continue" then leads to the second Encounter of the first succession, with the four texts of `SuccessionArea` as they were.
- **Case 27** passes whole, with "play to the end" and "Start over", and **case 30** after it. What these two tests check now is still checked.
- **Nobody is the Heir** (section 5), in the scene: the text of 1c and the line at the tick box are on the screen before the choice; the roll to 1d ends the game without a question; the end says why; then "Start over" and "Play the ready-made wizard" begin a new practice game, with the old one put aside in `practice-saves`.
- **A line that loses nothing the second time** (case 13), in the scene: the lines say that the Experiment completed a Project, and the sheet still has 5 slots.
- In every test here `TopBar` shows the practice name at all times, and no folder `saves` appears or changes in the data folder.
- A test shows that the owner's folders `user://saves` and `user://practice-saves` are as they were, as the other practice tests do.
- The report says which of the 14 steps of `practice-pack.md`, section 11, are now covered by a test, and by which, and which are left to the owner.
- The report lists all 37 cases of `practice-pack.md`, section 10, each with its test.
- The report gives the time the whole test suite takes before and after. If the new tests add more than about a minute, it says which ones and why.
- All other existing tests pass unchanged.
- The checks in the top-level README are run and their output is in the report.

## README.md is not part of this order
Section 14 of `practice-pack.md` says that `README.md` should tell how to open the practice game. The owner does that, so its absence is not a fault of this branch.
