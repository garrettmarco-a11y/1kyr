# Spec: the practice pack

Stage 3. Covers a small pack for trying succession: every file of it, the order of
events in it, the launch option that opens it, its own save folder, and how the player
can tell it from the real game. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `succession.md`: the rules of succession, the step `die`, the fields and Ritual values of `succession.json`, the line of wizards, what a save holds about them, and what the player is told.
- `prompt-pack-format.md`: the files of a pack, loading and its errors.
- `prompts-and-movement.md`: rolls, visits, the order of steps, the count, the end.
- `save-and-resume.md`: the save files, when they are written, setting a game aside.
- `play-screen.md`: layout, node names and keyboard.

Words used below:

- **Succession:** everything from a death with a living Heir to the next ordinary action. **Line:** all the wizards of one game, in order.
- The **practice game** is the program started with the launch option of section 6. The **real game** is the program started without it.
- A **prompt entry** is what one visit to a prompt shows. An **entry** is an Experiment or an Encounter.

## 1. What the player sees and does

1. The owner starts the program with `--practice`. The start screen is headed "Practice Game (not your real game)" and says that it has its own save.
2. "Play the ready-made wizard" begins a game of five prompt entries, always in the same order whatever the dice say:

| Roll | What happens |
|---|---|
| 1 | an ordinary prompt entry for the first wizard |
| 2 | the first wizard dies; first succession; the new wizard carries out two more steps |
| 3 | a Magical Character is created, who may be made the Heir |
| 4 | the second wizard dies; second succession, or the line ends if nobody is the Heir |
| 5 | an ordinary prompt entry for the third wizard; then the game ends |

3. It saves by itself, can be closed at any moment, and goes on with "Continue", like the real game.
4. Started without the option, the program is the real game, with its save as it was.

## 2. The pack

The folder is `assets/packs/practice/`. It holds four files:

| File | Is |
|---|---|
| `pack.json` | 2.1 |
| `prompts.json` | 2.2 |
| `wizard.json` | 2.3 |
| `succession.json` | a copy of `assets/packs/ritual/succession.json`, byte for byte. Its content is in `succession.md` and not repeated here |

There is **no `creation.json`**, so the start screen has no "Make a new wizard". The pack
needs a wizard who holds two Traditions and has two Projects. Creation gives one
Tradition, and may give no Project.

All text in 2.1 to 2.3 is made up for this pack. None of it comes from the Ritual prompts
or from *Thousand Year Old Vampire*.

### 2.1 `pack.json`

```json
{
  "name": "Practice Game (not your real game)",
  "wraps": true,
  "prompt_limit": 5
}
```

### 2.2 `prompts.json`

One prompt with five entries. Below, 1a to 1e are its first to fifth entry.

```json
{
  "prompts": [
    {
      "number": 1,
      "entries": [
        {
          "text": "This is practice: an ordinary prompt to warm up. A storm is coming, though the sea is far away. Who knocks at your door? Write an Encounter. Then pay for the night with a Skill to check or a Resource to lose. The next roll brings your death.",
          "steps": [
            {"kind": "create_entry", "entry_kind": "encounter"},
            {
              "kind": "choice",
              "pick": 1,
              "options": [
                [{"kind": "check_skill"}],
                [{"kind": "lose_resource"}]
              ]
            }
          ]
        },
        {
          "text": "This is practice: the first death. The lamp goes out, and you with it. You die. Your Heir takes over, then carries out the rest: gain a Resource, then check a Skill.",
          "steps": [
            {"kind": "die"},
            {"kind": "gain_resource"},
            {"kind": "check_skill"}
          ]
        },
        {
          "text": "This is practice: finding an Heir. Somebody who knows magic asks to be your pupil. Create a Magical Character, then write an Encounter with them. You die again on the next roll. If you do not make this Character your Heir, the line ends there.",
          "steps": [
            {"kind": "create_character", "type": "magical"},
            {"kind": "create_entry", "entry_kind": "encounter"}
          ]
        },
        {
          "text": "This is practice: the second death. The lamp goes out again. You die. If you have an Heir, they take over. If you have none, the line ends here.",
          "steps": [
            {"kind": "die"}
          ]
        },
        {
          "text": "This is practice: an ordinary prompt for the third wizard, and the last one of this game. What do you do differently from the two before you? Write an Experiment or an Encounter, then check a Skill.",
          "steps": [
            {"kind": "create_entry"},
            {"kind": "check_skill"}
          ]
        }
      ]
    }
  ]
}
```

