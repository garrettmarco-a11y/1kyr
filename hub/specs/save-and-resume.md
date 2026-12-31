# Spec: save and resume

Stage 2, brought up to Stage 3. Covers the automatic save, the save file, opening it again, files that
cannot be opened, setting an old game aside, and what the start screen offers. These
are headless rules in `scripts/sim/`; the screens come later. `hub/decisions.md` wins
over this file.

Owned by other specs, and only referred to here:

- `wizard-creation.md`: the questions of creation, the fields of the draft, "Begin", and the created wizard.
- `prompt-pack-format.md`: the pack, its loading and its errors.
- `prompts-and-movement.md`: rolls, requests, the history and the summary.
- `traits-and-costs.md`, `projects-relationships-archive.md`: the record.
- `play-screen.md`: layout, node names and keyboard, for the start screen too.
- `succession.md`: the line of wizards, the state of a succession, what version 2 adds, and how version 1 is read.
- `practice-pack.md`: the practice game and its save folder.

Words used below:

- An **action** is a roll, an answer, a declared death of age, an answer in creation, opening a question in creation, "Begin", or starting a game. It is **accepted** if the rules took it without an error.
- The **save folder** holds the saves. The **saved game** is the one file in it that "Continue" opens (section 3.4).
- A **copy** is one running program. Two windows are two copies.
- The **draft** and the **created wizard** are those of `wizard-creation.md`.

## 1. What the player sees and does

1. The game saves by itself after every accepted action. There is no save button and no undo.
2. The player may close the window at any moment. Next time, the start screen offers "Continue" first, and it opens on the same question with the same screen. Only text typed and not accepted is gone.
3. A finished game opens on its ending, with everything the player wrote.
4. Starting another game asks first. The old file is then kept under another name in the same folder.
5. A file that cannot be opened is named and left alone. Another game can still be started.
6. If saving fails the player is told, goes on playing, and the game tries again after the next action.

## 2. What is saved

### 2.1 The state, not the actions

**The save holds the state as it stands.** It is not a list of actions to replay.

- A replay is right only while every rule, number and prompt stays the same. A corrected rule, or a lower limit, would refuse an old answer or lead it to another question.
- A loaded state needs no rule to be run and no die to be drawn, so loading cannot change either.

The save also holds **its own copies of the pack and of the limits** it began with:

| The owner later | A game already saved | A new game |
|---|---|---|
| edits or removes a prompt, or breaks the pack | goes on with its own copy, to its end | uses the new pack |
| edits the ready-made wizard or `creation.json` | the same | uses the new files |
| changes a number in `scripts/sim/balance.gd` | goes on with the number it began with | uses the new number |
| corrects a rule in a script | goes on from its state under the corrected rule | the same |

Limits are copied because a changed one can leave an old game with no legal answer.
With five slots in use and the limit lowered to 4, giving one up would still leave no
place for the new entry.

A game **begins** for this purpose when it is started from the start screen. A wizard
made under one pack is played under that pack.

### 2.2 The parts

The saved data is one object:

| Field | Type | Holds |
|---|---|---|
| `phase` | text | `"creation"` until "Begin", then `"game"`, also after the end |
| `pack` | object | the loaded pack, whole, as the loader gave it: `name`, `wraps`, `prompt_limit`, `prompts`, `wizard`, and `creation` (an object, or `null` if the pack has none) |
| `limits` | object | 2.3 |
| `random` | object | `seed` and `state` of the generator, each as **text** (4.3) |
| `draft` | object or `null` | the draft in `creation`, stored whole and never looked into; `null` in `game` |
| `wizard` | object or `null` | the wizard the game started from, ready-made or created, whole; `null` in `creation` |
| `game` | object or `null` | 2.4; `null` in `creation` |
| `screen` | object | 2.8 |

**New in version 2:** `pack` also holds `succession` (an object, or `null` if the pack has
none). The other fields that version 2 adds are marked in the same way in 2.3, 2.4, 2.6
and 2.7. They are as much a part of the save as the rest.

The generator is saved in creation too, although creation draws nothing: otherwise
closing the program before "Begin" would change the first roll.

### 2.3 `limits`

One whole number for each constant, under the constant's name:
`TRAIT_NAME_MIN_LENGTH`, `TRAIT_NAME_MAX_LENGTH`, `MAX_ACTIVE_CONTAINERS`,
`MAX_ENTRIES_PER_CONTAINER`, `MAX_ARCHIVE_ENTRIES`, `COMPLETION_UNCHECKS`,
`CONTAINER_NAME_MIN_LENGTH`, `CONTAINER_NAME_MAX_LENGTH`, `ENTRY_TEXT_MIN_LENGTH`,
`ENTRY_TEXT_MAX_LENGTH`, `CONCEPT_MIN_LENGTH`, `CONCEPT_MAX_LENGTH`,
`FORWARD_DIE_SIDES`, `BACK_DIE_SIDES`.

- **New in version 2:** also `MIN_LINE_SLOTS`.
- The rules of creation and play, and the screen where it shows a limit, use these and not `balance.gd`. A new game copies them from `balance.gd`.
- `PACK_NUMBER_MAX` is not among them: only the pack loader uses it.

### 2.4 `game`: what `game.gd` holds

The third column is the variable it comes from now. Later code may rename it.

| Field | Type | Now in `Game` | Why it is needed |
|---|---|---|---|
| `state` | text | `_state` | `ready_to_roll`, `answering` or `game_over` |
| `request` | object | `_request` | the open request with its options; `{}` if none |
| `count` | whole number | `_count` | prompts answered |
| `history` | list | `_history` | every line of "What you wrote", starting lines included |
| `ending` | object | `_summary` | the summary without `history`, `line` and `record`; `{}` before the end |
| `visit` | object | | what has happened on this visit: |
| `visit.entry` | whole number | `_entry` | which entry of the prompt is shown; 0 before the first roll |
| `visit.position` | whole number | `_position` | the step reached; 0 for the closing entry |
| `visit.closing` | true or false | `_closing` | the closing entry is being asked for |
| `visit.entry_created` | true or false | `_entry_created` | no closing entry is needed |
| `visit.project_completed` | true or false | `_project_completed` | a condition uses it |
| `visit.magical_character_killed` | true or false | `_magical_character_killed` | a condition uses it |
| `lists` | list | `_lists` | the nested lists of steps being run, outermost first; `[]` between prompts |
| `step` | object | `_step` | the step being carried out |
| `asked` | true or false | `_asked` | whether that step has asked anything |
| `completion` | object | | the follow-up of a completed Project: |
| `completion.project_id` | text | `_completed_id` | |
| `completion.unchecks_left` | whole number | `_unchecks_left` | |
| `completion.then` | object | `_after_uncheck` | the result to go on with after the uncheck |
| `movement` | object | `_movement` | 2.5 |
| `traits` | object | `_traits` | 2.6 |
| `containers` | object | `_containers` | 2.7 |

An item of `lists`:

| Field | Type | Is |
|---|---|---|
| `step` | object | the step that holds the list; `{}` for the prompt entry's own list |
| `steps` | list | the steps in it, whole |
| `at` | whole number | how many were begun |
| `picks_left` | whole number | picks not yet made; 0 if it is not a choice |
| `asked` | true or false | whether anything in it has asked something |

**New in version 2:**

| Field | Type | Why it is needed |
|---|---|---|
| `line` | list, never empty | every wizard of the line, in order (`succession.md`, section 3) |
| `succession` | object | how far a succession has come (`succession.md`, 9.1); `{}` when there is none |
| `visit.margin_ignored` | whole number, may be below 0 | a condition uses it (`succession.md`, 2.4 and 9.1); 0 at every roll |
| `wizard`, in each line of `history` | whole number from 1 | who lived the line (`succession.md`, section 3) |

- Steps are saved as values. The rules never compare them by identity, so it does not matter that they were once parts of the pack.
- **Values left over** from a finished step or visit, for example in `step`, `completion` and the working fields of 2.7, are saved as they stand. Nobody has to decide which still matter.
- `ending` holds `reason`, `cause`, `prompt`, `entry` and `count`. The summary's history, line and record are made again from `history`, `line`, `traits` and `containers`, which cannot change after the end.
- **Not saved:** `_events`, which only lives during one action (its result is in `screen`); `_prompts` and `_prompt_limit`, which are in `pack`.

