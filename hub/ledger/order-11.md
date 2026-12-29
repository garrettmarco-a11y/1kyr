# Order 11: Rules: dice, the prompt marker and repeat visits

- Type: code
- Maker: builder-1

# Order: Rules: dice, the prompt marker and repeat visits

- Type: code
- Spec: hub/specs/prompts-and-movement.md (sections 2 to 5 only)

## Goal
A headless `RefCounted` class in `scripts/sim/movement.gd` rolls d10 minus d6, moves the marker, passes used-up prompts, and says which prompt entry is shown. Running steps, the count of prompts, requests, the end of the game and the summary (sections 6 to 11) are a later order that will use this class.

How it fits with the rest:
- It is made with the number of entries of each prompt (a list of ints, so the length comes from the pack), whether the pack wraps, one `RandomNumberGenerator`, and its limits. It never creates or seeds a generator and never calls the global random functions.
- Limits are a dictionary keyed by the constant names in section 2 (`FORWARD_DIE_SIDES`, `BACK_DIE_SIDES`). `scripts/sim/balance.gd` is being created by another order at the same time: do not create, edit or load it, and do not write its numbers in `movement.gd`. The later turn-engine order passes the values in. Tests pass a dictionary with the spec's values.
- Two ways to roll: from the generator (the d10 drawn first, then the d6), and with both dice given, which draws nothing.
- The result of a roll holds everything listed at the end of section 4: both dice, the move, the prompt it started from, the prompt landed on, the entry shown, the prompts passed in order, whether it was stopped at the first prompt, and whether it went past the last. When no entry is found, the result says `no_entries_left`, still with the dice and the move, and the marker stays where it was.
- An entry counts as used the moment it is shown.
- Callers can read the marker and which entries are used, as a copy.

## Scope
- `scripts/sim/movement.gd`
- `tests/test_movement.gd`
- the `.uid` files Godot makes for them

Change nothing else: other orders are being built at the same time.

## Done when
- Cases 1 to 23 of section 13 are covered by tests whose names or comments give the case number, and they pass. Each checks the prompt and the entry; where the case names passed prompts, a stop at the first prompt or a move past the last, that is checked too. In cases 17 and 19 only the roll result is checked here, not the end of a game.
- The twelve rolls of case 25 are tested with seed 1: dice, prompt, entry, passed prompts, and the past-the-last and stopped marks. The prompt limit is left to the later order.
- `bad_roll` leaves the marker, the used entries and the generator's `state` unchanged.
- The same tests cover a pack that wraps, one that does not, and one of a different length, with no number of prompts written in `movement.gd`.
- The class uses no scene, no prompt text and no prompt numbers other than the first.
- The checks in the top-level README are run and their output is in the report.