### 2.3 `wizard.json`

```json
{
  "concept": "a practice wizard, made up for trying succession. They keep a lighthouse a long way from any sea, and they die on the second roll.",
  "characters": [
    {"id": "tam", "name": "Tam", "description": "a neighbour", "type": "mundane", "disposition": "friendly"},
    {"id": "odile", "name": "Odile", "description": "an inspector of lighthouses", "type": "mundane", "disposition": "neutral"},
    {"id": "bram", "name": "Bram", "description": "a pupil", "type": "magical", "disposition": "friendly", "is_heir": true}
  ],
  "skills": [
    {"id": "trim_a_wick", "name": "Trim a Wick", "type": "mundane"},
    {"id": "fill_in_forms", "name": "Fill In Forms", "type": "mundane"},
    {"id": "call_a_fog", "name": "Call a Fog", "type": "magical"}
  ],
  "resources": [
    {"id": "lamp_room", "name": "The Lamp Room", "type": "mundane", "stationary": true},
    {"id": "good_oil", "name": "A Tin of Good Oil", "type": "mundane"},
    {"id": "patient_lens", "name": "A Lens That Remembers Ships", "type": "magical"}
  ],
  "traditions": [
    {"id": "lamp_lore", "name": "Lamp Lore", "linked_id": "patient_lens"},
    {"id": "fog_speech", "name": "Fog Speech", "linked_id": "call_a_fog"}
  ],
  "relationships": [
    {
      "id": "the_village",
      "name": "The Village",
      "entries": [
        {"id": "tam_brings_bread", "text": "Tam brings bread and asks what the lamp is for; I say it is for the bread."}
      ]
    },
    {
      "id": "the_lighthouse_board",
      "name": "The Lighthouse Board",
      "entries": [
        {"id": "odile_counts_the_stairs", "text": "Odile counts the stairs twice; I do not mention the extra one."}
      ]
    }
  ],
  "projects": [
    {
      "id": "guide_a_ship_inland",
      "name": "Guide a Ship Inland",
      "entries": [
        {"id": "a_mast_in_the_wheat", "text": "I turn the lens toward the fields; for one minute there is a mast in the wheat."}
      ]
    },
    {
      "id": "teach_the_fog_manners",
      "name": "Teach the Fog Manners",
      "entries": [
        {"id": "the_fog_wipes_its_feet", "text": "Bram and I call the fog indoors; it leaves wet prints and wipes its feet."}
      ]
    }
  ]
}
```

- Four of the five slots are used. Each Project holds one Experiment.
- The wizard has no name, so the line begins with "the first wizard".

## 3. The order of events

### 3.1 No roll can upset it

The pack has one prompt and wraps. By `prompts-and-movement.md`, section 4, for every one
of the 60 pairs of d10 and d6:

1. The marker starts on prompt 1, the only place it can ever be.
2. The move is from -5 to 9. A target below 1 becomes 1. A target of 2 or more becomes ((target - 1) mod 1) + 1 = 1. A move of 0 stays on 1. So **every roll lands on prompt 1**.
3. Each visit shows the next entry. So the five rolls show 1a, 1b, 1c, 1d and 1e, in that order.

**The prompt limit does not come first.** The count goes up once for each prompt entry
that is finished, and so is 5 only when 1e is finished. The game then ends with
`prompt_limit`. A sixth roll, which would find no entry, cannot be made.

### 3.2 No answer can upset it, but one

