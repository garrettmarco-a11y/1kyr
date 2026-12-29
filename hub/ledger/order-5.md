# Order 5: Spec: prompt pack format and the Stage 1 pack

- Type: spec
- Maker: analyst-1

# Order: Spec: prompt pack format and the Stage 1 pack

- Type: spec
- Writes: hub/specs/prompt-pack-format.md

## Goal
A builder can write the loader, the checks on a pack, and the `assets/packs/ritual/` pack for prompts 1 to 8 from this spec alone. Changing a prompt means changing only the pack.

Read `hub/gdd.md` (Prompts and movement, Rule packs), `hub/decisions.md`, the Stage 1 section of `hub/roadmap.md`, prompts 1 to 8 in `hub/reference/ritual-rules-draft.md`, and `hub/reference/prompt-notes.md`.

The spec must cover:
- The files in a pack and their exact fields. Use JSON unless you find a concrete reason not to, and say how the loader handles JSON numbers arriving as floats.
- Pack settings: name, whether moving past the last prompt wraps to prompt 1, and the prompt limit (12 for this stage). Limits such as slots stay in `scripts/sim/balance.gd` in this stage.
- Prompts, their numbered entries, each entry's display text and its ordered steps.
- Every step kind in the shared terms: its fields, which are required, allowed values, filters (Magical, Mundane, friendly, neutral, hostile, stationary) and one JSON example each. Include choice with a pick count (prompt 7's 'Pick two', saying whether the same option can be picked twice), optional steps, conditions, and a create-one-if-needed Character step.
- The ready-made wizard as data, exactly as listed in the roadmap: concept, Characters, Skills, Resources, Tradition with its linked trait, Relationships and Projects with their entries. Internal ids are separate from display names. Where the roadmap leaves a field unset, take the simplest default and list it.
- A table that turns all 22 entries of prompts 1 to 8 into ordered steps. Prompt 2 has one entry; the other seven have three each. Keep the draft's wording for display text, apart from the fix to prompt 8 in `prompt-notes.md` ('paramor' to 'paramour').
- Unclear wording: pick the simplest reading and list it under 'Open questions'. At least: prompt 4 first entry, 'Uncheck an old one', since Experiments are never checked; prompt 7 first entry, whether 'you have an Encounter' is an instruction to create one; prompt 5 second entry, whether 'Start an Experiment' needs a new Project.
- What the loader reports for a bad pack: missing field, unknown step kind, bad filter value, duplicate id, a prompt with no entries. Errors name the file and the place.
- Room to grow for later packs without building it: name what a second pack would need to change, in a short note only.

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
- If a prompt needs a step kind that is not listed, add it in `prompt-pack-format.md` and call it out in your report.

## Scope
`hub/specs/prompt-pack-format.md` only. Do not create the pack itself; that is a later code order.

## Done when
- The file exists and no other spec or game file is changed.
- Nothing contradicts `hub/decisions.md`.
- All 22 entries of prompts 1 to 8 are in the table, and every instruction in the draft's text for them maps to a step or to a listed open question.
- Every step kind used in the table is defined with its fields and a JSON example that parses.
- The ready-made wizard's data matches the roadmap item for item.
- Numbered test cases cover loading a valid pack, each kind of bad pack, and changing one prompt's text and steps with no change to any script.
- The file contains no TYOV prompt text and no prompts beyond 8.
- Choices the owner left open are under 'Open questions' with the default taken.
- The checks in the top-level README are run and their output is in the report.