### 2.5 `movement`

| Field | Type | Now in `Movement` |
|---|---|---|
| `marker` | whole number | `_marker` |
| `used` | list of whole numbers, one for each prompt | `_used_counts` |

The other variables come from `pack`, `limits` and `random`.

### 2.6 `traits`

| Field | Type | Now in `Traits` |
|---|---|---|
| `list` | list of traits, with the fields of `traits-and-costs.md`, 2.1 | `_by_kind`: Skills, Resources, Traditions, Characters, each in the order gained |
| `last_numbers` | object: a whole number for each of `skill`, `resource`, `tradition`, `character` | `_last_number`, the numbering of new ids |
| `over` | true or false | `_over` |

**New in version 2:** each Character in `list` has `became_wizard`.

### 2.7 `containers`

| Field | Type | Now in `Containers` |
|---|---|---|
| `containers` | list, in the order made, with the fields of `projects-relationships-archive.md`, 3.1 | `_containers` |
| `entries` | list, in the order made, with the fields of 3.2 there. An entry written and not placed is here, `pending` | `_entries` |
| `archive` | list of ids, oldest first | `_archive` |
| `over_reason` | text | `_over_reason` |
| `asking` | text: the kind of the open question, or `""` | `_asking` |
| `step` | object | `_step` |
| `entry_kind` | text | `_entry_kind` |
| `entry_id` | text: the entry that waits for its place | `_entry_id` |
| `giving_up` | text: the container half given up | `_giving_up` |
| `saving` | text: the entry that would go into the full Archive | `_saving` |
| `moved` | list of ids: those already moved by this step | `_moved` |
| `changed_entries`, `changed_containers`, `completed`, `just_completed` | lists of ids | the same names with `_` |

**New in version 2:**

| Field | Type | Holds |
|---|---|---|
| `slots` | whole number from 1 | how many slots the line has (`succession.md`, section 6) |

- Containers and entries number new ids by looking for the first free one. Nothing leaves these lists, so no number has to be saved.
- **Watch the types.** Several of these are `Array[String]` in GDScript, and a list from a file is untyped. Fill them with `assign()`.

### 2.8 `screen`: so that it looks the same

The rules do not need these; the play screen does. They are handed to the save with
each action.

| Phase | Field | Type | Holds |
|---|---|---|---|
| `game` | `roll` | object | the last roll's result (`prompts-and-movement.md`, section 4); `{}` before the first. It gives the roll area and the prompt shown |
| `game` | `visit_events` | list | every event since that roll, the source of the marks and reasons on the steps |
| `game` | `last_events` | list | the events of the last accepted action: the lines on what just happened |
| `creation` | `reread_entries` | true or false | whether the line about reading the starting entries again is showing (`wizard-creation.md`, 10.4) |

Events have the forms at the top of `scripts/sim/game.gd`.

**Not saved,** so gone after closing: typed text, ticks and choices not sent; an error
line; the list "Who has died of age?" and the warning "This ends the game.", since the
rules were told nothing yet; the focus and scrolling. The screen opens on the open
question itself.

## 3. The files

### 3.1 Folder and names

- The save folder is a **parameter** of the rules. The program passes `user://saves`, or `user://practice-saves` for the practice game (`practice-pack.md`, section 7). On Windows the first is `%APPDATA%\Godot\app_userdata\Thousand Year Ritual\saves`. That path contains the project's name in `project.godot`, so renaming the project would leave old saves behind.
- Every test passes a folder of its own under `user://`, and tests that load the main scene do too.

| Name | Is |
|---|---|
| `game.sav` | the saved game |
| `game.sav.new` | a save being written |
| `old-game-1.sav`, `old-game-2.sav`, ... | games set aside |

Any other file in the folder is ignored.

### 3.2 Format

A file is UTF-8 text without a byte order mark: a header line that ends in one line
feed, then the saved data as JSON, to the end of the file.

```
1kyr-save 2 <length> <64 characters>
{"draft":null,"game":{ ...
```

The header is four parts with one space between them:

| Part | Is |
|---|---|
| `1kyr-save` | always this word |
| version | whole number from 1. **The version now is 2.** Version 1 is still read (`succession.md`, 9.2) |
| length | the number of bytes after the header line |
| checksum | the SHA-256 of those bytes, as 64 lower-case hexadecimal digits |

- Numbers are written in digits, with no sign and no leading zero.
- **Every later version keeps this header,** so that any version can tell a whole file from a cut-off one and read its version.
- A later order **raises the version** when it adds, removes or renames a field, a limit, a step kind or an event, or gives one another meaning. It also says whether the older version can still be read, and how.

### 3.3 Whole files

A file is **whole** if its header has the right form, exactly as many bytes follow as
it says, and the checksum fits. Its version does not matter for this.

### 3.4 Which file is the saved game

The first of these that applies:

1. `game.sav.new`, if it is there and **cannot be read**. Nobody can tell whether it is the newest save, so the result is `cannot_open` (8.1), even beside a good `game.sav`.
2. `game.sav.new`, if it is whole. It is then newer than `game.sav`, because one is written only after the other was complete.
3. `game.sav`, if it exists, whatever state it is in.
4. `game.sav.new`, if it is not **cut off**. It is then damaged, and is treated like any damaged file.
5. Otherwise there is no saved game.

A `game.sav.new` is **cut off** if the checks of 8.1 give `incomplete` for its bytes, or
would if its version were one that this game can read. That is what a stopped save leaves behind. It is not a
saved game: no message is given for it, and the next save writes over it. The same goes
for any `game.sav.new` that is not whole beside a `game.sav`.

## 4. Putting the data into text

### 4.1 Whole numbers

Godot's JSON parser gives every number as a float, and `[1.0, 2.0].has(1)` is false.
The save holds no fractions, so there is one rule for the whole data, the pack and the
draft included:

- Writing: a whole number is a plain JSON number, such as `12` or `-5`.
- Reading: **every number, at any depth, is made an int** before anything else looks at it. One with a fraction, or outside -9007199254740991 to 9007199254740991, means that the file is damaged.
- A float in the data to be saved is a mistake in the program. The save fails (`save_failed`).

### 4.2 Text

- All text is kept exactly, code point by code point.
- **One fault in Godot 4.8 must be worked round.** `JSON.stringify()` writes the character U+000B (vertical tab) as `\v`, which is not JSON, and Godot's own parser refuses the file. A pasted text can hold that character. Write it as `\u000b`. Take care with text that holds a backslash followed by a "v": it is written `\\v` and must stay so. Every other code point from U+0001 to U+1FFFF, except the surrogates, was tried and comes back unchanged.
- The order of the fields in an object means nothing. The order of a list does.

### 4.3 The generator

- `seed` and `state` are 64-bit whole numbers, too large for a float. They are written as **text in decimal**, such as `"-5114255963836862429"`, from -9223372036854775808 to 9223372036854775807.
- When restoring, **set `seed` first and `state` second,** because setting the seed in Godot also sets the state.
- They are set on the generator the program already has, only when the game is opened. Reading a file for the start screen changes nothing in it.

### 4.4 An example

The Stage 1 wizard in the turn told in `play-screen.md`, section 12, saved after row 2:
prompt 5 is shown, "Check a Skill" was picked in its choice, and the payment is open.
`...` marks what is left out here, and line breaks are added. The real data is one
line. The header is that of the full file.

**This is a version 1 file,** as written before Stage 3. Version 2 adds the fields of
`succession.md`, 9.1.

