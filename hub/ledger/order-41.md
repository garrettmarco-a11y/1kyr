# Order 41: Interface: going back in creation, with the answers and traits beside the question

- Type: code
- Maker: builder-1

# Order: Interface: going back in creation, with the answers and traits beside the question

- Type: code
- Spec: hub/specs/play-screen.md (part 5 of section 22, as far as it can be done in the control itself; rows 14 to 17 of 16.2; sections 18.1 to 18.5, 18.7 and 18.8), with hub/specs/wizard-creation.md (sections 5, 10.3, 10.4 and 12)

## Goal
`CreationScreen` is complete, still as a control that works by itself in a test. The next order puts it into the main scene and saves for it.

The parts exist: `scripts/ui/answer_list.gd`, `scripts/ui/trait_area.gd`, `open_question()` in `scripts/sim/creation.gd`, and the words in `scripts/ui/creation_wording.gd` (`BACK`, `BACK_NOTE`, `REREAD`, `ANSWERS_HEADING`). Read the comments at their tops. The interface decides no rule.

- **Right column** (18.1): the heading "Your answers so far" with `AnswerList`; while a starting entry is asked for, `TraitArea` and `Reminder` above them, with the height that is left shared 80 to 20. `AnswerList` is scrolled as in 18.2 when a question opens.
- **`BackButton` and `BackNote`** under `SendButton`, not at the first question. At the look over "Back" leads to the last question.
- **The rows of `AnswerList`** open their question. The row of the question that is already open keeps what is typed, saves nothing and puts the focus on the first control of the form (18.4).
- **`RereadLine`** (18.3): from an accepted answer with `reread_entries` true to the next accepted answer. Opening another question leaves it there.
- **Tab order** of 18.8, for every question and the look over.

What the caller needs, described at the top of the script:
- A signal when the player has opened another question, by "Back" or by a row. As with `answer_accepted`, it comes once, after the rules have opened the question and **before** the screen shows it, because the caller saves there. The row of the open question does not emit it.
- Whether `RereadLine` is showing: to read, already up to date when either signal comes, and to give when the control is made, for "Continue". It is the field `reread_entries` of `save-and-resume.md`, 2.8. A caller that gives nothing gets false.
- The signals and functions that are there now keep their names and meaning. `right_column` may go, since nothing outside uses it.

Left for the next order: `TopBar`, `SaveLine`, the files, and the main scene.

## Scope
- `scripts/ui/creation_screen.gd` and `scripts/ui/creation_form.gd`; `scripts/ui/answer_list.gd` and `scripts/ui/trait_area.gd` only if a fault in them is in the way, which the report then describes
- `tests/test_creation_screen*.gd`, new files with such names, and the `.uid` files Godot makes; `tests/test_answer_list.gd` and `tests/test_trait_area.gd` only together with such a fault

Change no other file. `play_screen.gd`, `end_area.gd`, `start_screen.gd` and their tests belong to orders being built at the same time, and `ui_parts.gd` must stay as it is for them.

## Done when
Tests put the control into the tree by itself, with a text size of 16, and work it with its real controls. Helpers are in `tests/test_creation_screen.gd` and `tests/test_creation_data.gd`. Names or comments give the case numbers of section 13.2 of `play-screen.md`. Where a case reads the saved file, the draft of the `Creation` is read, and "the file is unchanged" means that no signal came and the draft is the same.

- Cases 64 to 68, 70 and 74 pass. The report names each part that needs the main scene.
- A test carries out rows 1 to 22 of `wizard-creation.md`, section 12, with the controls, going back with the buttons in `AnswerList`, and then presses "Begin". The drafts after rows 8 and 22, the wizard and the history equal those shown there, and `RereadLine` is there after row 20 and gone after row 22.
- From the look over, "Back" pressed 16 times more than once leads through all 17 questions to the name, each form filled with its accepted answer. No answer is changed.
- For each question and the look over, once with `RereadLine` and once without: a second control made from `Creation.from_draft()` and the value of `reread_entries` shows the same question, form, rows and lines. This is case 72 without the file.
- Tests cover the new signal: once for "Back" and once for a row, before the screen changes, and never for the row of the open question, a refused answer or an accepted one.
- Case 75 passes without `SaveLine`, and case 76 at both sizes with and without `RereadLine`. The control is given the size that is left in windows of 1024 x 600 and 1280 x 720 under `TopBar`, and again under `TopBar` with a `SaveLine` of two lines. The report says how these sizes were worked out.
- Holding Enter on `BackButton` or on a row opens one question. The Enter that keeps the last starting entry presses neither "Begin" nor "Back".
- Existing tests of the creation screen are changed only where the Tab order, the empty right column or the new parts make them wrong; the report names each.
- Neither `creation_screen.gd` nor `creation_form.gd` uses `Balance`, opens a file or contains `user://`.
- The checks in the top-level README are run and their output is in the report.
