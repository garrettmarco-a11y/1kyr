# Order 3: Spec: Projects, Relationships and Archive

- Type: spec
- Maker: analyst-1

# Order: Spec: Projects, Relationships and Archive

- Type: spec
- Writes: hub/specs/projects-relationships-archive.md

## Goal
A builder can implement the five shared slots, entries, completion, giving things up and the Archive from this spec alone, as headless rules in `scripts/sim/`. This is the choice Stage 1 exists to test.

Read `hub/gdd.md` (Projects and Relationships, Archive), `hub/decisions.md` (Entries, Projects and Relationships; Archive), the Stage 1 section of `hub/roadmap.md`, and prompts 1 to 8 in `hub/reference/ritual-rules-draft.md`.

The spec must cover:
- The data held by a container (id, name, kind, entries, state: active, completed or lost) and by an entry (id, text, kind, state and where it is).
- Placing a new entry: legal existing containers, starting a new named container, a full Relationship refusing a fourth Encounter, and what the player must do when there is no room. Say exactly when 'no room' is true: for example, all five slots are used but a container of the right kind still has space.
- Giving up a container: which ones may be chosen, the option to save one entry or none, and what happens to the other entries.
- Completion on the third Experiment, whether written, moved or regained: the slot is freed, the Project and its Experiments can no longer be lost, and the player may uncheck one Magical Skill or Tradition. Say what happens when nothing can be unchecked, and give the order of this against the prompt's own effects.
- Losing a single entry, including which entries can be chosen (active, archived, in completed Projects). Emptied containers stay until lost.
- Moving Experiments between Projects and out of the Archive (prompt 1 third entry, prompt 3 second entry), and regaining a lost Experiment. Say what happens when there is no Project with space.
- The Archive: four entries, dropping one to save another, its entries still count, and it cannot be lost.
- How Relationships, Projects, Experiments and Encounters are counted for conditions such as prompt 3's 'more Relationships than Experiments'.
- Losing the last Relationship ends the game at once, even with an Heir. Cover the case where the player gives up the last Relationship to make room for a new Encounter.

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
`hub/specs/projects-relationships-archive.md` only.

## Done when
- The file exists and no other spec or game file is changed.
- Every rule under 'Entries, Projects and Relationships' and 'Archive' in `hub/decisions.md` appears or is referred to the spec that owns it, and nothing contradicts that file.
- These acceptance lines of Stage 1 each have at least one numbered test case with a starting state, an action and the expected result: a third Experiment completes a Project, frees its slot and allows one uncheck; a new entry with no room makes the player give something up first, with the option to save one entry; losing the last Relationship ends the game.
- Test cases include: completion by moving an Experiment; saving to a full Archive; saving nothing; a full Relationship; an emptied container; completion with nothing to uncheck; an attempt to lose a completed Project.
- Slot, entry and Archive limits are named as constants for `scripts/sim/balance.gd`.
- Choices the owner left open are under 'Open questions' with the default taken.
- The checks in the top-level README are run and their output is in the report.
