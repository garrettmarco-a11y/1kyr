# Order 55: Rules: what traits and containers must be able to do for a succession

- Type: code
- Maker: builder-1

# Order: Rules: what traits and containers must be able to do for a succession

- Type: code
- Spec: hub/specs/succession.md (part 3 of section 16; sections 3, 5 and 6), with hub/specs/traits-and-costs.md (sections 4 and 8) and hub/specs/projects-relationships-archive.md (sections 5, 6, 7 and 11)

## Goal
`Traits` and `Containers` offer everything that the five steps of a succession do to the record, so that the next order only has to put the steps in order in `game.gd`. Nothing in play changes: no game calls the new actions yet.

Read the comments at the top of `traits.gd`, `containers.gd` and `game.gd` first, and `save_check.gd` and `save_check_forms.gd` for the form in which the state is saved.

To build in `Traits`:
- Find the living Heir, or nobody.
- Make the Heir the wizard: `became_wizard` true, `is_heir` false, nothing else about them changes. After this, changes are accepted again although an unpaid cost had ended them. A death that is not succeeded still refuses every later change.
- How many Traditions are held, checked ones included.
- Lose every held Skill at once, `checked` staying as it was, and say which were lost.
- Gaining a Skill and losing a Tradition can be done with the steps `gain_skill` and `lose_tradition` that exist. Use them and do not write them twice.

To build in `Containers`:
- **Being told that a succession is on.** The caller says so, also after `from_data()`, because it is not in the saved data of the containers (9.1). While it is on, `new` is always a legal place for a new entry and there is always room, whatever the number of slots.
- Lose every active Relationship, empty ones too, with its entries. Nothing is offered to the Archive, and the game does not end.
- **`keep_project`:** ask which active Project is kept, in the order made, also if there is only one. The answer loses the others with their entries, with nothing for the Archive. With no active Project nothing is asked. Completed Projects are never touched.
- Lose a slot. The limits do not change.
- **Too few slots:** say how many containers must still go, and ask `give_up_container` for one, then `save_entry` and `drop_archived` as usual. Every active container is offered except the last active Relationship. `no_room` and every `ends_game` are false. It can never end the game.
- Each of these says what it changed, in the way the results do now, so that the game can make events of it.

**Saving in the middle.** After each new question, `to_data()` and `from_data()` give a `Containers` that goes on the same: a kept Project not yet chosen, a sentence waiting for its place, a container half given up. The data must fit the forms that `save_check_forms.gd` has already for containers (`asking` may be `keep_project`, and `step` is empty or a step of the pack format). Do not add saved fields. If that turns out to be impossible, take the smallest way round and describe it in the report.

The words for refused answers are those of section 5.1. The fields `succession_step`, `number`, `total` and the `step_kind` `succession` are put into the requests by the game in the next order, so leave them out and say so in the comments. Whether `too_many` comes from here or from the game is for you to choose. Say which in the comment at the top.

## Scope
- `scripts/sim/traits.gd`, `scripts/sim/containers.gd`
- `tests/`: new test files. Leave the existing ones as they are
- the `.uid` files Godot makes

Another order is changing `game.gd`, `pack_loader.gd` and `save_check_forms.gd` now, so do not touch them. Change nothing in `scripts/ui/`, `assets/`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 13 of `succession.md`. The tests call `Traits` and `Containers` directly.
- The parts of these cases that need no `Game` pass: 23, 24, 26, 29 to 31, 33 to 35, 37, 38, 41 to 43, 45 to 49 and 52 to 54.
- Making the Heir the wizard is tested after an unpaid cost, and without one. Afterwards they are not offered, killed, found or declared dead of age, their id is never given out again, and a Tradition linked to them keeps its link. With a dead Heir, with no Heir, and with one who already became the wizard, no living Heir is found.
- The table "When it can happen" in section 6 is tested for 5, 4, 3 and 2 slots, with one new Relationship and with two.
- With one active Relationship it is never offered, and with two both are. Giving up one of two then leaves the other out.
- Every refused answer of cases 70, 71, 73 and 74 gives its error word, with the state equal before and after. The answers that only the game can judge are named in the report.
- At every new question the state is taken out, put through JSON as a save does, taken in again and answered the same way. It ends equal to one that was never saved. The containers' data passes the check that saves have for it.
- Outside a succession nothing is different: all existing tests pass unchanged.
- The comments at the top of both scripts list the new actions, and what the caller must do in which order.
- The checks in the top-level README are run and their output is in the report.
