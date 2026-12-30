# Order 37: Interface: the lists "Your answers so far" and "Your traits so far"

- Type: code
- Maker: builder-1

# Order: Interface: the lists "Your answers so far" and "Your traits so far"

- Type: code
- Spec: hub/specs/play-screen.md (sections 18.4 and 18.5, and what 18.2 and 18.8 say about `AnswerList`, `TraitArea` and `Reminder`)

## Goal
Two controls for the right column of the creation screen, each working on its own in a test. A later order puts them beside the questions, which another order is building now.

### `scripts/ui/answer_list.gd`: `AnswerList`
- It is given what `scripts/sim/creation.gd` hands out: the list of questions, the accepted answers from the draft, the wizard so far, and the id of the open question, `review` included. It shows one row for each question, as in the tables of 18.4.
- Which rows can be pressed comes from `can_open` in the list of questions. Each button has the metadata `answer` with the id of its question. The other rows are plain text.
- The row of the open question has a border, like the step marked "Now" in the prompt area. At the look over no row has one.
- Pressing a row emits a signal with the id. The control opens nothing itself. The row of the open question emits it too; the caller decides what that means.
- It scrolls, can have the focus and be scrolled with the keys, and hands out its controls in Tab order. Up and Down move between the buttons, and a button that gets the focus is scrolled into view.
- It can be told to scroll no further than needed to show the row of the open question.

### `scripts/ui/trait_area.gd`: `TraitArea`
- It is given the wizard so far and the limits. It shows the heading "Your traits so far" and one line for each trait, in the order and wording of 18.5, without extra space between the lines.
- The lines are text: they cannot be pressed or take the focus. The area itself scrolls and can have the focus.
- `Reminder` stands outside the scrolling part, so that it always stays visible. Say at the top of the script how a caller places it.

Use the words that exist: `CreationWording.label()`, `ANSWERS_HEADING`, `TRAITS_HEADING` and `REMINDER`, and `Wording.trait_line()` with its last parameter true. As its comment says, make a `Traits` from the wizard first. The rows of 18.4 have no wording yet: write it as static functions in `answer_list.gd`. Everything the player typed is shown whole and as plain text.

## Scope
- new `scripts/ui/answer_list.gd` and `scripts/ui/trait_area.gd`
- new `tests/test_answer_list.gd` and `tests/test_trait_area.gd`
- the `.uid` files Godot makes

Change no other file. `ui_parts.gd`, `request_area.gd`, `play_screen.gd` and the creation screen belong to orders being built at the same time. You may use the functions that `ui_parts.gd` has now. If an existing script has a fault that is in the way, describe it in the report.

## Done when
Helpers in `tests/test_creation_data.gd` give a creation of the real pack at any question.

- Case 65 of section 13.2 of `play-screen.md` passes: with `skill_3` open for the first time there are 17 rows in order, 7 with their answers whole, "Skill 3: not answered yet" as a button, and the 9 after it as text.
- Each example row in the table of 18.4 is tested word for word, with a linked Character, Skill and Resource, and with an Experiment and an Encounter.
- After going back from the look over to `skill_1`, all 17 rows are buttons and only the row of `skill_1` has the border.
- Pressing each button by mouse and by Enter emits its id once. Repeats of a held Enter emit nothing more.
- The list part of case 64 passes: 11 lines in the order of 18.5, among them "[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk" and "Pim - Magical, neutral, Heir". Clicking a line does nothing. `Reminder` reads its line, also when there are no traits yet.
- With a linked trait of each kind, its line is the last of its kind. With a Tradition whose linked trait is not made yet, its line has no "linked to".
- With 80-letter names, a 1,500-letter concept and 500-letter entries without spaces, at the column widths of a 1024 x 600 and a 1280 x 720 window, nothing is wider than its area and no text is cut off.
- The 11 traits of `wizard-creation.md`, section 12, need no more height than the 317 pixels that 18.2 measured for the smallest window with both lines shown.
- Names holding `%s`, `{0}`, `[b]`, quotation marks and emoji come out unchanged in both lists.
- Neither script uses `Balance`, opens a file or contains `user://`.
- The checks in the top-level README are run and their output is in the report.