```
1kyr-save 1 16768 8633d1432861d89ac60df4cdeb2679ce7cf061ee15e9eb2a15e4a9a15e1e1a6a
{
  "phase": "game",
  "pack": {"name": "Thousand Year Ritual", "wraps": true, "prompt_limit": 12, "prompts": [...], "wizard": {...}, "creation": null},
  "limits": {"TRAIT_NAME_MIN_LENGTH": 1, "TRAIT_NAME_MAX_LENGTH": 80, "MAX_ACTIVE_CONTAINERS": 5, ...},
  "random": {"seed": "1", "state": "-5114255963836862429"},
  "draft": null,
  "wizard": {"concept": "a competent city professional in ...", "characters": [...], ...},
  "game": {
    "state": "answering",
    "request": {
      "kind": "pay_cost", "step_kind": "check_skill", "step": 2,
      "options": [
        {"id": "read_the_room", "action": "check", "substitute": false},
        {"id": "work_through_the_night", "action": "check", "substitute": false},
        {"id": "draw_a_warding_circle", "action": "check", "substitute": false},
        {"id": "patient_book_magic", "action": "check", "substitute": true}
      ]
    },
    "count": 1,
    "history": [
      {"turn": 1, "prompt": 8, "entry": 1, "id": "encounter_1", "kind": "encounter", "text": "Ellis waits by my tram stop with a flower I have already dreamt about."}
    ],
    "ending": {},
    "visit": {"entry": 1, "position": 2, "closing": false, "entry_created": false, "project_completed": false, "magical_character_killed": false},
    "lists": [
      {"step": {}, "at": 2, "picks_left": 0, "asked": true, "steps": [
        {"kind": "create_character", "type": "magical", "if_none_fits": false},
        {"kind": "choice", "pick": 1, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]},
        {"kind": "create_entry", "entry_kind": "encounter"},
        {"kind": "gain_resource", "type": "magical"}
      ]},
      {"step": {"kind": "choice", "pick": 1, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]},
       "at": 1, "picks_left": 0, "asked": true, "steps": [{"kind": "check_skill"}]}
    ],
    "step": {"kind": "check_skill"},
    "asked": true,
    "completion": {"project_id": "", "unchecks_left": 0, "then": {}},
    "movement": {"marker": 5, "used": [0, 0, 0, 0, 1, 0, 0, 1]},
    "traits": {
      "list": [
        {"id": "read_the_room", "name": "Read the Room", "kind": "skill", "type": "mundane", "checked": false, "lost": false},
        ...,
        {"id": "character_2", "name": "Orla Finch", "kind": "character", "type": "magical", "disposition": "neutral", "alive": true, "death_cause": "", "is_heir": false}
      ],
      "last_numbers": {"skill": 0, "resource": 0, "tradition": 0, "character": 2},
      "over": false
    },
    "containers": {
      "containers": [
        ...,
        {"id": "the_office", "name": "The Office", "kind": "relationship", "entries": ["a_report_i_forgot", "encounter_1"], "state": "active"},
        ...
      ],
      "entries": [
        ...,
        {"id": "encounter_1", "text": "Ellis waits by my tram stop with a flower I have already dreamt about.", "kind": "encounter", "state": "active", "container_id": "the_office"}
      ],
      "archive": [], "over_reason": "", "asking": "",
      "step": {"kind": "create_entry"}, "entry_kind": "encounter", "entry_id": "encounter_1",
      "giving_up": "", "saving": "", "moved": [],
      "changed_entries": ["encounter_1"], "changed_containers": ["the_office"],
      "completed": [], "just_completed": []
    }
  },
  "screen": {
    "roll": {"error": "", "forward_die": 10, "back_die": 5, "move": 5, "from": 8, "prompt": 5, "entry": 1, "passed": [], "stopped_at_first": false, "went_past_last": true, "no_entries_left": false},
    "visit_events": [
      {"event": "trait", "id": "character_2", "action": "create"},
      {"event": "step", "step": 1, "step_kind": "create_character", "result": "done", "inner": false, "declined": false, "asked": true, "written": {"kind": "create_character", "type": "magical", "if_none_fits": false}}
    ],
    "last_events": []
  }
}
```

In `containers`, `asking` is `""` and the rest is left over from turn 1. That is
right: a payment is a question about traits.

## 5. When it is saved

After each of these, before the screen shows the result:

| Accepted action | What is written |
|---|---|
| "Make a new wizard" | `phase` `creation`, with the draft of a new creation |
| an answer in creation | the new draft |
| opening another question in creation | the new draft. No answer was given, but the player should come back to the same question |
| "Begin" | `phase` `game`: the created wizard, and the new game with its starting lines. The draft is `null` |
| "Play the ready-made wizard" | `phase` `game`, before the first roll |
| a roll | the marker, the used entry, the generator, and the first question |
| an answer | everything it changed, up to the next question |
| a declared death of age | the record |
| the action that ends the game | `state` `game_over` and the ending. The file stays until another game is started |

- One action gives one save, of the state after all of it. Nothing is saved in the middle of an action.
- A refused action saves nothing.
- Reading, going back to the list from a warning, closing the window and "Continue" save nothing.
- After a stop during an action, that action may be missing. Nothing before it is.

## 6. Writing safely

### 6.1 The steps

A copy **knows** a file if it opened it with "Continue", or if the file holds a save
this copy made, **also one whose writing or checking then failed**. It remembers the
SHA-256 of all the file's bytes, header included: of an opened file when it is opened,
and of its own save just before step 5 opens the file for writing. When another game is
started it forgets the files it knew.

One save goes through these steps. The first that fails ends it, with the error named,
and the later ones are not done.

| # | Step | If it fails |
|---|---|---|
| 1 | **Make** the file's bytes in memory. Parse the JSON again and compare it with the data | `save_failed` |
| 2 | **Look:** find the saved game (3.4). If there is one, this copy must know it. If there is none, or only a damaged `game.sav.new` (3.4, rule 4), go on | `save_failed` if it cannot be read; `save_changed` if it can and is not known |
| 3 | **Folder:** make the save folder if it is missing | `save_failed` |
| 4 | **Finish** an earlier save: if `game.sav.new` is whole, rename it to `game.sav` | `save_failed` |
| 5 | **Write:** remember the SHA-256 of the bytes as known. Then write all of them to `game.sav.new`, flush, ask for the file error, close | `save_failed` |
| 6 | **Check:** read `game.sav.new` back and compare every byte | `save_failed` |
| 7 | **Replace:** rename `game.sav.new` to `game.sav` | `save_failed` |

- `game.sav` itself is never opened for writing. A folder of either name is not a file, so it does not count as a saved game.
- Step 4 is needed so that step 5 never empties the only whole file, or the newest one.
- If step 5 or 6 fails, a whole `game.sav.new` may be left. This copy knows it, so the next save passes step 2, finishes it in step 4 and goes on.
- In step 2 a damaged `game.sav.new` without a `game.sav` is not in the way. One that was there before this game began has been put aside (9.3), so this one is a write of this game that went wrong.
- A game begun with "Start without saving" does 9.3 again between steps 1 and 2, until it has worked.
- **Windows:** the system does not rename onto a file that exists. Godot's `rename_absolute()` therefore takes the old file away first. For a moment there may be no `game.sav`, and only a whole `game.sav.new`; 3.4 covers that. If another program holds `game.sav` open, the rename fails and both files stay. If it holds `game.sav.new` open, `game.sav` is taken away and then the rename fails: only the whole `game.sav.new` is left, and it is the saved game. (Both were tried with Godot 4.8 on Windows 10.)
- In step 5, a full disk can show up only in the file error, or only in step 6. Both must be looked at.

### 6.2 Stopped at any point

"Old" is the save before this action and "new" the one being written.

| Stopped | `game.sav` | `game.sav.new` | Opens |
|---|---|---|---|
| before step 5 | old | none | old |
| in step 5 | old | empty, or the first part | old |
| after step 5 or 6 | old | new, whole | new |
| in step 7, on Windows; or its rename was refused after `game.sav` was taken away | none | new, whole | new |
| after step 7 | new | none | new |
| in step 5 of the first save ever | none | empty, or the first part | nothing: there is no saved game yet |

**How a test imitates a stop.** The steps are functions that can be called one by one,
so a test calls the first few and then opens the folder with new objects. For a stop
inside a step it makes the files of the table by hand: the first bytes of a real save
as `game.sav.new`, or `game.sav` taken away. No program has to be killed.

This guards against the program stopping. Godot cannot force the disk to write, so a
power cut in the same second is not fully covered (open question 3).

## 7. When saving fails

