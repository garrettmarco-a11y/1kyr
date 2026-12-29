# Order 16: Interface: the record sheet

- Type: code
- Maker: builder-1

# Order: Interface: the record sheet

- Type: code
- Spec: hub/specs/play-screen.md (section 10, with 2.1, 2.2 and the last points of section 1)

## Goal
A control in `scripts/ui/record_sheet.gd` shows the whole record of a game, for reading only. The later play-screen order will put it in the right half of the screen. It is a `ScrollContainer` that builds its own content with plain Godot controls and the default theme.

One call shows a record and replaces what was shown before. It takes:
- the record: `{"traits", "containers", "entries", "archive"}`, with traits as from `Traits.all_traits()` and the rest as from `Containers.record()`;
- the pack's concept, and the Characters' `description` by id;
- whether the game is over. If so the heading is "The record at the end", and an entry still `pending` is listed under "Given up and lost" as "never placed". During play a `pending` entry is not shown.

The call works before the control is in the tree, and the text is up to date when it returns, so tests need no frame. Showing a new record leaves the scroll position alone; a second method scrolls to the top, for starting over.

The turn engine is being built at the same time: do not wait for it or load it. Tests make records with `Traits`, `Containers` and `PackLoader`, or by hand. The numbers of slots, entries for each container and Archive places come from `scripts/sim/balance.gd`.

Leave to the play-screen order: scrolling by keyboard, focus, the size of the window, and measuring at 1024 x 600.

## Scope
- `scripts/ui/record_sheet.gd`, and helpers named `scripts/ui/record_sheet_<something>.gd` if needed
- `tests/test_record_sheet.gd`
- the `.uid` files Godot makes for them

Change nothing else: other orders, including `scripts/ui/wording.gd` and `tests/run_tests.gd`, are being built at the same time.

## Done when
- With the real pack's wizard the sheet shows the sections of 10.1 in that order: the concept, three Characters with their descriptions, three Skills, four Resources, one Tradition with its linked trait, the four starting entries whole, "4 of 5 slots used" and "Free slot" once. Empty sections read "None".
- The seven example lines of 10.2 are tested with the exact text, along with a Character dead "of age", and a Skill that is both checked and lost.
- Held or living traits come before lost or dead ones, each group in the order gained.
- Tests cover: a full Relationship ("3 of 3, full"); an emptied container ("empty"); a completed Project with its three Experiments, no longer among the slots; a lost container; a lost entry with its kind and the container it was last in; an Archive with both kinds, oldest first, with its count; a `pending` entry during play and after the end.
- A trait named `[b]Hum[/b]` is shown exactly so. No id is shown.
- Nothing on the sheet can be pressed. Long lines wrap, a long word without spaces is broken, and sideways scrolling is off. Text is 16 px and headings 20 px, named as constants in `scripts/ui/`.
- Showing a second record leaves nothing of the first, and the record passed in is not changed.
- Tests free the controls they make.
- The checks in the top-level README are run and their output is in the report.
