# Spec: wizard creation

Stage 2, brought up to Stage 3. Covers inventing a wizard: the questions, their answers and checks, going
back, "Begin", and the finished wizard. These are headless rules in `scripts/sim/`;
the screens come later. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `save-and-resume.md`: the save file, when it is written and read, damaged and unreadable saves, setting an old save aside, and what the start screen offers.
- `prompt-pack-format.md`: the files of a pack, how they are loaded, and the errors for a bad pack.
- `traits-and-costs.md`: the fields of a trait and what they do in play.
- `projects-relationships-archive.md`: slots, containers and entries in play.
- `prompts-and-movement.md`: the game that starts after "Begin", and its history.
- `play-screen.md`: layout, node names and keyboard, for the creation screens too.
- `succession.md`: the line of wizards that a created wizard begins.

Words used below:

- An **entry** is an Experiment or an Encounter. A **container** is a Project or a Relationship. A **starting entry** is one written in creation.
- An **accepted answer** is one the rules took without an error.
- The **draft** is every accepted answer so far, and which question is open (section 7).
- The **created wizard** is what "Begin" gives: the shape of `wizard.json` plus `name` (section 9).
- The **counted** traits are those the pack asks for by number. The **linked trait** comes on top of them, with the Tradition.

## 1. What the player sees and does

1. The player answers one question at a time, in order: name, concept, three Characters, three Skills, three Resources, a Tradition, its linked trait, four starting entries.
2. Each question is one form with one button. An answer is taken whole or refused whole, with the reason.
3. Every answer given so far can be seen, and any of them can be opened and changed. The others stay as they are.
4. While writing a starting entry the player sees every trait made so far, and a reminder to use at least one.
5. After the last question the player sees the whole wizard and the button "Begin". Until it is pressed, everything can be changed. Afterwards the answers stand.
6. The game then starts with that wizard, on prompt 1, before the first roll.

The app writes, suggests, completes and corrects nothing. Choosing the ready-made
wizard skips all of this.

## 2. Limits

New constants for `scripts/sim/balance.gd`:

| Constant | Value | Meaning |
|---|---|---|
| `CONCEPT_MIN_LENGTH` | 1 | shortest concept, in characters |
| `CONCEPT_MAX_LENGTH` | 1500 | longest concept, in characters |

Already there, and used as they are:

| Typed text | Constants | Now |
|---|---|---|
| the wizard's name; every trait's name | `TRAIT_NAME_MIN_LENGTH`, `TRAIT_NAME_MAX_LENGTH` | 1 to 80 |
| a container's name | `CONTAINER_NAME_MIN_LENGTH`, `CONTAINER_NAME_MAX_LENGTH` | 1 to 80 |
| a starting entry's text | `ENTRY_TEXT_MIN_LENGTH`, `ENTRY_TEXT_MAX_LENGTH` | 1 to 500 |
| starting entries, since each fills a slot | `MAX_ACTIVE_CONTAINERS` | at most 5 |

How text is treated, the same as in play:

- White space at both ends is removed, then the length is checked, then the text is kept exactly: quotation marks, line breaks, accents, emoji and double spaces inside it are not changed.
- **White space** is what Godot's `strip_edges()` removes: the space, tab, line breaks and other characters up to U+0020. A no-break space (U+00A0) is not removed, so a text of only that is accepted.
- **Length** is Godot's `length()`, which counts Unicode code points. "é" typed as one character counts 1, and as "e" with a combining accent 2. A simple emoji counts 1, and a family emoji joined from three people counts 5. Text is never changed from one form to another.
- Two things may have the same name.

## 3. What comes from the pack

### 3.1 The file

A fourth file in the pack's folder, `creation.json`. Its place in the format is
`prompt-pack-format.md`, section 7.5.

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

### 3.2 The Ritual file, complete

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

### 3.3 A pack that cannot work

These are found when the pack is loaded, so no creation ever starts from one. The
codes are those of `prompt-pack-format.md`, section 9.2. "Step N" is the step's
position; a group is `ask 1`, `ask 2` and so on.

| Fault | Code | Place |
|---|---|---|
| **more starting entries than slots:** the counts in `entries` add up to more than `MAX_ACTIVE_CONTAINERS` | `bad_value` | `step N > ask M > count`, the first group that goes past the limit |
| **no Relationship possible:** every group in `entries` has `entry_kind` `"experiment"` | `bad_value` | `step N > ask` |
| no `name`, `concept` or `entries` step | `bad_value`, one for each, in that order | `steps` |
| a kind of step for the second time | `bad_value` | `step N > kind`, the later one |
| `entries` is not the last step | `bad_value` | `step N > kind` of `entries` |
| a `kind` not in 3.1 | `unknown_step_kind` | `step N > kind` |
| `is_heir` on a group whose `type` is not `"magical"` or whose `count` is not 1, or on a second group | `bad_value` | `step N > ask M > is_heir` |
| `is_heir` is `false` | `bad_value` | the same |
| `steps`, `ask` or `linked_kinds` is an empty list | `empty_list` | the field |
| a value in `linked_kinds` that is unknown or given twice | `bad_value` | `step N > linked_kinds` |

- One mistake gives one error. The first two rows are judged only if every group in the step is otherwise right, and rows 3 to 5 only if `steps` is not empty and every step has a known `kind`. Row 5 is not judged if a kind is there twice.
- Exactly `MAX_ACTIVE_CONTAINERS` starting entries is allowed.
- A pack whose groups leave every kind open does load. Whether the player made a Relationship is then checked at "Begin" (section 8).

## 4. The questions

### 4.1 The list

The rules make the list of questions from the pack once, when creation starts. It
never changes afterwards. Each question has an **id**, used by callers and in the
draft and never shown:

| Step | Questions | Kind |
|---|---|---|
| `name` | `name` | `name` |
| `concept` | `concept` | `concept` |
| `characters` | `character_1`, `character_2`, ... | `character` |
| `skills` | `skill_1`, ... | `skill` |
| `resources` | `resource_1`, ... | `resource` |
| `tradition` | `tradition`, then `linked` | `tradition`, `linked` |
| `entries` | `entry_1`, ... | `entry` |

After them comes `review`, of kind `review`. It asks for nothing: it is where the
player looks everything over and presses "Begin".

With the Ritual pack there are 17 questions: `name`, `concept`, `character_1` to
`character_3`, `skill_1` to `skill_3`, `resource_1` to `resource_3`, `tradition`,
`linked`, `entry_1` to `entry_4`; and then `review`.

Exactly one question, or `review`, is **open** at any time until "Begin". A new
creation opens the first question.

### 4.2 Answers

An answer is a dictionary with the fields of the open question.

