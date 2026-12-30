# Order 33: Interface: the wording of the start screen, failed saves and the creation questions

- Type: code
- Maker: builder-1

# Order: Interface: the wording of the start screen, failed saves and the creation questions

- Type: code
- Spec: hub/specs/play-screen.md (sections 17.2 to 17.4, 18.3, 18.7 and 19), with the exact words in hub/specs/save-and-resume.md (sections 7, 8.4 and 9) and hub/specs/wizard-creation.md (sections 10.1 to 10.5)

## Goal
Two scripts of static functions and constants, with no nodes, give every fixed text of the new Stage 2 screens, so that the orders that build those screens only place them. They are to these screens what `scripts/ui/wording.gd` is to the screen of play. They are kept apart from it because another order is changing that file now, and it is long already.

### `scripts/ui/start_wording.gd`
- The line under "Continue", from this dictionary, which another order is making in the rules: `{"kind": "creation" | "game" | "finished", "position": int, "positions": int, "name": text, "count": int, "limit": int or null}`. All keys are always there. In creation, `position` 0 means the look over.
- The lines for `incomplete`, `damaged`, `wrong_version` and `cannot_open`, the line with the file's path, and the advice after it.
- "Start another game?": its title, the sentence for each kind of saved game and for one that cannot be opened, and the line with the new name and the folder.
- "The old game could not be put aside." with its text, "The saved game has changed. ...", the question at "Start over" when the end is not saved, the text of `SaveNote`, and every button's text.
- The line about a failed save, from the error and whether this game has been saved before.
- A real path as the player reads it, with the separators of the system. The system's name is passed in, so that a test can try both kinds.

### `scripts/ui/creation_wording.gd`
The open question is the dictionary of `wizard-creation.md`, section 11.
- "Question 5 of 17"; the heading of each question, with the Heir's; the text of the button, which for `linked` depends on the kind chosen so far; and every fixed text in the table of 18.3, with those that change with the kind of an entry.
- The heading for `linked` needs the Tradition's name, which is passed in.
- The label of a question by its kind and number: "Name", "Skill 1", "Linked trait", "Starting entry 1". When a list of questions is passed in, the labels of the ids in it, for `incomplete`.
- The line for a refused answer: every row of 10.5, beginning "Not accepted:". Limits come from the dictionary passed in.
- The reminder, the line about reading the entries again, the note beside "Back" and the one above "Begin".

Left for later orders, because they need functions being changed in `wording.gd` now: the wording of a trait, the rows of "Your answers so far", the text of the look over, and the count under a writing box.

The quoted wording is settled: copy it exactly. Names and numbers in it are examples to be filled in. Fill in names so that one holding `%s`, `{0}` or `[b]` comes out as typed. The pack's guidance is not in these scripts.

## Scope
- new `scripts/ui/start_wording.gd` and `scripts/ui/creation_wording.gd`
- new `tests/test_start_wording.gd` and `tests/test_creation_wording.gd`
- the `.uid` files Godot makes

Change no other file.

## Done when
- Tests compare every text with the spec word for word: the six lines of case 42 of `play-screen.md`; the four of 8.4; the four sentences of 9.2; the three of section 7; and each row of the tables in 10.2 and 10.5 of `wizard-creation.md`.
- The headings, buttons and labels are tested with the open questions that `scripts/sim/creation.gd` really gives for the Ritual pack, for all 17 questions and the look over, and for a pack with 4 Skills. The entry texts are tested with no kind chosen, with each kind, and with a fixed kind; those of `linked` with no kind and with each.
- Every error that `Creation` can return has a line, tested by making it return each one. An unknown error gives "Not accepted: That cannot be done now."
- Limits other than those of `balance.gd` appear in the lines when they are passed in.
- Names holding `%s`, `%d`, `{0}`, `[b]`, quotation marks and emoji come out unchanged.
- Neither script uses `Balance`, makes a node, opens a file or contains `user://`.
- The report lists every quoted text of the named sections that has no function or constant here, with the reason.
- The checks in the top-level README are run and their output is in the report.
