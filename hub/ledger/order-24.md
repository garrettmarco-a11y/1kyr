# Order 24: Spec: play screen for Stage 2: start screen, creation screens and saving

- Type: spec
- Maker: analyst-1

# Order: Spec: play screen for Stage 2: start screen, creation screens and saving

- Type: spec
- Writes: hub/specs/play-screen.md

## Goal
A builder can make the start screen, the creation screens, and saving and resuming in the interface from `play-screen.md`, with the rules and exact wording taken from the two Stage 2 specs.

Read first: the Stage 2 section of `hub/roadmap.md`; `hub/specs/wizard-creation.md`, above all sections 4 to 6, 10, 11, 14 and 16; `hub/specs/save-and-resume.md`, above all sections 2.8, 5, 7, 8.4, 9, 10, 13 and 15; and the code in `scripts/ui/` with its tests, to see what is built.

### What to do
1. Carry out every row of the two `play-screen.md` tables: `wizard-creation.md` section 16 and `save-and-resume.md` section 15.
2. Add new sections for what those specs left to this one, which is **layout, node names, keyboard and focus**:
   - **The start screen:** every state of `save-and-resume.md` 9.1; the lines for a file that cannot be opened; the pack with mistakes; the question "Start another game?"; the message when the old game could not be put aside; and "The saved game has changed".
   - **The creation screens:** the frame seen at every question, each form, the starting entry with the traits and the reminder in view, the list "Your answers so far", the look over with "Begin", and refused answers.
   - **Saving in the interface:** where the line about a failed save stands so that it is seen in creation, in play and at the end; what is shown after "Continue", in play and on the ending; and the question at "Start over" when the last save failed.
   - **How one screen leads to another,** in one table: from which screen, by which button, to which screen, and what has the focus there.
3. Say how a test gives the scene a save folder, a pack folder and a generator before it enters the tree, and how it goes straight to a new game. A test that forgets the save folder must not touch the owner's real saves: say what happens then.

### Rules for the text
- The wording in quotation marks in the two Stage 2 specs is settled. Refer to it, or repeat it exactly.
- Use the existing conventions: node names and `answer` metadata as in 13.1, the sizes of section 2, and the keyboard rules of section 11. Reuse existing node names where the control is the same.
- The interface shows what the rules give and decides nothing itself. If a screen needs something the rules do not offer, say exactly what under a heading of its own.
- **Keep every existing section number and test case number**, because code and tests cite them. New sections and new cases go after the last existing number.
- Another order is revising the other rule specs at the same time. Do not change them.

## Scope
`hub/specs/play-screen.md` only.

## Done when
- Only that file is changed.
- The report lists each row of the two tables with the section where it now stands.
- Every question kind in `wizard-creation.md` 10.2, every state in `save-and-resume.md` 9.1 and every message in its sections 7, 8.4, 9.2, 9.3 and 9.4 has a place on a screen, with a node name for each control and text a test must find.
- The layout is given for 1280 x 720 and 1024 x 600: what scrolls and what always stays visible. This covers a concept of 1,500 characters, and the starting entry form with 11 traits.
- The keyboard path is given for every new screen: the Tab order, what Enter, Ctrl+Enter and Esc do, and where the focus is on opening, after an accepted answer and after a refused one.
- Numbered headless test cases with start, actions and expected result cover: each new screen; creating the wizard of `wizard-creation.md` section 12 through the controls; going back; each refused answer that can be reached; the cases of `save-and-resume.md` that its section 15 names for 13.2; and closing in the middle of a third prompt, imitated by freeing the scene and making a new one on the same folder.
- The checks for a person from both Stage 2 specs are in 13.3.
- A short section divides the building into parts that can be built one after the other, each small enough for one session, and says which files in `scripts/ui/` each part touches.
- No statement is left that the game cannot be saved, that it opens on a new game, or that creation is out of scope.
- Nothing contradicts `hub/decisions.md` or Stage 2 of the roadmap: no save slots, save button, undo, export or suggested text.
- Choices left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
