# Order 64: Rules: whole lines of wizards, saving at every question of a succession, and the practice pack played through

- Type: code
- Maker: builder-1

# Order: Rules: whole lines of wizards, saving at every question of a succession, and the practice pack played through

- Type: code
- Spec: hub/specs/succession.md (part 5 of section 16; sections 2, 5, 9, 12 and 13), with hub/specs/save-and-resume.md (section 12, for "reload" and "all equal") and hub/specs/practice-pack.md (sections 2, 3 and 10)

## Goal
It is shown that a succession can be closed and opened again at every question without changing anything, that every cost in prompts 1 to 8 that can kill leads to a complete succession, and that long lines and the practice pack play to their end. This is mostly tests. A fault they find in the rules is mended here.

The succession is built: read the comments at the top of `scripts/sim/game.gd`, `succession.gd` and `saved_game.gd`. Helpers exist, so look at them before writing new ones: `tests/test_saved_game_reload.gd` saves to a real file and goes on with new objects, `tests/test_game_succession.gd` and `tests/test_game_succession_steps.gd` play the cases with the usual answers, and `tests/succession_states.gd` has the Ritual succession data. Use them and do not change them.

**Another order is adding `assets/packs/ritual/succession.json` now.** Every test here that uses the Ritual pack sets `succession` in the loaded pack itself, to the data of 4.2, so that it gives the same result with and without that file.

## Scope
- `tests/`: new files whose names begin with `test_saved_succession`, `test_whole_lines` or `test_practice_rules`
- `scripts/sim/game.gd`, `succession.gd`, `traits.gd`, `containers.gd`, `saved_game.gd`, `save_check.gd` and `save_check_forms.gd`, only to mend a fault; the report then describes each fault and names the test that found it
- the `.uid` files Godot makes

Another order is changing `scripts/ui/`, `assets/packs/ritual/` and existing files in `tests/` now. Do not touch those. If mending a fault would make an existing test wrong, say so in the report and leave that test. Change nothing in `assets/`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 13 of `succession.md`, or of section 10 of `practice-pack.md`, and say which of the two.
- **Costs that kill:** case 65 passes for each of the 11 rows of section 12, on the Ritual prompts.
- **Whole lines:** case 66 passes for seeds 1 to 10. After each succession the table in 5.8 holds, and a test shows that at least one of these games, or case 61, has three wizards or more.
- **Every question:** cases 77 to 88 pass. Each reloads from a real file with the request open, finds everything equal, and then plays the loaded game and one that was never saved to the end of the prompt with the same answers; both end equal. Case 77 is done after an unpaid cost and after "you die".
- **Whole games:** case 89 passes with a reload after every action. Cases 90, 97, 98 and 111 pass.
- Case 95 already has tests with data written by hand. A test takes the real save of a succession in progress, made by playing, and shows that it fits, and that each change of case 95 that applies to it gives `damaged`.
- In every reload the generator goes on as if the game had never been closed: the next roll afterwards is the same.
- **The practice pack, with the rules only:** cases 7 to 17 of `practice-pack.md` pass, with the rolls given there for seeds 1, 2 and 3.
- Each test plays with answers the rules offer. None reaches into a private field to get past a question.
- The report gives the time the whole test suite takes before and after. If the new tests add more than about a minute, it says which ones and why.
- All existing tests pass unchanged on this branch.
- The report names each case, or part of a case, that could not be done, with the reason.
- The checks in the top-level README are run and their output is in the report.
