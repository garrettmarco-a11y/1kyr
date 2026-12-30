# Order 43: Interface: make a new wizard in the main scene, saved after every answer

- Type: code
- Maker: builder-1

# Order: Interface: make a new wizard in the main scene, saved after every answer

- Type: code
- Spec: hub/specs/play-screen.md (what is left of parts 4 and 5 of section 22; rows 2, 5, 7, 9, 12 and 14 to 19 of 16.2; sections 16.1, 17.2, 17.3, 17.5, 18.1, 19.1, 19.3 and 20), with hub/specs/save-and-resume.md (sections 2.8, 5 and 9)

## Goal
The player can press "Make a new wizard", answer the questions, press "Begin" and play. The program can be closed at any moment, in creation too, and "Continue" leads back to the same place. This is the last piece of Stage 2: it joins parts that exist.

Read the comments at the top of these files and use what they offer. Work out nothing again in the interface:
- `scripts/ui/creation_screen.gd`: the complete screen, with its signals `answer_accepted`, `question_opened`, `begun` and `question_shown`, and `reread_entries`.
- `scripts/ui/play_screen.gd`: how another screen is put into the frame under `TopBar` and `SaveLine`.
- `scripts/sim/saved_game.gd`: `new_limits()`, `of_creation()`, `of_game()`, `go_on()`. `scripts/sim/creation.gd`: `Creation`.
- `scripts/ui/start_wording.gd`: `NEW_WIZARD`.

To build:
- **`NewWizardButton`** on the start screen, between "Continue" and "Play the ready-made wizard", when the pack has no mistakes and has creation data. It goes the same way as `ReadyMadeButton`: the check for a changed file, "Start another game?", "The old game could not be put aside." and "Start without saving". Each of these must lead to the choice the player made. Tab, Up, Down and the first focus are those of 17.5. `start_with` set to `"new_wizard"` presses it.
- **A new creation** uses the pack just read and `SavedGame.new_limits()`. It is saved before the first question is shown.
- **Saving in creation:** after each accepted answer and each time another question is opened, before the screen shows the result, with `reread_entries` in the `screen` data. A refused answer saves nothing. A failed save shows `SaveLine` and holds up nothing.
- **`TopBar`** shows the pack's name and `QuestionNumber`, such as "Question 5 of 17". At the look over there is no `QuestionNumber`.
- **"Begin"** makes a `Game` from the created wizard, its starting lines and the limits of the creation, on the same pack and generator. It is saved once, as a game, before play is shown. `creation` is then `null` and `game` is set.
- **"Continue"** on a saved creation goes on with the pack, limits, draft and `reread_entries` of the save, and later saves keep that pack and those limits. It saves nothing itself.
- **`creation`** can be read while a wizard is being made, and `game` is `null` then. On the start screen both are `null`.
- Take out the comments and code that say this version makes no wizards yet.

## Scope
- `scripts/ui/play_screen.gd` and `scripts/ui/start_screen.gd`
- `scripts/ui/creation_screen.gd` and `scripts/ui/creation_form.gd`, only if a fault in them shows when they stand in the main scene; the report then describes it
- `tests/test_play_screen*.gd`, `tests/test_start_screen*.gd`, `tests/test_creation_screen*.gd`, new files with such names, and the `.uid` files Godot makes

Change no other file. If a rules or wording script has a fault that is in the way, describe it in the report. The factory rejects a code order that changes `README.md` or `hub/`; the owner updates the README, so its text is not a fault of this branch.

## Done when
These tests use the main scene through the class `Play` in `tests/test_play_screen.gd`, each with a save folder of its own, and read the real `game.sav` through the save rules. `Play` keeps its functions as they are; new ones may be added. The tests of `CreationScreen` by itself stay, and what they show need not be tested again. Names or comments give the case numbers of section 13.2 of `play-screen.md`.

- **The start screen:** cases 40, 43, 45, 49, 55 and 92 pass whole, `NewWizardButton` included. The tests that expected it to be missing, or "Continue" on a saved creation to do nothing, are changed; the report names each.
- Tests show, for `NewWizardButton`: a changed file gives `ChangedLine` and starts nothing; after a refused rename "Start without saving" opens the first question with `SaveLine`, and once renaming works the next accepted answer puts the old game aside and saves the creation. After "Go back" from the question for one of the two buttons, pressing the other one starts the other kind of game.
- **Creation from start to finish:** cases 56, 57 and 58 pass in the main scene. In case 57 the drafts after rows 8 and 22 are read from `game.sav`. After "Begin" the file has the phase `game` and a `draft` of `null`.
- **One save for one action:** a test counts the saves for the start, an accepted answer, "Back", a row of `AnswerList` and "Begin", and finds one each, made before the screen changes. A refused answer, a refused "Begin", the row of the open question and "Continue" leave the file as it was, byte by byte.
- **Coming back in creation:** case 72 passes with the file, for each of the 17 questions and the look over, with and without `RereadLine`, the generator's seed and state included. The creation half of case 79 passes. After the number of Skills in the pack folder is changed, a saved creation still goes on with 17 questions, and still does after another answer and another reopening.
- **A test makes a wizard twice** with the same answers and seed, and plays a whole game with the real pack: once without a break, and once closing and continuing in a new scene with another seed after every action, in creation and in play. The rolls, ending, history and final record are the same, and "What you wrote" begins with the four starting entries.
- **Case 77 passes whole:** two prompts, the program closed in the middle of a third, and the same question again.
- **Failed saves:** the creation part of case 82 passes, at an answer, at "Back" and at "Begin". `SaveLine` is the same node in creation and in play. It stays after a "Begin" whose save failed and goes with the next save that works.
- **Keys in the main scene:** holding Enter on `NewWizardButton`, `PutAsideButton` or `ContinueButton` sends nothing in the question that opens, and holding Enter on "Begin" does not roll. Esc does nothing in creation. After a click, the control with the focus is outlined there as in play.
- **Layout in the main scene:** cases 75 and 76 pass at 1024 x 600 and 1280 x 720 with `TopBar`, with and without a `SaveLine` of two lines.
- Exactly one of `StartScreen`, `CreationScreen` and `RecordSheet` is in the tree on every screen, and freeing the scene in the middle of creation leaves no node behind.
- `user://` still stands in one place only in `scripts/ui/`, and no script there uses `Balance`. Running the whole suite leaves `user://saves` byte by byte as it was, or absent if it was absent; the report says how this was checked.
- The report lists the acceptance lines of Stage 2 in `hub/roadmap.md`, each with a test that covers it, and names any line that has none.
- The checks in the top-level README are run and their output is in the report.
