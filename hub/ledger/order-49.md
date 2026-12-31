# Order 49: Rules: the line of wizards and the slots in the game's state, and save version 2

- Type: code
- Maker: builder-1

# Order: Rules: the line of wizards and the slots in the game's state, and save version 2

- Type: code
- Spec: hub/specs/succession.md (part 1 of section 16; sections 3, 6, 8.2 and 9), with hub/specs/save-and-resume.md (sections 2, 3, 4 and 8)

## Goal
The game's state and the save file have every field that succession needs, and saves made before this stage still open and play to their end. Nothing changes in play: a death still ends the game, and `succession` is always `{}`. Later orders add the succession itself.

Read the comments at the top of every script named in the scope first.

To build:
- **The line** (section 3): one wizard, with the name of the wizard the game started from or `""`. A death by an unpaid cost fills in `death`, with its reason, cause, prompt, entry and turn. After any other ending it is `{}`. `Game` has a reading that hands out a copy of the line, and the summary holds `line`.
- **`wizard`** in every history line. It is 1 for now, in starting lines too.
- **`became_wizard`** on every Character, false. A Character is living only if `alive` is true and `became_wizard` is false, everywhere the rules ask.
- **`slots`** in the state of `Containers` and in the record. It starts as the game's `MAX_ACTIVE_CONTAINERS`, and wherever play looks at the number of slots it looks at this one. The limits of the game do not change.
- **`MIN_LINE_SLOTS`**, 2, in `balance.gd` and in the limits of a new game. No number that is there changes.
- **`visit.margin_ignored`**, 0 at every roll, and **`game.succession`**, `{}`.
- **`succession` in a loaded pack:** always `null` for now. Reading `succession.json` and accepting the step `die` in a pack belong to the next order for the loader.
- **Version 2** (9.2): the game writes only version 2 and reads 1 and 2. A new `scripts/sim/save_upgrade.gd` brings version 1 data to the form of version 2 in memory, before it is checked by the rules of version 2.
- **The checks of a save:** every form and every new fixed word of 9.1, and every rule of 9.3, also those about a succession in progress. No game can make such data yet, so test them with data written by hand.

Before you change anything, use the program as it is to write the version 1 files for the tests, or build version 1 data under a right version 1 header, as the end of the saving cases in section 13 allows. If files are kept with the tests, their bytes must survive a checkout on Windows and on Linux.

## Scope
- `scripts/sim/game.gd`, `traits.gd`, `containers.gd`, `balance.gd`, `saved_game.gd`, `save_check.gd`, `save_check_forms.gd`, `save_files_format.gd`
- `scripts/sim/save_files.gd`, only if it must pass the version on
- `scripts/sim/pack_loader.gd`: only the field `succession` with the value `null`, and the comment that lists the fields of a pack
- new `scripts/sim/save_upgrade.gd`
- `tests/`: new files, and existing tests that compare whole records, history lines, saves or versions
- the `.uid` files Godot makes

Do not change `tests/test_wording.gd`, and do not add a test file whose name begins with `test_succession_wording`: another order is doing those now. Change nothing in `scripts/ui/`, `assets/`, `hub/` or `README.md`; the factory rejects a code order that changes the last two.

## Done when
Names or comments of the tests give the case numbers of section 13 of `succession.md`.
- Case 64 passes, and the same for a created wizard, whose name begins the line. A test shows the `death` of a wizard after an unpaid cost of a single step and of a choice, and `{}` after each other ending.
- Cases 91, 92, 93, 94 and 96 pass. For case 91 a version 1 save is opened before the first roll, at each kind of request that play can ask, between two prompts and in creation. Each goes on to its end with the same results as the same game never closed, apart from the new fields.
- A test shows that opening a version 1 file leaves it byte by byte as it was, that the next accepted action writes version 2, and that a finished version 1 game stays version 1.
- Case 95 passes for every change that needs no game in the middle of a succession. For the others, and for each item of 9.3, a test with data written by hand shows that it is `damaged`; and one whole save in the middle of a succession, written by hand from section 9.1, fits.
- A test gives a game fewer slots in its saved data than its limit, and shows that legal places, "no room" and regaining follow the slots while `MAX_ACTIVE_CONTAINERS` stays as it was.
- A test shows that a Character with `became_wizard` true is never offered, killed, declared dead of age or counted as somebody who fits.
- The existing tests for saving at every question and for playing on after a reload pass with version 2.
- The report lists each existing test that was changed, with the reason. None is removed, and none expects less than before.
- The report names everything of part 1 in section 16 that was left for a later part.
- The checks in the top-level README are run and their output is in the report.