- The action itself stands. The game goes on in memory exactly as if the save had worked.
- A line is shown, in creation, in play and at the end:

| Error | Line |
|---|---|
| `save_failed`, and this game has been saved before | "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, it opens again where it was last saved." |
| `save_failed`, and this game has never been saved | "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, this game is lost." |
| `save_changed` | "This window no longer saves, because the saved game was changed by another window or program. You can go on playing here, but it is not kept. To go on with the saved game, close this window and start the game again." |

- The line stays until a save works. Then it goes away.
- **Every later accepted action tries again,** with the whole state, so one save that works makes up for all that failed. Nothing tries by itself in between.
- The game never asks the player to do anything about it, and never stops them from closing the window.

**How a test causes a failure:**

| To make fail | Do |
|---|---|
| step 1 | give data that holds a float |
| step 3 | give a save folder whose path runs through a file, such as `user://t/file/saves` where `user://t/file` is a file |
| step 5 | make a folder named `game.sav.new` in the save folder |
| step 7 | make a folder named `game.sav` in the save folder |
| step 5 after all bytes are written | all writing goes through one function that a test can replace with one that writes the bytes and then reports an error |
| step 6, and step 2 | all reading goes through one function that a test can replace with one that refuses, once or until told otherwise, for one file name or for all |
| any rename | all renaming goes through one function that a test can replace with one that refuses |

When the cause is gone, the next accepted action must save, whichever step had failed.

## 8. Opening a save

### 8.1 The checks

Reading never writes, renames or deletes anything, not even to finish an earlier save.
The checks run in this order, and the first that applies decides.

| # | Check | Result |
|---|---|---|
| 1 | there is no saved game (3.4) | `no_save` |
| 2 | the saved game is there and cannot be opened or read; this includes rule 1 of 3.4 | `cannot_open` |
| 3 | it is empty | `incomplete` |
| 4 | it has no line feed, and it begins with `1kyr-save` or is itself a beginning of that word | `incomplete` |
| 5 | its first line does not have the form of a header, or there is no line feed | `damaged` |
| 6 | the version is not one this game can read; now, any but 1 and 2 | `wrong_version` |
| 7 | fewer bytes follow than the header says | `incomplete` |
| 8 | more bytes follow, or the checksum does not fit | `damaged` |
| 9 | the data is not UTF-8, not JSON, not an object, or holds a number that 4.1 refuses | `damaged` |
| 10 | the data does not fit (8.2). Version 1 data is first brought to version 2, in memory (`succession.md`, 9.2) | `damaged` |
| 11 | none of these | `ready` |

The bytes are checked by a function that is given the bytes, or nothing if the file
could not be read. So a test needs no locked file for row 2.

A file held by another program does not look missing: `FileAccess.file_exists()` is
true for it, and only opening it fails. The two must be told apart, or a locked save
would be taken for no save.

### 8.2 Data that does not fit

After the checksum, only a mistake in the program or a file made by hand can fail here.
It must still give `damaged`, never a crash or a game that is partly restored:

- A field of sections 2.2 to 2.8 is missing, is not in the tables, or has another type. Fixed words, such as a `state` or a `kind`, must be on their list. A text in `random` must be a number in the range of 4.3.
- `draft`, `wizard` and `game` are `null` exactly when 2.2 says so.
- In `pack`, only the fields named in 2.2 and their types are looked at, that `prompts` is not empty, and the form of `succession` (`succession.md`, 9.3). The loader checked the rest when the game began, against the limits of that day, and the checksum says that nothing has changed.
- In `game`: `used` has one number for each prompt, from 0 to the number of its entries; `marker` is the number of a prompt; ids are not repeated; every id in a container's `entries`, in `archive` and in the working fields of 2.7 is that of a thing that exists, or `""` where the field is a text; `request` and `lists` are empty exactly when `state` is not `answering`; `ending` is empty exactly when `state` is not `game_over`; and `visit.entry` is one of the prompt's entries when `state` is `answering`.
- The creation rules refuse the draft, with `bad_draft`. They are given the saved pack and the saved limits.
- What does not fit in the line, a succession and the other fields of version 2 is listed in `succession.md`, 9.3.

The numbers in `limits` are not compared with `balance.gd`, and the record is not
judged by them.

### 8.3 Going on from it

- **In `creation`:** the creation rules are made again from the saved pack, limits and draft.
- **In `game`:** a game is made from the saved pack, wizard and limits, and given the saved state. **No step is run, no question asked anew, and nothing drawn.**
- The program's generator gets the saved seed and state (4.3).
- From then on nothing tells the game from one that was never closed: the same actions give the same results, ids, rolls and end.
- **For a version 2 file, saving it again at once would give the same file, byte for byte.** This is the simplest test that nothing was forgotten.

### 8.4 What the player is told

On the start screen, in place of "Continue":

| Result | Line |
|---|---|
| `incomplete` | "Your saved game cannot be opened: part of the file is missing." |
| `damaged` | "Your saved game cannot be opened: the file is damaged." |
| `wrong_version` | "Your saved game cannot be opened: it was made by a different version of the game." |
| `cannot_open` | "Your saved game cannot be opened: the computer did not let the game read the file. Another program may be using it." |

Then, for each: "The file has been left as it is: C:\...\saves\game.sav" with its real,
whole path, and "You can still start another game. This file is then kept under another
name."

- **Such a file is never deleted, repaired or written over.** It is only ever renamed, after the player agreed.
- The version numbers are not shown. A newer game can open the file if it is given its old name back.

## 9. The start screen

### 9.1 What it offers

The program opens on it. The heading is the pack's name, such as "Thousand Year
Ritual"; it is left out if the pack has mistakes. In the practice game the line of
`practice-pack.md`, section 8, stands under it.

| Saved game | From the top |
|---|---|
| none | "Make a new wizard", "Play the ready-made wizard" |
| `ready` | "Continue" with its line below it, then the same two |
| cannot be opened | the lines of 8.4, then the same two. There is no "Continue" |

The line under "Continue":

| Saved game | Line |
|---|---|
| creation in progress | "A wizard you are making. Question 5 of 17."; at the look over, "A wizard you are making. Every question is answered." |
| game in progress | "Ines Marlow. Prompts answered: 3 of 12." |
| finished game | "Ines Marlow. This game is over. Open it to read what you wrote." |

- The name is that of the wizard now playing, or of the last one. "The ready-made wizard." stands in its place only while a first wizard without a name is playing, or was the last. The limit comes from the saved pack; without one the line ends "Prompts answered: 3."
- "Question 5 of 17" is read from the creation rules, made from the saved draft: the open question's position. The save does not look into the draft for it.
- **The pack on disk has mistakes:** the two ways to start another game are left out, and the heading "The prompt pack has mistakes" with its list stands in their place. "Continue" still works, because the save has its own pack.
- **The pack has no creation data:** "Make a new wizard" is left out.

"Continue" opens the saved game as it is: at the open question, at "Roll", or at the
ending. It does not ask.

The screen is worked out when it opens. **When a button is pressed the folder is looked
at again.** If the saved game is no longer the same file, nothing is done but showing
the screen as it is now, with the line "The saved game has changed. This is how it is
now." A file that could not be read counts as the same for as long as it cannot be read.

### 9.2 Starting another game

With no saved game, it starts at once. Otherwise, for any saved game, finished and
unreadable ones too, the player is asked first:

> **Start another game?**
> *(one of the four sentences below)*
> The file is kept as old-game-1.sav in C:\...\saves. Nothing is deleted.
>
> [ Go back ]   [ Put it aside and start ]

In the practice game the line of `practice-pack.md`, section 8, comes first in this
question.

| Saved game | Sentence |
|---|---|
| creation in progress | "The wizard you are making will be put aside, and you can no longer go on with it from here." |
| game in progress | "Your game will be put aside, and you can no longer go on with it from here." |
| finished | "Your finished game will be put aside, and you can no longer read it from here." |
| cannot be opened | "The file that cannot be opened will be put aside." |

"Go back", which has the focus, changes nothing. "Put it aside and start" does 9.3 and
then starts the game that was chosen, whose first save follows at once (section 5).

### 9.3 Setting aside

