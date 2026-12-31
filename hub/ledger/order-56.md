# Order 56: Interface: the line of wizards on the sheet, at the end and under "Continue"

- Type: code
- Maker: builder-1

# Order: Interface: the line of wizards on the sheet, at the end and under "Continue"

- Type: code
- Spec: hub/specs/play-screen.md (part 6 of the Stage 3 table in section 22; sections 9, 10.1, 24 and 25), with hub/specs/succession.md (sections 3, 8.2, 9.4, 10.5 and 10.6)

## Goal
The record sheet shows the wizard now playing, the slots the line has, the Heir and every wizard of the line. The end says why the line ended, and groups what was written by the wizard who lived it. "Continue" names the wizard now playing. In the real game little of this is seen yet, because its pack has no succession data.

The rules cannot play a succession yet, but nothing here needs one. The texts exist in `scripts/ui/succession_wording.gd` (`slots_lines`, `heir_line`, `LINE_HEADING`, `line_rows`, `wizard_heading`, `ending_text`). Use them and write no text twice.

To build:
- **`record_sheet.gd`:** section 10.1 as it is now, and all of section 24 with its node names. "Name" is that of the last wizard of the line. Slots and free slots come from the record's `slots`, and with more containers than slots there is no "Free slot". A Character with `became_wizard` true is in no trait section, but is still named as a linked trait.
- **`end_area.gd`:** section 25, with `CauseLine`, `CountLine` and `WriterHeading1` and so on. The cause comes from `ending_text`.
- **`play_screen.gd`:** only passes these parts the line, the limits and whether the game has succession data. Until the rules offer that as a reading, which another order is adding now, take it from `succession` in the pack the game is played with. A pack without that field counts as having none.
- **`saved_game.gd`:** in `about()`, the name of a game in progress or finished is that of the last wizard in `game.line`. Creation stays as it is.

In a game without succession data there is no `HeirLine`, `LineHeading`, `WizardRow` or `WriterHeading`, and every text reads as it does now.

## Scope
- `scripts/ui/record_sheet.gd`, `scripts/ui/end_area.gd`, `scripts/ui/play_screen.gd`
- `scripts/sim/saved_game.gd`: only `about()` and its comment
- `tests/`: new test files, and `tests/test_record_sheet.gd`, `tests/test_play_screen_end.gd`, `tests/test_play_screen_any_game.gd` and `tests/test_saved_game_data.gd` where they must change
- the `.uid` files Godot makes

Another order is changing `wording.gd`, `succession_wording.gd` and `request_area.gd` now, and others `start_wording.gd` and the rest of `scripts/sim/`. Do not touch those. If a text is wrong or missing, describe it in the report. Change nothing in `assets/`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 13.2 of `play-screen.md`. A state that play cannot reach yet is written by hand in the form of `succession.md`, 9.1. It is given to the part directly, or made into a game with `Game.from_data` and shown with `show_game`.
- Cases 33, 34 and 42 pass as they now stand in the spec.
- Cases 117 and 120 pass, played in the scene. Case 122 passes with the made-up pack S. Case 127 passes for the unpaid cost when played, and for `die` with a finished game written by hand. Case 129 passes with one of the saves in `tests/version_1/`.
- With states written by hand: the final sheet of case 123, the sheet of case 124 with six containers and five slots, case 125, both halves of case 126, the end text and both headings of case 116, the end of case 118, and the grouping of case 121, also with a created wizard whose starting entries come first.
- A wizard who wrote nothing has no heading. With no history the list reads as now.
- Case 128 passes for the sheet, the end and the start screen. The texts of a game without succession data are compared with those from before this order.
- `ContinueLine` is tested for a line of one wizard with and without a name, and of two wizards, in progress and finished.
- Names of 80 letters without spaces, and ones holding `%s`, `{0}` and `[b]`, are shown whole and as typed. At 1024 x 600 and 1280 x 720 a sheet with five such wizards and an end with two are no wider than their areas, and `HistoryList` is at least 100 pixels high.
- No test that plays to a death with succession data has a living Heir, because the next rules order changes what happens then.
- The report lists each existing test that was changed, with the reason, and each part of a case above that has to wait for a real succession. No test is removed, and none expects less than before.
- The checks in the top-level README are run and their output is in the report.
