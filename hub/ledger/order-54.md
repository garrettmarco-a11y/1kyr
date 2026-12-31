# Order 54: Rules: load succession.json, the step "you die", and what the screens need to read

- Type: code
- Maker: builder-1

# Order: Rules: load succession.json, the step "you die", and what the screens need to read

- Type: code
- Spec: hub/specs/succession.md (part 2 of section 16; sections 2.2, 2.5, 4 and 8.2), with hub/specs/prompt-pack-format.md (sections 2, 5.2, 7.6 and 9) and hub/specs/play-screen.md (section 21, "For Stage 3")

## Goal
A pack can hold succession data and the step `die`. No Heir takes over yet: until the next rules order, `die` always ends the game with the reason `prompt_death`, and an unpaid cost ends it as now.

Read the comments at the top of the scripts in the scope first.

To build:
- **The loader** reads `succession.json` as in section 4.3: optional, checked last, left-out texts as `""`, each `count` an int, `type` absent when left out, `null` without the file. It gives every error of the table in 4.3, with that code and place. It accepts `{"kind": "die"}` wherever a step may stand, and any other field in it is `unknown_field`.
- **The step `die` in `game.gd`.** It can always be carried out and is not a cost, also when an option, `optional` or `condition` is judged by its first step (2.2). When it is reached, the wizard's `death` in the line is filled in with the reason `prompt_death` and the cause `{}`, and the game ends. The count does not go up, nothing is asked, and the rest of the prompt entry is not carried out. The summary has the reason, the cause `{}`, the prompt and the entry.
- **Two readings of `Game`,** copies, legal in every state: whether this game has succession data, and the succession going on (`game.succession`, `{}` when there is none). A pack dictionary without the field `succession`, as older tests make, counts as having none.
- **The event `succession_over`** in the check of a save: `{"event": "succession_over", "price", "steps_left"}`, `price` one of `"tradition"`, `"slot"`, `"none"`, `steps_left` true or false. Only its form is added here. No game gives it yet.

Left for the next rules order: the succession itself, and the events of section 8.1 (`wizard`, `slots`, `died`). Another order is adding to `traits.gd` and `containers.gd` what the succession will need, so do not touch those two.

Do not add `assets/packs/ritual/succession.json`: the order that builds the succession screens does that. Tests write the data of 4.2 into a test folder themselves.

## Scope
- `scripts/sim/pack_loader.gd`, `scripts/sim/game.gd`, `scripts/sim/save_check_forms.gd`
- `tests/`: new test files, and `tests/test_pack_loader.gd` and `tests/test_save_check_succession.gd` where they must change
- the `.uid` files Godot makes

Change nothing in `scripts/ui/`, `assets/`, `hub/` or `README.md`, and no other script in `scripts/sim/`.

## Done when
Names or comments of the tests give the case numbers of section 13 of `succession.md`.
- Cases 18, 21, 99 to 104 and 106 pass. Case 104 has one bad pack for each row of the error table in 4.3, each giving exactly one error.
- A test shows `die` as a step of its own, as the last step, in an option of a `choice`, in an `optional` answered "yes" and answered "no", and in a `condition` that is true and one that is false. A `choice` of `[check_skill]` or `[die]` with nothing to pay offers only the second option and kills nobody by itself.
- A game ended by `die` is saved, checked and opened again, and its summary, record and line are equal.
- A test reads both new readings in a game with succession data, in one without it, and in one opened from a version 1 save.
- A test shows that `succession_over` fits in `visit_events` and `last_events` with each `price`, and that a wrong price, a missing field or an extra field is `damaged`.
- A comment in each test in which `die` ends the game although a living Heir and succession data are there says that the next rules order changes this. Prefer tests that stay true: no living Heir, or no succession data.
- The Ritual pack loads as before, with `succession` `null`, and all existing tests pass. The report lists each existing test that was changed, with the reason. None is removed, and none expects less than before.
- The checks in the top-level README are run and their output is in the report.
