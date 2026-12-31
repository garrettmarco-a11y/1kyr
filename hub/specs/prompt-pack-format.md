# Spec: prompt pack format and the Stage 1 pack

Stage 1, brought up to Stage 3. Covers the files of a prompt pack, the fields of
every step, the checks made when a pack is loaded, and the exact content of
`assets/packs/ritual/`: prompts 1 to 8, the ready-made wizard and the questions of
wizard creation. The loader is headless code in `scripts/sim/`. `hub/decisions.md`
wins over this file.

Owned by other specs, and only referred to here:

- `traits-and-costs.md`: traits, legal payments, death by cost.
- `projects-relationships-archive.md`: slots, entries, completion, giving up, the Archive.
- `prompts-and-movement.md`: dice, the marker, visits, the order steps run in, requests, game end.
- `play-screen.md`: what the player sees.
- `wizard-creation.md`: the questions of creation, "Begin", and the created wizard.
- `save-and-resume.md`: the save file, and the copy of the pack in it.
- `succession.md`: the format and the Ritual content of `succession.json`, and what the step `die` does.
- `practice-pack.md`: the practice pack, its launch option and its save folder.

An **entry** is an Experiment or an Encounter. A **prompt entry** is the first,
second or third part of a prompt. 1a, 1b and 1c are the three parts of prompt 1.

## 1. What the player sees and does

- The player reads the pack's prompt text, carries out its steps, and starts with the pack's ready-made wizard or with one made by answering the pack's questions. None of these are in a script.
- The owner changes a prompt by editing `prompts.json`, starting the game again and starting a new game. A game already saved keeps the pack it began with. No script changes.
- A pack with a mistake in it does not start. Every mistake found is listed with its file and place. A game already saved can still be continued.

## 2. Files

A pack is a folder, `assets/packs/<pack>/`. The folder's name is the pack's
internal id; the display name is in `pack.json`. It holds these files. The first
three are required, and `creation.json` and `succession.json` are optional:

| File | Holds |
|---|---|
| `pack.json` | settings (section 3) |
| `prompts.json` | prompts, their entries and steps (sections 4 to 6) |
| `wizard.json` | the ready-made wizard (section 7) |
| `creation.json` | the questions of wizard creation (section 7.5) |
| `succession.json` | what an Heir is asked when they take over (section 7.6) |

- The files are JSON in UTF-8. Each holds one object. Any other file in the folder is ignored.
- Field names and fixed values are lower-case and must match exactly.
- **Required** fields must be present. **Optional** ones may be left out, and the tables say what that means. A field that is not in the tables is an error, because a misspelt filter would otherwise be ignored and the step would take any trait.
- `null` is allowed only for `prompt_limit`.
- Text has white space removed from both ends when it is loaded, and is otherwise kept as written.

### 2.1 Whole numbers

Godot's JSON parser gives every number as a float: `12` arrives as `12.0`. That
prints as "12.0", and `[1.0, 2.0].has(1)` is false. So for each field that is a
whole number (`prompt_limit`, `number`, `pick`, `up_to`, `count`):

1. The value must be a number (float or int). Text such as `"2"`, or `true`, is `bad_type`.
2. It must have no fraction and be from 1 to `PACK_NUMBER_MAX`. Otherwise it is `bad_value`. So `2` and `2.0` are both accepted, and `2.5`, `0` and `-1` are not.
3. It is converted with `int()`, and the loaded pack holds the int. Nothing outside the loader ever sees the float.

Constant for `scripts/sim/balance.gd`:

| Constant | Value | Meaning |
|---|---|---|
| `PACK_NUMBER_MAX` | 1000 | largest whole number a pack may hold; guards against typing slips |

## 3. Settings: `pack.json`

| Field | | Value | Meaning |
|---|---|---|---|
| `name` | required | text, not empty | display name of the game |
| `wraps` | required | `true` or `false` | whether moving past the last prompt carries on from prompt 1 |
| `prompt_limit` | required | whole number, or `null` | how many prompt entries are answered before the game ends; `null` is no limit |

The number of prompts is not a setting: it is the length of the list in
`prompts.json`. Slots, entries for each container and other limits stay in
`scripts/sim/balance.gd` in this stage. A game keeps the limits it began with
(`save-and-resume.md`, 2.3).

The Stage 1 file, complete:

```json
{
  "name": "Thousand Year Ritual",
  "wraps": true,
  "prompt_limit": 12
}
```

## 4. Prompts: `prompts.json`

The file's object has one field, `prompts`, a list of at least one prompt.

A prompt:

| Field | | Value |
|---|---|---|
| `number` | required | whole number: 1 for the first prompt in the list, 2 for the next, with no gaps |
| `entries` | required | list of at least one prompt entry: first visit, second visit, and so on |

A prompt entry:

| Field | | Value |
|---|---|---|
| `text` | required | display text, not empty. Shown whole; never read by the rules |
| `steps` | required | list of steps in the order they are carried out. May be empty: such a prompt entry only asks for the closing entry in `prompts-and-movement.md` |

- `number` repeats what the position already says, so that a person can find a prompt in the file and a prompt left out is noticed.
- Prompt entries have no ids. They are known by prompt number and position.
- The closing entry is never written as a step.

An example with one prompt:

```json
{
  "prompts": [
    {
      "number": 1,
      "entries": [
        {
          "text": "A bell rings under the floor. Who else hears it? Gain a Skill.",
          "steps": [
            {"kind": "gain_skill"}
          ]
        }
      ]
    }
  ]
}
```

## 5. Steps that act on the record

A step is an object with a required `kind` and the fields listed for that kind.

### 5.1 Filters and other shared fields

| Field | Allowed values | Left out means |
|---|---|---|
| `type` | `"mundane"`, `"magical"` | either type; for something new, the player chooses |
| `disposition` | `"friendly"`, `"neutral"`, `"hostile"` | any; for someone new, the player chooses |
| `stationary` | `true` only | stationary or not |
| `entry_kind` | `"experiment"`, `"encounter"` | either kind; for a new entry, the player chooses |
| `container_kind` | `"project"`, `"relationship"` | either kind |

- Filters given together must all fit.
- On `gain_...` and `create_character` steps, `type` and `disposition` fix what the new trait is.
- `stationary` cannot be `false`: no rule asks for a Resource that is not stationary. Leave it out instead.
- What happens when nothing fits is in `traits-and-costs.md` and `projects-relationships-archive.md`. The pack never says it.