| What could end the game or the order early | Why it cannot |
|---|---|
| a cost in 1a that cannot be paid | it is the only cost before the first death. The wizard has three unchecked Skills, three Resources and two unchecked Traditions, and nothing before it takes any |
| the first Heir is dead or replaced | no step kills or creates a Character before 1b, and Bram is Magical, so they cannot be declared dead of age |
| `check_skill` in 1b or in 1e | the wizard who pays it got three new, unchecked Skills in the succession just before |
| the last Relationship is given up | that needs a new entry with no room, and there always is room (below) |
| the line runs out of slots | it begins with five, and two successions take two at most |
| **nobody is the Heir at the second death** | **it can happen**, if the player chose so in 1c. See section 5 |

**Room for every new entry.** The most active containers at each point:

| Point | Active, at most | Slots | A new entry |
|---|---|---|---|
| 1a | 4 before it | 5 | fits anywhere |
| after the first succession | 4: two Relationships, two Projects | 5 | |
| 1c | 4 before it | 5 | fits anywhere |
| after the second succession | 4: two Relationships, two Projects | 4 or 5 | |
| 1e | 4 before it | 4 or 5 | every Relationship holds at most two Encounters, and every active Project has space. Without a Project at most two containers are active |

So the player is never asked to give anything up, in a succession either.

### 3.3 What each question of the successions offers

| Question | First succession | Second succession |
|---|---|---|
| three Skills | always | always |
| two Encounters | always, in one new Relationship or two | the same |
| which Project to keep | always; two Projects with one Experiment each | always. Two Projects, if the first new Experiment began a Project; otherwise one, with two Experiments |
| one Experiment | always. It cannot complete a Project: the kept one then holds two | always. It completes the kept Project if that held two and the player puts it there |
| the price | **a Tradition**: two are held | **a slot**: one is held, so five become four. Nothing, if the Experiment completed a Project |

- **The first succession always costs a Tradition**, whatever the player chooses. Both are held, checked or not, since no step loses one.
- **The second costs a slot, unless the player completes a Project in it.** That takes two choices: put the first succession's Experiment in the kept Project, and put the second's there too. Then neither a Tradition nor a slot is lost, and if the Tradition that is left is checked the player may uncheck it.
- To see both prices for certain, start a **new** Project with the Experiment of the first succession.
- **Not shown by this pack:** a death by an unpaid cost, too few slots, and a line that ends for want of a slot. The tests of `succession.md` cover them.

## 4. Starting wizards

Only the ready-made wizard of 2.3. A start with "Play the ready-made wizard" always gives
the same record.

## 5. If the player makes nobody the Heir

- In 1c the player may leave the new Character as they are. Nothing stops them: this is a way to see the line end.
- **They are told beforehand,** by the text of 1c: "You die again on the next roll. If you do not make this Character your Heir, the line ends there." `succession.md` adds its own line at the tick box.
- In 1d the wizard then dies with no living Heir. The game ends with the reason `prompt_death`. The count is 3, the line has two wizards, and 1e is never shown.
- To try again, "Start over" and then "Play the ready-made wizard" begin a new practice game.

## 6. The launch option

### 6.1 Its form

The option is **`--practice`**, in lower case, after a `--` that stands alone. Godot
gives everything after that `--` to the game.

**On the command line, on Windows:**

```
Godot_v4.8-stable_win64.exe --path C:\path\to\1kyr -- --practice
```

A desktop build: `"Thousand Year Ritual.exe" -- --practice`, which can also be the target
of a shortcut.

**In the editor:**

1. Menu "Debug", then "Customize Run Instances...".
2. Tick "Enable Multiple Instances", and set the number of instances to 1.
3. In the row of that instance tick "Override Main Run Args", and type `-- --practice` under "Launch Arguments".
4. Press F5. To play the real game again, untick "Enable Multiple Instances".

Godot keeps this in the folder `.godot/`, which is not committed. The field "Main Run
Args" in the same window works too, but it is written to `project.godot`. **It must not be
committed**, or everybody's F5 would open the practice game.

### 6.2 What is read

The **given options** are everything in `OS.get_cmdline_user_args()`, and also
`--practice` if it is in `OS.get_cmdline_args()`, for somebody who forgot the `--`.

| Given options | Opens |
|---|---|
| none | the real game |
| `--practice` | the practice game |
| `--practice`, twice or more | the practice game, as if once |
| anything else after the `--`: `--pratice`, `--Practice`, `practice`, `--practice=1`; also together with a right `--practice` | **nothing** (6.3) |

