# Order 61: Interface: the succession area and every question of a succession, as controls

- Type: code
- Maker: builder-1

# Order: Interface: the succession area and every question of a succession, as controls

- Type: code
- Spec: hub/specs/play-screen.md (sections 23.1 to 23.5 and 23.9, and the first half of part 8 in the Stage 3 table of section 22), with hub/specs/succession.md (sections 5.1, 9.1, 10.1, 10.3 and 11)

## Goal
The two parts of the left column that a succession needs are ready as controls that work by themselves in a test: `SuccessionArea`, and the request area with every question a succession can ask. A later order puts them into the main scene, because another order is changing `play_screen.gd` now.

The rules are learning to run a succession in another order now. Do not wait for them and do not ask a `Game` for one: build lines, requests, records and events by hand, in exactly the form of `succession.md`. Section 11 there has a whole example, and `tests/succession_states.gd` has the Ritual data and helpers.

To build:
- **New `scripts/ui/succession_area.gd`** with `SuccessionArea` (23.3): a border like that of the step marked "Now", and the four texts `WhoLine`, `HowLine`, `NowLine` and `StepLine`, the first as a heading. It is given the line and the open request, and can be given new ones at any time. It is as tall as its text, never scrolls, and nothing in it takes the focus.
- **Every row of the table in 23.4 in `request_area.gd`.** Most of it exists: `show_request` takes the words of `SuccessionWording.request_words()` and a text for `SuccessionText`. Compare each row with what is shown, and mend what differs.
- **`SuccessionText` and `SuccessionArea` are apart.** `SuccessionWording.standing_lines()` now adds the pack's text to its lines. The four texts go in `SuccessionArea`, and the pack's text only in `SuccessionText`, at the first question. If the function is changed for this, change its tests with it.
- **Scrolling in a succession (23.2):** a call that scrolls `RequestArea` to its top and then no further than needed to show the first control: a box whole, an option whole, or its top 80 pixels if it is taller than that. An option that gets the focus later is scrolled into view, or its top if it is taller than the area. Sizes are settled only on the next frame, so say in the comment when the caller must call it. Outside a succession the area scrolls as it does now.

Describe at the top of both scripts what the later order must call, and in which order.

Left for that order: hiding `RollArea`, the shares of the column, what `PromptArea` does, the focus between screens, holding a key through the death, saving, and `assets/packs/ritual/succession.json`.

## Scope
- new `scripts/ui/succession_area.gd`
- `scripts/ui/request_area.gd`; `scripts/ui/succession_wording.gd` and `scripts/ui/ui_parts.gd` only as far as needed
- new files named `tests/test_succession_area*.gd` and `tests/test_request_area*.gd`, and `tests/test_succession_wording.gd` and `tests/test_request_area_names.gd` where they must change
- the `.uid` files Godot makes

Do not touch `play_screen.gd`, `start_screen.gd`, `start_wording.gd`, `launch_options.gd` or anything in `scripts/sim/`: other orders are changing those now. Calls that `play_screen.gd` and `creation_form.gd` make keep working as they are, with the same result. New arguments are optional. `tests/succession_states.gd` may be used and not changed. Change nothing in `assets/`, `hub/` or `README.md`.

## Done when
Tests put the controls into the tree by themselves, with a text size of 16, and work them with their real controls. Names or comments give the case numbers of section 13.2 of `play-screen.md`.
- All ten questions of 23.9 are shown in order from data written by hand. The texts of `SuccessionArea`, `HappenedLines`, `SuccessionText`, `QuestionHeading` and `QuestionNotes` and the buttons equal the spec word for word, and the answer sent by the controls is the one the rules expect (`succession.md`, 5.1).
- Every row of the table in 23.4 has a test of its heading, notes, controls and their names, and the `answer` values, `new` on `SendButton` included. They equal the request's options, in order.
- What cases 95, 97, 98, 102 to 104, 106 to 110 and 112 say about `SuccessionArea` and the request area at one question is tested, as far as it needs no rules. The report names what is left of each.
- `SuccessionArea` is tested for both kinds of death, a cost inside a choice, a wizard with and without a name, and a second succession. Names holding `[b]`, `%s` and `{0}` come out as typed. Given a new request it shows the new step, and nothing old is left.
- Nothing is chosen, filled in or pressed for the player, also with only one option. An empty pack text leaves no gap.
- For every question the first control and the order of `controls()` are those of 23.5, `PromptArea` and `RecordSheet` left out. Up and Down stop at the ends. Ctrl+Enter in `WritingBox` sends.
- After an error line is shown, everything typed and chosen is still there, with the focus where it was.
- The scrolling is tested with the widths and heights of `RequestArea` in the table of 23.2, for 1024 x 600 and 1280 x 720: with names like those of 23.9 at every question, and with four containers of three 500-letter entries to give up and three such Projects to keep. The first box, or 80 pixels of the first option, is in view. Nothing is wider than its area.
- `SuccessionArea` is measured with usual names, two of 80 letters without spaces, and two of 80 times the letter W, at both widths: all four texts are whole. The report gives the heights beside those of 23.2.
- All existing tests of the play screen and of creation pass unchanged. The report lists each other test that was changed, with the reason. None is removed, and none expects less than before.
- Neither script uses `Balance`, opens a file or decides a rule.
- The checks in the top-level README are run and their output is in the report.
