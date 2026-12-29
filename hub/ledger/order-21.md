# Order 21: Spec: save and resume

- Type: spec
- Maker: analyst-1

# Order: Spec: save and resume

- Type: spec
- Writes: hub/specs/save-and-resume.md

## Goal
A builder can implement automatic saving and resuming from this spec, first as headless rules in `scripts/sim/` and later in the interface: the player closes the window at any moment, launches again, and carries on from the same question.

Read the Stage 2 section of `hub/roadmap.md` first. Its proposed rules (Saving, One game at a time, Changed packs, Starting entries) and its acceptance lines are settled: use them, do not reopen them. Then read `hub/gdd.md` (Save and resume), `hub/decisions.md`, the existing specs, and the code in `scripts/sim/`, above all what `game.gd`, `traits.gd`, `containers.gd` and `movement.gd` hold between two actions. `scripts/ui/play_screen.gd` shows how a game is started now.

The spec must cover:
- **What is saved:** everything needed to restore a game exactly, in creation, between prompts, at any open question and after the end. List it class by class, including what is easy to miss: the nested lists of steps being run, the follow-up of a completed Project, a container half given up, an entry written but not placed, the numbering of new ids, what has happened on this visit (which the conditions use), and the generator's seed and state. Say what the interface needs so that the screen looks the same after loading, such as the last roll and the marks on the steps.
- **How it is restored.** Choose between saving the state and saving the actions to replay them, and say why. The choice must hold when the owner later changes a number in `scripts/sim/balance.gd` or edits a prompt: say what an old save then does.
- **The file:** folder, name, format, a version number, and every field with its type. Godot's JSON parser turns every number into a float, which breaks list lookups and cannot hold a 64-bit generator state; the format must avoid both. The save holds its own copy of the pack it began with. The folder is a parameter, so tests never touch the owner's real save.
- **When it is written:** after every roll and every accepted answer, in creation and in play, and after a Character is declared dead of age. Say what is written when a new game starts and when a game ends. Text typed but not accepted is not saved.
- **Writing safely:** the exact order of file operations, so that stopping at any point leaves the last complete save readable, on Windows too. Say which file is read if more than one is found at launch, and how a test can imitate a stop at each point.
- **Failure to save:** the player is told, can go on playing, and saving is tried again after the next action. Say how a test causes the failure.
- **Loading:** the checks made, and the plain message for a damaged file, an incomplete one, and one from a version the game cannot read. Such a file is never deleted or overwritten, and a new game can still be started.
- **What the start screen offers,** with exact wording: "Continue" first when there is a saved game, a new wizard, and the ready-made one. Cover: no save, a creation in progress, a game in progress, a finished game (which reopens on its ending), and a save that cannot be read. Starting another game asks first, then sets the old file aside in the same folder; give the name it gets, and what happens if that name is taken or the file cannot be moved. Say how "Start over" at the end of a game fits in. Layout, node names and keyboard are left to the later revision of `play-screen.md`.
- **Two copies of the game open at once:** give the simplest safe behaviour.

## Shared terms (the same in both Stage 2 spec orders)
The two specs are written at the same time. Keep to these names, and refer to the other spec by file name instead of defining what it owns.
- `wizard-creation.md` owns the creation questions, their answers and checks, going back, "Begin", and the finished wizard.
- `save-and-resume.md` owns the save file, when it is written and read, damaged and unreadable saves, setting an old save aside, and what the start screen offers.
- **Draft** = everything accepted so far in creation, plus which question is open. It is plain data: dictionaries, lists, text, whole numbers, true and false. The creation rules can hand out a copy of it and be made again from one. Its fields are owned by `wizard-creation.md`; the save stores it whole and does not look inside.
- **Created wizard** = the result of "Begin", in the shape of `wizard.json` (`prompt-pack-format.md`, section 7) plus the wizard's `name`. A game starts from it as it does from the ready-made wizard, by using it in place of the pack's `wizard`.
- **Accepted answer** = one the rules took without an error. Only accepted answers are in the draft, and only they are saved. White space at the ends of a text is removed when it is accepted, as now; otherwise it is kept as typed.
- Creation draws nothing from the random number generator.
- Choosing the ready-made wizard skips creation.

## Scope
`hub/specs/save-and-resume.md` only. Do not change the existing specs. End with a section "Changes needed in other specs" that lists, by file and section, each change this spec needs in `prompts-and-movement.md`, `play-screen.md`, `prompt-pack-format.md`, `traits-and-costs.md` and `projects-relationships-archive.md`, exactly enough for a later order to make it. Include every place that now says the game does not save. Write "none" for a file that needs none.

## Done when
- The file exists and no other file is changed.
- Nothing contradicts `hub/decisions.md` or the Stage 2 section of the roadmap, and nothing on that stage's out-of-scope list is included: no save slots, export, save button or undo.
- Numbered test cases, each with a starting state, actions and the expected result, cover every Stage 2 acceptance line about saving. Among them: a save and load at every request kind in section 10.2 of `prompts-and-movement.md`, comparing question, options, record, history, marker, used prompts and count; the same for creation, through the draft; a whole game loaded after every action that ends exactly like one never closed, dice included; quotation marks, line breaks, accents and emoji; a stop at each point of writing; damaged, cut-off, empty and newer-version files, each compared byte by byte afterwards; a failed save; a finished game; a pack edited after the game began.
- There is a case where the generator's state is too large for a float to hold exactly.
- Every rule can be tested headless with a temporary folder under `user://`. What only a person can check, such as closing the window in the middle of a third prompt, is listed separately.
- One example save file is shown for a game with a question open; long parts may be shortened if marked.
- Choices the owner left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