- A misspelt option opens nothing, because the owner meant to practise and would otherwise be playing the real game.
- **A misspelt option without the `--`** is not noticed, and the real game opens. The game cannot refuse what stands there: the editor itself puts words there, such as `--scene`. The start screen shows which game it is (section 8).
- The options are read once, when the program starts, and only by the scene that the program was started with. The test runner and scenes made by tests never read them.
- **Without an option nothing about the game changes:** the same pack, save folder, screens and texts as before this order.

### 6.3 An option that is not known

The window shows only these two lines, in a text named `UnknownOption`, wrapped:

> The option "--pratice" is not known, so nothing was opened. No save was read or changed.
> For the practice game, start with: -- --practice. For your real game, start with no option.

The first option that is not known is named, as typed. No pack is loaded and no save
folder is read or made. There are no buttons. The player closes the window.

## 7. The save folder

| | Pack | Save folder | On Windows |
|---|---|---|---|
| real game | `res://assets/packs/ritual` | `user://saves` | `%APPDATA%\Godot\app_userdata\Thousand Year Ritual\saves` |
| practice game | `res://assets/packs/practice` | `user://practice-saves` | `%APPDATA%\Godot\app_userdata\Thousand Year Ritual\practice-saves` |

- The two folders stand side by side; neither is inside the other. The option chooses the pack and the folder **together**. There is no way to choose only one.
- The save rules get the folder as a parameter and use no other place (`save-and-resume.md`, 3.1). So `game.sav`, `game.sav.new` and every `old-game-<n>.sav` of the practice game are in `practice-saves`, and those of the real game in `saves`.
- **The practice game never opens, lists, writes or renames anything in `saves`, and the real game nothing in `practice-saves`.** Neither checks whether the other folder is there.
- The folder is made by the first save, as usual. Opening the start screen makes nothing.
- One practice game at a time. Starting another asks and sets the old one aside, inside `practice-saves`.
- Both games may be open at once, each in its window. They share no file.
- While the practice game is closed its folder may be deleted by hand. Nothing else depends on it.
- A practice save keeps its own copy of the practice pack, like any save.

## 8. Telling practice from the real game

| Where | The practice game shows | The real game |
|---|---|---|
| start screen, `StartHeading` | "Practice Game (not your real game)" | "Thousand Year Ritual" |
| start screen, `PracticeLine` | the line below | not there |
| `TopBar`, in play and at the end | "Practice Game (not your real game)" | "Thousand Year Ritual" |
| the text of every prompt entry | begins "This is practice:" | |
| before the first roll | the concept, which begins "a practice wizard" | |
| the questions about setting a game aside | `PracticeLine`, and the path with `practice-saves` | the path with `saves` |

`PracticeLine`:

> This is the practice game. It has its own save and never touches your real game. To play your real game, close this window and start again without --practice.

- It stands right under `StartHeading`. If the pack has mistakes there is no heading, and `PracticeLine` is first.
- It is also the first line in "Start another game?" and "The old game could not be put aside.", because these speak of "your game".
- It comes from the launch option and not from the pack, so it is right even when the pack does not load. The heading and the top bar are the pack's `name`, with no new code.
- It is a text and takes no focus. Focus, Tab and keys stay as they are.
- Everything else, "Play the ready-made wizard" and "Continue" included, reads as in the real game.

## 9. What a test gives the scene

The main scene has two new properties, set before it enters the tree:

| Property | Is | If it is not given |
|---|---|---|
| `launch_options` | the given options of 6.2, as a list of texts | the program reads them from Godot; any other scene has none |
| `data_folder` | the folder in which `saves` and `practice-saves` stand | `user://`, for the program only |

- **With a `data_folder` the scene does exactly what the program does,** with that folder in place of `user://`. So a test goes through the same code as the owner and never comes near the owner's folders.
- A `save_folder` that is given wins, and then the options are not looked at. A `pack_folder` that is given wins over the pack of the option. All tests that exist stay as they are.
- With neither folder, a scene that is not the program's still shows "No save folder was given."
- Working out the given options from Godot's two lists, and what they open, are functions without a scene, which a test can call with lists of its own.
- The two pack folders, the two save folder names and the word `--practice` stand together in one file in `scripts/ui/`. `scripts/sim/` knows nothing of practice.

