# Order 52: Spec: play screen for Stage 3: the succession screens, the line of wizards and the practice game

- Type: spec
- Maker: analyst-1

# Order: Spec: play screen for Stage 3: the succession screens, the line of wizards and the practice game

- Type: spec
- Writes: hub/specs/play-screen.md

## Goal
From `play-screen.md` a builder can make the screens on which a wizard dies, the player answers the succession's questions and plays on as the Heir, sees the whole line on the record sheet and in the summary, and can tell the practice game from the real one. The rules and the exact wording come from the two Stage 3 specs.

Read first: the Stage 3 section of `hub/roadmap.md`; `hub/specs/succession.md`, above all sections 5, 8, 9.4, 10, 11, 14, 16 and 17; `hub/specs/practice-pack.md`, above all sections 6 to 9, 11, 13 and 14; and the code in `scripts/ui/` with its tests, to see what is built.

### What to do
1. Carry out every row of the two `play-screen.md` tables: `succession.md`, section 17, and `practice-pack.md`, section 14.
2. Add new sections for what those specs left to this one, which is **layout, node names, keyboard and focus**:
   - **The succession screen:** where the lines of `succession.md`, 10.1 stand at every question so that they are always in view; where the lines about what just happened stand; the place of the prompt's text and steps meanwhile; and what is shown at the first question, so that the death is noticed before the question is read. Say whether this is a screen of its own or the play screen with other content, with the simplest that meets the acceptance lines as the default.
   - **Every question of `succession.md`, 5.1:** its form and controls, reusing those that exist, and `keep_project`.
   - **When it is over:** what is shown after an unpaid cost, where the next action is a roll, and after "you die", where the prompt goes on, also if no step follows.
   - **The record sheet:** the section "The line of wizards", the line on the Heir, the slots, the concept of the first wizard, and a line of many wizards.
   - **The end:** the new reasons, and "What you wrote" grouped by wizard.
   - **Coming back in the middle of a succession** with "Continue".
   - **The practice game:** `PracticeLine` and `UnknownOption`.
3. Extend the table of how one screen leads to another (16.2) and the table of what the screens need from the rules (21). If a screen needs something that `succession.md` does not offer, say exactly what.
4. Add to section 22 the parts in which this is built, one after the other, each small enough for one session, with the files in `scripts/ui/` each touches and its cases. The first of them that lets the player answer a succession also adds `assets/packs/ritual/succession.json` (`succession.md`, section 16), so by then every question must be answerable on the screen. The practice pack is the last part, as `practice-pack.md`, section 13, describes it.

### Rules for the text
- The wording in quotation marks in the two Stage 3 specs is settled. Refer to it, or repeat it exactly. A script with these texts, `scripts/ui/succession_wording.gd`, is being written by another order now.
- Use the existing conventions: node names and `answer` metadata as in 13.1, the sizes of section 2, and the keyboard rules of section 11. Reuse existing node names where the control is the same.
- The interface shows what the rules give and decides nothing itself.
- **Keep every existing section number and test case number**, because code and tests cite them. New sections and new cases go after the last existing number.
- A game without succession data looks as it does now, but for what `succession.md` says of every game.
- Another order is revising the other earlier specs at the same time. Do not change them, nor `succession.md` or `practice-pack.md`.

## Scope
`hub/specs/play-screen.md` only.

## Done when
- Only that file is changed.
- The report lists each row of the two tables with the section where it now stands.
- Every request in `succession.md`, 5.1, and every text of its section 10 has a place on a screen, with a node name for each control and each text a test must find. The same holds for `practice-pack.md`, 6.3 and 8.
- The layout is given for 1280 x 720 and 1024 x 600: what scrolls and what always stays visible. This covers a `give_up_container` with four containers of long entries, a `keep_project` with several Projects, and a record sheet with five wizards.
- The keyboard path is given for every question of a succession: the Tab order, what Enter, Ctrl+Enter and Esc do, and where the focus is on opening, after an accepted answer and after a refused one. Holding a key through the death must not answer the first question.
- Numbered headless test cases with start, actions and expected result cover: the whole succession of `succession.md`, section 11, through the controls; every question of 5.1; each refused answer that can be reached with the controls; both kinds of death; a second succession in the same game; both new endings; a game without succession data; the grouped summary; the record sheet with several wizards; and freeing the scene and coming back at each question.
- The checks for a person of `succession.md`, section 14, and the owner's steps of `practice-pack.md`, section 11, are in 13.3 or referred to there.
- A table names, for each Stage 3 acceptance line that speaks of what the player or owner sees or does, the cases or checks that cover it.
- Searching the file finds no statement that any death ends the game or that heirs are out of scope, unless it is about a game without succession data.
- Nothing contradicts `hub/decisions.md` or Stage 3 of the roadmap: no lasting effects, no new way to change the Heir during play, no export, no menu of packs, and no suggested text.
- Choices left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
