# Order 15: Interface: the wording of rolls, steps, requests and the end

- Type: code
- Maker: builder-1

# Order: Interface: the wording of rolls, steps, requests and the end

- Type: code
- Spec: hub/specs/play-screen.md (sections 4, 5.2, 6.1, 7.2, 7.3, 7.4 and 9)

## Goal
A script `scripts/ui/wording.gd` turns data from the rules into the exact words of the play screen. It is static functions only: data in, text out, with no nodes and no state. The later play-screen order will call it. It decides nothing about the rules and does not work out what is legal.

It words:
- the lines of a roll, in order (section 4);
- a step, from its kind and fields, including the indented lines of `choice`, `optional` and `condition` (5.2);
- the row of a step: its mark, the reason for a skip, "Part skipped: ...", and "Done. You already have one." (5.2);
- one line for each event (6.1);
- the question of every request kind, each option's text, the two groups of `pay_cost` with the line above the second, and the label of each form's button (7.2, 7.3);
- the line for a refused answer (7.4) and the character count under the writing box (7.3.1);
- the cause of the end, "Prompts answered: 7 of 12", and the heading of each history line (section 9).

### Data forms
The turn engine is being built at the same time and gives data in these forms. Do not wait for it or load it; tests pass dictionaries written by hand.
- **Steps** have the fields in `hub/specs/prompt-pack-format.md` section 5.
- **Roll:** the dictionary described at the top of `scripts/sim/movement.gd`. Whether the pack wraps is passed in beside it.
- **Record:** `{"traits", "containers", "entries", "archive"}`: traits as from `Traits.all_traits()`, the rest as from `Containers.record()`. Names and texts are looked up here by id.
- **Request:** `kind`, `step_kind`, `step`, `options`, and by kind:
  - `choose_option`: options `{"number", "step_kinds"}`; `picks_left`
  - `accept_optional`: options `yes`, `no`; `step_kinds`
  - `pay_cost`: options `{"id", "action", "substitute"}`; `choose_trait`: options `{"id", "action"}`
  - `uncheck_after_completion`: options are ids, then `none`; `project_id`
  - `create_trait`: `trait_kind`, `type` (`""` if open)
  - `create_character`: `type`, `disposition` (`""` if open), `to_be_killed`, `may_be_heir`
  - the rest as described in `question()` in `scripts/sim/containers.gd`
- Where wording needs the step as written (options of a choice, steps in an optional, entry or container kinds), the outer step from the pack is passed in beside the request.
- **Events:**
  - `{"event": "trait", "id", "action"}`, action `check`, `uncheck`, `lose`, `gain`, `create`, `kill` or `age`
  - `{"event": "entry", "id", "change"}`, change `placed`, `moved`, `regained`, `lost` or `saved`
  - `{"event": "container", "id", "change"}`, change `given_up` or `completed`
  - `{"event": "step", "step", "step_kind", "result", "inner", "declined", "asked", "written"}`: `result` is `done` or `skipped`, `inner` is true for a step inside another, `declined` is true if the player chose not to, `asked` is true if it opened a request, `written` is the step from the pack. A step that is `done` gives no line of its own.
- **Summary:** `{"reason", "cause", "prompt", "entry", "count", "history", "record"}`. `cause` is `{"reason", "step_kind", "filters"}`; for a choice it also has `costs`, the written cost steps. A history line is `{"turn", "prompt", "entry", "id", "kind", "text"}`. The prompt limit is passed in beside it, `null` if there is none.

Limits shown in the words come from `scripts/sim/balance.gd`, not from numbers in this script.

## Scope
- `scripts/ui/wording.gd`, and helpers named `scripts/ui/wording_<something>.gd` if needed
- `tests/test_wording.gd`
- the `.uid` files Godot makes for them

Change nothing else: other orders, including the record sheet in `scripts/ui/record_sheet.gd`, are being built at the same time.

## Done when
- Case 10 of section 13.2 passes for all six roll results it names, and a pack that does not wrap gives its own line.
- Every row of the step table and of the skip-reason table in 5.2 is tested with the exact text, with and without each optional field.
- Every step of the real pack in `assets/packs/ritual/` can be worded, with no empty text.
- Every row of the tables in 6.1, 7.2, 7.3 and 7.4 is tested with the exact text, including `ends_game`, `no_room`, an empty first group in `pay_cost`, "Pick 2." then "Pick 1 more.", and the fallback for a step that holds more than one `choice`.
- All four causes in section 9 are tested, including a choice whose costs are joined with "or" and an entry number past the third.
- No id is ever in the text, and a name such as `[b]Hum[/b]` comes out unchanged.
- Nothing passed in is changed.
- The checks in the top-level README are run and their output is in the report.
