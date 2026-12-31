# Order 57: Interface: the lines on what just happened in a succession, and the names in the request area

- Type: code
- Maker: builder-1

# Order: Interface: the lines on what just happened in a succession, and the names in the request area

- Type: code
- Spec: hub/specs/play-screen.md (part 7 of the Stage 3 table in section 22; sections 5.2, 6.1, 21, 23.4 and 23.6), with hub/specs/succession.md (sections 8.1, 10.2 and 10.5)

## Goal
The lines about a succession are made from the event `succession_over` and no longer guessed from the other events, so that they are right in every case and after "Continue". The request area has the names that the succession screen and its tests need.

`scripts/ui/succession_wording.gd` was written before section 21 of `play-screen.md` settled this event: `{"event": "succession_over", "price": "tradition" | "slot" | "none", "steps_left": true | false}`. The rules do not give it yet. Build events, records and lines for the tests by hand.

To build:
- **`SuccessionWording.event_lines`** follows the table in 23.6 row by row. The two or three lines that end a succession come only from `succession_over`. The kind of death comes from the `death` of the wizard who died, in the line. Arguments that are no longer needed go. A game without a succession gives the same lines as `Wording.event_lines`.
- **The marks and reasons of 5.2** exist in `wording.gd`. Check them against the spec with the data of the cases below, mend what differs, and see that `succession_over` breaks nothing, neither in `Wording.event_line` nor in the rows.
- **`HeirNote`** (10.5): the line under the tick box, by that name, only in a game with succession data. Without it the line reads and stands as now, with no such name. Whether the game has succession data is passed in, and left out it means no.
- **`request_area.gd`:** the parts of every request get the names of 23.4: `HappenedLines`, `QuestionHeading` and `QuestionNotes`, and `FixedType` for a type that the step fixes. `show_request` can be given a text for `SuccessionText`, which stands between `HappenedLines` and `QuestionHeading`; left out or `""`, there is none. An empty holder leaves no visible gap.

Calls that `play_screen.gd` and `creation_form.gd` make now keep working as they are, with the same texts. New arguments are optional. `play_screen.gd` starts using the new ones in a later order.

## Scope
- `scripts/ui/wording.gd`, `scripts/ui/succession_wording.gd`, `scripts/ui/request_area.gd`
- `tests/`: new test files, and `tests/test_wording.gd`, `tests/test_succession_wording.gd` and `tests/test_play_screen_requests.gd` where they must change
- the `.uid` files Godot makes

Another order is changing `play_screen.gd`, `record_sheet.gd` and `end_area.gd` now, and others are changing `scripts/sim/` and `start_wording.gd`. Do not touch those. Change nothing in `assets/`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 13.2 of `play-screen.md`.
- The marks, reasons and lines of cases 95, 96, 98 to 100, 105 and 110 are tested as data, word for word.
- Every row of the table in 23.6 has a test. The lines come in the order of the events, and what happened before the death in the same action comes first.
- The lines that end a succession are tested after "Uncheck nothing", where `succession_over` is the only event that says anything; after "you die" with steps left, without, and with steps that are all skipped; and with each `price`.
- `HappenedLines` of every row of section 23.9 is tested, and the lines after its last answer.
- Two successions in one visit are tested: each action gives only its own lines, with the right names.
- Names holding `%s`, `{0}` and `[b]` come out as typed.
- `HeirNote` is tested with an Heir, without one, with a dead one, and with an earlier Heir who became the wizard; and that it is not there without succession data.
- A test shows every request kind of play in the area and finds the names of 23.4 in their order. With `SuccessionText` given it stands in its place, and without it there is none.
- Neither wording script uses `Balance`, makes a node or opens a file.
- The report lists each existing test that was changed, with the reason. The tests about the lines that end a succession may be rewritten for the new event. No other test is removed or expects less than before.
- The report gives the final arguments of every public function that changed, for the order that connects them in `play_screen.gd`.
- The checks in the top-level README are run and their output is in the report.
