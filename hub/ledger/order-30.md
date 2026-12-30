# Order 30: Interface: show the wizard and the limits of the game being played

- Type: code
- Maker: builder-1

# Order: Interface: show the wizard and the limits of the game being played

- Type: code
- Spec: hub/specs/play-screen.md (part 1 of section 22; sections 1, 3, 7.3.1, 7.4, 9, 10 and the fourth row of 21)

## Goal
The screen of play shows any game correctly, not only one with the pack's ready-made wizard and the numbers of `balance.gd`. The game still opens straight on a new game with the ready-made wizard: the start screen, saving and creation are later orders.

- The name, the concept and the Characters' descriptions come from `game.wizard()`, not from `_pack["wizard"]`.
- A wizard with a name has it on a line of its own in the prompt area before the first roll, and in a section "Name" before "Concept" on the record sheet. Without a name neither is there.
- A history line whose `prompt` is 0 is headed "Before the first prompt - Encounter" or "- Experiment".
- Every limit shown comes from `game.limits()`: slots, entries per container, Archive size, the count under the writing box, and the lines on a text or name that is too long. No script in `scripts/ui/` reads `Balance` any more.
- The wording of one trait (`_trait_line` in `record_sheet.gd`) moves to `wording.gd` as a static function that creation can use too. Its output does not change. It must also give the form of 18.5, where the Tradition's line has the word Magical: "[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk".
- The scene gets one call that shows a `Game` made by the caller, before its first roll or later, together with its pack. Starting a new game uses the same call. The next order builds "Continue" and "Begin" on it. Describe it in the comment at the top of `play_screen.gd`.

`NOT_SAVED` and its line stay as they are, because the game does not save yet. Where a case in the spec mentions the start screen or `SaveNote`, keep today's behaviour.

## Scope
- `scripts/ui/wording.gd`, `record_sheet.gd`, `prompt_area.gd`, `request_area.gd`, `end_area.gd`, `play_screen.gd`
- `tests/test_play_screen*.gd`, `tests/test_record_sheet.gd`, `tests/test_wording.gd`, new files named `tests/test_play_screen_<something>.gd`, and the `.uid` files Godot makes

Change no other file. New files in `scripts/ui/` and `scripts/sim/`, and `save_files.gd`, belong to orders being built at the same time.

## Done when
- Cases 1 to 39 of section 13.2 still pass as they are tested now. An existing test is changed only where the signature of a function it calls has changed; the report names each one.
- Case 89 passes, with the created wizard and starting lines of `wizard-creation.md`, section 12, given to the game directly and a pack with a limit of 1.
- A test shows that created wizard before the first roll: "Your wizard", "Ines Marlow" and the concept in the prompt area; "Name" before "Concept", four Characters and "4 of 5 slots used" on the sheet; "Answered: 0 of 12" with the real pack.
- A test shows a concept of 1,500 characters with line breaks whole, in the prompt area and on the sheet, at 1024 x 600 and 1280 x 720, with nothing wider than its area.
- A test plays a game with limits that differ from `balance.gd` in every number the screen shows, for example 6 slots, 4 entries per container, 2 in the Archive, texts of 600 letters and names of 40, and finds those numbers in each place.
- A test searches `scripts/ui/` and finds no use of `Balance`.
- A test covers the shared trait wording for each kind of trait, checked, lost, dead, linked, and with the word Magical on a Tradition.
- The checks in the top-level README are run and their output is in the report.
