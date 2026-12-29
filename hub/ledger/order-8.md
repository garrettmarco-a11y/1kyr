# Order 8: Prompt pack: loader, limits script and the pack for prompts 1 to 8

- Type: code
- Maker: builder-1

# Order: Prompt pack: loader, limits script and the pack for prompts 1 to 8

- Type: code
- Spec: hub/specs/prompt-pack-format.md

## Goal
The Stage 1 pack exists as data in `assets/packs/ritual/`, and a headless loader reads any pack folder, returning either a complete checked pack or every mistake found in it. All limits of the game are in `scripts/sim/balance.gd`.

Build:
- `scripts/sim/balance.gd`: every constant that the specs assign to this file, with the names and values given there: `traits-and-costs.md` 2.3, `projects-relationships-archive.md` 2, `prompts-and-movement.md` 2, `prompt-pack-format.md` 2.1. Constants only.
- `scripts/sim/pack_loader.gd`: a `RefCounted` loader as in section 9, with the checks of sections 2 to 7. It takes the folder path as a parameter and reads its limits from `balance.gd`.
- `assets/packs/ritual/pack.json`, `prompts.json` and `wizard.json`: exactly the content of sections 3, 8 and 7.3.
- `tests/test_pack_loader.gd` and `tests/test_ritual_pack.gd`. Bad packs are written to `user://` by the tests.

Three other orders are being built at the same time (traits, containers, movement). They do not use your files and you do not need theirs. Only this order creates or edits `balance.gd`.

There is no game to start yet. Leave these parts to the later turn-engine order: starting a game in case 4, case 11, and the roll and open request in cases 52 and 53. Do test the loading part of cases 52 and 53.

## Scope
- `scripts/sim/balance.gd`, `scripts/sim/pack_loader.gd`
- `assets/packs/ritual/`
- `tests/test_pack_loader.gd`, `tests/test_ritual_pack.gd`
- the `.uid` files Godot makes for these scripts

Do not change `project.godot`, `tests/run_tests.gd`, `scenes/`, the `Counter` placeholder or any spec.

## Done when
- Cases 1 to 3, 5 to 10, 12 to 51, 54 and 55 of section 11 are covered by tests whose names or comments give the case number, and they pass. The loading part of cases 52 and 53 is covered too.
- For every bad pack the tests check the file, code and place of the error, and that exactly the expected number of errors is returned with no pack.
- All 22 texts and step lists equal the table in section 8, and the wizard equals section 7.3.
- `balance.gd` holds every constant named in the four specs with the right value, and `pack_loader.gd` repeats none of those numbers.
- No script under `scripts/` holds prompt text.
- Whole numbers in the loaded pack are ints, and optional fields are filled in or left absent as section 9.1 says.
- The checks in the top-level README are run and their output is in the report.