### 5.2 The kinds

| `kind` | Required | Optional | Example |
|---|---|---|---|
| `check_skill` | | `type` | `{"kind": "check_skill", "type": "magical"}` |
| `uncheck` | `traits` | `type` | `{"kind": "uncheck", "traits": ["skill", "tradition"], "type": "magical"}` |
| `gain_skill` | | `type` | `{"kind": "gain_skill", "type": "magical"}` |
| `lose_skill` | | `type` | `{"kind": "lose_skill"}` |
| `gain_resource` | | `type` | `{"kind": "gain_resource", "type": "magical"}` |
| `lose_resource` | | `type`, `stationary` | `{"kind": "lose_resource", "stationary": true}` |
| `gain_tradition` | | | `{"kind": "gain_tradition"}` |
| `lose_tradition` | | | `{"kind": "lose_tradition"}` |
| `create_character` | | `type`, `disposition`, `if_none_fits` | `{"kind": "create_character", "type": "magical", "disposition": "hostile", "if_none_fits": true}` |
| `kill_character` | | `type`, `disposition` | `{"kind": "kill_character", "type": "mundane", "disposition": "friendly"}` |
| `create_entry` | | `entry_kind` | `{"kind": "create_entry", "entry_kind": "encounter"}` |
| `lose_entry` | | `entry_kind` | `{"kind": "lose_entry", "entry_kind": "experiment"}` |
| `move_entry` | `entry_kind`, `from` | `up_to` | `{"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2}` |
| `regain_entry` | `entry_kind` | | `{"kind": "regain_entry", "entry_kind": "experiment"}` |
| `lose_container` | | `container_kind` | `{"kind": "lose_container", "container_kind": "relationship"}` |
| `die` | | | `{"kind": "die"}` |

`die` means that the wizard dies here (`succession.md`, 2.2). It takes no fields.

Fields used by one kind only:

- `traits` (`uncheck`): a list holding `"skill"`, `"tradition"` or both, each at most once. A `type` of `magical` lets in every Tradition; with `mundane`, no Tradition fits.
- `if_none_fits` (`create_character`): `true` or `false`; left out means `false`.
  - `false`: a new Character is always created.
  - `true`: **create one if needed.** If a living Character fits `type` and `disposition`, nothing is created and nothing is asked. Otherwise one is created with them.
- `from` (`move_entry`): a list holding `"active"`, `"archived"` or both, each at most once: where the entry may be taken from.
- `up_to` (`move_entry`): whole number.
  - Given: the player makes that many moves or fewer, and may stop before each one, including the first.
  - Left out: exactly one move, which cannot be declined.

A Tradition is always Magical, so the two Tradition steps take no `type`.

## 6. Steps that hold other steps

Wherever these hold a list of steps, the list has at least one step, of any kind in
section 5 or 6. They may be put inside each other to any depth. How they run is in
`prompts-and-movement.md`, section 8.

### 6.1 `choice`: pick N of several

| Field | | Value |
|---|---|---|
| `pick` | required | whole number: how many picks |
| `options` | required | list of two or more options; each option is a list of steps |

```json
{
  "kind": "choice",
  "pick": 2,
  "options": [
    [{"kind": "check_skill"}],
    [{"kind": "lose_resource"}]
  ]
}
```

**The same option can be picked again** whenever `pick` is more than 1, so `pick`
may be larger than the number of options. There is no field to forbid it.

### 6.2 `optional`: the player may decline

| Field | | Value |
|---|---|---|
| `steps` | required | the steps that are accepted or declined together |

```json
{"kind": "optional", "steps": [{"kind": "regain_entry", "entry_kind": "experiment"}]}
```

### 6.3 `condition`: only if something is true

| Field | | Value |
|---|---|---|
| `when` | required | one of the names below |
| `steps` | required | the steps carried out if it is true |

| `when` | Name in `prompts-and-movement.md`, 8.4 |
|---|---|
| `"project_completed"` | a Project was completed |
| `"magical_character_killed"` | a Magical Character was killed |
| `"more_relationships_than_experiments"` | more Relationships than Experiments |

```json
{"kind": "condition", "when": "project_completed", "steps": [{"kind": "gain_tradition"}]}
```

There is no "otherwise" branch. No prompt from 1 to 8 needs one.

## 7. The ready-made wizard: `wizard.json`

### 7.1 Fields

The file's object. All are required; the lists may be empty.

| Field | Value |
|---|---|
| `concept` | text, not empty |
| `characters`, `skills`, `resources`, `traditions` | lists of traits |
| `relationships`, `projects` | lists of containers |

| In | Required | Optional |
|---|---|---|
| each trait | `id`, `name` | |
| a Character, also | `type`, `disposition` | `description`: text, `""` if left out; `is_heir`: `true` or `false`, `false` if left out |
| a Skill, also | `type` | |
| a Resource, also | `type` | `stationary`: `true` or `false`, `false` if left out |
| a Tradition, also | | `linked_id`: the `id` of a Character, Skill or Resource in this file, or `""`; `""` if left out |
| a container | `id`, `name`, `entries` (a list, may be empty) | |
| an entry in it | `id`, `text` | |

- `type` and `disposition` take the values in 5.1.
- A container's kind, and its entries' kind, come from the list it is in: Encounters in `relationships`, Experiments in `projects`.
- `description` is for the screen only. The trait record in `traits-and-costs.md` does not hold it and the rules never read it. A Character made in play has none.
- There is no `name` field for the wizard. A created wizard has the same shape as this file, with `name` added (`wizard-creation.md`, 9.1).

**Ids** are lower-case letters, digits and `_`, starting with a letter. Each is used
once in the whole file, across traits, containers and entries together. `none`,
`new`, `yes`, `no`, `experiment` and `encounter` are not allowed, because requests
use them as answers. Ids are never shown.

**Limits.** Names and entry texts keep to the lengths in `balance.gd` that apply to
typed ones (`TRAIT_NAME_...`, `CONTAINER_NAME_...`, `ENTRY_TEXT_...`). There are at
most `MAX_ACTIVE_CONTAINERS` containers, at most `MAX_ENTRIES_PER_CONTAINER`
entries in a Relationship, and one fewer in a Project, since a full one would
already be complete. At most one Character is the Heir, and that one is Magical.

