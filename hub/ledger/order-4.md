# Order 4: Spec: prompts, movement and the turn

- Type: spec
- Maker: analyst-1

# Order: Spec: prompts, movement and the turn

- Type: spec
- Writes: hub/specs/prompts-and-movement.md

## Goal
A builder can implement the dice, the prompt marker, repeat visits, the step-by-step resolution of a prompt and the end of the game from this spec alone, as headless rules in `scripts/sim/`.

Read `hub/gdd.md` (Core loop, Prompts and movement), `hub/decisions.md` (Working decisions, Movement, Entries), the Stage 1 section of `hub/roadmap.md`, and prompts 1 to 8 in `hub/reference/ritual-rules-draft.md`.

The spec must cover:
- Rolling d10 minus d6 with one injected `RandomNumberGenerator`: which die is drawn first, and how a test fixes the outcome, either by seed or by giving the rules a known roll.
- Movement: the marker starts on prompt 1 and the first roll comes before any prompt is answered; 0 stays; a result below prompt 1 stops at prompt 1; a move past the last prompt carries on counting from prompt 1 when the pack says so; a prompt with no entries left passes the player forward to the next that has one, including past the last prompt; and what happens if no prompt has any entries left.
- Visits: the first shows the first entry and each later one shows the next. Say when an entry counts as used.
- The game ends with a summary after the number of prompts set in the pack (12 in this stage). Say exactly when that count goes up.
- The turn as a list of states, from roll to the next roll, and which player actions are legal in each.
- Running steps in written order, one request at a time: choice, optional and condition steps; skipped steps; the follow-up requests caused by a step (creating a needed Character, making room, saving to the Archive, unchecking after completion). List every request kind, what it carries and what a valid answer is. State that an invalid answer changes nothing.
- The entry every prompt must produce: if a step already creates one, that is the one; otherwise it is written last and the player chooses its kind. Say what happens when a choice or condition leaves out the creating step, and whether empty text is accepted.
- Conditions needed by prompts 1 to 8: a Project was completed by this step, a Magical Character was killed, there are more Relationships than Experiments.
- Game end: the causes (death by cost, last Relationship lost, prompt limit), that the rest of the entry is skipped after a death by cost, and the summary data: cause, everything the player wrote in order with prompt number, and the final record. Starting over gives a completely fresh game.

## Shared terms (the same in all five Stage 1 spec orders)
The five specs are written at the same time, so keep to these names and do not define what another spec owns; refer to it by file name.
- `traits-and-costs.md` owns traits, legal payments and death by cost.
- `projects-relationships-archive.md` owns slots, entries, completion, giving up and the Archive.
- `prompts-and-movement.md` owns dice, the marker, visits, the order steps run in, the requests sent to the player, and game end.
- `prompt-pack-format.md` owns the file format, the fields of each step and the ready-made wizard's data.
- `play-screen.md` owns what the player sees.
- Container = a Project or a Relationship. Entry = an Experiment or an Encounter.
- Step kinds: check_skill, uncheck, gain_skill, lose_skill, gain_resource, lose_resource, gain_tradition, lose_tradition, create_character, kill_character, create_entry, lose_entry, move_entry, regain_entry, lose_container; plus choice (pick N of several), optional, and condition (do these steps only if something is true).
- Rules ask the player for one thing at a time, as a request holding its kind and the legal options by internal id. The interface answers with ids and text.

## Scope
`hub/specs/prompts-and-movement.md` only.

## Done when
- The file exists and no other spec or game file is changed.
- Every rule under 'Movement' in `hub/decisions.md` appears, and nothing contradicts that file.
- The movement and 12-prompt acceptance lines of Stage 1 each have at least one numbered test case with a starting state, a roll and the expected prompt and entry.
- Test cases include: a roll of 0; a move below prompt 1; a move past prompt 8; landing on a used-up prompt, including prompt 8; the twelfth prompt; an invalid answer; a death part-way through an entry; starting over.
- The spec shows two worked examples from prompts 1 to 8, request by request, one of them using a condition.
- The rules it describes contain no prompt text and no prompt-specific numbers; the length, wrapping and prompt limit come from the pack.
- Choices the owner left open are under 'Open questions' with the default taken.
- The checks in the top-level README are run and their output is in the report.
