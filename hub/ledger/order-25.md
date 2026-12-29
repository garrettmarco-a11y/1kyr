# Order 25: Prompt pack: the creation questions as data, their loader and the concept limits

- Type: code
- Maker: builder-1

# Order: Prompt pack: the creation questions as data, their loader and the concept limits

- Type: code
- Spec: hub/specs/wizard-creation.md (sections 2, 3 and the `prompt-pack-format.md` table of section 16), with hub/specs/prompt-pack-format.md (sections 2 and 9) for how the loader works

## Goal
`PackLoader` reads and checks an optional fourth file, `creation.json`, and the Ritual pack has one. Changing how many Skills creation asks for means changing one number in that file.

The form in `wizard-creation.md` 3.1 to 3.3 is adopted as it stands, although the text calls it a proposal. Another order is copying it into `prompt-pack-format.md`, and a third is building the creation rules on it now, so keep to it exactly.

- `load_pack()` returns the pack with a new field `creation`: the checked object `{"steps": [...]}`, or `null` if the folder has no such file.
- In it, `text` is `""` when left out, on every step; so is `linked_text` on a `tradition` step. `type`, `is_heir` and `entry_kind` stay absent when left out. Each `count` is an int.
- The file is checked last, after `wizard.json`, with the codes and places of 3.3 and the rules there on one mistake giving one error. The limit on starting entries comes from `Balance.MAX_ACTIVE_CONTAINERS`.
- A missing `creation.json` is no error, so a missing folder still gives three errors. A file that is there and cannot be read gives `missing_file`.
- `scripts/sim/balance.gd` gets `CONCEPT_MIN_LENGTH` and `CONCEPT_MAX_LENGTH`. No other number changes.
- `assets/packs/ritual/creation.json` is the file of 3.2, with the wording unchanged.

## Scope
- `scripts/sim/pack_loader.gd`, `scripts/sim/balance.gd`
- `assets/packs/ritual/creation.json`
- `tests/test_pack_loader.gd`, `tests/test_ritual_pack.gd`

Change no other file. `game.gd`, `traits.gd`, `containers.gd`, `movement.gd`, a new `creation.gd` and a new `save_files.gd` belong to orders being built at the same time.

## Done when
- These cases of `wizard-creation.md` section 13 are covered by tests whose names or comments give the case number, and they pass: 60, 63 and 64 (the loading), 67 and 68. For 61, 62, 65 and 66, a test shows that the changed copy loads and holds what was written.
- Case 67 tries every row of the table in 3.3, each with its code and place, and shows that it gives exactly one error, or one for each missing step.
- Tests also cover: an unknown field in the file, in a step and in a group; a missing `ask`, `linked_kinds` and `count`; a `count` of 0, of 1.5 and as text; a field used in a step that does not allow it, such as `entry_kind` in `skills`; text with white space at its ends; and JSON that does not parse.
- A mistake in `prompts.json` and one in `creation.json` are both reported, in that order.
- A test compares the loaded Ritual creation data with 3.2 in full.
- Every existing test passes. An existing test is changed only where it compares a whole loaded pack and must now expect `creation`; the report names each one.
- The checks in the top-level README are run and their output is in the report.