### 7.2 How it starts

What the file does not say is always the same:

- Every trait is held or living, and unchecked. `death_cause` is `""`.
- Every Tradition is Magical.
- Every container and entry is `active`. The Archive is empty, and nothing is lost or completed.
- Things count as made in the order written: Relationships before Projects, and entries in the order of their containers.
- Ids are kept as given.

### 7.3 The Stage 1 file, complete

```json
{
  "concept": "a competent city professional in Portland, Oregon, who turns to the occult out of boredom with a life they never chose.",
  "characters": [
    {"id": "dana", "name": "Dana", "description": "a sister", "type": "mundane", "disposition": "friendly"},
    {"id": "marcus", "name": "Marcus", "description": "a manager", "type": "mundane", "disposition": "neutral"},
    {"id": "wren", "name": "Wren", "description": "a bookseller's apprentice", "type": "magical", "disposition": "friendly", "is_heir": true}
  ],
  "skills": [
    {"id": "read_the_room", "name": "Read the Room", "type": "mundane"},
    {"id": "work_through_the_night", "name": "Work Through the Night", "type": "mundane"},
    {"id": "draw_a_warding_circle", "name": "Draw a Warding Circle", "type": "magical"}
  ],
  "resources": [
    {"id": "rented_apartment", "name": "A Rented Apartment", "type": "mundane", "stationary": true},
    {"id": "savings_account", "name": "A Modest Savings Account", "type": "mundane"},
    {"id": "fountain_pen", "name": "My Grandmother's Fountain Pen", "type": "mundane"},
    {"id": "grimoire", "name": "A Water-Stained Grimoire", "type": "magical"}
  ],
  "traditions": [
    {"id": "patient_book_magic", "name": "Patient Book-Magic", "linked_id": "grimoire"}
  ],
  "relationships": [
    {
      "id": "family",
      "name": "Family",
      "entries": [
        {"id": "chalk_on_the_floorboards", "text": "Dana finds chalk on my floorboards; I tell her it is for yoga."}
      ]
    },
    {
      "id": "the_office",
      "name": "The Office",
      "entries": [
        {"id": "a_report_i_forgot", "text": "Marcus praises a report I do not remember writing; I thank him and go home early."}
      ]
    }
  ],
  "projects": [
    {
      "id": "learn_to_read_the_grimoire",
      "name": "Learn to Read the Grimoire",
      "entries": [
        {"id": "until_the_ink_moves", "text": "I copy one page of the grimoire until the ink moves; I do not sleep."}
      ]
    },
    {
      "id": "prove_it_was_real",
      "name": "Prove It Was Real",
      "entries": [
        {"id": "warding_an_empty_room", "text": "Wren and I ward an empty room; something knocks from inside."}
      ]
    }
  ]
}
```

### 7.4 What the roadmap leaves unset

| Not in the roadmap | Default |
|---|---|
| whether the savings account, the pen and the grimoire are stationary | no |
| whether anything starts checked | no |
| the Heir mark on Dana and Marcus | not the Heir |
| the wizard's own name | none in `wizard.json`; a created wizard has one |
| entries in the Archive | none |
| internal ids | as above |

### 7.5 The questions of creation: `creation.json`

This is the same text as `wizard-creation.md`, 3.1 and 3.2. Change both together.
How the questions are asked and answered is in that spec.

#### The format

- The file is **optional**. A pack without it offers only its ready-made wizard.
- It is JSON under the rules of `prompt-pack-format.md`, section 2: unknown fields are errors, text is trimmed, whole numbers become ints.
- Its object has one field, `steps`: a list of steps. **The questions are asked in the order of this list.**

| `kind` | How often | Required | Optional |
|---|---|---|---|
| `name` | exactly once | | `text` |
| `concept` | exactly once | | `text` |
| `characters` | at most once | `ask` | `text` |
| `skills` | at most once | `ask` | `text` |
| `resources` | at most once | `ask` | `text` |
| `tradition` | at most once | `linked_kinds` | `text`, `linked_text` |
| `entries` | exactly once, and last | `ask` | `text` |

- `text`: guidance shown with every question of the step. Left out means `""`, and nothing is shown. `linked_text` is the same for the linked trait's question. The rules never read either.
- `linked_kinds`: a list holding `"character"`, `"skill"`, `"resource"` or several of them, each at most once: what the linked trait may be, in the order offered.
- `ask`: a list of at least one group. A group is an object:

| Field | | Allowed in | Value | Left out means |
|---|---|---|---|---|
| `count` | required | all four | whole number: how many of these to ask for | |
| `type` | optional | `characters`, `skills`, `resources` | `"mundane"`, `"magical"` | the player chooses |
| `is_heir` | optional | `characters` | `true` only | not the Heir |
| `entry_kind` | optional | `entries` | `"experiment"`, `"encounter"` | the player chooses |

Groups are asked for in the order written, so `[{"count": 2, "type": "mundane"},
{"count": 1, "type": "magical", "is_heir": true}]` is three Characters, of whom the
third is the Heir.

Not in the pack, because they are rules: the linked trait is always Magical and
never the Heir; a Tradition step always makes one Tradition and one linked trait;
each starting entry goes in a new container of its own.

#### The Ritual file, complete

`assets/packs/ritual/creation.json`:

```json
{
  "steps": [
    {"kind": "name"},
    {
      "kind": "concept",
      "text": "Come up with a general idea of who your character is, when and where they live, and how they interact with the arcane mysteries of the world. A short sentence or three for each of these should be sufficient to create your Background.\n\nDon't forget to focus on the person and their life, not just the magic. Is there a distinct threshold crossed from the Mundane to the Magical? Did they want or expect their exaltation, or is it a curse?\n\nChoose a locale and point in time you're familiar with or are willing to research sufficiently."
    },
    {
      "kind": "characters",
      "text": "These characters should be your Wizard's most important connections in their life. While these characters will be integral to your character at the onset, they will inevitably stand in your way of magical knowledge, so expect them to die or fall to the sands of time.",
      "ask": [
        {"count": 2, "type": "mundane"},
        {"count": 1, "type": "magical", "is_heir": true}
      ]
    },
    {
      "kind": "skills",
      "text": "These can represent mundane abilities or magical spells and abilities.",
      "ask": [{"count": 3}]
    },
    {
      "kind": "resources",
      "text": "These can represent mundane riches and magical treasures.",
      "ask": [{"count": 3}]
    },
    {
      "kind": "tradition",
      "text": "This represents the flavor of your wizard's magical heritage and the power that might be passed on to their heir.",
      "linked_text": "Along with the tradition, create a Magical Character, Resource, or Skill.",
      "linked_kinds": ["character", "skill", "resource"]
    },
    {
      "kind": "entries",
      "text": "Use strong verbs and concrete details; a semicolon is useful for more complicated responses -- and em dashes give you additional room for the truly epic answers.",
      "ask": [
        {"count": 1, "entry_kind": "encounter"},
        {"count": 3}
      ]
    }
  ]
}
```