## 10. Test cases

All run headless. "PP" is `res://assets/packs/practice`. Each case has a folder of its own
under `user://`, called D, given as `data_folder` where there is a scene.

**Usual answers**, wherever a case does not say otherwise:

| Asked | Answer |
|---|---|
| a sentence | "Sentence n", n counting from 1 |
| 1a | the sentence in "The Village"; pick "check a Skill"; Trim a Wick |
| Skills of a succession | "Skill A", "Skill B", "Skill C", each Mundane |
| Encounters of a succession | both in one new Relationship, "New Ties" |
| which Project to keep | the first offered |
| Experiment of a succession | a new Project, "New Work" |
| which Tradition to lose | the first offered, Lamp Lore |
| 1b, after the succession | "A Spare Wick", Mundane, not stationary; the first Skill offered |
| 1c | "Ona", friendly, **the Heir**; the sentence in the first place offered |
| 1e | Encounter; the first place offered; the first Skill offered |

### The pack

| # | Start | Action | Expected |
|---|---|---|---|
| 1 | PP | load | no errors. The name of 2.1; wraps; limit 5; one prompt with five entries; `creation` is `null`; `succession` is not `null` |
| 2 | PP | compare with 2.1 to 2.3 | texts, steps and wizard are equal |
| 3 | PP and the Ritual pack | compare the two `succession.json` files | the same bytes |
| 4 | PP | look at the texts of the five prompt entries | each begins "This is practice:". None of the 22 Ritual texts, nor its first 30 characters, is in any file of PP |
| 5 | PP | start a game with the ready-made wizard | 4 of 5 slots; two Traditions held; Bram is the only Heir; nothing checked; the line has one wizard, with the name `""` |

### The order of events

| # | Start | Action | Expected |
|---|---|---|---|
| 6 | a pack with the one prompt of PP; 0, 1, 2, 3 and 4 entries used | each of the 60 known rolls, each from a fresh copy | always prompt 1, with entry 1, 2, 3, 4 and 5; 300 rolls |
| 7 | PP, seeds 1, 2 and 3 | play with the usual answers to the end | the rolls below. Entries 1 to 5 in order; a succession in 1b and in 1d; `prompt_limit`; count 5; the line is `""`, "Bram", "Ona"; 4 slots |
| 8 | case 7, seed 1 | read the history | nine lines, all of prompt 1. `wizard`: 1, 2, 2, 2, 2, 3, 3, 3, 3. `turn`: 1, 2, 2, 2, 3, 4, 4, 4, 5. `entry` is equal to `turn` |
| 9 | case 7, at the first succession | look at each question | `keep_project` offers both Projects; `choose_trait` offers Lamp Lore and Fog Speech; no slot is lost |
| 10 | the same, after it | go on | a Resource and then `check_skill` are asked of Bram; no closing entry; count 2; nobody is the Heir |
| 11 | case 7, at the second succession | look at each question | `keep_project` offers "Guide a Ship Inland" and "New Work"; no Tradition is asked for; 5 slots become 4; Fog Speech is still held |
| 12 | after it | go on | `ready_to_roll`, count 4, no closing entry. The fifth roll shows 1e, and it is played to its end |
| 13 | PP | in both successions put the Experiment in the kept Project | the first costs Lamp Lore. In the second `keep_project` offers one Project; the Experiment completes it; no price: 5 slots and Fog Speech held; 1e follows |
| 14 | case 13, but pay in 1a with Fog Speech | the same | in the second succession `uncheck_after_completion` offers Fog Speech and `none` |
| 15 | PP, seeds 1 to 20; every answer picked by a second generator among the legal ones, but Ona is always the Heir | play to the end | each game reaches both deaths and finishes 1e: `prompt_limit`, count 5, three wizards. No `give_up_container` is ever asked. The first price is always a Tradition; the second is a slot, or nothing if a Project was completed |
| 16 | PP, in 1a | pay with each option in turn: three Skills, three Resources, and each Tradition by either pick | the wizard lives, and the next roll leads to the first succession each time |