1. The saved game must still be the file the player was asked about, by its SHA-256. One that could not be read must still be unreadable. Otherwise nothing is done, and the start screen is shown again as in 9.1.
2. If the saved game is `game.sav.new`, rename it to `game.sav` first. **Not if it cannot be read** (3.4, rule 1): it may be only the first part of a save, and the rename would replace a good `game.sav`. That counts as a refused rename, and nothing is moved.
3. The new name is `old-game-<n>.sav`, with the first `n` from 1 for which there is neither a file nor a folder of that name. **A name that is taken is passed over; nothing is ever replaced.** Look just before renaming, because Godot's rename would replace it. If the name differs from the one in the question, the player is not asked again.
4. Rename `game.sav` to it. The file's bytes are not touched. A `game.sav.new` that is not whole may stay; it is not a saved game.

If a rename in step 2 or 4 is refused, the old file is kept and no game is started yet.
This is the usual course after `cannot_open`: a file that another program keeps from
being read mostly cannot be renamed either. The player sees:

> **The old game could not be put aside.**
> Another program may be using the file. If you start another game now, it is not saved
> until the old file can be moved.
>
> [ Go back ]   [ Start without saving ]

In the practice game the line of `practice-pack.md`, section 8, comes first here too.

After "Start without saving" the new game begins, and **every save of it, the first
included, tries to put the old file aside before it writes**:

1. Find the saved game (3.4). If there is none any more, there is nothing to put aside.
2. Judge it by what the player was asked about:

| The player was asked about | The saved game now | Then |
|---|---|---|
| a file that could be read | cannot be read | the save ends with `save_failed` |
| | has another SHA-256 | the save ends with `save_changed`; nothing is moved |
| | is the same | go on |
| a file that **could not be read** | anything, **whether it can be read by now or not** | go on. The player has agreed to put it aside, and there is no SHA-256 to compare. That it can be read now is not a change |

3. Do steps 2 to 4 above. If a rename is refused, the save ends with `save_failed`.

Once it has worked, or there was nothing to put aside, it is **not done again** in this
game, even if the rest of that save fails: from then on the file in that place is this
game's own. Saving goes on as in section 6. The old file is never written over, so a new
game can always be started.

A game set aside is not offered anywhere. A person can bring it back while the game is
closed, by moving `game.sav` away and giving the old file that name.

### 9.4 "Start over" at the end

- "Start over" goes to the start screen. It writes nothing and asks nothing. The finished game is still the saved game, so "Continue" is first and leads back to the ending.
- Picking another game there asks as in 9.2. That is the only place where a finished game is put aside.
- The next game uses the pack and limits as they are on disk now, and the program's generator, not seeded again.
- **If the last save failed,** "Start over" first tries it once more. If that fails too, the player is asked, because the ending is nowhere but on the screen: "The end of this game is not saved. If you leave it now, you cannot read it again." with "Go back", which has the focus, and "Leave it".

## 10. Two copies at once

**The first copy to save keeps the file. The other never writes over it.** There is no
lock file, so nothing can be left locked after a crash.

- Before each save a copy looks whether the saved game is a file it knows (6.1, step 2). If another copy has saved, it is not: the save ends with `save_changed` and the player reads the line in section 7.
- Two copies that opened the same save both know it. The first one to act saves. The other is told at its own next action.
- If there is no saved game at all, for example because somebody deleted the file, a copy writes: nothing can be lost by it.
- On the start screen, 9.1 and 9.3 keep a copy from opening or putting aside a file that has changed since it was shown.
- One exception: a file that could not be read when the player put it aside is moved as soon as it can be, even if another copy has since gone on with it. Nothing is lost: it is all in `old-game-<n>.sav`, and the other copy is told with `save_changed`.
- Two saves within the same few milliseconds could still cross. One person at one keyboard cannot do that.

## 11. What the rules offer to callers

These live in `RefCounted` classes in `scripts/sim/`, with no scene. The builder may
choose the names and how to divide them; the behaviour is fixed.

| Action | Given | Gives |
|---|---|---|
| look at the folder | the folder | a result of 8.1; the path and SHA-256 of the saved game; for `ready` also the data |
| check bytes | the bytes, or nothing | a result of 8.1; for `ready` also the data |
| make bytes | the data | the file's bytes |
| save | the data | `{"error": ""}`, or `save_failed` or `save_changed`; also each step of 6.1 alone |
| set aside | the SHA-256 the player was asked about, or that the file could not be read | `{"error": "", "name": "old-game-1.sav"}`, or `save_changed` or `set_aside_failed` |
| start without saving | the same | nothing; every later save does the list in 9.3 first |
| take the state of a game, and make a game from it | 2.4 | the state as a copy; a game |
| the same for creation | the draft | `wizard-creation.md`, section 7 |

Everything handed out is a copy. Nothing here draws from the generator or reads the
clock, so no test needs a fixed time.

## 12. Test cases

All run headless, each in an empty folder of its own under `user://`, which the test
removes afterwards. "Real pack" is `assets/packs/ritual`. "One prompt" is a made-up
pack with one prompt that wraps and the steps given, played with the ready-made wizard
unless the case says otherwise.

- **Reload** means: save; drop every object; look at the folder with new ones; and go on with a new generator that had another seed.
- **All equal** means that before and after a reload these are the same, ints being ints: state, open request with its options in order, record, history, marker, used prompts, count, who can die of age, summary, pack, wizard, limits, generator seed and state, and the data for the screen; and that saving again gives the same bytes.
- **Byte by byte** means that every file in the folder has the bytes and name it had before.

### Every request

Reload with the request open: all equal. Then give the same legal answer to the loaded
game and to one that was never saved: the results and the states are equal too.

| # | Request | How to reach it |
|---|---|---|
| 1 | `choose_option` | one prompt: choice, 2 picks, `check_skill` or `lose_resource`; pick 1 and pay, so that 1 pick is left |
| 2 | `accept_optional` | one prompt: optional `check_skill` |
| 3 | `pay_cost` | one prompt: `check_skill` |
| 4 | `choose_trait` | one prompt: `kill_character` |
| 5 | `uncheck_after_completion` | one prompt: `check_skill`, `create_entry` Experiment; "Prove It Was Real" starts with two Experiments; pay with Draw a Warding Circle; write, and place it there |
| 6 | `create_trait` | one prompt: `gain_resource` |
| 7 | `create_character` | one prompt: `kill_character` hostile, so that `to_be_killed` is true |
| 8 | `choose_entry_kind` | one prompt without steps: the closing entry |
| 9 | `write_entry` | one prompt: `create_entry` Encounter |
| 10 | `give_up_container` | one prompt: `create_entry` Experiment; a wizard with five Relationships and no Project; write it. `no_room` is true and the entry is `pending` |
| 11 | `save_entry` | one prompt: `lose_container` Relationship; pick Family. The record still shows Family as it was |
| 12 | `drop_archived` | one prompt with five entries, each `lose_container` Project. In turns 1 to 4 give up the first Project listed, save its entry, and close with an Experiment in a new Project. In turn 5 give up and save again. The Archive holds four |
| 13 | `choose_entry` | one prompt: `move_entry` Experiment, active, up to 2; move `until_the_ink_moves` to "Prove It Was Real". One move is left, and that entry is not offered again |
| 14 | `place_entry` | case 9, then write. `new` is offered and the entry is `pending` |

### Between two actions

