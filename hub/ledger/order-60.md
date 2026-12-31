# Order 60: Rules: the succession in the game, from the death to the next roll

- Type: code
- Maker: builder-1

# Order: Rules: the succession in the game, from the death to the next roll

- Type: code
- Spec: hub/specs/succession.md (part 4 of section 16; sections 2, 3, 5 to 9 and 11), with hub/specs/play-screen.md (section 21, "For Stage 3", for the event `succession_over`) and hub/specs/prompts-and-movement.md (sections 6 to 11)

## Goal
In a game whose pack has succession data, a wizard with a living Heir who dies is succeeded. The player answers the questions of the five steps, and play goes on as the Heir. Without a living Heir, or without succession data, a death ends the game as now.

The parts exist. Read the comments at the top of `scripts/sim/game.gd`, `traits.gd` and `containers.gd` first: the last two list the actions for a succession and the order in which to call them. Do not repeat their rules.

To build:
- **New `scripts/sim/succession.gd`**, which knows the steps, their order and what comes next. `game.gd` keeps the state, the requests and the events. Choose the line between the two so that `game.gd` grows as little as is sensible, and describe it at the top of both.
- **Both deaths** (2.1 to 2.4): an unpaid cost skips the rest at every level, and the next action is a roll. After "you die" the new wizard carries out what follows, inside a `choice`, `optional` or `condition` too, and also twice in one prompt entry.
- **The five steps** (section 5), with every request in the form of 5.1: `step_kind` `succession`, `succession_step`, `number`, `total`, and `too_many` where it belongs. `Containers` is told with every call that a succession is on, also after `from_data()`.
- **The price, the check for too few slots, and `no_slot_to_lose`** (5.6, 5.7 and section 6).
- **The count and the prompt limit** (2.4), and **conditions that ignore the succession**, with `margin_ignored`.
- **The line** (section 3): a new wizard is added, each `death` is filled in, and each history line has the number of the wizard who wrote it.
- **The events** of 8.1 and `succession_over`, each at the point in the order that the specs give.
- **`game.succession`** as in 9.1, kept so that `to_data()` is right at every question. The checks of a save already know its form.
- Bring the comments at the top of `game.gd` up to date. They say that no Heir takes over yet.

A succession draws nothing from the generator and never changes the pack or the limits.

## Scope
- `scripts/sim/game.gd` and new `scripts/sim/succession.gd`
- `scripts/sim/traits.gd`, `containers.gd`, `save_check.gd` and `save_check_forms.gd`, only for a fault that is in the way; the report then describes it
- `tests/`: new files whose names begin with `test_game_succession`, and existing tests of the rules that must change
- the `.uid` files Godot makes

Other orders are changing `scripts/ui/`, `tests/test_play_screen*.gd`, `tests/test_start_screen*.gd` and `tests/test_launch_options.gd` now, and adding `assets/packs/practice/`. Do not touch those. Change nothing in `assets/`, `hub/` or `README.md`. Do not add `assets/packs/ritual/succession.json`: the order that joins the succession to the screen does that. Tests give the pack the data of 4.2 themselves.

## Done when
Names or comments of the tests give the case numbers of section 13 of `succession.md`.
- Cases 1 to 63, 67 to 76, 107 to 110 and 112 pass, played through `Game`.
- After every action of every case, what the last point before the case tables asks holds: outside a succession no more containers are active than there are slots, and exactly one request is open in `answering`.
- Case 112 plays all of section 11 with its rolls and answers. The records, line and history of 11.2 and the save of question 7 are equal to those given there.
- Case 14 is checked at each death of cases 1 to 12.
- The events are compared whole and in order for: an unpaid cost with steps before and after it; "you die" with steps after it and as the last step; the answer to the last Skill; `keep_project` with several Projects; a lost slot; a lost Tradition; and an Experiment that completes a Project, with "uncheck nothing".
- `succession_over` is tested with each `price`; with `steps_left` true and false after "you die", also when only steps that will be skipped are left and when only a pick of a `choice` is left; and false after an unpaid cost. It is not given when the line ends in the succession.
- For each refused answer the whole state is equal before and after.
- At every question of the game in case 112, and at every question of case 47, the data of the game passes `SaveCheck.fits`, and a game made from it shows the same request. Going on from every kind of question belongs to the next order.
- A game without succession data plays exactly as before.
- All existing tests pass. The report lists each one that was changed, with the reason. Only a test in which a death ended the game although a living Heir and succession data were there may expect something else than before. None is removed.
- The report names each case or part of a case that was left for part 5 of section 16.
- The checks in the top-level README are run and their output is in the report.
