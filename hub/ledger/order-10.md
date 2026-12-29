# Order 10: Rules: Projects, Relationships, entries and the Archive

- Type: code
- Maker: builder-1

# Order: Rules: Projects, Relationships, entries and the Archive

- Type: code
- Spec: hub/specs/projects-relationships-archive.md

## Goal
A headless `RefCounted` class in `scripts/sim/containers.gd` holds the five shared slots, every entry and the Archive, and carries out `create_entry`, `lose_entry`, `move_entry`, `regain_entry` and `lose_container`, one question at a time, as in section 11 of the spec. It completes Projects, handles having no room, and reports the loss of the last Relationship.

How it fits with the rest:
- A step is passed in as a dictionary with the field names of `hub/specs/prompt-pack-format.md` section 5, for example `{"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}`.
- Questions use the request kinds, options and extra fields of `hub/specs/prompts-and-movement.md` 10.2: `choose_entry_kind`, `write_entry`, `give_up_container`, `save_entry`, `drop_archived`, `choose_entry`, `place_entry`.
- Starting containers are passed in as the `relationships` and `projects` lists of `wizard.json` (section 7 of the pack spec), Relationships counting as made first. Copy them; never change the data passed in.
- Limits are passed in when the object is made, as a dictionary keyed by the constant names in section 2 of the spec. `scripts/sim/balance.gd` is being created by another order at the same time: do not create, edit or load it, and do not write its numbers in `containers.gd`. The later turn-engine order passes the values in. Tests pass a dictionary with the spec's values.
- Give callers the counts of section 4, and a way to list every container, every entry and the Archive in every state, as a copy.

The uncheck after completing a Project needs traits, which another order is building. Here, report each completed Project's id as soon as it is completed, before the next question of the same step, so that the later turn-engine order can ask for the uncheck at that point. In a `move_entry` with `up_to` 2, the caller must be able to act between the two moves. Leave the uncheck questions in cases 22 to 28, the trait steps in case 29 and the conditions around steps to that order; test the container part of those cases here.

## Scope
- `scripts/sim/containers.gd`
- `tests/test_containers.gd`
- the `.uid` files Godot makes for them

If one more helper script is needed, name it `scripts/sim/containers_<something>.gd`. Change nothing else: other orders are being built at the same time.

## Done when
- Cases 1 to 21, 30 to 47, and 49 to 56 of section 14 are covered by tests whose names or comments give the case number, and they pass. The container part of cases 22 to 29 and 48 is covered too.
- Every test checks the seven rules of section 3.4 at its end, with one shared helper.
- Options are compared as full lists, in order, including `new`, `none` and the `ends_game` mark.
- While a container is being given up nothing changes until the last question is answered, and after every error a full copy of the state equals the copy taken before, with the same question still open.
- When the last Relationship is given up, the reason is `last_relationship_lost`, the entry waiting for room stays `pending` with its text, and every later change is refused with `game_over`.
- The class uses no scene, no random numbers, no prompt text and no prompt numbers.
- The checks in the top-level README are run and their output is in the report.