| Kind | Field | | Value |
|---|---|---|---|
| `name` | `name` | required | text, trait name limits |
| `concept` | `text` | required | text, concept limits |
| `character` | `name` | required | text, trait name limits |
| | `type` | required, unless the pack fixes it | `"mundane"`, `"magical"` |
| | `disposition` | required | `"friendly"`, `"neutral"`, `"hostile"` |
| `skill` | `name` | required | text, trait name limits |
| | `type` | required, unless the pack fixes it | `"mundane"`, `"magical"` |
| `resource` | `name` | required | text, trait name limits |
| | `type` | required, unless the pack fixes it | `"mundane"`, `"magical"` |
| | `stationary` | optional | `true`, `false`; `false` if left out |
| `tradition` | `name` | required | text, trait name limits |
| `linked` | `kind` | required | one of the pack's `linked_kinds` |
| | `name` | required | text, trait name limits |
| | `type` | optional | `"magical"` only |
| | `disposition` | required for a Character | `"friendly"`, `"neutral"`, `"hostile"` |
| | `stationary` | optional, for a Resource | `true`, `false`; `false` if left out |
| `entry` | `kind` | required, unless the pack fixes it | `"experiment"`, `"encounter"` |
| | `text` | required | text, entry limits |
| | `container_name` | required | text, container name limits |

- **A fixed field** may be left out, and then takes the fixed value. If it is given it must be that value.
- **Nothing is filled in for the player** but fixed fields and `stationary`.
- A field the question does not have is ignored and not kept, as in play. So `is_heir` in an answer does nothing: the pack alone says who is the Heir.
- A `linked` answer has the fields of its kind only. `stationary` with a Skill is ignored.

### 4.3 Checking an answer

The first of these that applies is returned. After an error nothing has changed:
not the draft, the open question or anything else.

| # | Error | When | `field` |
|---|---|---|---|
| 1 | `wrong_state` | `review` is open, or "Begin" has succeeded | `""` |
| 2 | `bad_value` | the answer is not a dictionary | `""` |
| 3 | `bad_value` | a field the question has holds the wrong sort of value, such as a number for a text; `null` counts as this. Fields are taken in the order of 4.2 | that field |
| 4 | `bad_value` | `kind`, in `linked` or `entry`, is missing, not allowed, or not the fixed one | `kind` |
| 5 | `empty_text`, `text_too_long` | `text` is missing or outside its limits | `text` |
| 6 | `empty_name`, `name_too_long` | `name` or `container_name` is missing or outside its limits | that field |
| 7 | `bad_value` | `type` is missing, not allowed, or not the fixed one | `type` |
| 8 | `bad_value` | `disposition` is missing or not allowed | `disposition` |

- An error is `{"error": <word>, "field": <field>}`. The words are those of the existing specs. `field` is new: it says what the message is about.
- For `linked`, the `kind` decides which other fields the question has. If the `kind` is itself wrong in row 3 or 4, that is the error.
- A trait without a type therefore never gets into the draft, and neither does a linked trait that is not Magical.

### 4.4 When an answer is accepted

1. It becomes the question's accepted answer, trimmed, with fixed values and `stationary` filled in. An earlier answer to the same question is replaced whole.
2. The first question without an accepted answer opens; `review`, if every question has one.

The result is `{"error": "", "open": <id now open>, "replaced": <true or false>,
"reread_entries": <true or false>}`.

- `replaced` is true if the question had an accepted answer and the new one is different.
- `reread_entries` is true if `replaced` is true, the question is a `character`, `skill`, `resource`, `tradition` or `linked` one, and at least one starting entry is accepted (section 6).

## 5. The linked trait

- It is one new Magical Character, Skill or Resource. It does not replace a counted trait or take the place of one: with the Ritual pack and a linked Skill, the wizard has four Skills.
- An existing trait cannot be picked instead.
- **Asked for each kind:**

  | Kind | Asked | Set by the rules |
  |---|---|---|
  | Character | name, disposition | Magical, not the Heir |
  | Skill | name | Magical |
  | Resource | name, stationary or not | Magical |

- The two are two questions, so each can be changed alone.
- **Changing the Tradition** changes its name only. The linked trait stays, linked to it.
- **Changing the linked trait's kind** is a new answer to `linked`, and must be complete. When it is accepted the old trait is gone altogether: nothing of it is in the draft, the record or the created wizard. Until then the old one stands, so choosing another kind in the form and then leaving changes nothing.
- In the form, changing the kind keeps the typed name. A disposition or a tick belongs to the kind it was given for, and is not sent with another.

## 6. Going back

- **Which answers can be reached:** every question with an accepted answer, and the first one without. Once all are answered, `review` too. Later questions cannot be opened, so answers are never skipped.
- **How:** one action, open a question by its id. "Back" opens the question before the open one, and from `review` the last question. Each answer in the list of answers opens its own question.

  | Error | When |
  |---|---|
  | `wrong_state` | "Begin" has succeeded |
  | `bad_value` | the id is not text |
  | `unknown_id` | no question has that id |
  | `not_legal` | the question exists but cannot be reached yet |

- Opening a question changes which question is open and nothing else. Opening the one already open is allowed and does nothing.
- **What is kept:** every accepted answer. Opening a question does not withdraw its answer. A new answer replaces the old one to that question and no other.
- **What is removed:** only what a new answer replaces.
- **After a changed answer** the player is taken on to the first question without an answer, or to `review`, not to the next question in line. Sending the same answer again is accepted and has the same effect, with `replaced` false.
- **Typed text that was not accepted** is not in the draft, and the rules never see it. After an error the form keeps it. When another question is opened it is dropped without asking, and an earlier accepted answer to the question stands.

**A trait that a starting entry mentions.** Texts belong to the player. Changing or
renaming a trait never changes a starting entry, never removes one and never blocks
"Begin". The rules do not look for names in texts. If a starting entry is already
accepted, the result has `reread_entries` true and the screen says so (10.4).

**An entry's kind.** Changing it is a new answer to that `entry` question. The form
is filled with the accepted text and container name, and **both are kept** when the
kind is changed; the player may edit them or send them as they are. The container
becomes a Relationship instead of a Project, or the other way round, under the same
name. An entry whose kind the pack fixes cannot change it.

## 7. The draft

Plain data: dictionaries, text, `true` and `false`. It holds no numbers.

| Field | Value |
|---|---|
| `open` | the id of the open question, or `"review"` |
| `answers` | a dictionary from question id to accepted answer. A question without one is not in it |

An accepted answer holds exactly these fields:

| Kind | Fields |
|---|---|
| `name`, `tradition` | `name` |
| `concept` | `text` |
| `character` | `name`, `type`, `disposition` |
| `skill` | `name`, `type` |
| `resource` | `name`, `type`, `stationary` |
| `linked` | `kind`, then those of a `character`, `skill` or `resource` |
| `entry` | `kind`, `text`, `container_name` |

