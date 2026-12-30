# Order 36: Interface: the creation questions as a screen of their own

- Type: code
- Maker: builder-1

# Order: Interface: the creation questions as a screen of their own

- Type: code
- Spec: hub/specs/play-screen.md (sections 18.1 to 18.3, 18.6 to 18.8; part 4 of section 22), with hub/specs/wizard-creation.md (sections 4, 5, 10 and 11)

## Goal
A control `CreationScreen` shows the open question of a `Creation`, sends the player's answer to the rules, and shows what opens next, up to the look over and "Begin". It works on its own in a test. A later order puts it into the main scene, because another order is changing `play_screen.gd` now.

The rules and the words exist: `scripts/sim/creation.gd`, `scripts/ui/creation_wording.gd`, and in `scripts/ui/wording.gd` `trait_line()` and `character_count()`. Read the comments at their tops. The interface decides no rule and checks no answer.

### What it is given and what it tells
- It is given a `Creation`, the limits it was made with, and the pack's name if it needs it. It opens no file, saves nothing and makes no `Game`.
- After each accepted answer it emits a signal **before** it shows the next question, because the caller will save there. After an accepted "Begin" it emits a signal with the result of `begin()`, which holds the wizard and the starting lines. A refused answer emits neither.
- It gives the text "Question 5 of 17" to its caller, who will show it in the top bar.
- It can be told to show the open question again, for when the caller has opened another one.
- Describe all this at the top of the script, because the next order is built on it.

### What it shows
- **The left column of 18.1:** `QuestionHeading`; `QuestionArea`, which scrolls, with `Guidance` and the form; at the look over `BeginNote`; `ErrorLine`; `SendButton`. The node names and metadata are those of 18.3 and 13.1.
- **Every form in the table of 18.3**, filled from an accepted answer, with what changes when a kind is chosen in `linked` or `entry`.
- **Refused answers** as in 18.7, and **the look over** as in 18.6.
- **The keyboard** of 18.8 for the parts that are there. One key press gives at most one answer. The main scene does this in `_input()` of `play_screen.gd`; make it hold here too.
- The right half of the width stays empty, as a container the next order can fill.

Left for later orders: `BackButton`, `BackNote`, `RereadLine`, `AnswerList`, `TraitArea`, `Reminder`, `TopBar` and `SaveLine`.

The name box, the writing box with its count, and the radio choices already exist in `request_area.gd`. Move what both need to `ui_parts.gd` and use it from both places, so that there is one of each. The request area must look and behave as before, and the functions that `ui_parts.gd` has now keep their names, parameters and behaviour.

## Scope
- new `scripts/ui/creation_screen.gd` and `scripts/ui/creation_form.gd`
- `scripts/ui/ui_parts.gd` and `scripts/ui/request_area.gd`, only to share the controls
- new files named `tests/test_creation_screen*.gd`, and the `.uid` files Godot makes

Change no other file. `play_screen.gd`, `start_screen.gd`, `answer_list.gd`, `trait_area.gd` and `tests/test_play_screen*.gd` belong to orders being built at the same time. If a wording or rules script has a fault that is in the way, describe it in the report.

## Done when
Tests put the control into the tree by itself, with a text size of 16, and work it with its real controls: they type, press buttons and send key events. Helpers in `tests/test_creation_data.gd` give a creation at any question.

- These cases of section 13.2 of `play-screen.md` pass, with the draft of the `Creation` read in place of the saved file, and without what belongs to the main scene or to a part left for later: 56, 59 to 63, 69, 71 and 73. Test names or comments give the case numbers. The report names each part left out.
- A test answers all 17 questions of the real pack with the controls, giving the final answers of the wizard in section 12 of `wizard-creation.md`, and presses "Begin". The result equals the wizard and history shown there.
- A test with a pack whose entries may all be Experiments gets the `no_relationship` line at "Begin" and stays on the look over.
- For each of the 17 questions, a test opens it again after it was answered and finds the form filled with the accepted answer.
- A test shows that the signal for an accepted answer comes before the screen changes, comes once for each answer, and does not come for a refused one.
- Text such as `[b]Hum[/b]`, quotation marks, accents and emoji appears as typed in the forms and at the look over.
- At 1024 x 600 and 1280 x 720, with 80-letter names, a 1,500-letter concept and 500-letter entries without spaces, `QuestionHeading`, `BeginNote`, `ErrorLine` and `SendButton` are inside the window and do not overlap, and nothing is wider than its area.
- All existing tests pass unchanged, those of the play screen included.
- Neither new script uses `Balance`, opens a file or contains `user://`.
- The checks in the top-level README are run and their output is in the report.
