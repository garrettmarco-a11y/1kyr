# Order 9: Rules: traits, costs and death by cost

- Type: code
- Maker: builder-1

# Order: Rules: traits, costs and death by cost

- Type: code
- Spec: hub/specs/traits-and-costs.md

## Goal
A headless `RefCounted` class in `scripts/sim/traits.gd` holds a wizard's Skills, Resources, Traditions and Characters, and carries out every trait step: `check_skill`, `lose_skill`, `lose_resource`, `uncheck`, `gain_skill`, `gain_resource`, `gain_tradition`, `lose_tradition`, `create_character` and `kill_character`, plus declaring a Character dead of age. It reports the status of a step, the offer for a step, and the result of an answer, as in section 8 of the spec.

How it fits with the rest:
- A step is passed in as a dictionary with the field names of `hub/specs/prompt-pack-format.md` section 5, for example `{"kind": "check_skill", "type": "magical"}`.
- Starting traits are passed in as the `characters`, `skills`, `resources` and `traditions` lists of `wizard.json` (section 7 of that spec). Copy them; never change the data passed in.
- Limits are passed in when the object is made, as a dictionary keyed by the constant names in the spec (`TRAIT_NAME_MIN_LENGTH`, `TRAIT_NAME_MAX_LENGTH`). `scripts/sim/balance.gd` is being created by another order at the same time: do not create, edit or load it, and do not write its numbers in `traits.gd`. The later turn-engine order passes the values in. Tests pass a dictionary with the spec's values.
- Give callers a way to list every trait in every state, in order, as a copy, and a way to list which Characters can be declared dead of age.
- Results, errors and causes are plain data using the words in the spec.

Running choices, optional steps, conditions and step lists is not part of this order. The later turn-engine order does that using the status you report. So cases 28 to 34 are left to it, but the single-step parts they rely on must work here: `lose_skill` offers no Tradition while a fitting Skill is held, and an unpayable cost has the status `death` without the wizard dying from being asked.

## Scope
- `scripts/sim/traits.gd`
- `tests/test_traits.gd`
- the `.uid` files Godot makes for them

If one more helper script is needed, name it `scripts/sim/traits_<something>.gd`. Change nothing else: other orders are being built at the same time.

## Done when
- Cases 1 to 27 and 35 to 59 of section 10 are covered by tests whose names or comments give the case number, and they pass. Offers are compared as full lists of ids, in order, with `action` and `substitute`.
- Asking for a status or an offer changes nothing, and after every error a full copy of the traits equals the copy taken before.
- Every row of the tables in 5.2 is tested, including a Mundane filter with nothing Mundane left.
- The stationary rules of 5.4 are tested, including a stationary filter given together with a type.
- Checked, lost and dead traits are still listed on the record.
- The class uses no scene, no random numbers, no prompt text and no prompt numbers.
- The checks in the top-level README are run and their output is in the report.