- The order of the fields in a dictionary means nothing.
- The answered questions are always the first ones in the list, with no gap.
- The rules hand out a copy. Changing it changes nothing in them.
- **Creation can be made again** from the pack and a draft. It is then the same as the one the draft came from, in every reading and in what every later action does. The draft given is copied.
- A draft that does not fit the pack is refused with `bad_draft`, and there is no creation. It does not fit if a field is missing, unknown or of the wrong sort; an id is not a question; the answered questions have a gap; an answer would not be accepted now, or would be changed by being accepted; or `open` cannot be reached. What the player is told is in `save-and-resume.md`.
- A new creation has the draft `{"open": <first question>, "answers": {}}`.
- After "Begin" there is no draft: asking for it gives `{}`.

When the draft is saved is in `save-and-resume.md`. Opening a question changes
`open`, although no answer was accepted.

## 8. "Begin"

"Begin" may be asked for at any time and is judged by the accepted answers alone,
whichever question is open. The screen offers it at `review` only. The first of
these that applies is returned:

| Error | When | Also holds |
|---|---|---|
| `wrong_state` | "Begin" has already succeeded | |
| `incomplete` | a question has no accepted answer | `missing`: the ids of all of them, in the order of the questions |
| `no_relationship` | no starting entry is an Encounter | |

Every error also holds `field`, as in 4.3, which is `""` here. After an error nothing
has changed and creation goes on.

- An incomplete wizard is never repaired, filled in or started.
- `no_relationship` cannot happen with the Ritual pack, whose first starting entry is always an Encounter. It can with a pack that leaves every kind open.

If all is well the result is `{"error": "", "wizard": ..., "history": ...}`: the
created wizard (section 9) and its starting lines (section 9.4).

- From then on the accepted answers stand. Every action in creation gives `wrong_state`.
- There is no other way to finish, and "Begin" is not confirmed.

## 9. The result

### 9.1 The created wizard

It has every field of the loaded `wizard.json`, with the optional ones filled in,
and `name`:

| Field | From |
|---|---|
| `name`, `concept` | the answers to `name` and `concept` |
| `characters` | the `character` questions, in order; then the linked Character, if there is one |
| `skills`, `resources` | the same way |
| `traditions` | the one Tradition, with `linked_id` the id of the linked trait. `[]` if the pack has no `tradition` step |
| `relationships` | one for each Encounter, in the order of the `entry` questions, holding that one entry |
| `projects` | one for each Experiment, the same way |

A step the pack leaves out gives an empty list.

- Each Character has `description` `""`, since creation asks for none, and `is_heir` true only for the one the pack fixes as the Heir.
- Each Resource has `stationary` true or false.

### 9.2 Ids and order

- Ids are `<kind>_<n>`, with `n` from 1 for each kind, in the order of the lists in 9.1: `character_1`, `skill_1`, `resource_1`, `tradition_1`, `relationship_1`, `project_1`. An entry in the n-th Relationship is `encounter_<n>`, and in the n-th Project `experiment_<n>`.
- So the linked trait has the last number of its kind: `skill_4`, with three counted Skills.
- They are given out at "Begin". Changing an entry's kind before then can change the ids of others, so nobody may keep one from before.
- This is the form of the ids made in play. In play a number already used is passed over, so the first Skill gained is `skill_4`, or `skill_5` after a linked Skill.
- **Things count as made** in the order of `prompt-pack-format.md`, section 7.2: Relationships before Projects, and entries in the order of their containers. Traits run in the order of their lists. This can differ from the order the entries were written in, which is the order of the history (9.4).

### 9.3 Start values

A game starts from the created wizard as from the ready-made one, by using it in
place of the pack's `wizard`. The pack itself is not changed.

| Thing | Starts |
|---|---|
| every trait | held or living, unchecked, `death_cause` `""` |
| the Tradition | Magical, linked to its linked trait |
| every container | `active`, with one entry |
| every entry | `active` |
| the Archive | empty |
| lost, dead, checked or completed things | none |
| slots used | one for each starting entry: 4 of 5 with the Ritual pack |
| the line | one wizard, with the wizard's name |
| marker, used prompts, count, state | prompt 1, none, 0, `ready_to_roll` |
| history | the starting lines |

**Creation draws nothing.** Its rules are not given a `RandomNumberGenerator` at all.
The first roll of a game is the same whichever wizard starts it.

### 9.4 "What you wrote"

"Begin" also gives the starting lines: one for each starting entry, **in the order of
the `entry` questions**. They have the form of a line in play:

```json
{"turn": 0, "prompt": 0, "entry": 0, "id": "encounter_1", "kind": "encounter", "text": "..."}
```

- **`turn`, `prompt` and `entry` are all 0** in a starting line, as whole numbers. In play each is at least 1, so 0 always means "written before the first prompt".
- The game is given these lines when it is made and starts its history with them. The first line written in play comes after them, with turn 1.
- They do not count towards the prompt limit: the count starts at 0.
- Like every line they stay in the history whatever becomes of the entry.
- They are handed over beside the wizard because the wizard's lists do not say in what order an Encounter and an Experiment were written. A game made from the ready-made wizard is given none, so its history starts empty, as now.
- The game adds `wizard` 1 to each starting line (`succession.md`, section 3). What "Begin" gives does not change.
- If the player goes back and changes an entry, only the accepted version at "Begin" is in the list.
- On the screen a starting line is headed "Before the first prompt - Encounter", or "- Experiment".

## 10. What the player sees at each question

Layout, node names and keyboard are left to the later revision of `play-screen.md`.
Wording in quotation marks is exact. Numbers, names and limits in it are examples,
filled in from the pack, the answers and the limits this creation was made with
(`save-and-resume.md`, 2.3).

### 10.1 On every question

- "Question 5 of 17". Not on `review`.
- The question's heading and form (10.2), and between them the pack's `text`, or `linked_text` for the linked trait, if it is not empty.
- If the question has an accepted answer, the form is filled with it. Otherwise text boxes are empty, nothing is chosen and nothing is ticked. A fixed value is shown as text and cannot be changed.
- The button "Back", except on the first question, with the line "Going back drops what you have typed here and not kept."
- The list "Your answers so far": each answered question by its label (10.5) with its answer whole, and each opens its question. Questions not answered read "Skill 3: not answered yet" and cannot be opened, except the first of them.
- Typed text is shown as plain text: `[b]` appears as `[b]`.

### 10.2 The forms