- The wording is the draft's. Its sentences that say how many to create are left out, because the screen says that from `count`. So **changing how many Skills are asked for means changing one number**.
- The draft's example wizard, and its ideas for where to begin ("wizard school?"), are left out: creation suggests nothing.

### 7.6 What an Heir is asked: `succession.json`

The format is in `succession.md`, 4.1, and the Ritual file in 4.2 there. The file is
**optional**. In a pack without it every death ends the game.

## 8. Prompts 1 to 8

This table is the content of `prompts.json`. Each row is one prompt entry: `text` is
the middle column exactly, and `steps` holds the objects in the last column, in
order. Prompts 1 to 8 are in number order, with rows a, b and c as the first,
second and third entries.

The text is the draft's, with "paramor" changed to "paramour" in 8c. Nothing else
is corrected, including the draft's uneven capitals.

| | Text | Steps |
|---|---|---|
| 1a | An explosion rocks your sanctum. Months of work burns, but perhaps worse, a friendly Mundane is caught in the blast. Lose an Experiment and kill a friendly Mundane Character. How do you clean up this mess? Gain a Skill related to a new Encounter. | 1. `{"kind": "lose_entry", "entry_kind": "experiment"}`<br>2. `{"kind": "kill_character", "type": "mundane", "disposition": "friendly"}`<br>3. `{"kind": "gain_skill"}`<br>4. `{"kind": "create_entry", "entry_kind": "encounter"}` |
| 1b | Rebuilding after heavy damage strains your body and mind. Check a Skill or lose a Resource. How do you deal with the stress? | 1. `{"kind": "choice", "pick": 1, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]}` |
| 1c | A fresh slate proves an unexpected boon. You may move up to two Experiments, active or archived, among your Projects. If moving an Experiment completes a Project, gain a Magical Resource and a Magical Skill. | 1. `{"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2}`<br>2. `{"kind": "condition", "when": "project_completed", "steps": [{"kind": "gain_resource", "type": "magical"}, {"kind": "gain_skill", "type": "magical"}]}` |
| 2a | You've used subtle magics your whole life without knowing it. When has it best worked in your mundane life's favor? Gain a Resource. | 1. `{"kind": "gain_resource"}` |
| 3a | Your personal life has taken a back seat to magical pursuits. Create a new Encounter with a friendly Mundane Character, making a new one if necessary. How does your obsession with the arcane alienate them? Gain a Magical Skill. | 1. `{"kind": "create_character", "type": "mundane", "disposition": "friendly", "if_none_fits": true}`<br>2. `{"kind": "create_entry", "entry_kind": "encounter"}`<br>3. `{"kind": "gain_skill", "type": "magical"}` |
| 3b | There's no time for things like bathing and eating -- you must complete your work! You may move an Experiment from your Archive to an active Project or regain a lost Experiment. If you have more Relationships than Experiments, lose a Relationship. | 1. `{"kind": "optional", "steps": [{"kind": "choice", "pick": 1, "options": [[{"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}], [{"kind": "regain_entry", "entry_kind": "experiment"}]]}]}`<br>2. `{"kind": "condition", "when": "more_relationships_than_experiments", "steps": [{"kind": "lose_container", "container_kind": "relationship"}]}` |
| 3c | Greatness approaches. The end of your work is in sight. Create an Experiment. If this completes a Project, gain a Tradition. What does this achievement cost you? Check a Skill and lose a Resource. | 1. `{"kind": "create_entry", "entry_kind": "experiment"}`<br>2. `{"kind": "condition", "when": "project_completed", "steps": [{"kind": "gain_tradition"}]}`<br>3. `{"kind": "check_skill"}`<br>4. `{"kind": "lose_resource"}` |
| 4a | Obsession is key to breakthrough. Create a new Experiment or Uncheck an old one. What do you have to push aside so you can concentrate? Lose any Resource or Skill. | 1. `{"kind": "choice", "pick": 1, "options": [[{"kind": "create_entry", "entry_kind": "experiment"}], [{"kind": "uncheck", "traits": ["skill"]}]]}`<br>2. `{"kind": "choice", "pick": 1, "options": [[{"kind": "lose_resource"}], [{"kind": "lose_skill"}]]}` |
| 4b | Long hours lead to sleepless nights. You doze during mundane and magical activities, but worst of all, a malignant Magical Character has infected or infested you -- create one if necessary. How are you able to drive it off? Create an experiment and check a Skill. | 1. `{"kind": "create_character", "type": "magical", "disposition": "hostile", "if_none_fits": true}`<br>2. `{"kind": "create_entry", "entry_kind": "experiment"}`<br>3. `{"kind": "check_skill"}` |
| 4c | The chance for vengeance is at hand. Check a Skill and kill any Character. How do you justify your actions? Create an Encounter or Experiment. If you killed a Magical Character, gain a Magical Resource. | 1. `{"kind": "check_skill"}`<br>2. `{"kind": "kill_character"}`<br>3. `{"kind": "create_entry"}`<br>4. `{"kind": "condition", "when": "magical_character_killed", "steps": [{"kind": "gain_resource", "type": "magical"}]}` |
| 5a | An opportunity presents itself to acquire a magical Resource from another magician. Create a Magical Character. Why are they willing to help you? Check a skill or lose a Resource. Create a new Encounter and gain a Magical Resource. | 1. `{"kind": "create_character", "type": "magical"}`<br>2. `{"kind": "choice", "pick": 1, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]}`<br>3. `{"kind": "create_entry", "entry_kind": "encounter"}`<br>4. `{"kind": "gain_resource", "type": "magical"}` |
| 5b | The item is defective in some way, perhaps even harmful. Start an Experiment and lose a Resource. | 1. `{"kind": "create_entry", "entry_kind": "experiment"}`<br>2. `{"kind": "lose_resource"}` |
| 5c | Dangerous materials must be properly disposed of. Lose an Experiment or Resource. How do you accomplish this task without harming yourself? | 1. `{"kind": "choice", "pick": 1, "options": [[{"kind": "lose_entry", "entry_kind": "experiment"}], [{"kind": "lose_resource"}]]}` |
| 6a | Slow and steady progress is an earnest goal. Create a new Experiment and gain a Skill. | 1. `{"kind": "create_entry", "entry_kind": "experiment"}`<br>2. `{"kind": "gain_skill"}` |
| 6b | Dedication to magical craft leads to mundane success. Create an Encounter and gain a Resource. | 1. `{"kind": "create_entry", "entry_kind": "encounter"}`<br>2. `{"kind": "gain_resource"}` |
| 6c | Routine can have its downsides. Time passes without you noticing. Lose a Tradition. | 1. `{"kind": "lose_tradition"}` |
| 7a | You seek the outdoors for a respite. There you have an Encounter with a stranger. Why does it leave you feeling paranoid? | 1. `{"kind": "create_entry", "entry_kind": "encounter"}` |
| 7b | Mundane people don't treat you the same as your magic grows in strength. Create an Encounter with a new Mundane Character who is startled by your presence in mundane life. What do they see about you that others don't? | 1. `{"kind": "create_character", "type": "mundane"}`<br>2. `{"kind": "create_entry", "entry_kind": "encounter"}` |
| 7c | Setbacks in your magical studies are bad enough, but a mundane life rife with conflict and barriers cannot stand for long. Pick two: Check a skill, or lose a Resource. | 1. `{"kind": "choice", "pick": 2, "options": [[{"kind": "check_skill"}], [{"kind": "lose_resource"}]]}` |
| 8a | It's made known that you have a suitor -- though stalker might be a better description. Create a Character. How do they complicate your Mundane life? Are they what they seem? | 1. `{"kind": "create_character"}` |
| 8b | You endure the affections of a character. Lose an Experiment. What hold do they have over you? | 1. `{"kind": "lose_entry", "entry_kind": "experiment"}` |
| 8c | Your paramour and apprentice bicker over your attention. Eventually their squabble turns violent. Kill a Character. How do you move forward? | 1. `{"kind": "kill_character"}` |