The rolls of case 7, d10 and d6, from Godot 4.8:

| Seed | Roll 1 | Roll 2 | Roll 3 | Roll 4 | Roll 5 |
|---|---|---|---|---|---|
| 1 | 8, 1 | 10, 5 | 10, 6 | 6, 6 | 2, 6 |
| 2 | 1, 4 | 9, 3 | 6, 5 | 7, 5 | 1, 1 |
| 3 | 5, 1 | 2, 4 | 4, 4 | 5, 1 | 10, 5 |

### Nobody is the Heir

| # | Start | Action | Expected |
|---|---|---|---|
| 17 | PP, seed 1 | usual answers, but Ona is not the Heir | the roll to 1d ends the game: `prompt_death`, count 3, two wizards, both with a death, five history lines. No question is asked. 1e is not used |

### The launch option

"Opens" is what the function of section 9 gives, and for cases 18 to 22 also what the scene
shows with that `launch_options` and D.

| # | Given | Expected |
|---|---|---|
| 18 | no option | `StartHeading` "Thousand Year Ritual"; `NewWizardButton` is there; no `PracticeLine`. A game started here makes `D/saves/game.sav`, and there is no `D/practice-saves` |
| 19 | `--practice` | `StartHeading` and `PracticeLine` as in section 8; `ReadyMadeButton` but no `NewWizardButton`; `ReadyMadeButton` has the focus; D holds no file. Then start: `D/practice-saves/game.sav` is there, there is no `D/saves`, and `TopBar` shows the practice name |
| 20 | `--practice`, `--practice` | as case 19 |
| 21 | `--pratice`; `--Practice`; `practice`; `--practice=1`; `""` | only `UnknownOption`, with both lines of 6.3 and the option as typed; no `StartScreen`; `game` and `creation` are `null`; D is unchanged |
| 22 | `--practice`, `--fast`; and the other way round | as case 21, naming `--fast` |
| 23 | Godot's lists: engine `["--practice"]`, user `[]` | the given options are `["--practice"]` |
| 24 | engine `["--scene", "res://scenes/main.tscn"]`, user `[]`; engine `["--pratice"]`, user `[]` | no option, both times |
| 25 | a scene with `save_folder` and the options `--pratice` | the start screen of that folder and the Ritual pack, as before |
| 26 | a scene with neither folder, and `--practice` | "No save folder was given." |

### Two games, two folders

"Byte by byte" means that a folder has the same files with the same names and bytes.

| # | Start | Action | Expected |
|---|---|---|---|
| 27 | `D/saves` with a real game in progress as `game.sav`, an `old-game-1.sav` and a half-written `game.sav.new` | with `--practice`: open; start; play to the end; "Start over"; start another and put the old one aside; free the scene | `D/saves` byte by byte. `D/practice-saves` has `game.sav` and `old-game-1.sav` |
| 28 | the same, with a `D/saves/game.sav` that is damaged; that is from another version | with `--practice`: open | no `ContinueButton` and no `SaveProblem`: the practice game has no saved game. `D/saves` byte by byte |
| 29 | `D/practice-saves` with a practice game in progress | without an option: open; start; play one prompt | no `ContinueButton` at first. `D/practice-saves` byte by byte |
| 30 | case 27, afterwards | without an option: open; "Continue" | the real game opens where it was |
| 31 | `--practice`; without an option | open; look at the folder that the scene's `saves` was made for; search `scripts/ui/` | `D/practice-saves`; `D/saves`. Save rules are made in exactly one place, so nothing else can reach a save |
| 32 | a practice game with a saved game | "Play the ready-made wizard" | "Start another game?" with `PracticeLine` first; `KeptLine` names the real path of `D/practice-saves` |
| 33 | `--practice`, and `pack_folder` a copy of PP with a mistake | open | `PracticeLine`, then the list of mistakes; no `StartHeading` |
| 34 | the owner's folders `user://saves` and `user://practice-saves` | run the whole test suite; compare | byte by byte; one that was not there still is not |
| 35 | the scripts | search | "practice" is in no file of `scripts/sim/`; `practice-saves` is in exactly one file of `scripts/ui/` |