| Question | Heading | Form | Button |
|---|---|---|---|
| `name` | "What is your wizard's name?" | "Name" | "Keep this name" |
| `concept` | "Who is your wizard?" | the writing box; the count "62 of 1500 characters" | "Keep this concept" |
| `character` | "Character 1 of 3"; if the Heir, "Character 3 of 3: your Heir" | "Name"; "Type": "Mundane", "Magical"; "Disposition": "Friendly", "Neutral", "Hostile" | "Keep this Character" |
| `skill` | "Skill 1 of 3" | "Name"; "Type" | "Keep this Skill" |
| `resource` | "Resource 1 of 3" | "Name"; "Type"; the tick box "Stationary: it cannot be moved" | "Keep this Resource" |
| `tradition` | "Name your Tradition" | "Name"; the line "A Tradition is always Magical." | "Keep this Tradition" |
| `linked` | "What comes with Tidal Arithmetic?" | "Kind": "A Character", "A Skill", "A Resource"; then, for the kind chosen, the rest (5) | "Keep this Character", "... Skill" or "... Resource"; "Keep this" before a kind is chosen |
| `entry` | "Starting entry 1 of 4" | see 10.3 | "Keep this entry" |
| `review` | "Your wizard" | see 10.4 | "Begin" |

- For `linked`, under the kinds: "It is new and Magical, and comes on top of what you have made." For a Character, also: "They are not your Heir."
- The writing box is that of `play-screen.md`, section 7.3.1, with its counting. The line "One sentence is enough." is shown for entries and not for the concept.
- The numbers "1 of 3" come from the pack. The linked trait is not counted in them.

### 10.3 Writing a starting entry

From the top:

1. "Kind": "An Experiment: magical work, kept in a Project"; "An Encounter: mundane life, kept in a Relationship". If the pack fixes it, only that one, as text.
2. The heading "Your traits so far", and **every trait accepted so far**, each in the form of `play-screen.md`, section 10.2, such as "Pim - Magical, neutral, Heir". Skills, Resources, Traditions, then Characters, the linked trait last of its kind. They cannot be pressed, and pressing or picking one never puts text in the box.
3. The reminder: **"Use at least one of these traits in your sentence. The game does not check."** It is always there, whatever is typed.
4. "Write one sentence: an Experiment" or "... an Encounter"; before a kind is chosen, "Write one sentence". The writing box, "One sentence is enough." and the count "62 of 500 characters".
5. "Name the new Project for it" or "Name the new Relationship for it"; before a kind is chosen, "Name the new Project or Relationship for it". A name box.

### 10.4 Lines after an answer, and the look over

- After an answer with `reread_entries` true: "Your starting entries were not changed. Read them again in case they mention what you changed." It goes away with the next accepted answer.
- `review` shows the name, the concept, every trait, and each starting entry with its container ("Relationship: The Night Shift"). Under them: "You can still change any answer. Once you begin, they stand."

### 10.5 Refused answers

One line, beginning "Not accepted:". The form keeps everything typed, chosen and
ticked. The line goes away with the next accepted answer or when another question is
opened.

| Error | `field` | Line |
|---|---|---|
| `empty_name` | `name` | "Give it a name first."; on the `name` question, "Give your wizard a name first." |
| `empty_name` | `container_name` | "Name the Project or Relationship first." |
| `name_too_long` | either | "That name is too long. The limit is 80 characters." |
| `empty_text` | `text` | "Write something first." |
| `text_too_long` | `text` | "That is too long. The limit is 1500 characters." |
| `bad_value` | `type` | "Choose Mundane or Magical." |
| `bad_value` | `disposition` | "Choose friendly, neutral or hostile." |
| `bad_value` | `kind`, in `linked` | "Choose what kind of trait it is." |
| `bad_value` | `kind`, in `entry` | "Choose an Experiment or an Encounter." |
| `incomplete` | | "You cannot begin yet. Still missing: Skill 3, Tradition, Linked trait." |
| `no_relationship` | | "You cannot begin without a Relationship. Make at least one starting entry an Encounter." |
| any other | | "That cannot be done now." |

Labels: "Name", "Concept", "Character 1", "Skill 1", "Resource 1", "Tradition",
"Linked trait", "Starting entry 1". `incomplete` names every missing part, in order.
The screen offers "Begin" only when nothing is missing, so that line and the last row
do not occur in ordinary use.

## 11. What the rules offer to callers

These live in a `RefCounted` class in `scripts/sim/`, with no scene and no text from
the pack in it. The builder may choose other names; the behaviour is fixed. It is made
from the loaded pack's creation data, the limits, and a draft if there is one.

| Action | Result |
|---|---|
| answer the open question | 4.3, 4.4 |
| open a question by id | `{"error": "", "open": <id>}`, or an error with `field` `""` (6) |
| begin | 8 |

Reading changes nothing, and everything handed out is a copy:

| Reading | Gives |
|---|---|
| the draft | section 7 |
| the open question | as below; `{}` after "Begin" |
| the list of questions | for each, in order, without `review`: `id`, `kind`, `number`, `answered`, `can_open`; `[]` after "Begin" |
| the wizard so far | the shape of 9.1, made from the accepted answers: `""` for a missing name or concept, short or empty lists, and `linked_id` `""` while there is no linked trait. For the list of traits and for `review`. After "Begin", the created wizard |

The open question holds:

| Field | Value |
|---|---|
| `id`, `kind` | as in 4.1 |
| `number`, `total` | "1 of 3" within the kind; 1 and 1 where there is only one |
| `position`, `positions` | "5 of 17" among all questions. For `review` both numbers and both positions are 0 |
| `text` | the pack's `text` or `linked_text`, or `""` |
| `fixed` | the fixed fields and their values, such as `{"type": "magical"}`. For `linked` always that. `{}` if nothing is fixed |
| `is_heir` | true for the Character the pack makes the Heir, otherwise false |
| `kinds` | the kinds the player may choose from: for `linked`, the pack's; for an `entry`, `["experiment", "encounter"]`, or `[]` if fixed; `[]` for any other |
| `answer` | the accepted answer, or `{}` |

## 12. One whole creation

The Ritual pack.

| # | Open question | Answer | Then |
|---|---|---|---|
| 1 | `name` | "  Ines Marlow " | kept as "Ines Marlow"; `concept` opens |
| 2 | `concept` | "Ines keeps the night ferry office in a Baltic harbour town, 1911.", a line break, "She learned to read from tide tables; one night the numbers answered." | `character_1` |
| 3 | `character_1`, Mundane fixed | "Tomas Reik", friendly | `character_2` |
| 4 | `character_2`, Mundane fixed | "Widow Halloran", hostile | `character_3` |
| 5 | `character_3`, Magical fixed, Heir | "Pim", neutral | `skill_1` |
| 6 | `skill_1` | "Read the Tide Tables", no type | `bad_value`, `type`: "Not accepted: Choose Mundane or Magical." `skill_1` stays open and the name stays in the box |
| 7 | `skill_1` | the same, Mundane | `skill_2` |
| 8 | `skill_2` | "Lie to Inspectors", Mundane | `skill_3` |

**The draft at this point:**

