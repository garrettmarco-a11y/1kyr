# Order 50: Interface: the wording of succession, the line of wizards and the new endings

- Type: code
- Maker: builder-1

# Order: Interface: the wording of succession, the line of wizards and the new endings

- Type: code
- Spec: hub/specs/succession.md (section 10; the data in sections 3, 5.1, 8 and 9.1), and the `play-screen.md` rows for 5.2, 6.1, 7.2, 7.3, 9 and 10.1 in its section 17

## Goal
Every fixed text of a succession comes from static functions and constants, with no nodes, so that the orders that build the screens only place them. This is done as `scripts/ui/start_wording.gd` and `creation_wording.gd` were before their screens.

The rules cannot run a succession yet. Build the data for the tests by hand, in exactly the form the spec gives: the line (section 3), requests (5.1), events (8.1), readings (8.2) and `game.succession` (9.1). Section 11 has a whole example. Another order is adding these fields to the rules now, so do not expect the current `Game` to give them.

### New `scripts/ui/succession_wording.gd`
- **With every question (10.1):** who died, how, who you are now, and which step of five this is. It is made from the line, the open request and `game.succession` alone, so that it is the same after "Continue".
- **What just happened (10.2):** each line about the succession, from the events and the state.
- **The questions (10.3):** question, lines, options and button for every request with the `step_kind` `succession`, in the same form as the result of `Wording.request_words`. The pack's texts are passed in as they are, and nothing stands where one is `""`.
- **The Heir and the slots (10.5):** the line under the tick box, the line on the Heir for the sheet, "3 of 4 slots used" and "The line began with 5."
- **The line of wizards (10.6):** one row for each wizard, for a game that goes on and for one that has ended; and the heading for each wizard in "What you wrote".
- **The endings (10.6):** `unpaid_cost`, `prompt_death` and `no_slot_to_lose`, with and without succession data as the spec says.

### Changes in `scripts/ui/wording.gd`
- The step `die`: "You die".
- The step result `died`: "Not paid: the wizard died"; the steps after it read "Not carried out".
- The two reasons for a false condition after a succession in the same visit. Whether there was one is seen from the events of the visit.
- The new events must not break `event_lines`: each gives its line of 10.2 or none.
- Functions that both scripts need may be made public. Calls that exist keep working as they are, with the same texts; new arguments are optional.

The quoted wording is settled: copy it exactly. Names and numbers in it are examples to be filled in. A wizard without a name is "the first wizard", with a capital at the start of a sentence. Fill in names so that one holding `%s`, `{0}` or `[b]` comes out as typed. Where a refused answer already gets the right line of 10.4 from `Wording.refusal_line`, use that and do not write it twice.

## Scope
- new `scripts/ui/succession_wording.gd`
- `scripts/ui/wording.gd`
- new `tests/test_succession_wording.gd`, and `tests/test_wording.gd`
- the `.uid` files Godot makes

Change no other file, above all none in `scripts/sim/`, `assets/`, `hub/` or `README.md`.

## Done when
- Tests compare every text in quotation marks in sections 10.1 to 10.6 with the spec, word for word.
- The questions of section 11.2 are tested in order with its record and names: all ten, with the lines of 10.1 for each.
- `keep_project` is tested with several Projects, with one, and with an empty one. `give_up_container` is tested with one Relationship left and with two, and with `too_many` 1 and 2. `create_trait` is tested with a fixed type and without. `place_entry` is tested with `new` alone and with other places.
- Both kinds of death are tested in the lines of 10.1, in the rows of the line of wizards and in the endings, with a wizard without a name and one with a name, and with a cost inside a choice.
- The rows of a prompt entry are tested for an unpaid cost that was succeeded, with steps before and after it, and for "you die" with steps after it.
- Each row of 10.4 is tested for the requests of a succession.
- Numbers come from what is passed in. Limits other than those of `balance.gd` appear in the lines when they are passed in.
- Names holding `%s`, `%d`, `{0}`, `[b]`, quotation marks and emoji come out unchanged.
- The tests that `tests/test_wording.gd` has now pass without a change to them.
- Neither script uses `Balance`, makes a node or opens a file, and neither holds a text of `succession.json` (section 4.2).
- The report lists the functions with what each needs to be given, and every quoted text of section 10 that has no function or constant, with the reason.
- The checks in the top-level README are run and their output is in the report.
