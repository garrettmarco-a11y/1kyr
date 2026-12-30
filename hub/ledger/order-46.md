# Order 46: Spec: heirs and succession

- Type: spec
- Maker: analyst-1

# Order: Spec: heirs and succession

- Type: spec
- Writes: hub/specs/succession.md

## Goal
A builder can implement succession from this spec, first as headless rules in `scripts/sim/`, then in the save, and later as screens: a wizard with a living Heir dies, the player answers the succession's questions, and play goes on as the Heir with less than before.

Read the Stage 3 section of `hub/roadmap.md` first. Its five steps, proposed rules and acceptance lines are settled: use them, do not reopen them. Then read `hub/decisions.md` (Heirs, Costs and death, Entries, Archive), "Heir to Tradition" in `hub/reference/ritual-rules-draft.md`, the existing specs, and the comments at the top of `scripts/sim/game.gd`, `traits.gd`, `containers.gd`, `creation.gd`, `pack_loader.gd`, `saved_game.gd` and `save_check.gd`.

The spec must cover:
- **The two deaths.** An unpaid cost skips the rest of the prompt entry, and the next action after the succession is a roll. The pack step "you die" starts the succession at that point, and the new wizard carries out the steps after it. Cover the step inside a `choice`, `optional` or `condition`, as the last step, and twice in one entry. Say what happens to follow-ups and to a sentence still `pending` at the death.
- **When there is no succession:** no living Heir, the last Relationship lost outside a succession, or a game begun before this stage. Give the end reason for each, new ones included.
- **The five steps, in the roadmap's order,** as states and requests in the form of `prompts-and-movement.md`, section 10: for each, the options, the answer, the checks and the error words. Reuse existing request kinds where they fit.
- **Placing and slots.** Where each new sentence may go; what is asked when there is no room; that the last Relationship is not offered; and exactly when the check for too few slots is made in steps 4 and 5. Giving one up here is done in the usual way, with one entry offered to the Archive, unlike the losses of steps 3 and 4 themselves.
- **Completing a Project in step 4:** the usual uncheck, then step 5 is skipped.
- **The price:** Traditions held are counted at the moment of death, checked ones included. Say what losing a Tradition does to its linked trait. A lost slot is part of the line's state, not a change to `scripts/sim/balance.gd`.
- **A line with two slots.** If step 5 would take a slot, the line ends at that point, with a reason of its own. It cannot be decided earlier, because an Experiment that completes a Project cancels the price. What was written in the succession stays in the history.
- **The prompt that killed the wizard:** it counts as answered and asks for no closing entry. Say when the count goes up for each kind of death, what happens if that reaches the prompt limit, and that conditions in the prompt ignore the succession.
- **The line of wizards:** its fields, such as name, order, how each wizard died and at which prompt entry; "the first wizard" for one without a name; and how every history line is tied to the wizard who lived it, starting entries included.
- **Heirs in later prompts:** creating a Magical Character as the new wizard and making them the Heir, and a death before that.
- **What is pack data:** the counts, and any wording from the draft. Changing how many Skills an heir creates must need only a pack change. Propose the file, its fields and its loader errors, and give the Ritual file in full. Say what a pack without this data does.
- **Saving:** every new field of the state, the new save version, and how a version 1 save is still read, played to its end and saved again, with a death ending that game. Resuming works at every succession question.
- **What the player is told, with exact wording:** who died and how, who they are now, which step they are on, each question, each refused answer, that a death without an Heir ends the line, how many slots the line has, and the endings. The app never suggests text for an entry. Layout, node names and keyboard are left to the later revision of `play-screen.md`.

## Shared terms (the same in both Stage 3 spec orders)
The two specs are written at the same time. Keep to these names, and refer to the other spec by file name instead of defining what it owns.
- `succession.md` owns the rules of succession, its pack data, the step "you die", the line of wizards, and what a save holds about them.
- `practice-pack.md` owns the practice pack's text and prompts, its folder, the launch option that opens it, and its own save folder.
- The step "you die" is `{"kind": "die"}`, with no other fields.
- The pack's succession data is a file of its own, `succession.json`, beside `creation.json`. `succession.md` alone gives its fields and the Ritual values. The practice pack uses a copy of the Ritual file.
- **Succession** = everything from a death with a living Heir to the next ordinary action. **Line** = all the wizards of one game, in order.

## Scope
`hub/specs/succession.md` only. Do not change the existing specs. End with a section "Changes needed in other specs" that lists, by file and section, each change needed in `prompts-and-movement.md`, `traits-and-costs.md`, `projects-relationships-archive.md`, `prompt-pack-format.md`, `save-and-resume.md`, `wizard-creation.md` and `play-screen.md`, exactly enough for a later order to make it. Keep existing section and test case numbers. Write "none" for a file that needs none.

Out of scope: lasting effects, new ways to change the Heir during play, prompts 9 to 67, endings 68 to 76, export, and any change to the numbers in `scripts/sim/balance.gd` or `assets/packs/ritual/pack.json`.

## Done when
- The file exists and no other file is changed.
- Nothing contradicts `hub/decisions.md` or the Stage 3 section of the roadmap, and nothing on that stage's out-of-scope list is included.
- A table names, for each Stage 3 acceptance line, the test cases or the check for a person that covers it. The lines about the practice pack may point to `practice-pack.md`.
- Numbered test cases, each with a starting state, actions and the expected result, cover: both deaths; each way there is no succession; each of the five steps; no active Project, one, and several; one Relationship or two for the new Encounters; a Project completed in step 4; no Tradition, one, and two; five, three and two slots; too few slots after step 4 and after step 5; a death at the prompt limit; a second succession in the same game; and a different number of Skills by changing only the pack.
- There is a case for each refused answer, and a case for saving and loading at each question a succession can ask.
- One table lists every cost in prompts 1 to 8 that can kill a wizard, so that a test can go through them all.
- One whole succession is walked through from the death to the next roll, with the record shown before and after it.
- The JSON of the Ritual `succession.json` parses.
- Every rule can be tested headless with no scene. What only a person can check is listed separately.
- A short section divides the building of the rules and the save into parts that can be built one after the other, each small enough for one session, and names the files each part touches.
- Choices the owner left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