```json
{
  "open": "skill_3",
  "answers": {
    "name": {"name": "Ines Marlow"},
    "concept": {"text": "Ines keeps the night ferry office in a Baltic harbour town, 1911.\nShe learned to read from tide tables; one night the numbers answered."},
    "character_1": {"name": "Tomas Reik", "type": "mundane", "disposition": "friendly"},
    "character_2": {"name": "Widow Halloran", "type": "mundane", "disposition": "hostile"},
    "character_3": {"name": "Pim", "type": "magical", "disposition": "neutral"},
    "skill_1": {"name": "Read the Tide Tables", "type": "mundane"},
    "skill_2": {"name": "Lie to Inspectors", "type": "mundane"}
  }
}
```

| # | Open question | Answer | Then |
|---|---|---|---|
| 9 | `skill_3` | "Call Fog", Magical | `resource_1` |
| 10 | `resource_1` | "The Ferry Office", Mundane, stationary | `resource_2` |
| 11 | `resource_2` | "A Brass Key", Mundane | `resource_3` |
| 12 | `resource_3` | "A Jar of Still Water", Magical | `tradition` |
| 13 | `tradition` | "Tidal Arithmetic" | `linked` |
| 14 | `linked` | a Resource, "The Ninth Table" | `entry_1`. Ten counted and linked traits and the Tradition are shown |
| 15 | `entry_1`, Encounter fixed | "Tomas brings me coffee at four; I hide the wet numbers under my sleeve.", in "The Night Shift" | `entry_2` |
| 16 | `entry_2` | Experiment, "I add the Ninth Table backwards until the harbour bell rings once; nobody is near it.", in "Make the Sums Hold" | `entry_3` |
| 17 | `entry_3` | Encounter, "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand.", in "Harbour Street" | `entry_4` |
| 18 | `entry_4` | Experiment, "Pim and I call fog into the jar; it knocks to be let out.", in "What the Fog Wants" | `review` |
| 19 | `review` | opens `linked` | the form holds "A Resource" and "The Ninth Table" |
| 20 | `linked` | a Character, "The Drowned Clerk", hostile | `replaced` and `reread_entries` are true; `review` opens. "The Ninth Table" is gone, but `entry_2` still names it: "Your starting entries were not changed. ..." |
| 21 | `review` | opens `entry_2` | the form holds its kind, text and "Make the Sums Hold" |
| 22 | `entry_2` | the same kind and name, with the text "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\"." | `review` |

**The draft at this point:**

```json
{
  "open": "review",
  "answers": {
    "name": {"name": "Ines Marlow"},
    "concept": {"text": "Ines keeps the night ferry office in a Baltic harbour town, 1911.\nShe learned to read from tide tables; one night the numbers answered."},
    "character_1": {"name": "Tomas Reik", "type": "mundane", "disposition": "friendly"},
    "character_2": {"name": "Widow Halloran", "type": "mundane", "disposition": "hostile"},
    "character_3": {"name": "Pim", "type": "magical", "disposition": "neutral"},
    "skill_1": {"name": "Read the Tide Tables", "type": "mundane"},
    "skill_2": {"name": "Lie to Inspectors", "type": "mundane"},
    "skill_3": {"name": "Call Fog", "type": "magical"},
    "resource_1": {"name": "The Ferry Office", "type": "mundane", "stationary": true},
    "resource_2": {"name": "A Brass Key", "type": "mundane", "stationary": false},
    "resource_3": {"name": "A Jar of Still Water", "type": "magical", "stationary": false},
    "tradition": {"name": "Tidal Arithmetic"},
    "linked": {"kind": "character", "name": "The Drowned Clerk", "type": "magical", "disposition": "hostile"},
    "entry_1": {"kind": "encounter", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve.", "container_name": "The Night Shift"},
    "entry_2": {"kind": "experiment", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\".", "container_name": "Make the Sums Hold"},
    "entry_3": {"kind": "encounter", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand.", "container_name": "Harbour Street"},
    "entry_4": {"kind": "experiment", "text": "Pim and I call fog into the jar; it knocks to be let out.", "container_name": "What the Fog Wants"}
  }
}
```

The player presses "Begin". **The created wizard:**

```json
{
  "name": "Ines Marlow",
  "concept": "Ines keeps the night ferry office in a Baltic harbour town, 1911.\nShe learned to read from tide tables; one night the numbers answered.",
  "characters": [
    {"id": "character_1", "name": "Tomas Reik", "description": "", "type": "mundane", "disposition": "friendly", "is_heir": false},
    {"id": "character_2", "name": "Widow Halloran", "description": "", "type": "mundane", "disposition": "hostile", "is_heir": false},
    {"id": "character_3", "name": "Pim", "description": "", "type": "magical", "disposition": "neutral", "is_heir": true},
    {"id": "character_4", "name": "The Drowned Clerk", "description": "", "type": "magical", "disposition": "hostile", "is_heir": false}
  ],
  "skills": [
    {"id": "skill_1", "name": "Read the Tide Tables", "type": "mundane"},
    {"id": "skill_2", "name": "Lie to Inspectors", "type": "mundane"},
    {"id": "skill_3", "name": "Call Fog", "type": "magical"}
  ],
  "resources": [
    {"id": "resource_1", "name": "The Ferry Office", "type": "mundane", "stationary": true},
    {"id": "resource_2", "name": "A Brass Key", "type": "mundane", "stationary": false},
    {"id": "resource_3", "name": "A Jar of Still Water", "type": "magical", "stationary": false}
  ],
  "traditions": [
    {"id": "tradition_1", "name": "Tidal Arithmetic", "linked_id": "character_4"}
  ],
  "relationships": [
    {"id": "relationship_1", "name": "The Night Shift", "entries": [
      {"id": "encounter_1", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve."}
    ]},
    {"id": "relationship_2", "name": "Harbour Street", "entries": [
      {"id": "encounter_2", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand."}
    ]}
  ],
  "projects": [
    {"id": "project_1", "name": "Make the Sums Hold", "entries": [
      {"id": "experiment_1", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\"."}
    ]},
    {"id": "project_2", "name": "What the Fog Wants", "entries": [
      {"id": "experiment_2", "text": "Pim and I call fog into the jar; it knocks to be let out."}
    ]}
  ]
}
```

**The starting lines,** in the order written:

```json
[
  {"turn": 0, "prompt": 0, "entry": 0, "id": "encounter_1", "kind": "encounter", "text": "Tomas brings me coffee at four; I hide the wet numbers under my sleeve."},
  {"turn": 0, "prompt": 0, "entry": 0, "id": "experiment_1", "kind": "experiment", "text": "The Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\"."},
  {"turn": 0, "prompt": 0, "entry": 0, "id": "encounter_2", "kind": "encounter", "text": "Widow Halloran counts my lamps aloud from her window; I wave with the wrong hand."},
  {"turn": 0, "prompt": 0, "entry": 0, "id": "experiment_2", "kind": "experiment", "text": "Pim and I call fog into the jar; it knocks to be let out."}
]
```

## 13. Test cases

