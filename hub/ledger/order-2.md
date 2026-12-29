# Order 2: Spec: traits and costs

- Type: spec
- Maker: analyst-1

# Order: Spec: traits and costs

- Type: spec
- Writes: hub/specs/traits-and-costs.md

## Goal
A builder can implement Skills, Resources, Traditions, Characters and every way of paying a cost from this spec alone, as headless rules in `scripts/sim/`.

Read `hub/gdd.md` (Traits, Death by cost), `hub/decisions.md` (Costs and death), the Stage 1 section of `hub/roadmap.md`, and prompts 1 to 8 in `hub/reference/ritual-rules-draft.md`.

The spec must cover:
- The data each trait holds: internal id, display name, Mundane or Magical, and its states. Skills and Traditions can be checked and lost; Resources can be stationary and lost; Characters are friendly, neutral or hostile, alive or dead, and one Magical Character can be the Heir. A Tradition may have a linked trait. Checked, lost and dead things stay on the record.
- Exact behaviour of: check, uncheck, gain and lose a Skill; gain and lose a Resource; gain, check, uncheck and lose a Tradition; create and kill a Character.
- Which traits are legal for a step with filters (Magical, Mundane, friendly, hostile, stationary, or none), and what happens when no trait fits.
- The full order of substitution for each cost: Skill to Resource, Resource to Skill, lost Skill to Resource, a Tradition in place of a cost at any time, and the other-type swap when no Magical trait is available. Give a table of what is available against what is offered.
- Whether checked Skills can be lost, and whether a Tradition may pay for 'lose a Skill' or for a choice such as prompt 4's 'Lose any Resource or Skill'.
- Death when nothing can pay, reported as a result with its cause. In this stage any death ends the game.
- Difference between a cost that cannot be paid (death) and a step that is impossible for another reason (skipped), for example losing a Tradition when there is none.
- A step needing a Character when none fits creates one first. Killing the Heir in this stage only marks that Character dead. The player may also declare an old Mundane Character dead of age.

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
`hub/specs/traits-and-costs.md` only.

## Done when
- The file exists and no other spec or game file is changed.
- Every rule under 'Costs and death' in `hub/decisions.md` appears, and nothing contradicts that file.
- These acceptance lines of Stage 1 each have at least one numbered test case with a starting state, an action and the expected result: checking a Skill, losing a Resource and checking a Tradition in place of either, including when none is left; an already checked Skill or Tradition cannot be checked again; only fitting traits are offered.
- Test cases include: no unchecked Skill but a Resource; no Resource but an unchecked Skill; only a Tradition left; nothing left (death); a Magical cost with only Mundane traits; losing a Skill with none left.
- Every cost, gain and Character step in prompts 1 to 8 can be expressed with the behaviour described.
- Limits are named as constants for `scripts/sim/balance.gd`.
- Choices the owner left open are under 'Open questions' with the default taken.
- The checks in the top-level README are run and their output is in the report.
