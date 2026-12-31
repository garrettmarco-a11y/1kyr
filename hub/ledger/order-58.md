# Order 58: Interface: the launch option of the practice game, as functions without a scene

- Type: code
- Maker: builder-1

# Order: Interface: the launch option of the practice game, as functions without a scene

- Type: code
- Spec: hub/specs/practice-pack.md (sections 6, 7, 8 and 9)

## Goal
What the option `--practice` means is decided in one small script that a test can call with lists of its own, and the exact words for it are in `start_wording.gd`. Nothing uses them yet: the practice pack and the scene follow in the last order of this stage. The game starts and plays exactly as before.

To build:
- **New `scripts/ui/launch_options.gd`,** with constants and static functions only:
  - the word `--practice`, the two pack folders and the two save folder names of section 7, together in this one file;
  - the given options, worked out from Godot's two lists (6.2), which are passed in. The function does not read them from `OS` itself;
  - what the given options open, from those options and a data folder (section 9): the pack folder and the save folder, always chosen together; whether it is the practice game; or, for an option that is not known, nothing at all but that option as typed.
- **In `scripts/ui/start_wording.gd`:** the text of `PracticeLine` (section 8) and the two lines of `UnknownOption` (6.3), with the option filled in as typed. They are settled, so copy them exactly.

The data folder may end with a slash or not, and `user://` is one. The functions open no file, make no folder and make no node.

The path of the Ritual pack and `user://saves` also stand in `play_screen.gd` for now. Leave them there: the last order moves them. Say so in the comment at the top of the new script.

## Scope
- new `scripts/ui/launch_options.gd`
- `scripts/ui/start_wording.gd`
- new `tests/test_launch_options.gd`, and `tests/test_start_wording.gd`
- the `.uid` files Godot makes

Other orders are changing `play_screen.gd` and other scripts in `scripts/ui/` and `scripts/sim/` now, so change no other file. Do not add `assets/packs/practice/`. Change nothing in `project.godot`, `hub/` or `README.md`.

## Done when
Names or comments of the tests give the case numbers of section 10 of `practice-pack.md`.
- Cases 23 and 24 pass.
- What the function gives in cases 18 to 22 is tested: no option, `--practice` once and twice, each misspelt option of case 21 with `""` among them, and case 22 in both orders. For an option that is not known the result names no folder. With two unknown options the first is named.
- `--practice` in Godot's own list together with a misspelt option after the `--` opens nothing.
- The folders are tested with `user://` and with a folder of the test's own, with and without a slash at the end. The practice save folder is never inside the real one, nor the other way round.
- `PracticeLine` and both lines of `UnknownOption` are compared with the spec word for word. An option holding `%s`, `{0}`, `[b]` or quotation marks comes out as typed.
- A test searches the scripts: `practice-saves` is in exactly one file of `scripts/ui/`, and "practice" is in no file of `scripts/sim/` (case 35).
- A test shows that no folder was made or changed under the data folder it was given.
- All existing tests pass unchanged, apart from additions to `tests/test_start_wording.gd`.
- The checks in the top-level README are run and their output is in the report.