All are headless, with no scene, and need no seed unless one is given. "New" is a new
creation with the Ritual pack. "Full" is a creation made again from the second draft
in section 12, so `review` is open. "At X" is Full with the answers from question X on
left out and X open. "Unchanged" means that the draft equals a copy taken before.
Where an answer is given in part, its other fields are valid.

### From the first question to the last

| # | Start | Action | Expected |
|---|---|---|---|
| 1 | New | read the list of questions and the open one | the 17 ids of 4.1, in order, none answered; only `name` has `can_open`; `name` is open, position 1 of 17; the draft is `{"open": "name", "answers": {}}` |
| 2 | New | the answers of section 12, rows 1 to 22, and "Begin" | after row 8 and row 22 the draft equals the one shown; the created wizard and the starting lines equal those shown |
| 3 | case 2 | start a game with it; read the record | 4 Characters, 3 Skills, 3 Resources, 1 Tradition linked to `character_4`, 2 Relationships and 2 Projects with 1 entry each. `character_3` is the only Heir. Nothing is checked, lost, dead or completed; the Archive is empty; 4 slots are used; count 0, marker 1, `ready_to_roll` |
| 4 | Full, with `linked` a Skill "Hum" in place of the Character | "Begin" | 3 Characters, 4 Skills, 3 Resources; "Hum" is `skill_4`, Magical; `linked_id` is `skill_4` |
| 5 | Full, with `linked` a Resource "The Ninth Table", stationary | "Begin" | 3 Characters, 3 Skills, 4 Resources; `resource_4` is Magical and stationary, and linked |
| 6 | Full, with all four entries Encounters | "Begin" | 4 Relationships, `projects` is `[]`; ids `encounter_1` to `encounter_4` |
| 7 | Full, with entries 2 to 4 Experiments | "Begin" | 1 Relationship, 3 Projects |
| 8 | Full | "Begin"; then answer, open `name`, and "Begin" again | `wrong_state` each time; the draft is `{}` |
| 9 | the Ritual pack | compare the loaded pack before and after case 2 and a whole game | equal |

### Refused answers

| # | Start | Action | Expected |
|---|---|---|---|
| 10 | At `character_1` | no disposition; "angry" | `bad_value`, `disposition`, both times; unchanged |
| 11 | At `character_1` | type Magical, where Mundane is fixed | `bad_value`, `type`; unchanged |
| 12 | At `character_1` | no type | accepted; the draft holds `"mundane"` |
| 13 | At `character_1` | `is_heir` true | accepted; the draft does not hold it; at "Begin" `character_3` is the only Heir |
| 14 | At `skill_1` | no type; `"Magical"`; `null` | `bad_value`, `type`, each time; unchanged |
| 15 | At `resource_1` | no `stationary`; or `stationary` `"yes"` | accepted as `false`; `bad_value`, `stationary` |
| 16 | At `skill_1` | an empty name and no type | `empty_name`: the name is judged first |
| 17 | At `skill_1` | `"Hum"`, not in a dictionary; a name of 5 | `bad_value` with `field` `""`; `bad_value`, `name` |
| 18 | At `linked` | no kind; `"tradition"`; a kind and `type` Mundane | `bad_value`, `kind`; the same; `bad_value`, `type` |
| 19 | At `linked` | a Character without a disposition; a Skill with a disposition | `bad_value`, `disposition`; accepted, without it in the draft |
| 20 | At `entry_1` | kind Experiment, where Encounter is fixed | `bad_value`, `kind`; unchanged |
| 21 | At `entry_2` | no kind; no text; no container name | `bad_value`, `kind`; `empty_text`, `text`; `empty_name`, `container_name` |
| 22 | Full | answer anything | `wrong_state`: `review` asks nothing |

### Each way creation cannot finish

| # | Start | Action | Expected |
|---|---|---|---|
| 23 | New | "Begin" | `incomplete`; `missing` holds all 17 ids in order; unchanged |
| 24 | At X, once for each of the 17 questions | "Begin" | `incomplete`; `missing` holds X and every later question; unchanged |
| 25 | At `linked` | "Begin" | `incomplete`, with `linked` first in `missing`: a Tradition alone is not enough |
| 26 | At `skill_1` | answer without a type, then "Begin" | the answer is refused, and `skill_1` is first in `missing` |
| 27 | the pack with `entries` asking `[{"count": 2}]` | answer everything, with two Experiments; "Begin" | `no_relationship`; unchanged |
| 28 | case 27 | open `entry_2`, change its kind to Encounter; "Begin" | succeeds: 1 Relationship, 1 Project |

### Going back

| # | Start | Action | Expected |
|---|---|---|---|
| 29 | Full | open each of the 17 questions in turn, then `review` | each opens, with its accepted answer; only `open` changes |
| 30 | Full | open `skill_1`; answer "Row in the Dark", Mundane | `replaced` and `reread_entries` true; `review` opens; the other 16 answers are the same |
| 31 | At `resource_2` | open `name`; answer "Ina" | `resource_2` opens, not `concept`; `reread_entries` is false |
| 32 | At `resource_2` | open `resource_3`; `review`; `nope`; 7 | `not_legal`; `not_legal`; `unknown_id`; `bad_value`; unchanged |
| 33 | At `resource_2` | open `concept`, then `resource_2` | `resource_2` is open again; nothing is lost |
| 34 | Full | open `skill_1`; send its accepted answer again | accepted; `replaced` and `reread_entries` false; the draft is unchanged |
| 35 | Full | open `skill_1`; answer with an empty name; open `review` | `empty_name`; the draft equals the one at the start |
| 36 | Full | rename "Pim", whom `entry_4` mentions, to "Oona" | `entry_4` still says "Pim"; "Begin" succeeds; `character_3` is "Oona" and still the Heir |
| 37 | At `entry_1` | rename "Pim" | `replaced` true, `reread_entries` false: no entry is accepted yet |
| 38 | Full | open `entry_2`; Encounter, with the same text and container name | "Begin" gives 3 Relationships and 1 Project; `relationship_2` is "Make the Sums Hold", holding `encounter_2` with the same text; the starting lines keep the order of the questions |

### The linked trait

| # | Start | Action | Expected |
|---|---|---|---|
| 39 | Full | change `linked` to a Skill "Hum" | "The Drowned Clerk" is nowhere in the draft, except in the text of `entry_2`; the wizard so far has 3 Characters and 4 Skills |
| 40 | case 39 | "Begin" | `linked_id` is `skill_4`, and no Character has the old name; nothing is marked dead or lost |
| 41 | Full | change `linked` to a Skill with an empty name | `empty_name`; the Character still stands |
| 42 | Full | rename the Tradition | `linked` is unchanged, and the renamed Tradition is linked to `character_4` |
| 43 | Full | "Begin" | `character_4` has `is_heir` false |

### Text at the limits

Do each on a new creation brought to that question. "n letters" is the letter "a" n
times.