| # | Start | Action | Expected |
|---|---|---|---|
| 15 | real pack, before the first roll | reload | all equal; `ready_to_roll`; no roll |
| 16 | real pack, seed 1, after one finished prompt | reload; roll | all equal; the roll is 10, 5 |
| 17 | case 16 | declare Marcus dead of age; reload | he is dead of age; nothing else changed |
| 18 | one prompt: `lose_entry` Experiment; optional: choice of `move_entry` from the Archive or `regain_entry` Experiment. Lose one, say yes, pick the regaining, pick the entry | reload at `place_entry`; finish | all equal with three nested `lists`; the row is done and a closing entry follows |
| 19 | one prompt: `create_entry` Experiment; `gain_skill`; condition, a Project was completed: `gain_tradition`; "Prove It Was Real" starts with two Experiments and gets the third | reload at `create_trait` for the Skill; finish | a Tradition is asked for |
| 20 | one prompt: `kill_character`; `create_entry`; condition, a Magical Character was killed: `gain_resource`; kill Wren | reload at `write_entry`; finish | a Resource is asked for |
| 21 | the same, but Marcus is killed | the same | the condition is false |
| 22 | one prompt: `create_entry` Encounter; `gain_skill` | reload at `create_trait`; finish | no closing entry: the save knew that an entry was created |
| 23 | one prompt: `gain_skill` twice | gain one; reload; gain another | `skill_1`, then `skill_2` |
| 24 | a game with an Encounter in play, `encounter_1`, since lost | reload; write an Encounter | `encounter_2` |
| 25 | one prompt with two entries, the first used | reload; roll | the second entry |
| 26 | real pack, in the middle of a prompt | reload; read the data for the screen | the same roll lines, step marks with their reasons, and lines on what just happened, as worded by `scripts/ui/wording.gd` |

### Whole games

| # | Start | Action | Expected |
|---|---|---|---|
| 27 | real pack, seeds 1 to 10, legal answers chosen by a second generator | play twice with the same answers: once without saving, and once with a reload after **every** action | after each action the results are equal; the same rolls, ids, generator state, history, ending and final record |
| 28 | case 25 of `prompts-and-movement.md` | the same | the rolls in the table there |
| 29 | the wizard of `wizard-creation.md`, section 12, from the first question | reload after every action of creation, "Begin" and the game | ends like one that was never closed; the history begins with the four starting lines, with turn 0 |

### Creation

| # | Start | Action | Expected |
|---|---|---|---|
| 30 | a new creation with the real pack; each of the 17 questions open in turn, and the look over | reload each time | the draft, the open question, the list of questions and the wizard so far are equal; so are the seed and state |
| 31 | every question answered | open `skill_2`; reload | `skill_2` is open, filled with its answer |
| 32 | a starting entry accepted; then a Character renamed | reload | `reread_entries` is still true |
| 33 | `concept` open | send a refused answer (1,501 letters); look at the file | byte by byte the same as before |
| 34 | the look over | "Begin"; reload | `phase` is `game`, `draft` is `null`; prompt 1, count 0, the starting lines |
| 35 | a new creation, seed 1 | reload at question 3; finish; roll | 8, 1: as if never closed |

### Dice and numbers

| # | Start | Action | Expected |
|---|---|---|---|
| 36 | a generator with seed 1 and then state 9007199254740993, which no float can hold | reload; roll three times | the state is exactly that; the rolls are 1, 3; 6, 3; 7, 1. With 9007199254740992, which a float would give, the second roll is 10, 4 |
| 37 | states 9223372036854775807, -9223372036854775808, -1 and 0 | reload | exactly the same |
| 38 | any game | reload; look at every value in the data, at any depth | no float; `[5, 8].has(marker)` works as before |
| 39 | a file, whole, with a number changed to `1.5`, and one with `1e300` | open | `damaged` |

### Text

| # | Start | Action | Expected |
|---|---|---|---|
| 40 | every text the player can type, in creation and in play | use: `"Quote" 'single' “curly” \n \v [b]` (the backslashes typed), two spaces, a tab, a line break, an empty line, a carriage return, "é", "e" with U+0301, "ß", "日本", a face emoji and a family emoji of five code points; reload | the same code points everywhere: draft, wizard, record, history and request |
| 41 | `write_entry` open | a text with U+000B in the middle, and a typed `\v`; reload | the same; the file is JSON that Godot's parser takes |
| 42 | the same | "  A line.  "; reload | "A line.", as accepted |
| 43 | the same | type in a form and do not send; reload | the request is open and the typed text is nowhere in the file |

### Stopped while saving

Before each, `game.sav` holds save 1 and the game has gone on to save 2. After each,
open the folder with new objects; then do one more action and save.

| # | Files made | Opens | After the next save |
|---|---|---|---|
| 44 | only `game.sav` | 1 | one file, `game.sav`, with the new state |
| 45 | `game.sav.new` empty | 1 | the same |
| 46 | `game.sav.new` with the first half of save 2; then all but its last byte; then only half of its header | 1 | the same |
| 47 | `game.sav.new` with all of save 2 | 2 | the same |
| 48 | the same, and no `game.sav` | 2 | the same |
| 49 | `game.sav` with save 2, no other | 2 | the same |
| 50 | no `game.sav`; `game.sav.new` empty, or half of a first save | no saved game, and no message | the same |
| 51 | the real steps of 6.1, called one by one and stopped after each | 1 up to step 4, then 2 | the same |
| 52 | case 47 and 48 | opening alone, without a save, changes nothing: byte by byte | |

### Files that cannot be opened

Each file is `game.sav`. Open it; the result is as given; there is no "Continue";
the message of 8.4 is shown. Then start another game: `old-game-1.sav` has the old bytes,
**byte by byte**, and the new game is saved and can be continued.

| # | File | Result |
|---|---|---|
| 53 | empty | `incomplete` |
| 54 | a real save cut off: after 4 bytes; in the header; just after the header; in the middle; before the last byte | `incomplete` each time |
| 55 | a real save with one letter in the middle changed | `damaged` |
| 56 | a real save with one byte added at the end | `damaged` |
| 57 | `hello`; a picture's bytes; `{}` | `damaged` |
| 58 | version 3, with a right length and checksum, and data of `{"new": true}` | `wrong_version` |
| 59 | version 3, cut off after its header | `wrong_version` |
| 60 | a right header over data that is `[]`; not JSON; not UTF-8 | `damaged` |
| 61 | a right header over real data changed one way at a time: `game` left out; an extra field; `count` as text; `state` `"asleep"`; a `marker` of 99; an unknown id in `archive`; `request` `{}` while `answering`; `random.state` `"x"`; `draft` and `game` both given; a draft that `wizard-creation.md` refuses | `damaged` each time, no error in the log |
| 62 | nothing is given to the check, as for a file that cannot be read | `cannot_open` |
| 63 | version 3, whole, as `game.sav.new` beside a good `game.sav` | `wrong_version`: a newer game wrote it last. Byte by byte |

### Failing to save

| # | Start | Action | Expected |
|---|---|---|---|
| 64 | a saved game; then a folder named `game.sav.new` is made | answer; answer again | `save_failed` twice; both answers stand; `game.sav` is unchanged and opens at the state before them |
| 65 | case 64 | remove that folder; one more action | the save works, and holds all three actions |
| 66 | a new game whose folder's path runs through a file | roll, answer | `save_failed` each time; the game goes on |
| 67 | a saved game; renaming is made to refuse | answer; open the folder | `save_failed`; `game.sav.new` is whole and opens with that answer |
| 68 | case 67 | renaming works again; answer | saved; only `game.sav` is left |
| 69 | case 67, still refusing | answer once more; open the folder | `game.sav.new` still holds the answer of case 67: it was not emptied |
| 70 | a game whose last answers all failed to save | end the game; "Start over" | the question of 9.4; "Go back" shows the ending again |

### The end

| # | Start | Action | Expected |
|---|---|---|---|
| 71 | a game ended by each reason: `unpaid_cost`, also in a choice; `last_relationship_lost` with an entry `pending`; `prompt_limit`; `no_entries_left`; `prompt_death`; `no_slot_to_lose` | reload | all equal, the whole summary included; rolling and answering give `game_over` |
| 72 | case 71 | read the start screen | "This game is over. Open it to read what you wrote."; "Continue" leads to the ending |
| 73 | case 71 | "Start over" | the start screen; byte by byte |

### Changed packs and numbers

| # | Start | Action | Expected |
|---|---|---|---|
| 74 | a copy of the real pack under `user://`; a game saved before its first roll. Then the text and steps of 1a are changed, and prompt 8 is removed | reload; roll 1, 1; finish the prompt; roll 8, 1 | the old text and steps of 1a; prompt 8 is still there |
| 75 | the same pack | start another game; roll 1, 1 | the new text and steps |
| 76 | the same, with a mistake put into `prompts.json` | read the start screen; "Continue" | "Continue" is there and works; the mistakes are listed in place of the other two |
| 77 | a creation in progress; then the number of Skills in `creation.json` is changed | reload | still 17 questions |
| 78 | a save made with `limits` that differ from `balance.gd`: 6 slots (and `slots` 6, since the line began with them), texts up to 600 letters, a d10 with 4 sides | play on | a sixth container is allowed; 600 letters are accepted, 601 are not; no d10 is above 4; saving keeps these limits |