### Closing and coming back

| # | Start | Action | Expected |
|---|---|---|---|
| 36 | `--practice`, seed 1 | the usual answers; after every accepted action free the scene, make a new one on D with a generator of another seed, "Continue" | each time the same question, options, record and line. The end, history and rolls are those of case 7 |
| 37 | case 36, in the first succession, at the second Encounter | read the start screen before "Continue" | "Continue" is first, and the line under it names Bram and "1 of 5" |

## 11. The owner's own check

1. If there is a real game, open it first and note the wizard's name and the prompts answered. Close it.
2. Start the practice game (6.1). The heading and the line under it say that this is practice. The real game is not offered.
3. "Play the ready-made wizard". Look at the sheet: two Relationships, two Projects, two Traditions, and Bram as the Heir. Roll, and play the first prompt.
4. Roll again. The wizard dies. It is plain who died, how, and that you are now Bram.
5. Answer as Bram: three Skills, one Encounter. **Then close the window** with the second Encounter open.
6. Start the practice game again and press "Continue". The same question is there, and what was said about the death is still on the screen.
7. Answer the rest. Put the Experiment in a new Project. You lose a Tradition. Then gain a Resource and check a Skill, still as Bram.
8. Roll. Create a Magical Character and make them your Heir. It is plain what happens if you do not.
9. Roll. You die again, and the second Heir takes over. Answer every question. This time the line loses a slot, and the sheet says so.
10. Roll once more and play the last prompt. The game ends, and lists three wizards and everything you wrote, under the wizard who lived it.
11. Play again and make nobody the Heir. The second death ends the line, and you were told so beforehand.
12. Play again. Put the first succession's Experiment in the kept Project, and the second's too. The line loses nothing the second time.
13. Start with `-- --pratice`. Nothing opens, and the message helps.
14. Start the real game, without the option. The wizard and the prompts answered are those of step 1.

At no point could you have taken one game for the other.

## 12. Where each rule is covered

| `hub/roadmap.md`, Stage 3 | Sections | Cases |
|---|---|---|
| a small pack with made-up text, kept apart from the real one | 2 | 1 to 5 |
| opened with a launch option | 6 | 18 to 26 |
| kills the wizard within the first few prompts | 3 | 6, 7, 16 |
| then creates a Magical Character and kills the wizard again | 3 | 7, 11, 15 |
| its own save file, and never touches the real one | 7 | 27 to 35 |
| the owner can open the practice pack, lose a wizard, answer every question as the heir, close the window part-way, and carry on | 11 | 36, 37; steps 2 to 7 |

| `hub/decisions.md` | Section |
|---|---|
| "you die": the new wizard carries out the rest of the entry | 2.2, 1b |
| an Heir only when a prompt creates a Magical Character and the player makes them the Heir | 2.2, 1c; 5 |
| packs live in `assets/packs/<pack>/`; prompts are data | 2 |
| rules and interface are separate | 9 |

## 13. Building it

One order, after the succession rules, their saving and their screens. It needs
`assets/packs/ritual/succession.json` to be there, so that it can be copied.

| Files | What |
|---|---|
| `assets/packs/practice/` | the four files of section 2 |
| new `scripts/ui/launch_options.gd` | the option, the folders, and the two functions of section 9 |
| `scripts/ui/play_screen.gd` | the two properties; choosing the folders in `_ready`; `UnknownOption` |
| `scripts/ui/start_screen.gd`, `scripts/ui/start_wording.gd` | `PracticeLine`; the new texts |
| new tests in `tests/` | section 10 |

## 14. Changes needed in other specs

This order changes none of them. Section and case numbers stay; new cases follow the last.
The step `die` and `succession.json` come into these specs through `succession.md`.