| # | Text | Values | Expected |
|---|---|---|---|
| 44 | the wizard's name; a Character's, Skill's, Resource's, Tradition's and linked trait's name; a container's name | 1, 79 and 80 letters; 81 letters | accepted; `name_too_long` |
| 45 | the concept | 1, 1499 and 1500 letters; 1501 letters | accepted; `text_too_long` |
| 46 | an entry's text | 1, 499 and 500 letters; 501 letters | accepted; `text_too_long` |
| 47 | every text of 44 to 46 | empty; three spaces; a tab and two line breaks | `empty_name` or `empty_text` each time; unchanged |
| 48 | the wizard's name | two spaces, 80 letters, two spaces | accepted, 80 letters |
| 49 | the concept | two line breaks, 1500 letters, a line break | accepted, 1500 letters |
| 50 | the wizard's name | 80 times U+1F600 (a face); 81 times | accepted; `name_too_long` |
| 51 | the wizard's name | 16 family emoji of 5 code points; 17 of them | accepted, length 80; `name_too_long` |
| 52 | the wizard's name | 40 times "e" with U+0301; and one more "e" with U+0301 | accepted, length 80 and not joined into "é"; `name_too_long` |
| 53 | the wizard's name | one no-break space, U+00A0 | accepted |

### Text kept as typed

| # | Start | Action | Expected |
|---|---|---|---|
| 54 | New | in every text of a whole creation use: `"Quote" 'single' “curly” \n [b]`, two spaces, "é", "e" with U+0301, "ß", "日本" and a face emoji. `\n` is a backslash and an "n" | the draft, the created wizard, the starting lines and the game's record hold exactly the same code points |
| 55 | At `concept`; At `entry_1` | a text with a line break, an empty line, and a carriage return with a line break in the middle | kept exactly |

### The draft

| # | Start | Action | Expected |
|---|---|---|---|
| 56 | section 12, after each row | take the draft; make creation again from it | every reading is equal; after the remaining rows the created wizard and the lines are equal |
| 57 | case 56 | turn the draft into JSON text and back first | the same: the draft holds no numbers |
| 58 | Full | change the draft that was handed out, the open question and the wizard so far; read them again | unchanged |
| 59 | the Ritual pack | make creation from the second draft in section 12, changed one way at a time: without `answers`; without `skill_1`; with `skill_9`; `open` is `"nope"`; a Skill's type is `"magic"`; a name begins with a space; an extra field; `open` `"entry_1"` with `character_2` and all later answers missing | `bad_draft` each time |

### The pack

| # | Start | Action | Expected |
|---|---|---|---|
| 60 | the Ritual pack | load it | no errors; the creation data equals 3.2, with the left-out `text` of `name` as `""` and each `count` an int |
| 61 | a copy with the Skills' `count` 4; then 1 | create a wizard with a linked Resource | 18 questions and 4 Skills, `skill_4` not linked; 15 questions and 1 Skill. No script differs |
| 62 | a copy with `[{"count": 1, "type": "magical"}, {"count": 2}]` for Skills | read `skill_1` and `skill_2` | `fixed` is `{"type": "magical"}`, then `{}` |
| 63 | a copy whose last group in `entries` has `count` 4; then 5 | load it | loads, and "Begin" gives 5 used slots; `bad_value` at `step 7 > ask 2 > count` |
| 64 | a copy whose `entries` ask for `[{"count": 4, "entry_kind": "experiment"}]` | load it | `bad_value` at `step 7 > ask` |
| 65 | a copy without the `tradition` step | create a wizard | 15 questions; `traditions` is `[]` |
| 66 | a copy with `skills` before `characters` | read the list of questions | the Skills come first |
| 67 | a copy with the changes of 3.3, rows 3 to 10, one at a time | load it | the code and place of the table |
| 68 | a copy without `creation.json` | load it | no errors; there is no creation data; the ready-made wizard can be played |

### Playing a created wizard

| # | Start | Action | Expected |
|---|---|---|---|
| 69 | the wizards of cases 2, 4, 5, 6 and 7 | for each of the 22 prompt entries of prompts 1 to 8, a new game on a pack holding only that prompt entry, with a limit of 1; roll 1, 1 and answer every request with its first legal option | each ends with `prompt_limit` and count 1; no request is left without a legal answer |
| 70 | case 2 | play the real pack to the end with seeds 1 to 10 | every game ends for a reason in `prompts-and-movement.md`, section 11.1 |
| 71 | case 2 | gain a Skill; a Character; write an Encounter in a new Relationship | `skill_4`; `character_5`; `encounter_3` in `relationship_3` |
| 72 | case 2, and the ready-made wizard | roll both games with seed 1 | the same dice: creation drew nothing |

### "What you wrote"

| # | Start | Action | Expected |
|---|---|---|---|
| 73 | case 2, before the first roll | read the history | the four starting lines, with 0 for `turn`, `prompt` and `entry`, each an int |
| 74 | case 2, a pack with a limit of 2 and two prompt entries without steps | answer both | the game ends after the second, not sooner; the count is 2; the summary holds 6 lines: four with turn 0, then turns 1 and 2 |
| 75 | case 74, but `encounter_1` is lost in play | read the summary | its line is still first |
| 76 | the ready-made wizard, the same pack | the same | 2 lines, turns 1 and 2; none of its own entries |

### The reading a screen needs

| # | Start | Action | Expected |
|---|---|---|---|
| 77 | At `entry_1` | read the wizard so far | all 11 traits, with the Heir and the link; no container |
| 78 | At `character_3`; At `linked`; At `entry_2` | read the open question | `fixed` Magical, `is_heir` true, 3 of 3, position 5 of 17; `kinds` character, skill, resource; `kinds` experiment, encounter, `fixed` `{}`, 2 of 4 |
| 79 | At `entry_1` | answer with a text that names no trait | accepted |

## 14. Checks for a person

A test cannot judge these. They wait for the creation screens.

1. At each question it is clear what is asked, how far along you are, and how to go back.
2. While writing a starting entry the traits, the reminder and the writing box can be seen together, and the reminder reads as help and not as an error.
3. The pack's guidance is easy to read and does not push you towards a particular wizard.
4. After you rename a trait, the line about your starting entries is noticed.
5. It is plain that going back drops what was typed and not kept, before you do it.
6. Before "Begin" you can read your whole wizard, and it is plain that the answers will stand.
7. "What you wrote" at the end begins with your starting entries, and you can tell them from those written in play.
8. Nowhere does the app offer a name, an idea or a sentence.

## 15. Where each rule is covered

