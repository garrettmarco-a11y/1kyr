# Order 13: Rules: the turn engine, game end and playing prompts 1 to 8 headless

- Type: code
- Maker: builder-1

# Order: Rules: the turn engine, game end and playing prompts 1 to 8 headless

- Type: code
- Spec: hub/specs/prompts-and-movement.md (sections 6 to 13)

## Goal
A headless `RefCounted` class `Game` in `scripts/sim/game.gd` plays a whole game from a loaded pack: it rolls, carries out a prompt entry's steps one request at a time, asks for the closing entry, counts prompts, ends the game and gives the summary. Every entry of prompts 1 to 8 can be played from start to finish in a test.

Use the merged classes `Traits`, `Containers`, `Movement`, `PackLoader` and `Balance`; do not repeat their rules. Read the comment at the top of each. Build their limits dictionaries from `Balance`. `Containers` reports a completed Project in `just_completed` along with its next question: ask `uncheck_after_completion` first, then pass that question on.

### Calls
- `Game.new(pack, rng)`: `pack` is the `pack` value returned by `PackLoader.load_pack`. It is never changed. Starting over means making a new `Game`.
- Actions: `roll()`, `roll_known(forward_die, back_die)`, `answer(value)`, `declare_dead_of_age(id)`.
- Reading, always as copies: `state()`, `request()` (`{}` if none is open), `record()`, `marker()`, `count()`, `history()`, `can_die_of_age()`, `summary()` (`{}` before the end).

### Data forms (two interface orders are being built against these now, so keep to them exactly)
- **Action result:** `{"error": "", "events": [...]}`, plus `"roll"` (the `Movement` result) after a roll. On an error: only `{"error": "<word>"}`.
- **Record:** `{"traits": Traits.all_traits(), "containers": [...], "entries": [...], "archive": [...]}`, the last three as in `Containers.record()`.
- **Request:** the fields of 10.1 and 10.2: `kind`, `step_kind`, `step`, `options`, and by kind:
  - `choose_option`: options `{"number", "step_kinds"}`; `picks_left`
  - `accept_optional`: options `yes`, `no`; `step_kinds`
  - `pay_cost`: options `{"id", "action", "substitute"}`; `choose_trait`: options `{"id", "action"}`
  - `uncheck_after_completion`: options are ids, then `none`; `project_id`
  - `create_trait`: `trait_kind`, `type` (`""` if open)
  - `create_character`: `type`, `disposition` (`""` if open), `to_be_killed`, `may_be_heir`
  - the rest as `Containers.question()` gives them, with `step` added and `step_kind` set to `closing_entry` for a closing entry
- **Answers:** an option's id or word as text; the number for `choose_option`; the text for `write_entry`; `{"option": "new", "name": ...}` for a new container; `{"name", "type", "stationary"}` for `create_trait`; `{"name", "type", "disposition", "is_heir"}` for `create_character`, where fields may be left out.
- **Events**, in the order they happened since the action began:
  - `{"event": "trait", "id", "action"}`, action `check`, `uncheck`, `lose`, `gain`, `create`, `kill` or `age`
  - `{"event": "entry", "id", "change"}`, change `placed`, `moved`, `regained`, `lost` or `saved`
  - `{"event": "container", "id", "change"}`, change `given_up` or `completed`; `given_up` comes before the events of its entries
  - `{"event": "step", "step", "step_kind", "result", "inner", "declined", "asked", "written"}` for each step finished. `step` is the position as in a request (the outer step's; 0 for a closing entry). `result` is `done` or `skipped`. `inner` is true for a step inside a choice, optional or condition. `declined` is true if it was skipped because the player answered `no` or `none`. `asked` is true if it opened any request. `written` is a copy of the step from the pack (`{}` for a closing entry). When a condition is false or an optional is not carried out, only that step is reported, not those inside it. A choice with at least one pick carried out is `done`.
- **History line:** `{"turn", "prompt", "entry", "id", "kind", "text"}`.
- **Summary:** `{"reason", "cause", "prompt", "entry", "count", "history", "record"}`. `cause` is `{}` except for `unpaid_cost`, where it is the cause from `Traits`; for a choice it is `{"reason": "unpaid_cost", "step_kind": "choice", "filters": {}, "costs": [the written cost steps, in option order]}`. `prompt` and `entry` are 0 unless the game ended part-way through a prompt entry.

## Scope
- `scripts/sim/game.gd`, and helpers named `scripts/sim/game_<something>.gd` if needed
- `tests/test_game.gd`, `tests/test_game_ritual.gd`
- the `.uid` files Godot makes for them

Change no other file. `tests/run_tests.gd` and `scripts/ui/` belong to other orders being built now. If a merged rules class has a fault that blocks this work, make the smallest fix in that class with a test in its own test file, and say so in the report.

## Done when
- Cases 17, 19 and 24 to 74 of section 13 of `prompts-and-movement.md` are covered by tests whose names or comments give the case number, and they pass. Case 25 plays the whole game, including the prompt limit.
- The parts left to this order by earlier ones pass too: cases 28 to 34 of `traits-and-costs.md`; the uncheck, trait steps and conditions of cases 22 to 29, 47 and 48 of `projects-relationships-archive.md`; cases 4, 11, 52 and 53 of `prompt-pack-format.md`.
- Both worked examples in section 12 are played request by request.
- `tests/test_game_ritual.gd` loads the real pack and finishes each of its 22 entries, reached by known rolls or prepared packs, checking that at least one new sentence is in the history. Every option of every choice, both answers to the optional step, and both outcomes of each condition in those entries are played at least once.
- The same file plays at least 50 whole games from different seeds with varied legal answers. Each ends with one of the four reasons within 12 prompts, with exactly one request open whenever the state is `answering`.
- After every kind of error, a full copy of the game (record, history, marker, used entries, count, state, request and the generator's `state`) equals the copy taken before.
- A test checks each data form above, including the events of a turn with a skipped inner step, a declined optional, a completed Project and a container given up.
- The scripts use no scene, hold no prompt text and no prompt numbers, and repeat no number from `balance.gd`.
- The checks in the top-level README are run and their output is in the report.