### `prompt-pack-format.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `practice-pack.md`: the practice pack, its launch option and its save folder |
| 9.1, first bullet | "Which pack the game plays is named in one place, outside `scripts/sim/`." becomes "Which packs the program can open is named in one place, outside `scripts/sim/`: the Ritual pack, or the practice pack with the launch option of `practice-pack.md`." |
| 11.2 | Add cases 1 to 5 of `practice-pack.md` |

### `play-screen.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `practice-pack.md` |
| 13.1, first bullet | "Started as the program, it uses the Ritual pack, a generator of its own and the owner's save folder." becomes "Started as the program, it uses a generator of its own and, by the launch option, the Ritual pack with the owner's save folder or the practice pack with the practice save folder (`practice-pack.md`, sections 6 and 7)." |
| 13.1, second bullet | "**must give it a save folder**" becomes "**must give it a save folder or a data folder**" |
| 13.1, table of names | Add `PracticeLine` and `UnknownOption` |
| 13.2, "Giving folders" | Add cases 18 to 37 of `practice-pack.md` |
| 13.3 | Add the steps of `practice-pack.md`, section 11 |
| 16.2 | Add a row: the program opens with an option that is not known; `UnknownOption` and nothing else; no focus |
| 17.2, first table | After `StartHeading` add the row `PracticeLine`: the line of `practice-pack.md`, section 8; there when the program was started with `--practice`, also if the pack has mistakes |
| 17.3, 17.4 | Add: with `--practice`, `PracticeLine` comes first, before `QuestionTitle` |
| 20.1, table | `pack_folder`, if not given: "the Ritual pack" becomes "the pack of the launch option; without one the Ritual pack". `save_folder`: "**Every test gives one**" becomes "**Every test gives this or `data_folder`**". Add the rows `launch_options` and `data_folder` of `practice-pack.md`, section 9 |
| 20.3, first paragraph | "The owner's folder, `user://saves`, is used only if `save_folder` is empty" becomes "The owner's folders, `user://saves` and `user://practice-saves`, are used only if `save_folder` and `data_folder` are empty". "The path stands in that one place in `scripts/ui/`" becomes "The paths stand in one file in `scripts/ui/`" |
| 20.3, second paragraph | "Otherwise, with `save_folder` empty" becomes "Otherwise, with both empty" |

### `save-and-resume.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `practice-pack.md` |
| 3.1, first bullet | "The program passes `user://saves`" becomes "The program passes `user://saves`, or `user://practice-saves` for the practice game (`practice-pack.md`, section 7)" |
| 9.1, first paragraph | "The heading is the pack's name, "Thousand Year Ritual"" becomes "The heading is the pack's name, such as "Thousand Year Ritual"". Add: in the practice game the line of `practice-pack.md`, section 8, stands under it |
| 9.2, 9.3 | Add: in the practice game that line comes first in both questions |
| 12, case 95 | "whatever is in `user://saves`" becomes "whatever is in `user://saves` and in `user://practice-saves`"; "if the folder was not there" becomes "if a folder was not there" |

### Outside the specs

| File | Change |
|---|---|
| `README.md`, "How to run it" | Add how to open the practice game (6.1) |

## 15. Open questions

Each has a default, used above, so building can go on.

1. **One prompt or several?** Default: one with five entries, so that no roll can matter. The rolls are still made and shown, but always lead to prompt 1.
2. **How long is it?** Default: five prompt entries, one of them before the first death and one after the second succession.
3. **Making a wizard in the practice game.** Default: no. A created wizard has one Tradition, so the first price would be a slot, and may have no Project.
4. **How the second wizard dies.** Default: "you die" again. An unpaid cost cannot be made certain, because the player chooses what to pay with.
5. **A misspelt option.** Default: nothing opens. The other choice, opening the real game, could cost the owner a turn in it by mistake.
6. **`--practice` without the `--` before it.** Default: accepted, since what was meant is plain.
7. **A mark in the window's title.** Default: none; the title stays "Thousand Year Ritual". The heading and the top bar are always on the screen.
8. **Old practice games.** Default: set aside like real ones, and never cleared away by the program. The folder can be deleted by hand.
9. **The rights to the practice text.** `COPYRIGHT.md` counts everything in `assets/packs/` as the owner's writing. Default: it stays so, although this text was made up for the pack.