| Stage 2 acceptance in `hub/roadmap.md` | Cases |
|---|---|
| a wizard from the first question to the last, exactly as listed; nothing checked or lost; an empty Archive | 1 to 7 |
| cannot finish with a part missing | 23, 24 |
| ... a trait without a type | 14, 26 |
| ... a Tradition without its linked Magical trait | 18, 25 |
| ... no Relationship | 27, 64 |
| changing an earlier answer keeps the others | 29 to 38 |
| the linked trait's old kind is gone | 39 to 41 |
| the traits are seen, the reminder is given, nothing is checked or suggested | 77, 79; 10.3; checks 2 and 8 |
| every entry of prompts 1 to 8 can be resolved with a created wizard | 69 |
| the number of Skills changes with the pack alone | 61 |
| text comes back as typed | 54, 55, 57 |

| Rule in `hub/roadmap.md`, Stage 2 | Section |
|---|---|
| the name, with a trait's limits, before the concept | 2, 3.2 |
| the concept: required, up to 1,500 characters | 2, 4.2 |
| any answer can be changed until "Begin" | 6, 8 |
| starting entries first in "What you wrote", outside the prompt limit | 9.4 |

Saving, the start screen and everything on that stage's out-of-scope list are not
covered here.

## 16. Changes needed in other specs

This order changes none of them. A later order makes these changes.

### `prompt-pack-format.md`

| Section | Change |
|---|---|
| 2, table and first paragraph | Add `creation.json`: "the questions of wizard creation". The other three files are required; this one is optional |
| 2.1 | Add `count` to the fields that are whole numbers |
| new section after 7 | The format and the Ritual file: 3.1 and 3.2 of this spec |
| 7.1 | Say that `wizard.json` has no `name` field, and that a created wizard has the same shape with `name` added |
| 7.4 | The row on the wizard's own name: "none in `wizard.json`; a created wizard has one" |
| 9.1 | The loaded pack has `creation`: the object of `creation.json`, or `null` if there is no such file. `text` and `linked_text` become `""` when left out; `type`, `is_heir` and `entry_kind` stay absent |
| 9.2 | `file` may be `creation.json`. `missing_file` is given for it only if it is there and cannot be read, so a missing folder still gives three errors. `unknown_step_kind` covers its `kind`; `bad_value` and `empty_list` cover 3.3 of this spec |
| 9.3 | Items in `steps` of `creation.json` are `step 1`; items in `ask` are `ask 1` |
| 9.4 | `creation.json` is checked last, after `wizard.json`. Add the two rules on one mistake, one error at the end of 3.3 |
| 10 | Remove "creation steps in place of a ready-made wizard" from the list |
| 11 | Add cases 60 and 62 to 68 of this spec |

### `prompts-and-movement.md`

| Section | Change |
|---|---|
| 1, 7.1 | A game starts from the ready-made wizard or a created one. Creation comes before the game and is not one of its states |
| 6 | Add: starting entries do not raise the count |
| 11.2 | The history begins with the starting lines the game is given, or empty if it is given none. In them `turn`, `prompt` and `entry` are 0, meaning before the first prompt. In a line written in play each is at least 1. The sentence on the ready-made wizard's entries stays |
| 11.3 | `history`: "every line, oldest first, the starting lines before all others" |
| 11.4 | A new game is made from a pack and a wizard, with that wizard's starting lines if it was created. "The history is empty" becomes "the history holds only the starting lines, if any", and "the ready-made wizard's again" becomes "that wizard's again". What the player is offered after the end is in `save-and-resume.md` |
| 13 | Add cases 71 to 76 of this spec |
| 15, question 9 | Add: and the starting entries of a created wizard |

### `play-screen.md`

| Section | Change |
|---|---|
| 1, table | The concept, the Characters' `description` and the name come from the wizard the game started with, not from the pack |
| new section | The creation screens: layout, node names and keyboard, with the wording of section 10 of this spec |
| 3 | In the prompt area, under "Your wizard", the created wizard's name on a line of its own, then the concept. "The whole ready-made wizard" becomes "the whole wizard". A concept can have 1,500 characters and line breaks, so the prompt area scrolls. How the program opens is in `save-and-resume.md` |
| 9, item 4 | A line with prompt 0 is headed "Before the first prompt - Encounter", or "- Experiment" |
| 9, bullets | The ready-made wizard's entries stay out of the list; a created wizard's starting entries are in it, first |
| 10.1 | A section "Name" before "Concept", only if the wizard has a name. "The pack's concept" becomes "the wizard's concept" |
| 13.2 | Add headless cases for the creation screens, for a starting line's heading, and for the name on the sheet |
| 13.3 | Add the checks in section 14 of this spec |
| 14 | Remove "Wizard creation" |
| 15, question 10 | Add: a created wizard's starting entries are in "What you wrote" |

### `traits-and-costs.md`

| Section | Change |
|---|---|
| 2.2 | "Traits in the ready-made wizard keep the ids given in the pack, and those of a created wizard the ids given at 'Begin' (`wizard-creation.md`)" |
| 2.3 | The limits also apply to names typed in creation, and to the wizard's own name. "The starting traits are pack data": how many creation asks for is pack data too |
| 4.3, "Linked trait" | Add: made with the Tradition in wizard creation, or given by the ready-made wizard |

### `projects-relationships-archive.md`

| Section | Change |
|---|---|
| 2 | The name and text limits also apply to what is typed in creation |
| 3.3 | "Containers and entries in the ready-made wizard keep the ids given in the pack, and those of a created wizard the ids given at 'Begin' (`wizard-creation.md`)" |

## 17. Open questions

Each has a default, used above, so building can go on.

1. **One question for each thing, or one for each kind?** Default: one for each Character, Skill, Resource and entry, so that each is kept as soon as it is accepted.
2. **Where the player goes after changing an earlier answer.** Default: to the first question not yet answered, or to the look over at the end. The other choice is to walk on through every question again.
3. **Typed text when the player goes back without keeping it.** Default: dropped, with a line on the screen that says so. The screen could hold it until creation is left.
4. **What the linked trait is linked by.** Default: it is always new. The Stage 1 wizard counts its grimoire the same way.
5. **Can the linked trait be Mundane?** Default: no, as the roadmap says.
6. **A description for each Character,** such as "a sister". The ready-made wizard has them. Default: not asked, because the roadmap does not list it. The player can put it in the name.
7. **Starting entries that mention a changed trait.** Default: left alone, with a reminder to read them again.
8. **The order of starting things on the record sheet.** Default: Relationships before Projects, as for the ready-made wizard. "What you wrote" keeps the order they were written in.
9. **The number that means "before the first prompt".** Default: 0 for the turn, the prompt and the entry.
10. **A pack without creation data.** Default: allowed; it offers only its ready-made wizard.
11. **The draft's paragraph of ideas** ("Want to start out at wizard school? The Apprentice to an aging magician?") and its example wizard. Default: left out, because creation suggests nothing. The guidance that is kept asks questions only.
12. **The draft's "Create three skills" and its like.** Default: left out of the pack's wording, so that a changed count cannot disagree with it.
13. **Text made only of no-break or other wide spaces.** Default: accepted, as in play, because Godot does not remove them.
