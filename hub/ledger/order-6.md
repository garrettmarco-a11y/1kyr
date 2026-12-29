# Order 6: Spec: the play screen

- Type: spec
- Maker: analyst-1

# Order: Spec: the play screen

- Type: spec
- Writes: hub/specs/play-screen.md

## Goal
A builder can make the one screen of Stage 1 from this spec alone: the owner launches the game, reads the prompt, carries out its steps, writes an entry, sees the whole record sheet, rolls again, and at the end reads everything they wrote.

Read `hub/gdd.md` (Core loop, Systems, What the game is not), `hub/decisions.md` (Working decisions), the Stage 1 section of `hub/roadmap.md`, and prompts 1 to 8 in `hub/reference/ritual-rules-draft.md`.

The spec must cover:
- Layout for a Windows desktop window: base size, smallest supported size, what scrolls, and a simple text sketch. The prompt with its steps and the record sheet are visible together. Plain Godot controls; no final art and no sound.
- The start: the ready-made wizard and their concept are shown, and the first action is to roll.
- The roll: show both dice, the result and the move, including when it stopped at prompt 1, wrapped past the last prompt, or passed over a used-up prompt.
- The prompt area: number, text, and steps in order, marked done, current, waiting or skipped, with the reason for a skip.
- How each kind of request looks and is answered: choosing a trait to pay with (only legal options offered, with a Tradition shown as an alternative), choosing between steps, optional steps, naming a new trait or Character and setting its type, writing an entry, choosing or naming its Project or Relationship, giving one up, saving an entry to the Archive or not, moving an Experiment, and unchecking after a Project completes. Take the exact list of requests from `prompts-and-movement.md` once it exists; here, describe these by purpose.
- A clear warning before a choice that would end the game, such as giving up the last Relationship. Say which choices need confirming and that others do not.
- The record sheet: Skills, Resources, Traditions, Characters, the five slots with their entries, completed Projects and the Archive. Mundane and Magical, checked, lost, dead, stationary, friendliness and the Heir can each be told apart without relying on colour alone. Checked and lost things stay readable.
- Entry writing: one sentence is asked for, not enforced. The app never writes or suggests text. Say what happens with empty text and with very long text.
- The end: the cause, then everything the player wrote, in order with prompt numbers, and a button to start over.
- Keyboard use: moving between controls, confirming, and rolling.
- The interface calls the rules and shows results; it never decides what is legal. Interface code goes in `scripts/ui/`.
- How to test: what a headless test can check by loading the scene and answering requests, and a short checklist for a person.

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
`hub/specs/play-screen.md` only.

## Done when
- The file exists and no other spec or game file is changed.
- Nothing contradicts `hub/decisions.md`, and no rule is defined here that another spec owns.
- The two interface acceptance lines of Stage 1 (the launch screen, and the end with a fresh start) are each covered by numbered checks a person can follow, and by a headless test case where one is possible.
- Every step kind in the shared terms has a described way for the player to carry it out.
- One full turn is walked through from roll to next roll, using an entry from prompts 1 to 8.
- Nothing from the stage's out-of-scope list is included: wizard creation, heirs taking over, saving, export, sound or final art.
- Choices the owner left open are under 'Open questions' with the default taken.
- The checks in the top-level README are run and their output is in the report.
