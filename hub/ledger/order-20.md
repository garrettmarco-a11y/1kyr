# Order 20: Spec: wizard creation

- Type: spec
- Maker: analyst-1

# Order: Spec: wizard creation

- Type: spec
- Writes: hub/specs/wizard-creation.md

## Goal
A builder can implement the creation of a wizard from this spec, first as headless rules in `scripts/sim/` and later as screens: the player answers the questions in order, goes back and changes answers, and presses "Begin" to play the wizard they made.

Read the Stage 2 section of `hub/roadmap.md` first. Its list of what creation asks for, its proposed rules and its acceptance lines are settled: use them, do not reopen them. Then read `hub/gdd.md` (Wizard creation, Rule packs), `hub/decisions.md`, "Wizard Creation" in `hub/reference/ritual-rules-draft.md`, all five existing specs, and the comments at the top of `scripts/sim/game.gd`, `traits.gd`, `containers.gd` and `pack_loader.gd`.

The spec must cover:
- **The questions**, in order: name, concept, Characters, Skills, Resources, Tradition with its linked trait, entries. For each: what is asked, the fields, which are required, the limits, and the error for each bad answer. Reuse the error words of the existing specs where they fit. New limits, such as the 1,500 characters of the concept, are named constants for `scripts/sim/balance.gd`.
- **What is pack data:** the steps, how many of each thing they ask for, what they fix (such as Magical and Heir for the third Character) and any wording from the draft. Say which data is needed and give the Ritual values in full. The file and its field names will be settled in the later revision of `prompt-pack-format.md`; propose them here. Changing the number of Skills must need only a pack change. Say what happens when the pack asks for more containers than there are slots, or for no Relationship.
- **The linked trait:** a new Magical Character, Skill or Resource, on top of the counted traits. A Character is not the Heir. Say what is asked for each kind, and what changing the kind or the Tradition does.
- **Entries:** the first is an Encounter; the player chooses the kind of the other three. Each goes in its own new Project or Relationship, which the player names. Say what changing an entry's kind does to its text and to the container's name.
- **Going back:** which answers can be reached and how, what is kept, what is removed, and what happens to typed text that was not accepted. Cover changing or renaming a trait that a starting entry already mentions.
- **"Begin":** when it is allowed, how missing parts are reported, and that accepted answers stand afterwards.
- **What the player sees at each question,** with exact wording: the traits made so far while writing entries, and the reminder to use at least one. The app does not check this and never suggests text. Layout, node names and keyboard are left to the later revision of `play-screen.md`.
- **The result:** exact ids, the order things count as made, and every start value.
- **"What you wrote":** starting entries come first, marked as written before the first prompt, and do not count towards the prompt limit. Give the form of these history lines, given that a line in play is `{"turn", "prompt", "entry", "id", "kind", "text"}`. The ready-made wizard's entries stay out of the list.

## Shared terms (the same in both Stage 2 spec orders)
The two specs are written at the same time. Keep to these names, and refer to the other spec by file name instead of defining what it owns.
- `wizard-creation.md` owns the creation questions, their answers and checks, going back, "Begin", and the finished wizard.
- `save-and-resume.md` owns the save file, when it is written and read, damaged and unreadable saves, setting an old save aside, and what the start screen offers.
- **Draft** = everything accepted so far in creation, plus which question is open. It is plain data: dictionaries, lists, text, whole numbers, true and false. The creation rules can hand out a copy of it and be made again from one. Its fields are owned by `wizard-creation.md`; the save stores it whole and does not look inside.
- **Created wizard** = the result of "Begin", in the shape of `wizard.json` (`prompt-pack-format.md`, section 7) plus the wizard's `name`. A game starts from it as it does from the ready-made wizard, by using it in place of the pack's `wizard`.
- **Accepted answer** = one the rules took without an error. Only accepted answers are in the draft, and only they are saved. White space at the ends of a text is removed when it is accepted, as now; otherwise it is kept as typed.
- Creation draws nothing from the random number generator.
- Choosing the ready-made wizard skips creation.

## Scope
`hub/specs/wizard-creation.md` only. Do not change the existing specs. End with a section "Changes needed in other specs" that lists, by file and section, each change this spec needs in `prompt-pack-format.md`, `prompts-and-movement.md`, `play-screen.md`, `traits-and-costs.md` and `projects-relationships-archive.md`, exactly enough for a later order to make it. Write "none" for a file that needs none.

## Done when
- The file exists and no other file is changed.
- Nothing contradicts `hub/decisions.md` or the Stage 2 section of the roadmap, and nothing on that stage's out-of-scope list is included.
- Numbered test cases, each with a starting state, actions and the expected result, cover the Stage 2 acceptance lines about creation: a wizard made from the first question to the last with exactly the listed contents, nothing checked or lost and an empty Archive; each way creation cannot finish; going back keeps the other answers; changing the linked trait's kind removes the old one; a different number of Skills by changing only the pack; prompts 1 to 8 playable with a created wizard.
- There are cases for text at, just under and just over each limit, for text of only white space, and for quotation marks, line breaks, accents and emoji.
- One whole creation is walked through from the first question to "Begin", with the draft shown at two points and the finished created wizard shown in full.
- Every rule can be tested headless with no scene. What only a person can check is listed separately.
- Choices the owner left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