### Starting another game

| # | Start | Action | Expected |
|---|---|---|---|
| 79 | no saved game | read the start screen; start the ready-made wizard; reload | two choices, no "Continue"; no question is asked; `game.sav` is there before the first roll |
| 80 | a game in progress | press "Play the ready-made wizard", then "Go back" | the question of 9.2; byte by byte |
| 81 | the same | the same, then "Put it aside and start" | `old-game-1.sav` has the old bytes; `game.sav` is the new game |
| 82 | `old-game-1.sav` and a folder `old-game-2.sav` exist | put a game aside | it becomes `old-game-3.sav`; the other two are unchanged |
| 83 | `old-game-2.sav` exists | put a game aside | `old-game-1.sav` |
| 84 | the saved game is a whole `game.sav.new`, beside an older `game.sav` | put it aside | `old-game-1.sav` has the newer bytes; no part of it is left under the other names |
| 85 | renaming is made to refuse | put a game aside; "Go back" | the message of 9.3; byte by byte |
| 86 | the same | "Start without saving"; act twice; then renaming works; act again | `save_failed` three times, the start included, with the old file unchanged; then the old file is `old-game-1.sav` and the new game is saved |
| 87 | case 81 | move `game.sav` away and rename `old-game-1.sav` to `game.sav` | the old game opens as it was |
| 88 | each kind of saved game: creation at question 5; at the look over; in progress; finished; ready-made; a pack without a limit | read the start screen | the lines of 9.1 |
| 89 | a pack without `creation.json` | read the start screen | no "Make a new wizard" |

### Two copies

Two sets of objects, A and B, on one folder.

| # | Start | Action | Expected |
|---|---|---|---|
| 90 | both continue the same save | A answers; B answers; B answers again | A saves; B gets `save_changed` twice; the file is A's, byte by byte, and B's game still goes on |
| 91 | both show the start screen with no saved game | A starts a game; B presses the same button | B starts nothing and shows the start screen as it is now, with "Continue" |
| 92 | both show the start screen with one | A continues it and answers; B presses "Continue" | the same |
| 93 | B shows the question of 9.2 | A answers in that game; B presses "Put it aside and start" | nothing is moved; B shows the start screen as it is now |
| 94 | A plays; the file is deleted | A answers | saved again |

### Files that are held, and saves that fail late

Reading, writing and renaming are made to refuse as in section 7.

| # | Start | Action | Expected |
|---|---|---|---|
| 97 | a saved game; the reading back in step 6 refuses once | answer; open the folder with new objects; answer again in the first game | `save_failed`; the folder opens with the first answer; then **saved, not `save_changed`**: only `game.sav`, with both answers |
| 98 | no saved game; the same refusal | start a game; roll | `save_failed`, with a whole `game.sav.new`; then saved, only `game.sav` |
| 99 | a saved game; step 5 writes everything and reports an error, once | answer; answer again | as case 97 |
| 100 | a saved game; from step 6 on, all reading refuses | answer twice; reading works again; answer | `save_failed` twice; then saved, with every answer |
| 101 | A and B continue the same save; renaming refuses for B only | B answers; A answers; renaming works; B answers | B: `save_failed`, with a whole `game.sav.new`. A: `save_changed`, since that file is not A's. B: saved |
| 102 | a saved game; the rename in step 7 takes `game.sav` away and then refuses, once | answer; open the folder; answer again | `save_failed`; the folder opens with that answer; then saved, only `game.sav` |
| 103 | `game.sav` is a good save; reading and renaming it refuse | look; "Play the ready-made wizard", "Put it aside and start"; "Start without saving"; roll | `cannot_open`; the message of 9.3; `save_failed` for the start and the roll; the old file byte by byte |
| 104 | case 103 | reading and renaming work again; answer | **saved, not `save_changed`**: `old-game-1.sav` has the old bytes, `game.sav` the new game |
| 105 | case 103 | reading works again, renaming does not; answer; renaming works; answer | `save_failed`; then as case 104 |
| 106 | `game.sav` cannot be read; the question of 9.2 is shown | it can be read again; "Put it aside and start" | nothing is moved; the start screen as it is now, with "Continue" |
| 107 | a good `game.sav`, and a `game.sav.new` that cannot be read | look; start another game; "Put it aside and start" | `cannot_open`, with the path of `game.sav.new`; the message of 9.3; byte by byte |
| 108 | case 107, "Start without saving" | reading works again, and `game.sav.new` is half a save; act | `old-game-1.sav` has the bytes of the good `game.sav`; the new game is saved |
| 109 | the same | the same, but `game.sav.new` is whole | `old-game-1.sav` has the bytes of `game.sav.new`; the new game is saved |
| 110 | only a `game.sav.new` that cannot be read | look | `cannot_open`, not `no_save` |
| 111 | only a `game.sav.new`, of full length with one letter changed | look; start another game | `damaged`; `old-game-1.sav` has its bytes |
| 112 | no saved game; step 5 writes one letter wrong, once | start a game; roll | `save_failed`; then saved: its own bad file is not in the way |
| 113 | case 86 before renaming works; a folder named `game.sav.new` is made | renaming works; act; remove the folder; act | the first act puts the old file aside and gives `save_failed`; the second saves. There is no `old-game-2.sav` |
| 114 | case 86 before renaming works | the old file is changed; renaming works; act twice | `save_changed` twice; the old file is not moved |
| 115 | the same | the old file is taken away; act | saved; there is no `old-game-1.sav` |

### The owner's own save

| # | Start | Action | Expected |
|---|---|---|---|
| 95 | whatever is in `user://saves` and in `user://practice-saves` | run the whole test suite; compare | byte by byte; if a folder was not there, it still is not |
| 96 | the scripts in `scripts/sim/` | search them | `user://` is not in them |

### Successions, and files of version 1

Cases 77 to 98 and 111 of `succession.md`, section 13, belong here too: a reload at
every question of a succession, whole lines, and version 1 files. They have no numbers
of their own here.

## 13. Checks for a person

These wait for the screens. Use a Windows desktop build or run the project.

1. Make a wizard, answer two prompts, and close the window in the middle of a third, with a question open. Start the game again. "Continue" is first, and it leads to the same question. The roll, the marks on the steps, the lines on what just happened and the record sheet look as they did.
2. Do the same with half a sentence typed. The sentence is gone, and nothing else is.
3. Close the window during creation, after going back to an earlier question. You come back to it.
4. End the program from the Task Manager in the middle of a prompt. "Continue" still works.
5. Restart the computer between two prompts. "Continue" still works.
6. Finish a game, close the window and start again. The ending and everything you wrote are there.
7. Put a game aside. The question makes plain what happens to it, and the file is where it says.
8. Open `game.sav` in an editor, change a word and save it. The message is plain and does not alarm, and another game can be started.
9. Open the game in two windows, and play in both. The line in the second one is noticed and tells you what to do.
10. Hold `game.sav` open in a program that locks it, and start the game. The message says that another program may be using the file. Start another game without saving, close the other program, and answer once more: the line about saving goes away, and the old game is in the folder under its new name.
11. Saving is never felt: no pause after an answer.

## 14. Where each rule is covered

| Stage 2 acceptance in `hub/roadmap.md` | Cases |
|---|---|
| the start screen offers a new wizard and the ready-made one, and "Continue" first | 72, 76, 79, 88, 89 |
| a save and load at every kind of question, in creation and in play | 1 to 14, 30 to 32 |
| saved and loaded after every action, it ends the same, dice included; closing cannot change a roll | 16, 27 to 29, 35 to 37 |
| text comes back exactly as typed | 40 to 42 |
| a stop while saving: the last complete save still opens | 44 to 52, 97 to 99, 102 |
| damaged, or from another version: a plain message, never deleted or overwritten, and a new game can be started | 53 to 63, 85, 86, 103 to 111 |
| if saving fails the player is told and can go on | 64 to 70, 97 to 105, 112 to 115 |
| a finished game reopens on its ending | 71 to 73 |
| close the window in the middle of a third prompt and carry on | 26; check 1 |

