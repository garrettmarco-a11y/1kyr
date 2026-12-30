# Order 40: Interface: the line about a failed save, and leaving an end that is not saved

- Type: code
- Maker: builder-1

# Order: Interface: the line about a failed save, and leaving an end that is not saved

- Type: code
- Spec: hub/specs/play-screen.md (the half of part 3 of section 22 that belongs to play; rows 21 to 24 of 16.2; sections 2.2, 16.1, 19.1, 19.2 and 19.4), with hub/specs/save-and-resume.md (sections 7 and 9.4)

## Goal
A player whose game cannot be saved is told so, can go on playing, and does not lose the ending without being asked.

- **`SaveLine`** (19.1) stands under `TopBar`, above both columns, from a save that fails to the next one that works. Its text comes from `StartWording.save_failure_line()`, given the error and `was_ever_saved()` of the save rules. `SaveNote` is left out while it is there. A refused answer leaves it as it is. It is not there after "Continue", nor in a new game whose first save works.
- **`TopBar` and `SaveLine` get a frame of their own in the main scene**, outside what belongs to play alone. The next order puts the creation screen under the same two nodes, with the question's number where the prompt number and the count are in play. On the start screen neither is in the tree. Say at the top of `play_screen.gd` how another screen is put into this frame. Build no creation here.
- **"Start over"** (19.4): if the last save failed, save once more with the whole state. If that works, the start screen follows. If not, `LeaveQuestion` takes the place of `EndArea`, beside the record sheet and under `SaveLine`. "Go back" and Esc show the ending again, with the focus on `HistoryList`. "Leave it" leads to the start screen.

The words exist in `scripts/ui/start_wording.gd` (`LEAVE_TEXT`, `LEAVE`, `GO_BACK`). `save_error` stays readable for tests.

## Scope
- `scripts/ui/play_screen.gd` and `scripts/ui/end_area.gd`; a new `scripts/ui/leave_question.gd` if useful
- `tests/test_play_screen*.gd`, new files with such names, `tests/test_start_screen_continue.gd`, and the `.uid` files Godot makes

Change no other file. `start_screen.gd`, `tests/test_start_screen.gd`, `tests/test_start_screen_layout.gd` and `README.md` belong to an order being built at the same time, and `creation_screen.gd`, `creation_form.gd` and `ui_parts.gd` must stay as they are for another. The class `Play` in `tests/test_play_screen.gd` is used by all of them: its functions keep their names, parameters and behaviour, and new ones may be added. If a file outside the scope has a fault that is in the way, describe it in the report.

## Done when
Test names or comments give the case numbers of section 13.2 of `play-screen.md`.

- Cases 82 to 86 and 90 pass, except for what case 82 says about creation. The report names what is left out.
- All three texts of `save-and-resume.md`, section 7, are seen on the screen, each brought about by a real failure: a game saved before; a game whose first save fails; a file changed by a second scene. One test shows a text being replaced when a later save fails in another way.
- A test plays a whole game with every save failing, from the first to the last: every action stands, `SaveLine` stays through play and the end, and the history, ending and record equal those of the same game with saving.
- A test makes saving fail for a while in the middle of a game and then work again. The program closed and opened after that leads to the same screen.
- "Start over" at the end after a good last save still writes nothing, byte by byte.
- `LeaveQuestion`: Tab goes through the two buttons and the record sheet and back, Up and Down between the buttons, and `GoBackButton` has the focus. Esc does the same as "Go back". Holding Enter on `StartOverButton` presses nothing in the question.
- `SaveLine` cannot take the focus, and never has more than two lines at 1024 x 600 with the longest of the three texts. With it, all that must stay visible in play, at the end and in `LeaveQuestion` is inside the window at 1024 x 600 and 1280 x 720, and nothing overlaps.
- `TopBar` and `SaveLine` are the same nodes in play, at the end and in a game started after it. On the start screen neither is in the tree. Freeing the scene on any screen leaves no node behind.
- Tests that were there before pass. One is changed only where it tested that a failed save shows nothing, or where a node has moved; the report names each.
- The checks in the top-level README are run and their output is in the report.
