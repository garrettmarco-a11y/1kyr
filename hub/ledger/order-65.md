# Order 65: Interface: play a succession in the main scene, and give the Ritual pack its succession data

- Type: code
- Maker: builder-1

# Order: Interface: play a succession in the main scene, and give the Ritual pack its succession data

- Type: code
- Spec: hub/specs/play-screen.md (part 8 of the Stage 3 table in section 22; sections 5.2, 11, 16.2 and 23), with hub/specs/succession.md (sections 4.2, 10 and 11)

## Goal
When a wizard with a living Heir dies in the real game, the player sees who died, how and who they are now, answers every question of the succession on the screen, and plays on as the Heir.

The rules run a succession, and the controls exist. Read the comments at the top of `scripts/ui/succession_area.gd` and `scripts/ui/request_area.gd` first: they say what `play_screen.gd` must call, and in which order. The words are in `scripts/ui/succession_wording.gd`.

To build:
- **`assets/packs/ritual/succession.json`**, byte for byte the file in `assets/packs/practice/`.
- **`play_screen.gd`, during a succession (23.1 to 23.5):** `SuccessionArea` at the top of the left column in place of `RollArea`; the shares 20 to 80; the request area called with the words, the lines on what just happened, the pack's text and the scrolling for a succession; the Tab order.
- **`PromptArea` (23.2):** at its top when a succession begins, and then left where the player put it until the succession is over.
- **When it is over (23.7):** `RollArea` is back with the last roll, the shares are 45 to 55 again, and the marks, lines, focus and count are those of the table.
- **Lines and notes in every game with succession data:** what just happened comes from `SuccessionWording.event_lines()`, and `HeirNote` is shown where 10.5 of `succession.md` asks for it.
- **Whether the game has succession data** is read from the rules if they offer it, and no longer worked out in `play_screen.gd`.
- **Holding a key through the death answers nothing** (end of 23.5).
- Bring the comment at the top of `play_screen.gd` up to date.

"Continue" in the middle of a succession goes through the same code and should work. Testing it at every question, with failed saves, all window sizes and the whole keyboard path (cases 130 to 134) is the next order.

## Scope
- new `assets/packs/ritual/succession.json`
- `scripts/ui/play_screen.gd`, `request_area.gd`, `prompt_area.gd`, `succession_area.gd`, `succession_wording.gd`; `wording.gd`, `ui_parts.gd`, `record_sheet.gd` and `end_area.gd` only for a fault
- `tests/`: new files named `tests/test_play_screen_succession*.gd`, and existing tests that must change because the Ritual pack now has succession data or because the screen now shows a succession
- the `.uid` files Godot makes

Another order is mending faults in `scripts/sim/` now and adding test files whose names begin with `test_saved_succession`, `test_whole_lines` or `test_practice_rules`. Do not touch those. If a fault in the rules is in the way, describe it in the report with the shortest way to bring it about. The class `Play` in `tests/test_play_screen.gd` keeps its functions as they are; new ones may be added. Change nothing else in `assets/`, and nothing in `hub/` or `README.md`.

## Done when
The cases are those of section 13.2 of `play-screen.md`, played in the main scene with its real controls. Names or comments of the tests give their numbers.
- Cases 94 to 116, 118 and 119 pass. Case 94 compares every text of 23.9 word for word, row by row.
- Cases 122 to 124 pass, and so do cases 117, 120, 121, 125 and 126 where a real succession can now take the place of data written by hand.
- After each roll and each accepted answer in these cases, the three points under "In every case of this group" are checked: which areas are shown, that the answers of the buttons equal the options in order, and where the focus is.
- Cases 113 to 115 also show that the state of the rules and the save file are unchanged after a refused answer.
- Case 101 is tested with Enter and with Space on "Roll", and also with Enter held on an option and Ctrl+Enter held in `WritingBox`, where that press leads to the death.
- Case 135 passes for seeds 1 to 5.
- Case 136 passes, that is cases 105 and 106 of `succession.md`. Case 3 of `practice-pack.md` passes: the two `succession.json` files have the same bytes.
- The scene is closed at one question after an unpaid cost and at one after "you die". "Continue" leads back to the same question with the same texts in `SuccessionArea`.
- A test starts the practice game in the scene, plays through its first succession, and rolls again.
- Cases 127 to 129 still pass: a game without succession data, and a version 1 save, show nothing of a succession, and a death ends them.
- At 1024 x 600 and 1280 x 720, at the first question and at the Experiment of case 94, all four lines of `SuccessionArea` are whole, the areas do not overlap, and the first box is in view.
- All other tests pass. The report lists each existing test that was changed, with the reason. Only a test that expected the Ritual pack to have no succession data, or a death to end a game although a living Heir and that data are there, may expect something else than before. None is removed.
- No script in `scripts/ui/` decides a rule or holds a text of `succession.json`.
- The report names each part of a case left for the next order.
- The checks in the top-level README are run and their output is in the report.

## README.md is not part of this order
Section 22 of the spec says that "What you can play now" in `README.md` must say that an Heir takes over. The owner does that after the merge, so its absence is not a fault of this branch.