| Rule in `hub/roadmap.md`, Stage 2 | Section | Cases |
|---|---|---|
| automatic, after every roll and accepted answer; typed text is not saved | 5 | 27, 33, 43 |
| one game at a time; asks first; set aside, not deleted | 9 | 79 to 87, 103 to 115 |
| a save keeps its own copy of the pack | 2.1 | 74 to 77 |

## 15. Changes needed in other specs

This order changes none of them. A later order makes these changes, together with those
in `wizard-creation.md`, section 16.

### `prompts-and-movement.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `save-and-resume.md`: the save file, and what is offered after the end |
| 1, item 5 | "The player can start over" becomes "The game is saved after every action (`save-and-resume.md`), and the player can start another" |
| 2, constants | Add: a game uses the values it began with, which its save keeps |
| 3, first bullet | Add: opening a save sets the seed and then the state of the generator that was passed in; nothing else does |
| 7.1, table | `game_over`: "read the summary; start over" becomes "read the summary". Starting another game is not an action of the finished game |
| 7.2, after "Between two actions" | Add: the whole state between two actions can be handed out as plain data, and a game made again from it goes on exactly the same. The fields are in `save-and-resume.md`, 2.4 |
| 10.3, error table | `game_over`: "any action but starting over or reading, once the game has ended" becomes "any action but reading, once the game has ended" |
| 11.4 | The heading "Starting over" becomes "Another game". Add: the player gets there from the start screen, and the finished game's file is set aside first |
| 13 | Add cases 1 to 28 of this spec, or refer to them. The heading "Starting over" becomes "Another game", and "start over" in cases 72 and 73 becomes "make a new game from the same pack and wizard" |
| 14, last row | "start over" becomes "start another" |
| 15, question 10 | "The interface may still discard a game and make a new one" becomes "Another game can be started from the start screen, which sets the old one aside" |
| 15, question 11 | Add: closing the program and opening it again undoes nothing |

### `play-screen.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `save-and-resume.md` |
| 1, bullets | Add: after every accepted action the state is saved before it is shown. The generator is still made once; "Continue" sets its seed and state |
| 1, table | "The loaded pack" becomes "the pack of this game, from its save". Limits come from the game's own copy, not from `balance.gd`. Add a row: the save, for the last roll, the events of this visit and those of the last action |
| 3, first paragraph | "The game opens straight on this screen, with a new game in `ready_to_roll`. There is no title screen or menu." becomes: the program opens on the start screen (`save-and-resume.md`, section 9), and this screen follows |
| 3, table, request area | "This version does not save. Closing the window ends the game." becomes "The game saves by itself after every answer and roll. You can close the window at any time." It is left out while a save has failed |
| 3, "If the pack does not load" | "In place of the whole screen" becomes: in place of the two ways to start another game; "Continue" stays |
| new section | The start screen: layout, node names and keyboard, with the wording of sections 8.4 and 9 of this spec |
| 5 and 6 | Add: after "Continue" the roll area, the marks and the lines on what just happened are made from the saved data, and look as before |
| 6 | Add the line of section 7 of this spec, in a place of its own that is seen in creation, in play and at the end |
| 7.3.1 | "From the limit in `balance.gd`" becomes "from the game's own limits" |
| 8, last paragraph | Take "starting over" out of the list of things that ask nothing. Closing the window stays in it, because everything accepted is saved. Add: putting a game aside is confirmed on the start screen |
| 9, "Start over" | It goes to the start screen and writes nothing (9.4 of this spec). "Makes a new game from the same pack with the same generator" and "offered only here" go |
| 13.1 | The save folder is a third thing a test gives the scene before it enters the tree, and **every test must give one**. The program opens on the start screen, so tests need a way straight to a new game |
| 13.2 | The start of every case goes through the start screen or that way. Case 1: the text of section 3. Cases 36 and 37: `StartOverButton` leads to the start screen, and the next game starts from there. Case 38: "Continue" is there if there is a save. Add cases 26, 43, 70, 72, 73, 76, 79 to 81 and 88 to 93 of this spec with the real controls |
| 13.3 | Check 13: "Start over" leads to the start screen. Add the checks in section 13 of this spec |
| 14 | Take out "saving" and "a menu" |
| 15, question 4 | Settled: accepted answers are saved, and closing the window is not confirmed |

### `prompt-pack-format.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `save-and-resume.md` |
| 1, second bullet | "The owner changes a prompt by editing `prompts.json` and starting the game again": add "and starting a new game. A game already saved keeps the pack it began with" |
| 1, third bullet | "A pack with a mistake in it does not start": add "A game already saved can still be continued" |
| 3, last paragraph | Add: a game keeps the limits it began with |
| 9.1 | Add: the loaded pack is saved whole with each game. It holds only objects, lists, text, whole numbers, true, false and `null`, so it comes back from JSON the same once its numbers are ints again. A new field or step kind raises the save's version |
| 11.4 | Case 52: "load it; new game" stands. Refer to cases 74 to 77 of this spec for games already begun |

### `traits-and-costs.md`

| Section | Change |
|---|---|
| 2.2 | Add: the last number given out for each kind is part of the saved state |
| 2.3 | Add: a game uses the limits it began with (`save-and-resume.md`, 2.3) |
| 8 | Add an action: hand out the whole state as plain data, and be made again from it (`save-and-resume.md`, 2.6) |

### `projects-relationships-archive.md`

| Section | Change |
|---|---|
| 2 | Add: a game uses the limits it began with (`save-and-resume.md`, 2.3). This includes `COMPLETION_UNCHECKS` |
| 11 | Add an action: hand out the whole state as plain data, the open question and a container half given up included, and be made again from it (`save-and-resume.md`, 2.7) |

### Outside the specs

These also say now that the game does not save, or depend on it:

| File | Change |
|---|---|
| `README.md`, "What you can play now" | "Games can't be saved yet." goes when saving works on the screen |
| `scripts/ui/play_screen.gd` | the constant `NOT_SAVED` and its use |
| `tests/test_play_screen.gd` | the check of that line; and a save folder for every test that makes the scene |

### `wizard-creation.md`

| Section | Change |
|---|---|
| 10, introduction | "Filled in from the pack, the answers and `balance.gd`" becomes "filled in from the pack, the answers and the limits this creation was made with (`save-and-resume.md`, 2.3)" |

## 16. Open questions

Each has a default, used above, so building can go on.

1. **Does a changed number in `balance.gd` reach a game already begun?** Default: no, as with prompts. To feel a new number, start a new game. The other choice needs a rule for each limit that is lowered while a game is above it.
2. **Can the player edit the save by hand?** Default: no. The checksum refuses it, which is also what finds damage. The text in it can be read.
3. **A power cut in the very moment of saving.** Default: not fully covered, because Godot cannot force the disk to write. Keeping one earlier save beside the current one would cover most of it.
4. **Is opening an earlier question in creation saved?** Default: yes. The roadmap names only answers, but the player should find the same question.
5. **What "Start over" does.** Default: it leads to the start screen, so that there is one place that asks and sets aside.
6. **Names of games set aside.** Default: numbers. A date would say more, but needs a clock in the rules.
7. **Getting an old game back.** Default: by renaming the file by hand. A list of old games would be save slots, which this stage leaves out.
8. **Does leaving an unfinished or finished game, or an unreadable file, always ask?** Default: yes, even a creation with no answer yet, so that there is one rule.
9. **Closing the window while the last save has failed.** Default: not confirmed; the line on the screen has said what will be lost.
10. **A way back to the start screen in the middle of a game.** Default: none. Closing the window loses nothing.
11. **Which copy wins when two are open.** Default: the first to save. The other is told, and what it does is not kept.
12. **A file that could not be read when it was put aside, and can be read later.** Default: it is still put aside, as the player agreed, and not offered again. It keeps all its text, and question 7 says how to get it back.