How the draft's words became steps:

- **Questions** ("How do you clean up this mess?") are not steps. The player answers them in the sentence the prompt entry produces. Descriptions, such as "Months of work burns", are not steps either.
- **"With a Character"** (3a, 4b, 7b) puts the Character step before the entry, so that the player can write about them.
- **Order** is otherwise the order in the text.
- 1b, 1c, 2a, 3b, 5c, 6c, 7c, 8a, 8b and 8c hold no `create_entry`, so the closing entry follows them; also 4a, if the player picks `uncheck`.
- The listed step kinds were enough. This spec adds none.

## 9. Loading

### 9.1 What the loader does

The loader is a `RefCounted` class in `scripts/sim/`. The builder may choose the
names; the behaviour is fixed.

- It is given the path of a pack folder, such as `res://assets/packs/ritual`. The path is a parameter, so tests can load packs from `user://`. Which packs the program can open is named in one place, outside `scripts/sim/`: the Ritual pack, or the practice pack with the launch option of `practice-pack.md`.
- It gives back either a pack and no errors, or no pack and one or more errors. It never gives back part of a pack, and it does not repair or guess.
- It finds every error it can in one go, so the owner can fix them together.
- It uses no chance, so its tests need no seed.

The loaded pack is plain data with the field names of this spec, changed in only
these ways: text is trimmed, whole numbers are ints, and `if_none_fits`,
`description`, `is_heir`, `stationary` (on the wizard's Resources) and `linked_id`
are filled in when left out. Filters, `entry_kind`, `container_kind` and `up_to`
stay absent when left out.

Its field `creation` holds the object of `creation.json`, or `null` if there is no
such file. In it, `text` and `linked_text` become `""` when left out; `type`,
`is_heir` and `entry_kind` stay absent.

Its field `succession` holds the object of `succession.json`, or `null` if there is no
such file. In it, `text` becomes `""` when left out; `type` stays absent.

The rules read the pack and never change it. A new game copies the wizard it starts
from.

The loaded pack is saved whole with each game (`save-and-resume.md`, 2.2). It holds
only objects, lists, text, whole numbers, `true`, `false` and `null`, so it comes
back from JSON the same once its numbers are ints again. A new field or step kind
raises the save's version (`save-and-resume.md`, 3.2).

### 9.2 Errors

Each error holds four things:

| Part | Is |
|---|---|
| `file` | `pack.json`, `prompts.json`, `wizard.json`, `creation.json` or `succession.json` |
| `place` | where in the file (9.3) |
| `code` | one of the codes below |
| `message` | a sentence for a person: what is wrong and what is allowed |

Shown to a person, it reads `<file>: <place>: <message>`, for example:

`prompts.json: prompt 3 > entry 2 > step 1 > type: "magic" is not allowed; use "mundane" or "magical".`

If `place` is empty, it and its colon are left out.

| Code | When | `place` | The message names |
|---|---|---|---|
| `missing_file` | the file is not there or cannot be read. If the folder is missing, the three required files are reported. `creation.json` and `succession.json` are each reported only if the file is there and cannot be read | empty | the full path |
| `bad_json` | the parser refuses the file | `line N` | the parser's own message |
| `missing_field` | a required field is absent | the field | the field |
| `unknown_field` | a field this spec does not list for that object or step kind | the field | the fields allowed there |
| `bad_type` | the wrong JSON type, such as text for a list | the field, or the item in a list | the type wanted |
| `unknown_step_kind` | `kind` is text, but not a kind in section 5 or 6; in `creation.json`, not one in 7.5 | the step's `kind` | the kind found |
| `bad_value` | the right JSON type, but not allowed: outside a list of values, a range, a length or a limit; an empty text; a `linked_id` that names nothing it may; a malformed or forbidden id | the field or item | the value, and what is allowed |
| `duplicate_id` | an id in `wizard.json` used before in the file, or a prompt `number` used before | the later one | the id, and the place of the first |
| `empty_list` | a list that needs at least one item has none: `prompts`, `entries` of a prompt, `options`, an option, `steps` of an `optional` or `condition`, `traits`, `from`; in `creation.json`, `steps`, `ask`, `linked_kinds`; in `succession.json`, `ask`, `encounters` | the field, or the option | what is needed |

Details:

- `N` in `line N` counts from 1. Godot's `JSON.get_error_line()` counts from 0, so add 1.
- If the top of a file is not an object, the error is `bad_type` with an empty place.
- A prompt `number` that is out of order and not a repeat is `bad_value`.
- One option in `options` is `bad_value` at `options`. A value given twice in `traits` or `from` is `bad_value` at that field, and so is a value that is not on the list.
- Too many containers: `bad_value` at the first one past the limit, counting Relationships and then Projects. Too many entries: at the first entry past the limit. A second Heir, or a Mundane one: at that Character's `is_heir`.
- In `creation.json`, the faults that are `bad_value` or `empty_list`, with their places, are in `wizard-creation.md`, 3.3. `text` and `linked_text` there may be empty.
- In `succession.json`, every fault with its code and place is in `succession.md`, 4.3.

### 9.3 Places

A place is a path of parts joined by ` > `. Items in lists are named and counted
from 1 by their position in the file; fields are named as they are.

| Item in | Part |
|---|---|
| `prompts` | `prompt 3` (its position, whatever its `number` says) |
| `entries` | `entry 2` |
| `steps`, also in `creation.json`, or an option | `step 1` |
| `options` | `option 2` |
| `ask`, also in `succession.json` | `ask 1` |
| `encounters` | `encounter 1` |
| `characters`, `skills`, `resources`, `traditions`, `relationships`, `projects` | `character 1`, `skill 1`, `resource 1`, `tradition 1`, `relationship 1`, `project 1` |

Examples: `prompt_limit`; `prompt 7 > entry 3 > step 1 > option 2 > step 1 > kind`;
`relationship 1 > entry 1 > id`; in `creation.json`, `step 7 > ask 2 > count`; in
`succession.json`, where `skills` is an object and not a list, `skills > ask 1 > count`.

### 9.4 Order, and no false alarms

- Files are checked in the order `pack.json`, `prompts.json`, `wizard.json`, `creation.json`, `succession.json`. An error in one does not stop the others.
- Inside a file, objects are checked in the order written. In one object: missing fields, in the order this spec lists them; unknown fields, in the order written; then the values, in the order this spec lists them, going into each list as it is reached.
- One mistake gives one error:
  - a file that is missing, does not parse or is not an object is not checked further;
  - a step whose `kind` is missing, of the wrong type or unknown is not checked further;
  - the inside of a value of the wrong type is not checked;
  - `linked_id` is checked last, and only if every Character, Skill and Resource has an `id` that is well formed;
  - in `creation.json`, whether there are too many starting entries, and whether a Relationship is possible, is judged only if every group in the `entries` step is otherwise right;
  - in `creation.json`, a missing step, a repeated kind and the place of `entries` are judged only if `steps` is not empty and every step has a known `kind`. The place of `entries` is not judged if a kind is there twice.

### 9.5 What the loader cannot see

- **A field written twice in one object.** Godot's parser keeps the last one and says nothing.
- **A comma after the last item** of a list or object. Godot accepts it, so the loader does too. Do not write one: other tools refuse it.
- **A condition that can never be true**, such as `project_completed` with no earlier step that adds an Experiment. It loads, and is always skipped.

## 10. Room to grow

A note only. Nothing here is built in this stage. A second pack, such as one shaped
like TYOV, would need to change or add:

- display names for trait kinds, types, containers and entries, which the interface now fixes;
- the limits now in `balance.gd`: slots, entries for each container, Archive size;
- which kinds of container exist, whether a full one completes, and what giving one up keeps;
- which traits can pay for a cost, and what death does;
- more step kinds and conditions, for lasting effects and endings.

Until then such a pack does not load, because its fields and kinds are unknown. A
new optional field or step kind can be added without changing the packs that exist.

## 11. Test cases

### 11.1 The test pack

Made up for the tests. "TP" is this pack; each bad pack is TP with the one change
listed. Tests write it to a folder under `user://`.

`pack.json`:

```json
{"name": "Test Pack", "wraps": true, "prompt_limit": 2}
```

`prompts.json`:

```json
{
  "prompts": [
    {
      "number": 1,
      "entries": [
        {
          "text": "A bell rings under the floor. Who else hears it?",
          "steps": [
            {"kind": "check_skill", "type": "magical"},
            {"kind": "choice", "pick": 1, "options": [[{"kind": "gain_skill"}], [{"kind": "lose_resource"}]]},
            {"kind": "optional", "steps": [{"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}]}
          ]
        }
      ]
    },
    {"number": 2, "entries": [{"text": "The bell stops.", "steps": []}]}
  ]
}
```

`wizard.json`:

```json
{
  "concept": "a bell ringer",
  "characters": [
    {"id": "ada", "name": "Ada", "type": "mundane", "disposition": "neutral"},
    {"id": "bo", "name": "Bo", "type": "magical", "disposition": "friendly", "is_heir": true}
  ],
  "skills": [{"id": "count_the_hours", "name": "Count the Hours", "type": "mundane"}],
  "resources": [{"id": "rope", "name": "A Long Rope", "type": "mundane"}],
  "traditions": [{"id": "bell_lore", "name": "Bell Lore", "linked_id": "rope"}],
  "relationships": [{"id": "choir", "name": "The Choir", "entries": [{"id": "sang_late", "text": "We sing late; nobody asks why."}]}],
  "projects": [{"id": "tuning", "name": "Tune the Bell", "entries": [{"id": "first_note", "text": "I strike it once; the dogs lie down."}]}]
}
```

### 11.2 Good packs

| # | Load | Expected |
|---|---|---|
| 1 | `res://assets/packs/ritual` | No errors. Name "Thousand Year Ritual", wraps, limit 12; 8 prompts; 1 entry in prompt 2 and 3 in each other; 22 in all |
| 2 | the same | Every text and step list equals the table in section 8. 8c holds "paramour", and "paramor" as a word is nowhere |
| 3 | the same | The wizard equals 7.3: 3 Characters, 3 Skills, 4 Resources, 1 Tradition linked to `grimoire`, 2 Relationships, 2 Projects, 1 entry in each. `wren` is the only Heir; `rented_apartment` is the only stationary Resource |
| 4 | the same, then start a game | Everything is as in 7.2; 4 slots are used |
| 5 | TP | No errors. `typeof` of `prompt_limit`, each `number` and `pick` is `TYPE_INT`. `ada` has `is_heir` false and `description` `""`; `rope` has `stationary` false. The `move_entry` step has no `up_to` |
| 6 | TP with `prompt_limit` `2.0`; `null` | 2, an int; no limit |
| 7 | TP with each example in 5.2 and section 6 as a step in prompt 2 | Each loads |
| 8 | TP with `text` "  The bell stops.  " | "The bell stops." |
| 9 | TP with `pick` 3 and two options | Loads: options can be picked again |
| 10 | TP with an extra file `notes.txt` | Loads |
| 11 | TP; play a game to its end; compare the loaded pack with a fresh load | Equal |

The practice pack is loaded in cases 1 to 5 of `practice-pack.md`, section 10.

### 11.3 Bad packs

Each gives no pack and exactly one error, unless it says otherwise. "P1E1" is
`prompt 1 > entry 1`.

| # | Change to TP | File | Code | Place |
|---|---|---|---|---|
| 12 | delete `wizard.json` | `wizard.json` | `missing_file` | |
| 13 | load a folder that does not exist | each of the three, in order | `missing_file` | |
| 14 | `prompts.json` is three lines: `{`, `"prompts": [`, `}` | `prompts.json` | `bad_json` | `line 3` |
| 15 | `pack.json` is `[]` | `pack.json` | `bad_type` | |
| 16 | remove `wraps` | `pack.json` | `missing_field` | `wraps` |
| 17 | remove `text` from prompt 2 | `prompts.json` | `missing_field` | `prompt 2 > entry 1 > text` |
| 18 | remove `kind` from the first step | `prompts.json` | `missing_field` | P1E1 ` > step 1 > kind` |
| 19 | remove `pick` | `prompts.json` | `missing_field` | P1E1 ` > step 2 > pick` |
| 20 | remove `from` | `prompts.json` | `missing_field` | P1E1 ` > step 3 > step 1 > from` |
| 21 | remove Ada's `disposition` | `wizard.json` | `missing_field` | `character 1 > disposition` |
| 22 | first step's kind is `chek_skill` | `prompts.json` | `unknown_step_kind` | P1E1 ` > step 1 > kind` |
| 23 | `lose_resource` in the choice becomes `burn_resource` | `prompts.json` | `unknown_step_kind` | P1E1 ` > step 2 > option 2 > step 1 > kind` |
| 24 | first step's `type` is `magic`; `Magical` | `prompts.json` | `bad_value` | P1E1 ` > step 1 > type` |
| 25 | first step is `{"kind": "kill_character", "disposition": "angry"}` | `prompts.json` | `bad_value` | P1E1 ` > step 1 > disposition` |
| 26 | first step is `{"kind": "lose_resource", "stationary": false}` | `prompts.json` | `bad_value` | P1E1 ` > step 1 > stationary` |
| 27 | first step is `{"kind": "check_skill", "disposition": "friendly"}` | `prompts.json` | `unknown_field` | P1E1 ` > step 1 > disposition` |
| 28 | first step has `tpye` in place of `type` | `prompts.json` | `unknown_field` | P1E1 ` > step 1 > tpye` |
| 29 | first step is `{"kind": "condition", "when": "it_rains", "steps": [{"kind": "gain_skill"}]}` | `prompts.json` | `bad_value` | P1E1 ` > step 1 > when` |
| 30 | first step is `{"kind": "uncheck", "traits": ["resource"]}`; `["skill", "skill"]` | `prompts.json` | `bad_value` | P1E1 ` > step 1 > traits` |
| 31 | first step is `{"kind": "uncheck", "traits": []}` | `prompts.json` | `empty_list` | P1E1 ` > step 1 > traits` |
| 32 | `entries` of prompt 2 is `[]` | `prompts.json` | `empty_list` | `prompt 2 > entries` |
| 33 | `prompts` is `[]` | `prompts.json` | `empty_list` | `prompts` |
| 34 | the second option is `[]` | `prompts.json` | `empty_list` | P1E1 ` > step 2 > option 2` |
| 35 | the second option is removed | `prompts.json` | `bad_value` | P1E1 ` > step 2 > options` |
| 36 | prompt 2 has `number` 1 | `prompts.json` | `duplicate_id` | `prompt 2 > number` |
| 37 | prompt 2 has `number` 3 | `prompts.json` | `bad_value` | `prompt 2 > number` |
| 38 | `pick` is `1.5`; `0`; `1001` | `prompts.json` | `bad_value` | P1E1 ` > step 2 > pick` |
| 39 | `pick` is `"1"`; `true`; `null` | `prompts.json` | `bad_type` | P1E1 ` > step 2 > pick` |
| 40 | `text` of prompt 2 is three spaces | `prompts.json` | `bad_value` | `prompt 2 > entry 1 > text` |
| 41 | the Skill's id is `ada` | `wizard.json` | `duplicate_id` | `skill 1 > id` |
| 42 | `first_note` becomes `sang_late` | `wizard.json` | `duplicate_id` | `project 1 > entry 1 > id` |
| 43 | the Skill's id is `Count Hours`; `none` | `wizard.json` | `bad_value` | `skill 1 > id` |
| 44 | `linked_id` is `bell`; `choir` | `wizard.json` | `bad_value` | `tradition 1 > linked_id` |
| 45 | Ada has `is_heir` true, and Bo has it false | `wizard.json` | `bad_value` | `character 1 > is_heir` |
| 46 | Ada is Magical and has `is_heir` true, as Bo does | `wizard.json` | `bad_value` | `character 2 > is_heir` |
| 47 | the Skill's name has 81 letters | `wizard.json` | `bad_value` | `skill 1 > name` |
| 48 | "Tune the Bell" has three entries | `wizard.json` | `bad_value` | `project 1 > entry 3` |
| 49 | five Projects and the one Relationship | `wizard.json` | `bad_value` | `project 5` |
| 50 | the changes of 16, 22 and 41 together | one error in each file, in file order | as there | as there |
| 51 | the change of 24; read the error as a person sees it | `prompts.json` | `bad_value` | the line holds the file, the place and the value found |

### 11.4 Changing a prompt without changing a script

| # | Start | Action | Expected |
|---|---|---|---|
| 52 | a copy of the Stage 1 pack under `user://`, with the text of 2a changed to "A letter arrives. Who sent it?" and its steps to `[{"kind": "gain_skill", "type": "mundane"}]` | load it; new game; known roll d10 = 5, d6 = 4 | Prompt 2, entry 1, with the new text. The open request is `create_trait` for a Skill, type fixed as Mundane |
| 53 | the Stage 1 pack itself | the same roll | The draft's text; `create_trait` for a Resource, type not fixed |
| 54 | a copy with a ninth prompt added | load it | 9 prompts; the marker can land on 9 |
| 55 | every `.gd` file under `scripts/` | search for the first 30 characters of each of the 22 texts | Not found |

Cases 52 and 53 run in one test run, on the same scripts. For games already begun
when the pack changes, see cases 74 to 77 of `save-and-resume.md`.

### 11.5 The questions of creation

These are the loading part of the cases of `wizard-creation.md`, section 13, whose
numbers are in the second column. A copy is a copy of the Ritual pack.

| # | There | Load | Expected |
|---|---|---|---|
| 56 | 60 | the Ritual pack | No errors. `creation` equals the file in 7.5, with the left-out `text` of `name` as `""` and each `count` an int |
| 57 | 62 | a copy with `[{"count": 1, "type": "magical"}, {"count": 2}]` for Skills | Loads, with both groups as written; the second has no `type` |
| 58 | 63 | a copy whose last group in `entries` has `count` 4; then 5 | Loads; `bad_value` at `step 7 > ask 2 > count` |
| 59 | 64 | a copy whose `entries` ask for `[{"count": 4, "entry_kind": "experiment"}]` | `bad_value` at `step 7 > ask` |
| 60 | 65 | a copy without the `tradition` step | Loads, with 6 steps |
| 61 | 66 | a copy with `skills` before `characters` | Loads, with the steps in that order |
| 62 | 67 | a copy with the changes of `wizard-creation.md`, 3.3, rows 3 to 10, one at a time | The code and place in that table |
| 63 | 68 | a copy without `creation.json` | No errors. `creation` is `null`, and a game with the ready-made wizard can be started |

### 11.6 What an Heir is asked

Cases 99 to 105 of `succession.md`, section 13, test the loading of `succession.json`
and of the step `die`. They have no numbers of their own here.

## 12. Where each rule is covered

| Rule | Covered in |
|---|---|
| packs in `assets/packs/<pack>/`; each prompt entry holds its text and ordered steps (`hub/decisions.md`) | 2, 4 |
| display names and internal ids are distinct (`hub/decisions.md`) | 2, 7.1 |
| limits in `balance.gd` (`hub/decisions.md`) | 2.1, 3, 7.1 |
| wrapping and the prompt limit are pack settings (`hub/roadmap.md`) | 3 |
| the ready-made wizard (`hub/roadmap.md`) | 7.3; case 3 |
| changing a prompt means changing only the pack (`hub/roadmap.md`) | cases 52 to 55 |
| a step that needs a Character when none fits creates one first (`hub/decisions.md`) | `if_none_fits` in 5.2; 3a and 4b in 8 |

## 13. Open questions

Each has a default, used above, so building can go on.

Wording of the prompts:

1. **4a, "Uncheck an old one".** Grammatically "one" is an Experiment, and Experiments are never checked. Default: uncheck one Skill of either type. Traditions are not offered.
2. **7a, "you have an Encounter with a stranger".** Is it an instruction? Default: yes, `create_entry` Encounter. `prompt-notes.md` lists 7a among the prompts with no steps. That reading would differ only in letting the player write an Experiment instead.
3. **7a, the stranger.** Default: no Character is created, since the text does not say to. The player can still name one in the sentence.
4. **5b, "Start an Experiment".** Does it need a new Project? Default: no. It is an ordinary `create_entry`, so the Experiment may go in any active Project or a new one.
5. **5b, which Resource is lost.** The story points to the defective item from 5a. Default: any Resource, because the item may already be gone.
6. **3c, "What does this achievement cost you?"** Is the cost due only if a Project was completed? Default: no, it is always paid.
7. **3b, "You may move ... or regain".** Default: "may" covers both, and the player does at most one of them.
8. **1c, "you may move up to two".** Default: one `move_entry` with `up_to` 2, so no separate `optional` step. The player gains one Resource and one Skill, even if both moves complete a Project.
9. **1a, "a Skill related to a new Encounter".** Default: the Skill is gained first, as written, and then the Encounter. The app does not check that they are related.
10. **2a, which type of Resource.** The text speaks of mundane life. Default: the player chooses.
11. **4b, "malignant".** Default: hostile. Driving it off does not kill or change the Character.
12. **3a and 4b, a Character who fits already.** Default: nothing is asked. The player decides in the sentence which one it is about.
13. **5a, "Create a Magical Character", and 7b, "a new Mundane Character".** Default: always a new one, of any disposition.
14. **8a, the suitor.** Default: a new Character whose type and disposition the player chooses.
15. **8b, "a character".** Default: no step; the player names them in the sentence, and none is created if nobody is living.
16. **8c, who dies.** The story suggests the paramour or the apprentice. Default: any living Character.
17. **7c, "Pick two".** Default: the same option can be picked twice, as in `prompts-and-movement.md`.

The format:

18. **"A sister", "a manager", "a bookseller's apprentice".** Default: a `description` kept apart from the name, so that lists stay short. The screen may show it; Characters made in play have none.
19. **Unknown fields.** Default: an error, not a warning, so that a misspelt filter cannot go unnoticed.
20. **Notes for the owner inside a pack.** JSON has no comments, and an extra field is refused. Default: put notes in another file in the folder.
21. **Which order the starting Projects and Relationships were made in.** It only affects the order of lists. Default: Relationships first, as in the roadmap.
