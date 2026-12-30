# Spec: heirs and succession

Stage 3. Covers what happens when a wizard dies: whether the line goes on, the five
steps in which the Heir takes over with less, the step "you die", the line of wizards,
the pack's succession data, and what a save holds about all of it. These are headless
rules in `scripts/sim/`; the screens come later. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `prompts-and-movement.md`: rolls, the order steps run in, requests, the count, the history, the end.
- `traits-and-costs.md`: traits, legal payments, when a cost cannot be paid.
- `projects-relationships-archive.md`: containers, entries, completion, giving up, the Archive.
- `prompt-pack-format.md`: the files of a pack, loading and its errors.
- `save-and-resume.md`: the save file, when it is written, and how it is opened.
- `wizard-creation.md`: the created wizard and its starting lines.
- `play-screen.md`: layout, node names and keyboard, also for the succession screens.
- `practice-pack.md`: the practice pack, its launch option and its own save folder.

Words used below:

- **Succession:** everything from a death with a living Heir to the next ordinary action.
- **Line:** all the wizards of one game, in order. The **new wizard** is the Heir who takes over; the **previous wizard** is the one who just died.
- An **entry** is an Experiment or an Encounter, a **container** a Project or a Relationship, and a **prompt entry** the first, second or third part of a prompt.
- **Slots:** how many active containers the line may have (section 6). It starts as `MAX_ACTIVE_CONTAINERS`.
- A **living Heir** is a Character with `is_heir` true who is living.

## 1. What the player sees and does

1. The wizard dies, because a cost cannot be paid or because the prompt says "you die".
2. With no living Heir the game is over, as before.
3. Otherwise the player is told who died, how, and who they are now. They then answer the questions of five steps, one at a time: three new Skills; two Encounters; which Project to keep, and one Experiment; and perhaps which Tradition to lose.
4. Between the questions the rules take away what is lost: Skills, Relationships, all but one Project, and a Tradition or a slot.
5. Play goes on in the same prompt entry after "you die", or with the next roll after an unpaid cost.
6. The new wizard has no Heir. They get one only when a prompt creates a Magical Character and the player makes them the Heir.

The player writes every sentence. The app suggests, completes and checks none of them.

## 2. The two deaths

### 2.1 An unpaid cost

A cost that nothing can pay kills the wizard, exactly when `traits-and-costs.md`,
sections 5 to 7, says so: a cost step on its own, or a `choice` with no possible option,
at least one of them a cost. The rest of the prompt entry is skipped, **at every level**:
if the cost is inside a `choice`, `optional` or `condition`, the picks left and the outer
steps are skipped too. After the succession the next action is a roll.

What was done before the death stands: payments made, sentences written, Characters
created. An Heir named earlier in the same prompt entry is the Heir who takes over.

At such a death the wizard has no held Resource, no unchecked Skill and no unchecked
Tradition that could pay, so what the Heir inherits is mostly people.

### 2.2 The step "you die"

`{"kind": "die"}`, with no other fields. It kills the wizard at the point where it is
reached. The succession is the step's follow-up. When it is over the step is `done`, and
**the new wizard carries out the steps after it**, judged when each is reached, as always.

| Where the step is | What happens |
|---|---|
| in the prompt entry's own list | succession, then the next step |
| the last step | succession, then the prompt entry is finished |
| in an option of a `choice` | succession, then the rest of that option, then the picks left, asked of the new wizard with options worked out again |
| in an `optional` | the player is asked yes or no first. "Yes": succession, then the rest of its steps. "No": nobody dies |
| in a `condition` | only if it is true: succession, then the rest of its steps |
| twice in one prompt entry | the second kills the new wizard. Without an Heir by then, the game is over. With one, made by a step in between, there is a second succession |

- To judge another step by its first step (`prompts-and-movement.md`, 8.2 to 8.4), `die` can **always** be carried out: it is never skipped, and it is not a cost. So an option that begins with it is always offered, and a `choice` that has one never kills by itself.
- `die` needs no living Heir. Without one it ends the game.

### 2.3 Nothing is left half done

- A wizard dies only when a step is reached, or before a pick. By then every follow-up of earlier steps is settled. So at a death **no request is open, no container is half given up, and no entry is `pending`**. Nothing has to be cleared away.
- A sentence is `pending` in a finished game only after `last_relationship_lost`, which is no succession.
- A succession holds no cost and no `die`, so nobody can die in one.

### 2.4 The prompt that killed the wizard

It counts as answered, and **no closing entry is asked for**: the sentences of the
succession are its entry. This holds also if the steps after "you die" write nothing.

| Death | The count goes up |
|---|---|
| unpaid cost, with a succession | when the succession is over |
| "you die", with a succession | when the prompt entry is finished, after the steps that follow. Once, however many wizards died in it |
| either, and the game ends (no living Heir, or section 5.7) | not at all |

**The prompt limit** is compared when the count goes up, as always. So a wizard who dies
in the twelfth prompt is still succeeded in full; the count then becomes 12 and the game
ends with `prompt_limit`.

**Conditions** in the prompt entry ignore the succession:

- "A Project was completed" and "a Magical Character was killed" look only at the steps of this visit. A Project completed in a succession does not make the first true. What the previous wizard did before the death, in the same visit, still counts.
- "More Relationships than Experiments" is judged as if the succession had not changed either count. What the other steps did, before the death and after the succession, still counts.

How the second is worked out. The **margin** is the count of Relationships less the count
of Experiments, both as in `projects-relationships-archive.md`, section 4. It can be below 0.

1. At the death the margin is noted (5.2).
2. When the succession is over, the change it made, which is the margin then less the noted one, is added to `margin_ignored`. This number belongs to the visit and is 0 at every roll. A second succession in the same visit adds its own change.
3. The condition is true when the margin now, less `margin_ignored`, is more than 0. This holds wherever it is judged, also to find out whether an outer step can be carried out.

For example, 1 Relationship and 2 Experiments at the death: the margin is -1. After the
succession there are 2 and 0, a margin of 2, so 3 is ignored. The condition is still false.
On the next visit it looks at the record as it stands, 2 against 0.

### 2.5 When there is no succession

| Situation | Reason the game ends |
|---|---|
| unpaid cost, no living Heir: never one, or the Heir is dead | `unpaid_cost` |
| "you die", no living Heir | `prompt_death` (new) |
| the last Relationship is lost outside a succession, Heir or not | `last_relationship_lost` |
| any death in a game **without succession data**: a game begun before this stage, or a pack without `succession.json` | `unpaid_cost` or `prompt_death` |

And one that ends in the middle of a succession: `no_slot_to_lose` (new), in 5.7.

- Another living Magical Character does not step in.
- In each case the rest of the prompt entry is skipped, nothing is asked, and the record stands as it was.

## 3. The line of wizards

The game holds a list with one item for each wizard, in order. The first is made with the
game; each succession adds one.

| Field | Type | Holds |
|---|---|---|
| `name` | text | the first wizard: the `name` of the wizard the game started from, or `""` if there is none. Later ones: the name they had as a Character |
| `character_id` | text | the id of the Character they were; `""` for the first |
| `death` | object | `{}` while they live; otherwise the fields below |

| Field of `death` | Type | Holds |
|---|---|---|
| `reason` | text | `unpaid_cost` or `prompt_death` |
| `cause` | object | for `unpaid_cost` what `traits-and-costs.md`, section 6, lists: `reason`, `step_kind`, `filters`, and `costs` for a choice. `{}` for `prompt_death` |
| `prompt`, `entry` | whole number | the prompt, and which of its entries |
| `turn` | whole number | the count at the death plus 1 |

- A wizard's **number** is their place in the list, from 1.
- The last item is the wizard now playing. Every other has a `death`. The last has one only if the game ended with their death; after any other ending it is `{}`.
- A name is never asked for or changed. Two wizards may have the same one.
- A wizard whose `name` is `""` is shown as **"the first wizard"**. Only the first can have none.

**The history.** Every line gets one more field, `wizard`: the number of the wizard who
lived it.

- A line written in play has the number of the wizard playing at that moment. The sentences of a succession are the **new** wizard's.
- In a succession `turn`, `prompt` and `entry` are those of the prompt entry in which the previous wizard died.
- Starting lines have `wizard` 1. The game adds the field to the lines it is given.

**The Character who became the wizard.** A Character has a new field, `became_wizard`:
true or false, false to begin with.

- It becomes true in step 1, for good. `is_heir` becomes false. Nothing else about them changes.
- **A Character is living only if `alive` is true and `became_wizard` is false.** So no prompt can kill, use or find them, they cannot die of age, and they do not count as somebody who fits.
- The trait stays in the state, so that its id is never given out again and a Tradition linked to it keeps its link. It is shown in the line, and never among the Characters.
- The death of a wizard is recorded in the line only. The first wizard never was a Character.

## 4. What comes from the pack

### 4.1 The file

`succession.json`, beside `creation.json`. It is optional, and follows the rules of
`prompt-pack-format.md`, section 2.

| Field | | Value |
|---|---|---|
| `text` | optional | text shown when a succession begins |
| `skills` | required | object: `ask` (required) and `text` (optional) |
| `encounters` | required | list of at least one object, each with `text` (required, not empty): what that Encounter is to be about. **The length of the list is how many are asked for** |
| `experiment` | required | object: `text` (optional) |

`ask` is a list of at least one group, as in `creation.json`: `count` (required, whole
number) and `type` (optional, `"mundane"` or `"magical"`; left out, the player chooses).
Groups are asked for in the order written.

An optional text that is left out is `""`, and nothing is shown for it. The rules never
read a text.

**Not in the pack, because they are rules:** the five steps and their order; one Project
is kept; one Experiment is written; one Tradition or one slot is lost. Changing one of
these changes how the steps fit together, not only a number.

### 4.2 The Ritual file, complete

`assets/packs/ritual/succession.json`:

```json
{
  "text": "Your new wizard will have access to the same Resources and Characters as well as the Archive.",
  "skills": {
    "text": "These can represent mundane abilities or magical spells and abilities.",
    "ask": [{"count": 3}]
  },
  "encounters": [
    {"text": "Create an Encounter involving your previous wizard."},
    {"text": "Create an Encounter with either a Resource or another Character."}
  ],
  "experiment": {
    "text": "Create a new Experiment."
  }
}
```

The wording is the draft's, from "Heir to Tradition" and "Skills", without its numbers.
So **changing how many Skills an heir creates means changing one number**.

### 4.3 Loading

- The loaded pack has a field `succession`: the object, with left-out texts as `""` and each `count` an int, or `null` if there is no file. `type` stays absent when left out.
- The file is checked last, after `creation.json`.
- **A pack without it** loads, also if its prompts say `die`. Every death in it ends the game (2.5). Characters can still be marked as the Heir, without effect.

Errors, with the codes of `prompt-pack-format.md`, 9.2, and `file` `succession.json`:

| Fault | Code | Place |
|---|---|---|
| the file is there and cannot be read | `missing_file` | empty |
| not JSON; not an object | `bad_json`; `bad_type` | `line N`; empty |
| no `skills`, `encounters` or `experiment` | `missing_field` | that field |
| no `ask` in `skills`; no `text` in an Encounter; no `count` in a group | `missing_field` | `skills > ask`; `encounter N > text`; `skills > ask M > count` |
| `ask` or `encounters` is an empty list | `empty_list` | `skills > ask`; `encounters` |
| a `count` that is not a whole number from 1 to `PACK_NUMBER_MAX` | `bad_value`, or `bad_type` if it is no number | `skills > ask M > count` |
| a `type` that is not one of the two | `bad_value` | `skills > ask M > type` |
| the `text` of an Encounter is empty or only white space | `bad_value` | `encounter N > text` |
| a value of the wrong type | `bad_type` | the field or item |
| any field not in 4.1, such as `is_heir` in a group | `unknown_field` | the field |

In `prompts.json`, `die` with any other field gives `unknown_field` at that field.

## 5. The five steps

### 5.1 States and requests

- A succession is not a state of its own. While it asks, the state is `answering` and exactly one request is open. Rolling or declaring a death of age gives `wrong_state`.
- An accepted answer stands. There is no going back, and no question can be declined except where `none` is listed.
- A succession draws nothing from the generator.

Every request of a succession has the form of `prompts-and-movement.md`, 10.1, with:

| Field | Value |
|---|---|
| `step_kind` | `succession` |
| `step` | the position of the prompt entry's step in which the wizard died, as for any request |
| `succession_step` (new) | 2, 3, 4 or 5: which of the five steps asks |
| `number`, `total` (new) | "Skill 2 of 3", "Encounter 1 of 2"; 1 and 1 for every other question |

The kinds used. All but `keep_project` exist already:

| Step | Kind | Carries, besides the above | Options | Valid answer |
|---|---|---|---|---|
| 2 | `create_trait` | `trait_kind` `skill`; `type`, `""` if not fixed | none | a name; a type if none is fixed |
| 3, 4 | `write_entry` | `entry_kind` | none | a text within the limits |
| 3, 4 | `place_entry` | `entry_id` | container ids, then `new` | one listed id, or `new` with a name |
| 4 | **`keep_project`** (new) | | the ids of the active Projects, in the order made | one listed id |
| 4 | `uncheck_after_completion` | `project_id` | trait ids, then `none` | one listed id, or `none` |
| 4, 5 | `give_up_container` | `no_room` false; `too_many` (new): how many must still go, this one included | container ids, each with `ends_game` false | one listed id |
| 4, 5 | `save_entry` | `container_id` | its entry ids, then `none` | one listed id, or `none` |
| 4, 5 | `drop_archived` | `entry_id` | archived ids, then `none` | one listed id, or `none` |
| 5 | `choose_trait` | | each held Tradition: `id`, `action` `lose` | one listed id |

**Errors.** An answer is checked, and a refused one changes nothing, as in
`prompts-and-movement.md`, 10.3. No new error words are needed:

| Kind | Errors, in the order tested |
|---|---|
| `create_trait` | `bad_value` (not a dictionary, or a field of the wrong sort); `empty_name`; `name_too_long`; `bad_value` (type missing, unknown, or not the fixed one) |
| `write_entry` | `bad_value` (not text); `empty_text`; `text_too_long` |
| `place_entry` | `bad_value`; `unknown_id`; `not_legal`; for `new`, `empty_name`, `name_too_long` |
| `keep_project`, `give_up_container`, `save_entry`, `drop_archived` | `bad_value` (not text); `unknown_id` (no container or entry has it); `not_legal` (it exists, or is a word such as `none`, and is not listed) |
| `choose_trait`, `uncheck_after_completion` | the same, with "no trait has it" |

### 5.2 Step 1: the Heir becomes the wizard

Asks nothing. At once, in this order:

1. The number of Traditions the previous wizard **holds** is noted, checked ones included and lost ones not. Step 5 uses this number. The margin of 2.4 is noted too.
2. The previous wizard's `death` is written in the line.
3. The Heir's `became_wizard` becomes true and `is_heir` false. The line gets a new item.

Nothing else changes: Resources, the other Characters, Traditions, completed Projects,
the Archive, the marker and the used prompts are now the new wizard's. A checked
Tradition stays checked. Nobody is the Heir.

### 5.3 Step 2: Skills

1. Every held Skill becomes `lost`. `checked` stays as it was.
2. For each Skill the pack asks for, one `create_trait`. The answer adds a Skill, unchecked and held, with the next free id.

### 5.4 Step 3: Relationships

1. Every active Relationship becomes `lost`, empty ones too, and so do its entries. **Nothing is offered to the Archive.** The game does not end. Entries already in the Archive stay there.
2. For each Encounter the pack asks for: `write_entry`, then `place_entry`.

Where an Encounter may go: every active Relationship with space, and `new`, **always**,
whatever the number of slots (section 6). So the first can only start a new Relationship,
and the second can join it or start another.

What each Encounter is about is said by the pack's text and never checked. With no
Resource held and nobody else living, the second is asked for all the same.

### 5.5 Step 4: Projects

1. **Keep one.** With at least one active Project, `keep_project` is asked, also if there is only one. Every other active Project becomes `lost` with its entries, and nothing is offered to the Archive. With no active Project nothing is asked. Completed Projects are not touched.
2. **One new Experiment:** `write_entry`, then `place_entry`: the kept Project, if there is one, and `new`, always.
3. **If it completes the Project,** the usual follow-up comes at once: `uncheck_after_completion`, if a Magical Skill or Tradition is checked. The new Skills are not, so only a checked Tradition can be. **Step 5 is then skipped.**
4. **The check for too few slots** (section 6). It is made here once, after the Experiment is placed and any uncheck is answered.

An Experiment lost here is `lost` like any other, so `regain_entry` can bring it back.

### 5.6 Step 5: the price

The first of these that applies:

| # | When | What happens |
|---|---|---|
| 1 | the new Experiment completed a Project | nothing: no Tradition and no slot is lost |
| 2 | the previous wizard held two or more Traditions at the death | `choose_trait`: the player loses one of the held Traditions, checked or not. No slot is lost |
| 3 | the line has more than `MIN_LINE_SLOTS` slots | the line loses one slot for good, with no question. Then **the check for too few slots** (section 6) |
| 4 | otherwise | the line ends (5.7) |

Losing a Tradition does nothing to its linked trait, and losing the linked trait nothing
to the Tradition (`traits-and-costs.md`, 4.3). A linked Skill was lost in step 2 because
it is a Skill; the Tradition stays.

### 5.7 A line with two slots

A line needs one slot for a Project and one for a Relationship. If row 4 applies, the
game ends at that point with the reason **`no_slot_to_lose`**.

- It is not decided earlier, because an Experiment that completes a Project cancels the price. So steps 1 to 4 are always played, the check at the end of step 4 included.
- No slot is taken: the final record shows two. What was written stays in the history and the record.
- The count does not go up. The summary's prompt and entry are those of the death. The new wizard is the last of the line, with `death` `{}`.

### 5.8 Afterwards

1. The succession is over. What it did to the margin is added to `margin_ignored` (2.4).
2. After "you die": the step is `done`, and the prompt entry goes on (2.2).
3. After an unpaid cost: the prompt entry is over, the count goes up, and the state is `ready_to_roll`, or `game_over` at the prompt limit.

The record then holds, compared with the moment of death:

| | |
|---|---|
| held Skills | exactly the new ones, unchecked |
| Resources, other Characters, completed Projects | the same |
| the Archive | the same, but for entries saved or dropped when one was given up for lack of slots |
| active Relationships | one or two, holding the two new Encounters |
| active Projects | the kept one and perhaps a new one; fewer if one was completed or given up |
| Traditions | the same, with one lost if that was the price, and perhaps one unchecked by a completion |
| the Heir | none |

If a Relationship was given up for lack of slots, its Encounter is lost or in the Archive.

## 6. Slots

- **The number of slots belongs to the line.** It is part of the saved state. It starts as the game's `MAX_ACTIVE_CONTAINERS` and only ever falls, by one at a time, in step 5. `scripts/sim/balance.gd` and the game's limits do not change.
- Everywhere in play where a rule speaks of `MAX_ACTIVE_CONTAINERS` or of five slots, the line's number counts: legal places, "no room", regaining, and the slots shown.
- A lost slot is lost for every later wizard.

New constant for `scripts/sim/balance.gd`. No number that is there changes:

| Constant | Value | Meaning |
|---|---|---|
| `MIN_LINE_SLOTS` | 2 | the fewest slots a line can go on with: one for a Project, one for a Relationship |

**In steps 3 and 4 the slots are not looked at when a sentence is placed.** Projects that
are about to be lost still fill slots in step 3, and would otherwise forbid a second
Relationship. So there is never "no room" in a succession, and more containers may be
active for a while than the line has slots.

**The check for too few slots** is made at exactly two moments: at the end of step 4, and
in step 5 right after a slot is lost. If more containers are active than there are slots,
the player gives one up, and the check is made again, until they fit:

1. `give_up_container`. All active containers are offered, of both kinds, the new ones included, **except the last active Relationship**: with only one, it is not listed.
2. `save_entry`, unless the container is empty, and `drop_archived` if the Archive is full. All as in `projects-relationships-archive.md`, section 6. This is unlike the losses of steps 3 and 4 themselves, where nothing can be saved.

- There is always something to offer: too many means at least three active containers, and at most one is held back.
- It never ends the game, and never takes the last Relationship.
- Giving up the Project that holds the new Experiment is allowed.

When it can happen, with two new Encounters:

| Slots at the death | At the end of step 4 | In step 5, after a slot is lost |
|---|---|---|
| 5 | never: at most 4 are active | never |
| 4 | never | one, if two Relationships and two Projects are active |
| 3 | one, in the same case | one, if three are still active |
| 2 | one or two | the line ends instead |

## 7. Heirs in later prompts

- `create_trait` never makes an Heir. `create_character` does, as in `traits-and-costs.md`, 4.4: when a prompt creates a Magical Character, `may_be_heir` is true and the player may make them the Heir. Nothing in a succession creates a Character.
- An existing Character cannot be made the Heir.
- A new wizard who dies before that ends the game (2.5). This can happen in the very prompt entry in which they took over.
- The next succession is the same in every way. Step 5 counts the Traditions held then, and takes from the slots left by then.

## 8. Results, events and readings

### 8.1 Events

New or widened, in the form at the top of `scripts/sim/game.gd`:

| Event | When |
|---|---|
| `{"event": "wizard", "number", "change"}`, `change` `died` or `took_over` | a wizard dies, with or without an Heir; a new one takes over |
| `{"event": "container", "id", "change": "lost"}` | a container goes in step 3 or 4 without being given up |
| `{"event": "slots", "slots"}` | a slot is lost; `slots` is how many are left |
| `{"event": "step", ..., "result": "died"}` | an unpaid cost has killed a wizard who is succeeded. One event, for the step of the prompt entry's own list, with `inner` false. The steps after it get none |

- Skills lost in step 2 and entries lost in steps 3 and 4 give the usual `lose` and `lost` events.
- They come in the order things happen. The action that kills gives `died`, the `step` event if it was a cost, `took_over`, and the lost Skills; if the game ends, only `died`. The last Skill's answer gives the lost Relationships.
- A `die` step is reported as `done` when its succession is over. If the game ends it is not reported.

### 8.2 Readings

Copies, legal in every state:

| Reading | Gives |
|---|---|
| the line | the list of section 3 |
| the record | as before, and `slots`: how many the line has |
| whether this game has succession data | true or false |
| the summary | as before, and `line`. `reason` may be `prompt_death` or `no_slot_to_lose`; for both `cause` is `{}`, and `prompt` and `entry` say where |

## 9. Saving

### 9.1 New fields

They are in the save after every action, like the rest (`save-and-resume.md`, section 5).

| Where | Field | Type | Holds |
|---|---|---|---|
| `pack` | `succession` | object or `null` | 4.3 |
| `limits` | `MIN_LINE_SLOTS` | whole number | section 6 |
| `game` | `line` | list, never empty | section 3 |
| `game` | `succession` | object | below; `{}` when there is none |
| `game.history`, each line | `wizard` | whole number from 1 | section 3 |
| `game.traits.list`, each Character | `became_wizard` | true or false | section 3 |
| `game.containers` | `slots` | whole number from 1 | section 6 |
| `game.visit` | `margin_ignored` | whole number, may be below 0 | what successions of this visit did to the margin (2.4); 0 at every roll |

`game.succession`:

| Field | Type | Holds |
|---|---|---|
| `stage` | text | what is being done, from the table below |
| `number` | whole number | which Skill or Encounter, from 1; 1 in every other stage |
| `traditions_held` | whole number | noted in step 1 |
| `margin_at_death` | whole number, may be below 0 | noted in step 1 (2.4) |
| `goes_on` | true or false | whether the prompt entry goes on afterwards: true after "you die" |
| `project_completed` | true or false | the new Experiment completed a Project |

| `stage` | Step | Open requests |
|---|---|---|
| `skills` | 2 | `create_trait` |
| `encounters` | 3 | `write_entry`, `place_entry` |
| `keep_project` | 4 | `keep_project` |
| `experiment` | 4 | `write_entry`, `place_entry`, `uncheck_after_completion` |
| `fit_before_price` | 4 | `give_up_container`, `save_entry`, `drop_archived` |
| `price` | 5 | `choose_trait` |
| `fit_after_price` | 5 | `give_up_container`, `save_entry`, `drop_archived` |

- `lists` and `visit` stay as they were at the death until the succession is over, also after an unpaid cost. So `lists` is still never empty while `answering`. `visit.entry_created` becomes true when the succession begins.
- A container half given up, a `pending` sentence and an open uncheck are held where they are now: in the working fields of `containers`, and in `completion`.
- `Containers` is told by the game that a succession is on, so that places and options follow section 6. That is worked out from `game.succession` and not saved twice.

New fixed words: the step kind `die`; the asking step kind `succession`; the request kind
`keep_project`; the end reasons `prompt_death` and `no_slot_to_lose`; the step result
`died`; the container change `lost`; the events `wizard` and `slots`. New request fields:
`succession_step`, `number` and `total` in every request of a succession, and `too_many`.

### 9.2 Version 2

**The version becomes 2.** The game writes only version 2, and reads 1 and 2.

A version 1 file is checked as before, up to its data. Then the data is brought to the
form of version 2 in memory, and that is checked by the rules of version 2:

| Field | Gets |
|---|---|
| `pack.succession` | `null` |
| `limits.MIN_LINE_SLOTS` | 2 |
| `game.line` | one wizard: `name` from the saved wizard, or `""`; `character_id` `""`; `death` `{}`. If `ending.reason` is `unpaid_cost`: `death` with that reason, `ending`'s `cause`, `prompt` and `entry`, and `turn` = `ending.count` + 1 |
| `game.succession` | `{}` |
| each history line | `wizard` 1 |
| each Character | `became_wizard` false |
| `containers.slots` | the saved `limits.MAX_ACTIVE_CONTAINERS` |
| `game.visit.margin_ignored` | 0 |

- In the phase `creation` only the first two rows apply.
- If something these rows need is missing or has another type, or one of the new fields is already there, the file is `damaged`.
- **Because `pack.succession` is `null`, a death ends that game,** as when it began. Everything else plays to its end as before. This holds also for a wizard who was still being made: the game is played with the pack it began with.
- Opening a version 1 file writes nothing. The next accepted action saves it as version 2. A finished game is only read, so its file stays version 1.
- An older program gives `wrong_version` for a version 2 file and leaves it alone.

### 9.3 Data that does not fit

Besides `save-and-resume.md`, 8.2, these give `damaged`:

- `line` is empty; a wizard but the last has no `death`; the first has a `character_id`; a later one has one that is not a Character with `became_wizard` true, or that is there twice; the number of such Characters is not the number of wizards less one.
- `wizard` in a history line is not the number of a wizard.
- `succession` is not `{}` although `state` is not `answering`, `pack.succession` is `null`, or the line has only one wizard.
- `succession` is `{}` and the open request has the `step_kind` `succession`, or the other way round.
- `stage` and the kind of the open request do not belong together (9.1), or `number` is greater than the pack asks for.
- `pack.succession` is neither `null` nor of the form of 4.3.

### 9.4 Coming back

A game opened during a succession goes on from the same question, with the same options,
record and line. No step is run again and nothing is lost twice. What the player is told
(10.1) is made from `line`, `succession` and the open request, so it is there again. On
the start screen the line under "Continue" names the wizard now playing.

## 10. What the player is told

Wording in quotation marks is exact. Names, numbers and prompts in it are examples. Layout,
node names and keyboard are left to the later revision of `play-screen.md`. A wizard
without a name is "the first wizard", with a capital at the start of a sentence. Places
and costs are worded as in `play-screen.md`: "prompt 5, second entry", "lose a Resource".

### 10.1 With every question of a succession

| Line | Text |
|---|---|
| who | "The first wizard has died." |
| how, an unpaid cost | "Prompt 5, second entry asked for a cost: lose a Resource. Nothing was left that could pay it." For a choice the costs are joined with "or" |
| how, "you die" | "Prompt 5, second entry said that you die." |
| now | "You are now Wren." |
| where | "Succession, step 2 of 5: Skills". The names of the steps are "The Heir takes over", "Skills", "Relationships", "Projects", "The price" |

With the first question also the pack's `text`, if it is not empty.

### 10.2 What just happened

| Change | Line |
|---|---|
| step 1 | "Wren takes over and is no longer a Character. You have no Heir now. If you die without one, the line ends." |
| step 2 begins | "Every Skill of the first wizard is lost." Only if there was one |
| step 3 begins | "Every Relationship of the first wizard is lost. Nothing goes to the Archive." |
| other Projects are lost | "Learn to Read the Grimoire is lost." for each |
| the price is cancelled | "The new Experiment completed a Project, so the line loses neither a Tradition nor a slot." |
| a Tradition is lost | "Patient Book-Magic is lost." |
| a slot is lost | "The line loses a slot for good. It has 4 slots now." |
| over, after an unpaid cost | "The succession is over. The rest of the prompt is skipped. Roll to go on." |
| over, after "you die" | "The succession is over. The prompt goes on." If no step follows: "The succession is over. Roll to go on." |
| a condition after it is false: more Relationships than Experiments | the reason on the step reads "not counting the succession, you do not have more Relationships than Experiments" |
| the same: a Project was completed | "not counting the succession, no Project was completed on this visit" |

### 10.3 The questions

| Request | Question | Options or button |
|---|---|---|
| `create_trait` | "Name your new Skill: 2 of 3" and the pack's text for Skills | name; "Mundane", "Magical"; "Gain this Skill" |
| `write_entry`, step 3 | "Write one sentence: an Encounter, 1 of 2" and the pack's text for it | "Keep this sentence" |
| `write_entry`, step 4 | "Write one sentence: an Experiment" and the pack's text; "If it completes a Project, the line loses neither a Tradition nor a slot." | "Keep this sentence" |
| `place_entry` | "Which Relationship does this go in?" or "Which Project does this go in?", then the sentence | as in `play-screen.md`, 7.3 |
| `keep_project` | "Keep which Project? The others are lost, and nothing goes to the Archive." With only one: "You keep your only Project." | "Keep Prove It Was Real (2 of 3)", then the text of each of its entries, or "empty" |
| `uncheck_after_completion` | "Prove It Was Real is complete. You may uncheck one Magical Skill or Tradition." | as now |
| `give_up_container` | "The line has 3 slots, and 4 Projects and Relationships. Give one up." With one Relationship: "Your last Relationship stays." | "Give up the Project Answer the Knocking", then its entries |
| `save_entry`, `drop_archived` | as now | as now |
| `choose_trait` | "The first wizard held 2 Traditions. Lose which?" | "Lose: Patient Book-Magic (Magical, checked)" |

The number in the last question is `traditions_held`. No box holds an example, and no text
is offered as the player's own.

### 10.4 Refused answers

One line, beginning "Not accepted:". The form keeps what was typed and chosen.

| Error | Line |
|---|---|
| `empty_name` | "Give it a name first." |
| `name_too_long` | "That name is too long. The limit is 80 characters." |
| `bad_value` in `create_trait` | "Choose Mundane or Magical." |
| `empty_text` | "Write something first." |
| `text_too_long` | "That is too long. The limit is 500 characters." |
| any other | "That cannot be done now." |

### 10.5 The Heir and the slots, at all times

Only in a game with succession data:

- When a Character is created who may be the Heir, under the tick box: "Wren is the Heir now." or, with no living Heir, "You have no Heir. If you die without one, the line ends."
- On the record sheet, under the Characters: "Heir: Wren", or "Heir: none. If you die now, the line ends."

In every game the sheet says "3 of 4 slots used". Once a slot is lost, it adds "The line
began with 5."

### 10.6 The line, and the end

The record sheet lists "The line of wizards", in order:

- "1. The first wizard: died on prompt 5, second entry, unable to lose a Resource"
- "2. Wren: died on prompt 7, first entry, because the prompt said so"
- "3. Orla Finch: the wizard now"; after the end, if they did not die, "3. Orla Finch: the last of the line"

"What you wrote" has a heading for each wizard who wrote something: "The first wizard";
"Wren, wizard 2 of the line". Under it are that wizard's sentences, oldest first, headed
as now.

| Reason | Text |
|---|---|
| `unpaid_cost` | "Prompt 3, third entry asked for a cost: lose a Resource. Wren had nothing left that could pay it, and died. There was no living Heir, so the line ends." |
| `prompt_death` | "Prompt 3, third entry said that you die, and Wren died. There was no living Heir, so the line ends." |
| `no_slot_to_lose` | "The first wizard died on prompt 5, second entry, and Wren took over. The line had 2 slots and had to lose one. It cannot go on with fewer than 2, so it ends here." |
| `last_relationship_lost`, `prompt_limit`, `no_entries_left` | as now |

In a game without succession data the last sentence of the first two is left out, and
`unpaid_cost` reads as it does now.

## 11. One whole succession

### 11.1 How the wizard got there

The Ritual pack and the ready-made wizard, but with **no Skill and only the grimoire as a
Resource**, so that the death comes early. Everything below up to the death was played with
the rules as they are now, so a test can repeat it with these known rolls and answers.

| Turn | Roll | Prompt entry | What the player did |
|---|---|---|---|
| 1 | 5, 1 | 5a | created Orla Finch, Magical and neutral, not the Heir (`character_1`); chose "lose a Resource" and lost the grimoire; wrote "Orla sells me a jar of quiet at the night market." (`encounter_1`) in a new Relationship, "The Night Market" (`relationship_1`); gained A Jar of Quiet (`resource_1`) |
| 2 | 1, 3 | 3a | wrote "Dana asks what I did this week; I tell her the plot of a film." (`encounter_2`) in "Family"; gained Listen Through Walls, Magical (`skill_1`) |
| 3 | 2, 2 | 3b | 3 Relationships against 2 Experiments: gave up "The Night Market" and saved `encounter_1`. Closing entry: "I ward the room again, from the inside this time." (`experiment_1`) in "Prove It Was Real" |
| 4 | 2, 1 | 4a | wrote "I read the grimoire aloud to the jar; the page comes up blank." (`experiment_2`) in "Learn to Read the Grimoire"; lost A Jar of Quiet |
| 5 | 3, 3 | 4b | created The Lodger, Magical and hostile, not the Heir (`character_2`); wrote "I leave out a saucer of silence and wait for the Lodger to feed." (`experiment_3`) in a new Project, "Starve the Lodger" (`project_1`); checked Listen Through Walls |
| 6 | 3, 3 | 4c | checked Patient Book-Magic; killed Dana; wrote the Encounter "At the funeral Marcus asks how she fell; I say I was at work." (`encounter_3`) in "The Office" |
| 7 | 2, 1 | 5b | wrote "The jar opens by itself at three; I measure the quiet it lets out." (`experiment_4`) in "Starve the Lodger". Now a Resource must be lost |

### 11.2 The succession

**The record at the death.** The count is 6.

| | |
|---|---|
| Slots | 5 of 5 used |
| Relationships | "Family": `chalk_on_the_floorboards`, `encounter_2`. "The Office": `a_report_i_forgot`, `encounter_3` |
| Projects | "Learn to Read the Grimoire": `until_the_ink_moves`, `experiment_2`. "Prove It Was Real": `warding_an_empty_room`, `experiment_1`. "Starve the Lodger": `experiment_3`, `experiment_4` |
| Archive | `encounter_1` |
| Skills | Listen Through Walls, checked |
| Resources | none held; A Water-Stained Grimoire and A Jar of Quiet are lost |
| Traditions | Patient Book-Magic, checked |
| Characters | Dana, dead; Marcus; Wren, the Heir; Orla Finch; The Lodger |
| Lost before | "The Night Market" |
| Line | the first wizard |

Nothing can pay. Wren is living, so the succession begins.

| # | Step | Request | Options | Answer | Effect |
|---|---|---|---|---|---|
| | 1 | *none* | | | one Tradition is noted, and a margin of 2 - 6 = -4. The first wizard's death is recorded. Wren is wizard 2 and no longer a Character |
| 1 | 2 | `create_trait`, 1 of 3 | none | "Mend a Spine", Mundane | before the question Listen Through Walls was lost. `skill_2` |
| 2 | 2 | `create_trait`, 2 of 3 | none | "Hear Paper Breathe", Magical | `skill_3` |
| 3 | 2 | `create_trait`, 3 of 3 | none | "Lie About the Till", Mundane | `skill_4`. Then "Family", "The Office" and their four Encounters are lost |
| 4 | 3 | `write_entry`, 1 of 2 | none | "I open the shop with my teacher's keys; nobody asks whose they were." | `encounter_4`, `pending`; history: turn 7, prompt 5, entry 2, wizard 2 |
| 5 | 3 | `place_entry`, 1 of 2 | `new` | new, "The Bookshop" | `relationship_2` |
| 6 | 3 | `write_entry`, 2 of 2 | none | "Marcus comes for a forwarding address; I sell him an atlas." | `encounter_5`, `pending` |
| 7 | 3 | `place_entry`, 2 of 2 | `relationship_2`, `new` | new, "People Who Ask" | `relationship_3` |
| 8 | 4 | `keep_project` | `learn_to_read_the_grimoire`, `prove_it_was_real`, `project_1` | `prove_it_was_real` | the other two and their four Experiments are lost |
| 9 | 4 | `write_entry` | none | "I knock first this time; the empty room is polite about it." | `experiment_5`, `pending` |
| 10 | 4 | `place_entry` | `prove_it_was_real`, `new` | new, "Answer the Knocking" | `project_2`. Nothing is completed. Four containers, five slots: they fit |
| | 5 | *none* | | | one Tradition was held, so a slot is lost: 4 are left. Four containers fit |

The succession is over. The count becomes 7, and the state is `ready_to_roll`: the next
action is the roll.

**The record afterwards:**

| | |
|---|---|
| Slots | 4 of 4 used |
| Relationships | "The Bookshop": `encounter_4`. "People Who Ask": `encounter_5` |
| Projects | "Prove It Was Real": `warding_an_empty_room`, `experiment_1`. "Answer the Knocking": `experiment_5` |
| Archive | `encounter_1` |
| Skills | Mend a Spine, Hear Paper Breathe, Lie About the Till: unchecked. Listen Through Walls is lost, and still marked checked |
| Resources | as before: none held, two lost |
| Traditions | Patient Book-Magic, checked |
| Characters | Dana, dead; Marcus; Orla Finch; The Lodger. No Heir |
| Lost in the succession | "Family", "The Office", "Learn to Read the Grimoire", "Starve the Lodger", with 8 entries |
| History | 10 lines: the 7 of 11.1 with `wizard` 1, then `encounter_4`, `encounter_5` and `experiment_5` with `wizard` 2, turn 7, prompt 5, entry 2 |
| Line | the first wizard, dead; Wren |

**The line afterwards:**

```json
[
  {
    "name": "",
    "character_id": "",
    "death": {
      "reason": "unpaid_cost",
      "cause": {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}},
      "prompt": 5,
      "entry": 2,
      "turn": 7
    }
  },
  {"name": "Wren", "character_id": "wren", "death": {}}
]
```

**`game.succession` in the save,** while question 7 is open:

```json
{"stage": "encounters", "number": 2, "traditions_held": 1, "margin_at_death": -4, "goes_on": false, "project_completed": false}
```

### 11.3 Two other ways it could have gone

**If answer 10 had been "Prove It Was Real",** that would have been its third Experiment.
The Project is complete, `uncheck_after_completion` offers `patient_book_magic` and
`none`, and step 5 is skipped: only the two Relationships are active, and the line still
has 5 slots.

**If 5b had said "you die" and then "gain a Resource"** instead of asking for a cost, the
succession would be the same, and Wren would then be asked to name a Resource. Only after
that would the count be 7.

## 12. Costs in prompts 1 to 8 that can kill

Every step that can end in `unpaid_cost`. **Bare** is the ready-made wizard with no Skill,
Resource or Tradition, and Wren as the Heir.

| # | Entry | Step | Starts | To reach the death |
|---|---|---|---|---|
| 1 | 1b | 1, choice: `check_skill` or `lose_resource` | Bare | roll |
| 2 | 3c | 3, `check_skill` | Bare | write the Experiment in a new Project |
| 3 | 3c | 4, `lose_resource` | Bare with one Skill | the same, then check the Skill |
| 4 | 4a | 2, choice: `lose_resource` or `lose_skill` | Bare | pick the Experiment, and write it |
| 5 | 4b | 3, `check_skill` | Bare | create the hostile Character, not the Heir; write |
| 6 | 4c | 1, `check_skill` | Bare | roll |
| 7 | 5a | 2, choice: `check_skill` or `lose_resource` | Bare | create the Magical Character, not the Heir |
| 8 | 5b | 2, `lose_resource` | Bare | write the Experiment |
| 9 | 5c | 1, choice: `lose_entry` Experiment or `lose_resource` | Bare, without Projects | roll |
| 10 | 7c | 1, choice, first pick | Bare | roll |
| 11 | 7c | 1, choice, second pick | Bare with one Skill | pick "check a Skill", and check it |

No other step in prompts 1 to 8 is a cost, and none is `die`.

## 13. Test cases

All run headless, with no scene and no seed unless one is given. Cases 107 to 112 stand with
the cases they belong to, out of order, so that no number changes.

- **One prompt: S** is a made-up pack with one prompt that wraps and no prompt limit. Its first entry has the steps S, and two more have none. It has the Ritual succession data of 4.2. The wizard is the ready-made one unless a case says otherwise. Every case begins with the known roll 1, 1.
- **Bare** is that of section 12. `P(n)` and `R(n)` are active containers with n entries, as in `projects-relationships-archive.md`. A case that lists containers starts with exactly those. "T" is a Tradition.
- **N slots** means that the game is made with the limit `MAX_ACTIVE_CONTAINERS` N.
- **Usual answers:** three Mundane Skills; both Encounters in one new Relationship; the first Project offered is kept; the Experiment goes in a new Project; the first option anywhere else.
- **Spread:** the same, but the second Encounter starts a Relationship of its own.
- After every action of every case: outside a succession no more containers are active than there are slots; exactly one request is open in `answering`.

### The two deaths

| # | Start | Action | Expected |
|---|---|---|---|
| 1 | Bare; `create_entry` Experiment, `check_skill`, `gain_resource` | write and place it | `create_trait` opens: `step_kind` `succession`, `step` 2, `succession_step` 2, 1 of 3. The line has two wizards; the first died of `unpaid_cost`, `check_skill`, prompt 1, entry 1, turn 1. The count is 0 |
| 2 | case 1 | usual answers | `ready_to_roll`, count 1. No Resource and no closing entry was asked for. A roll shows entry 2 |
| 3 | Bare; choice, 1 pick, `check_skill` or `lose_resource` | roll | a succession; `cause` has `step_kind` `choice` and both costs |
| 4 | Bare with one Skill; choice, 2 picks, the same; `gain_skill` | check the Skill | the second pick kills. After usual answers no `gain_skill`; the old Skill is lost and checked |
| 5 | Bare; choice of `[create_entry Experiment, lose_resource, gain_skill]` or `[gain_skill]`; `gain_tradition` | pick 1, write, usual answers | neither `gain_skill` nor `gain_tradition` is asked: all levels are skipped |
| 6 | `die`, `gain_resource` | usual answers | then `create_trait` for a Resource, `step` 2, `step_kind` `gain_resource`, count still 0; after it count 1, no closing entry |
| 7 | `create_entry`, `die`; and `die` alone | usual answers | count 1 and `ready_to_roll` straight after the succession, both times |
| 8 | choice, 2 picks, `[die]` or `[gain_skill]` | pick 1; usual answers | the second pick is asked: `picks_left` 1, both options. Picking `die` again ends the game, `prompt_death` |
| 9 | optional `[die, gain_skill]` | "yes", usual answers; in another game "no" | then a fourth Skill is asked for; nobody dies, and a closing entry is asked for |
| 10 | P(2), R(1); `create_entry` Experiment; condition, a Project was completed: `[die, gain_tradition]` | complete the Project; usual answers | a succession, then `gain_tradition` |
| 11 | `die`, `die` | usual answers | `game_over`, `prompt_death`, count 0. Both wizards have a `death` |
| 12 | `die`; `create_character` Magical; `die` | usual answers, "Orla" made the Heir, usual answers | two successions in one prompt entry; the wizards are the first, Wren, Orla; count 1 |
| 13 | Bare; choice, `[check_skill]` or `[die]` | roll | only option 2 is offered; the wizard is alive |
| 14 | cases 1 to 12 | look at the record at each death | no entry is `pending`, and `containers.asking` is `""` |
| 15 | P(1), R(1); `die`; condition, a Project was completed: `gain_resource` | complete nothing; then again with P(2) and the Experiment placed in it | false both times: a Project completed in the succession does not count |
| 16 | P(2), R(1); `create_entry` Experiment, completing it; `die`; the same condition | usual answers | true: it was completed before the death, in this visit |
| 17 | R(1), P(2); `die`; condition, more Relationships than Experiments: `lose_container` Relationship | Spread, but the Experiment completes the kept Project | false and skipped, although the record now holds 2 against 0: at the death it was 1 against 2. Count 1 |
| 107 | R(1), R(1), P(1); the same steps | Spread | true, although it is now 2 against 2: at the death it was 2 against 1. `give_up_container` offers the two new Relationships |
| 108 | the same containers; `die`, `create_entry` Experiment, then the same condition | Spread; place the Experiment in the kept Project | false: the Experiment written after the succession counts, so it is judged as 2 against 2 |
| 109 | R(1), P(2); two entries: `die`; the same condition alone | as in case 17; then roll 1, 1 | true: a new visit looks at the record, 2 against 0 |
| 110 | the containers of case 107; `die`, `create_character` Magical, `die`, then the same condition | Spread, the new Character made the Heir; Spread again | true: both successions are ignored |

### No succession

| # | Start | Action | Expected |
|---|---|---|---|
| 18 | `create_character` Magical, `kill_character`, `die` | create "Orla", not the Heir; kill Wren | `game_over`, `prompt_death`; no question; count 0; the record is as before `die`. Orla, living and Magical, does not step in |
| 19 | Bare, Wren not the Heir; `check_skill` | roll | `unpaid_cost`; the line has one wizard, with a `death` |
| 20 | R(1), P(1), Wren the Heir; `lose_container` Relationship | give it up, save nothing | `last_relationship_lost`; the wizard's `death` is `{}` |
| 21 | the pack without succession data; Bare; `check_skill`; and with `die` | roll | `unpaid_cost`; `prompt_death`. Wren stays a Character and the Heir |
| 22 | `create_character` Magical, `die` | create "Ivo", the Heir | Ivo is the wizard. Wren is a living Character, not the Heir |

### Steps 1 to 3

| # | Start | Action | Expected |
|---|---|---|---|
| 23 | `die` | compare the record at the first question with that before the roll | Wren has `became_wizard` true and `is_heir` false; the three Skills are lost; all else is equal |
| 24 | `die`, `kill_character` | usual answers | Dana and Marcus are offered, not Wren |
| 25 | `die`, `create_character` friendly Magical if none fits | usual answers | a Character is asked for |
| 26 | `die` | gain three Skills | `skill_1` to `skill_3`, unchecked and held |
| 27 | a pack that differs only in the `count` of Skills: 2; 4 | `die`, usual answers | 2 and 4 Skills are asked for, with that `total`, and held |
| 28 | the pack with `[{"count": 1, "type": "magical"}, {"count": 1}]` | `die` | `type` is `magical`, then `""` |
| 29 | R(3), R(0), P(1), and one archived Encounter; `die` | answer the Skills | both Relationships and the three Encounters are lost; no `save_entry`; the Archive is the same; the game goes on with no Relationship. `place_entry` offers only `new` |
| 30 | case 29 | the second Encounter: in the first's Relationship; or `new` | one Relationship with two Encounters; or two with one each |
| 31 | four P(1), R(1); `die` | Spread | `new` is offered for the second Encounter with five containers active. Six are active until a Project is kept; then three, and four with the Experiment. No give-up at the end of step 4 |
| 32 | no Resource, and Wren the only Character; `die` | reach the second Encounter | it is asked for as usual |

### Step 4

| # | Start | Action | Expected |
|---|---|---|---|
| 33 | R(1), a completed Project; `die` | go to step 4 | no `keep_project`; `write_entry`; `place_entry` offers only `new`. The completed Project is unchanged |
| 34 | R(1), P(1) | the same | `keep_project` with one option |
| 35 | R(1), P(2), P(1), P(0) | keep the empty one | three options. The others and their three Experiments are lost, with no `save_entry`; places: the kept one, `new` |
| 36 | case 35, then the step `regain_entry` Experiment after `die` | finish | the three lost Experiments are offered |
| 37 | R(1), P(2), T checked; `die` | keep it, place the Experiment in it | completed; `uncheck_after_completion` offers T and `none`; then no price: 5 slots, T held. The succession is over |
| 38 | R(1), P(2), T unchecked | the same | completed, no uncheck asked, no price |

### Step 5

| # | Start | Action | Expected |
|---|---|---|---|
| 39 | no T; `die` | usual answers | 4 slots; nothing asked in step 5 |
| 40 | the ready-made wizard, one T | the same | 4 slots; the Tradition is held |
| 41 | two T, one of them checked | the same, to step 5 | `choose_trait` offers both, `lose`. Lose the one linked to the grimoire: 5 slots; the grimoire is held, and the other Tradition is unchanged |
| 42 | three T | the same | exactly one is lost |
| 43 | two T; `lose_tradition`, `die` | lose one; usual answers | a slot is lost: only one was held at the death |
| 44 | two T, R(1), P(2) | complete the Project | no Tradition and no slot is lost |

### Slots

| # | Start | Action | Expected |
|---|---|---|---|
| 45 | 5 slots, R(1), P(1) | Spread | four active, 4 slots, no give-up |
| 46 | 4 slots, R(1), P(1) | Spread | none at the end of step 4; after the slot is lost `give_up_container`, `succession_step` 5, `too_many` 1, four options. Give up a Relationship and save its entry: 3 slots, 3 active, the entry is archived |
| 47 | 3 slots, R(1), P(1) | Spread | `give_up_container` in step 4, `too_many` 1; give up a Relationship. Then 2 slots, and again in step 5: only the two Projects are offered. The result is one of each |
| 48 | 3 slots, R(1), P(1) | both Encounters together, the Experiment in the kept Project | 2 slots, 2 active, no give-up |
| 49 | 2 slots, R(1), P(1), two T | Spread | in step 4 `too_many` 2, then 1. After a Relationship is given up the other is not offered. Then a Tradition is lost; 2 slots |
| 50 | 2 slots, R(1), P(1), one T | Spread; give up two | `game_over`, `no_slot_to_lose`, after the give-ups. 2 slots; the count is unchanged; the three sentences are in the history with `wizard` 2; Wren's `death` is `{}` |
| 51 | 2 slots, R(1), P(2), one T | Spread; complete the Project | two Relationships, 2 slots, nothing given up. The game goes on |
| 52 | 4 slots, R(1), P(1), a full Archive | Spread; give up a container and save | `drop_archived` is asked |
| 53 | case 46, afterwards | write an Encounter in a prompt, with 3 active | `new` is not offered; with every Relationship full there is no room |
| 54 | case 47 | read the limits of the game | `MAX_ACTIVE_CONTAINERS` is still 3; only `slots` in the record is 2 |

### The prompt limit

| # | Start | Action | Expected |
|---|---|---|---|
| 55 | Bare; `check_skill`; a limit of 1 | usual answers | every question is asked; then `game_over`, `prompt_limit`, count 1 |
| 56 | `die`, `gain_resource`; a limit of 1 | the same | the Resource is asked for before the end |
| 57 | case 50 with a limit of 1 | the same | `no_slot_to_lose`, count 0 |

### Heirs and several wizards

| # | Start | Action | Expected |
|---|---|---|---|
| 58 | two entries: `die`; `create_character` Magical, `die` | usual answers; roll 1, 1; create "Orla", the Heir; usual answers | `may_be_heir` is true. The line is the first wizard, Wren, Orla. 3 slots. Wren's Skills are lost, and the living Characters are Dana and Marcus |
| 59 | the same | "Orla" not made the Heir | `prompt_death` |
| 60 | two entries: `die`; `die` | usual answers; roll 1, 1 | `prompt_death`: no Heir yet |
| 61 | four entries: `die`, then three times `create_character` Magical, `die`; no T | usual answers, each new Character the Heir | slots 4, 3, 2; the fourth succession ends with `no_slot_to_lose`; five wizards |
| 62 | the created wizard of `wizard-creation.md`, section 12; `die` | usual answers | the line begins with "Ines Marlow", then "Pim". The four starting lines have `wizard` 1, the three new ones `wizard` 2, turn 1, prompt 1, entry 1 |
| 63 | case 62 | gain a Character afterwards | `character_5`: Pim's id is not used again |
| 64 | the ready-made wizard | read the line | one wizard, `name` `""` |
| 65 | each row of section 12, on the Ritual prompts with succession data; the known roll that leads to the prompt, with the earlier entries marked as used | to the death; usual answers | the death has the prompt, entry and step kind of the row; the succession completes; count up by 1; `ready_to_roll` |
| 66 | the Ritual pack with every second prompt entry given a `die` step in front, seeds 1 to 10 | answers chosen by a second generator, a new Magical Character always made the Heir | every game ends for a reason in 2.5 or `prompts-and-movement.md`, 11.1; after each succession the table in 5.8 holds |
| 112 | section 11 | play it with its rolls and answers | the records, the line and the history of 11.2, and the save of question 7 |
| 67 | any succession | compare the generator's `state` before and after | equal |

### Refused answers

After each, a copy of the whole state from before equals the state now, and the same
request is open.

| # | Request | Answers | Errors |
|---|---|---|---|
| 68 | `create_trait` | "Hum" as text; three spaces; 81 letters; no type; `"Magical"` | `bad_value`; `empty_name`; `name_too_long`; `bad_value`; `bad_value` |
| 69 | `write_entry`, each of the three | 5; three spaces; 501 letters | `bad_value`; `empty_text`; `text_too_long` |
| 70 | `place_entry`, the second Encounter | 5; `nope`; a lost Relationship; a Project; `none`; `new` without a name; `new` with 81 letters | `bad_value`; `unknown_id`; `not_legal` three times; `empty_name`; `name_too_long` |
| 71 | `keep_project` | 5; `nope`; a Relationship; a completed Project; `none` | `bad_value`; `unknown_id`; `not_legal` three times |
| 72 | `uncheck_after_completion` | 5; `nope`; a new Skill | `bad_value`; `unknown_id`; `not_legal` |
| 73 | `give_up_container`, one Relationship left | 5; `nope`; that Relationship; `none` | `bad_value`; `unknown_id`; `not_legal` twice |
| 74 | `save_entry`; `drop_archived` | 5; `nope`; an entry of another container; for the second an entry that is not archived | `bad_value`; `unknown_id`; `not_legal` |
| 75 | `choose_trait` | 5; `nope`; a lost Tradition; a Skill; `none` | `bad_value`; `unknown_id`; `not_legal` three times |
| 76 | any | roll; declare Marcus dead of age | `wrong_state` twice |

### Saving

**Reload** and **all equal** are those of `save-and-resume.md`, section 12, with the line
and the slots among what is compared. In cases 77 to 88: reload with the request open; all
equal; then finish the succession and the prompt with the same answers in the loaded game
and in one that was never saved, and both end equal.

| # | Question | How to reach it |
|---|---|---|
| 77 | `create_trait`, 1, 2 and 3 of 3 | case 1, and case 6 for "you die" |
| 78 | `write_entry`, Encounter 1 and 2 | the same |
| 79 | `place_entry`, Encounter 1 and 2 | the same; the sentence is `pending` |
| 80 | `keep_project` | case 35 |
| 81 | `write_entry`, the Experiment | case 35 |
| 82 | `place_entry`, the Experiment | case 35 |
| 83 | `uncheck_after_completion` | case 37. After it no slot is lost: the save knew that a Project was completed |
| 84 | `give_up_container` in step 4 and in step 5 | case 47 |
| 85 | `save_entry` in step 4 and in step 5 | case 47. The record still shows the container as it was |
| 86 | `drop_archived` | case 52 |
| 87 | `choose_trait` | case 41 |
| 88 | the first question after the succession, and every question of the second | cases 6, 8 and 12 |

| # | Start | Action | Expected |
|---|---|---|---|
| 89 | case 66 | play twice with the same answers, once with a reload after every action | the same results, line, slots, history and end |
| 90 | games ended by `prompt_death` and `no_slot_to_lose` | reload | all equal, the summary included |
| 91 | a version 1 file made by the program before this stage: before the first roll; at each request of `save-and-resume.md`, cases 1 to 14; between two prompts; in creation | open; play to the end | `ready`; the same question, options, record and history; the line has one wizard; the file is unchanged until the next action, then version 2 |
| 92 | the same, with Wren living | reach an unpaid cost | `unpaid_cost`; no succession |
| 93 | a finished version 1 game, for each old reason | open | the same ending; byte by byte the same file |
| 94 | version 3, whole | open | `wrong_version` |
| 95 | a right header over version 2 data changed one way at a time: `line` `[]`; `wizard` 3 of 2 in a history line; the first wizard's `death` `{}` during a succession; `succession` `{}` with one of its requests open; `succession` filled in `ready_to_roll`; `stage` `"asleep"`; `number` 4 of 3; `slots` left out; Wren's `became_wizard` false | open | `damaged` each time, no error in the log |
| 96 | a right header over version 1 data that already has `line`; that has no `limits` | open | `damaged` |
| 97 | a game of the Ritual pack saved during a succession; then the `count` of Skills on disk is changed | reload, finish | still three |
| 111 | cases 17, 107, 108 and 110 | the same, with a reload at every request | the condition is judged as without the reloads |
| 98 | case 62 | read the start screen's data | the name is "Pim" |

A version 1 file for cases 91 to 93 is either one kept with the tests, written by the
program before part 1 of section 16, or version 1 data under a right version 1 header.

### The pack

"SP" is the test pack of `prompt-pack-format.md`, 11.1, with the file of 4.2 beside it.
Each bad pack has one change, and gives exactly one error.

| # | Load | Expected |
|---|---|---|
| 99 | SP | no errors; `succession` equals 4.2, each `count` an int |
| 100 | SP without `succession.json` | no errors; `succession` is `null` |
| 101 | SP with only the required fields | no errors; the left-out texts are `""` |
| 102 | SP with `{"kind": "die"}` in prompt 2, also inside a choice, an optional and a condition; with and without `succession.json` | loads |
| 103 | `{"kind": "die", "type": "magical"}` | `unknown_field`, `prompts.json`, at `type` |
| 104 | each row of the error table in 4.3 | that code and place |
| 105 | the Ritual pack, once it has the file | as case 99 |
| 106 | every `.gd` file under `scripts/` | none holds a text of 4.2 |

## 14. Checks for a person

These wait for the screens.

1. When the wizard dies it is plain who died, why, and who you are now, before the first question is read.
2. At each question it is clear which of the five steps you are in, and what was just taken from you.
3. Before you write the Experiment, it is clear that completing a Project would spare the line.
4. When the slots do not suffice, it is clear why something must go, and that your last Relationship is safe.
5. After a succession you notice that you have no Heir, and what that means.
6. The line of wizards and the grouped summary read as one history.
7. Losing a wizard feels like a turn in the story, and not like a form to fill in.
8. Nowhere does the app offer a name, an idea or a sentence.
9. In the practice pack (`practice-pack.md`), lose a wizard, answer every question, close the window part-way, and carry on.

## 15. Where each acceptance line is covered

| Stage 3 acceptance in `hub/roadmap.md` | Covered by |
|---|---|
| an unpaid cost with a living Heir is succeeded; the rest is skipped; the next action is a roll | 1 to 5 |
| "you die" as a step; the new wizard carries out the rest | 6 to 12 |
| no living Heir: either death ends the game; the last Relationship too | 18 to 21 |
| the record is exactly as the five steps say | 2, 23, 26, 29, 35, 66 |
| a new Magical Character can be made the Heir; told that a death without one ends the line | 58; 10.2, 10.5; check 5 |
| a new wizard who dies before getting an Heir ends the game | 11, 59, 60 |
| losing every Relationship in a succession does not end the game | 29 |
| two Traditions: one lost, no slot; one or none: a slot; a completed Project: neither | 37 to 44 |
| a lost slot stays lost; the sheet shows how many | 53, 54, 58, 61; 10.5 |
| two slots and one to lose: the line ends, and the summary says why | 50, 57, 61; 10.6 |
| at least three wizards in one line | 12, 58, 61, 66 |
| every cost in prompts 1 to 8 that can kill | 65, with section 12 |
| the number of Skills changes with the pack alone | 27, 28 |
| saved and loaded at every question, it ends the same | 77 to 89, 111 |
| a Stage 2 save opens and plays to its end | 91 to 93 |
| the player always sees who died, how, who they are, and which step | 1, 77 to 88 for the data; 10.1; checks 1 and 2 |
| the sheet lists every wizard; the summary is grouped | 58, 62 for the data; 10.6; check 6 |
| the practice pack: lose a wizard, close part-way, carry on | `practice-pack.md`; check 9 |

| `hub/decisions.md`, Heirs, and Costs and death | Section |
|---|---|
| the draft's steps in order; losing all Relationships does not end the game | 5 |
| "you die" at that point; a cost skips the rest | 2 |
| one Heir at a time | 7; case 22 |
| no automatic Heir | 5.2, 7 |
| a line needs two slots | 5.7, 6 |
| if nothing can pay, the wizard dies | 2.1 |

## 16. Building it in parts

Each is one order, in this sequence, and leaves a game that can be played. Tests go in new
files in `tests/`.

| # | Part | Files in `scripts/sim/` | Cases |
|---|---|---|---|
| 1 | **The new state and version 2.** Existing tests that compare whole history lines, records or saves change with it. The line with one wizard, `slots` in place of the limit, `became_wizard`, `wizard` in the history, `succession` always `{}`, every form and fixed word of 9.1, and reading version 1. The loader sets `succession` to `null`. Nothing in play changes | `game.gd`, `traits.gd`, `containers.gd`, `balance.gd`, `pack_loader.gd` (one line), `saved_game.gd`, `save_check.gd`, `save_check_forms.gd`, `save_files_format.gd`; new `save_upgrade.gd` | 64, 91 to 96 as far as there is no succession |
| 2 | **The pack and the step `die`.** Loading `succession.json`; `die` ends the game with `prompt_death` until part 4 | `pack_loader.gd`, `game.gd` | 18, 21, 99 to 104, 106 |
| 3 | **What traits and containers must be able to do.** Find the living Heir and make them the wizard; lose all Skills; lose all Relationships, or all Projects but one; ask `keep_project`; places without regard to slots; lose a slot; give up without the last Relationship. `Traits` no longer refuses changes after a death that is succeeded | `traits.gd`, `containers.gd` | the parts of 23 to 54 that need no `Game` |
| 4 | **The succession in the game.** Both deaths, the five steps, events, the count, the endings | `game.gd`; new `succession.gd`, which knows the steps and their order | 1 to 63, 67 to 76, 107 to 110, 112 |
| 5 | **Whole lines and saving in the middle.** Mostly tests, and what they find | those of parts 1 and 4, for faults | 65, 66, 77 to 90, 95, 97, 98, 111 |

**`assets/packs/ritual/succession.json` is added by the first interface order, not here.**
Until the screens can ask these questions, the game on the screen then still ends at a
death. Tests of parts 2 to 5 give the pack the data of 4.2 themselves. Case 105 belongs to
that interface order.

## 17. Changes needed in other specs

This order changes none of them. Section and case numbers stay; new cases follow the last.

### `prompts-and-movement.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md`: what happens at a death with a living Heir, the step `die`, the line of wizards |
| 1, item 4 | "until the wizard dies" becomes "until a wizard dies without a living Heir" |
| 6 | Add: a prompt entry in which a wizard died and was succeeded is finished as in `succession.md`, 2.4 |
| 7.1 | `answering`: "a prompt entry is being carried out" becomes "a prompt entry or a succession is being carried out" |
| 7.2, last sentence | "A game that ends during step 3, 4 or 5" stays. Add: a death with a living Heir leads to the questions of a succession, still in `answering` |
| 8.1, results | `game_over`: "it killed the wizard or lost the last Relationship" becomes "it killed a wizard without a living Heir, lost the last Relationship, or ended the line". Add the result `died`: "a cost killed the wizard, who was succeeded"; then: "the rest of the prompt entry is skipped" |
| 8.2, last bullet | "the wizard dies if any option is a cost" stays; add "(`succession.md`, section 2)". Add: an option that begins with `die` can always be carried out |
| 8.4, table | the first two rows: add "Steps of a succession do not count". The third: after "both counted now as in section 4 of `projects-relationships-archive.md`" add "but leaving out what a succession in this visit did to them (`succession.md`, 2.4)" |
| 8.5, table | Add a row: `die`, or an unpaid cost, with a living Heir; the five steps of `succession.md`; at once |
| 9 | Add: after a succession no closing entry is asked for |
| 10.1 | `step_kind`: "or `closing_entry`" becomes "`closing_entry` or `succession`". Add the fields `succession_step`, `number` and `total`, only in a succession |
| 10.2 | Add the kind `keep_project`. `give_up_container`: add `too_many`, only in a succession, and say that `no_room` is false there. In "Asked by", add the succession to the kinds of `succession.md`, 5.1 |
| 11.1, table | Add `prompt_death` ("the step `die`, with no living Heir"; count: no) and `no_slot_to_lose` ("a succession would take a slot from a line with two"; count: no). `unpaid_cost`: add "and there is no living Heir" |
| 11.1, first bullet | "A death during the twelfth prompt is a death, not `prompt_limit`." becomes "A death that ends the game during the twelfth prompt is a death, not `prompt_limit`. A wizard with a living Heir who dies in it is succeeded; then the count goes up and the reason is `prompt_limit`, unless the line ends in the succession with `no_slot_to_lose` (`succession.md`, 2.4)." |
| 11.1, the other bullets | "A living Heir changes nothing in this stage." becomes "With a living Heir a death leads to a succession; the loss of the last Relationship still ends the game. In a game without succession data any death ends it." "After a death by cost": add "or by `die` without a living Heir" |
| 11.2 | A line also holds `wizard`, the number of the wizard who lived it; 1 in every starting line |
| 11.3 | Add a row `line`: every wizard, in order. "for either death part-way" becomes "for any end part-way through a prompt entry" |
| 13 | Cases 31, 43 and 67: add "no living Heir" to the start. Case 77: "and 1 for `wizard`". Add: succession is tested by the cases of `succession.md` |
| 15, question 6 | Add: a succession does not count |

### `traits-and-costs.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md` |
| 2.1 | Add the field `became_wizard` on a Character: true, false; false to begin with. Below it, "A Character is **living** when `alive` is true" becomes "when `alive` is true and `became_wizard` is false" |
| 4.1 | Add: in a succession all held Skills are lost at once |
| 4.3, "Linked trait" | "in Stages 1 and 2" becomes "in Stages 1 to 3" |
| 4.4, "Killing the Heir" | "In this stage it only marks the Character dead" becomes "It only marks the Character dead"; add: a death after that ends the game |
| 4.4, last bullet | Add: a Character who became the wizard is never offered or killed; how wizards die is in `succession.md` |
| 6, "No trait changes when the wizard dies. No Character is marked dead." | Add: a succession then changes them, by its own steps |
| 6 | "In this stage any death ends the game, with or without a living Heir. The rest of the prompt entry is not carried out." becomes "With a living Heir the death leads to a succession, otherwise it ends the game (`succession.md`). In both cases the rest of the prompt entry is not carried out." "After death every change" becomes "After the game has ended every change" |
| 8, `game_over` | "the wizard is already dead" becomes "the game has ended" |
| 8, list | Add the actions of `succession.md`, section 16, part 3, that concern traits |
| 10, case 59 | "C Magical, Heir; then death" becomes "nobody is the Heir; then death as in case 5"; expected: "The game is over. `game_over`; nothing is added". The succession is tested in `succession.md` |
| 11, question 9 | "It has no effect until Stage 3" becomes "The Heir takes over at the wizard's death (`succession.md`)" |

### `projects-relationships-archive.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md` |
| 2, `MAX_ACTIVE_CONTAINERS` | "slots shared by active Projects and Relationships" becomes "slots a line begins with". Add the constant `MIN_LINE_SLOTS`. Add: the number of slots now is part of the state and can fall (`succession.md`, section 6). Below, "five" and `MAX_ACTIVE_CONTAINERS` mean that number |
| 3.4, item 2 | "At most as many containers are active as the line has slots, except during steps 3 to 5 of a succession" |
| 4 | After "Counts are taken at the moment the condition is reached." add "What a succession in the same visit did to them is left out (`succession.md`, 2.4)." |
| 5.1, 5.2 | Add: in a succession `new` is always a legal place and there is always room |
| 6, table | Add a cause: too few slots in a succession; any active container but the last Relationship |
| 6 | Add: in steps 3 and 4 of a succession containers are lost without being given up, and nothing can be saved |
| 7 | Add: also in a succession, where it cancels the price |
| 8.3, first bullet | After "gone with its container": add "also in a succession" |
| 9, last bullet | "Succession (Stage 3), where losing all Relationships does not end the game, is not covered here." becomes "In a succession losing all Relationships does not end the game (`succession.md`)." |
| 10, last bullet | "with no active Relationship the game ends" becomes "outside a succession, with no active Relationship the game ends" |
| 11 | Add the actions of `succession.md`, section 16, part 3, that concern containers. Add `slots` to the state |

### `prompt-pack-format.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md` |
| 2, first paragraph and table | "`creation.json` is optional" becomes "`creation.json` and `succession.json` are optional". Add the row `succession.json`: what an Heir is asked when they take over (section 7.6) |
| 5.2 | Add the kind `die`, with no required or optional fields, example `{"kind": "die"}`: the wizard dies here (`succession.md`, 2.2) |
| new 7.6, after 7.5 | The format and the Ritual file: `succession.md`, 4.1 and 4.2 |
| 9.1 | The loaded pack has `succession`: the object, or `null`. `text` becomes `""` when left out; `type` stays absent |
| 9.2 | `file` may be `succession.json`. `missing_file` is given for it only if it is there and cannot be read. `empty_list` and `bad_value` cover `succession.md`, 4.3 |
| 9.3 | Items in `encounters` are `encounter 1`; items in `ask` of `succession.json` are `ask 1` |
| 9.4, first bullet | `succession.json` is checked last, after `creation.json` |
| 10, last item of the list | Remove "succession" |
| 11 | Add cases 99 to 105 of `succession.md` |

### `save-and-resume.md`

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md` |
| 2.2, `pack` | Add `succession` (an object, or `null` if the pack has none) |
| 2.3 | Add `MIN_LINE_SLOTS` |
| 2.4 | Add the rows `line`, `succession` and `visit.margin_ignored` (`succession.md`, 9.1). `history`: each line has `wizard` |
| 2.6, `list` | Add: Characters have `became_wizard` |
| 2.7 | Add the row `slots`: whole number |
| 3.2, `version` | "This spec is version 1" becomes "The version now is 2. Version 1 is still read (`succession.md`, 9.2)" |
| 4.4 | Add: this is a version 1 file; version 2 adds the fields of `succession.md`, 9.1 |
| 8.1, row 6 | "now, any but 1" becomes "now, any but 1 and 2" |
| 8.1, row 10 | Add: version 1 data is first brought to version 2 |
| 8.2 | Add the list of `succession.md`, 9.3. In the item on `game`, `visit.entry` and the others stay |
| 8.3, fourth bullet and the one after | "the same file, byte for byte": add "for a version 2 file" |
| 9.1, the line under "Continue" | The name is that of the wizard now playing. "The ready-made wizard." stands only while a first wizard without a name is playing, or was the last |
| 12, cases 58, 59 and 63 | "version 2" becomes "version 3" |
| 12, case 71 | Add the reasons `prompt_death` and `no_slot_to_lose` |
| 12 | Add cases 77 to 98 of `succession.md` |

### `wizard-creation.md`

| Section | Change |
|---|---|
| 9.3, table | "slots used: 4 of 5" stays. Add a row: the line; one wizard, with the wizard's name |
| 9.4 | Add: the game adds `wizard` 1 to each starting line (`succession.md`, section 3). What "Begin" gives does not change |

### `play-screen.md`

Layout, node names and keyboard are for the order that revises it. The wording is that of
`succession.md`, section 10.

| Section | Change |
|---|---|
| list of owners at the top | Add `succession.md` |
| 1, table | Add to what is read: the line, the slots, and whether the game has succession data. The slots come from the record and not from the limits |
| 5.2, step table | Add `die`: "You die" |
| 5.2, marks | A step with the result `died` reads "Not paid: the wizard died". The steps after it read "Not carried out" |
| 5.2, reasons for a skipped `condition` | After a succession in the same visit, the two reasons of `succession.md`, 10.2 |
| 6.1 | Add the lines of 10.2 |
| 7.1 | Add `die`: the questions of a succession |
| 7.2, 7.3 | Add `keep_project`, and the wording of 10.3 for requests with the `step_kind` `succession` |
| 7.3, `create_character` | The line under the tick box is that of 10.5 |
| 8 | Unchanged: in a succession no option has `ends_game` |
| 9, table of reasons | The texts of 10.6. Item 4: the list is grouped by wizard |
| 10.1 | "Name" shows the wizard now playing. "Concept" is headed "Concept of the first wizard" once there is a second. Add the section "The line of wizards" and the line on the Heir. The slots as in 10.5. A Character who became the wizard is left out of "Characters", but is still named as the linked trait of a Tradition |
| new section | The succession screens: what stands with every question (10.1), after "Continue" too |
| 13.2 | Add cases with the real controls for every question of a succession, both new endings, and coming back in the middle. Cases 33 and 34: the wizard has no Heir. Case 42: add a line with two wizards |
| 13.3 | Add the checks of section 14 |
| 14 | Remove "Heirs taking over" |

## 18. Open questions

Each has a default, used above, so building can go on.

1. **May the Encounters go in two Relationships when Projects fill the slots?** The roadmap says they may go in one or two, but Projects are only lost afterwards. Default: yes. Slots are looked at only at the end of step 4 and in step 5.
2. **Too many by more than one.** The roadmap says the player "gives one up". A line with two slots can have four containers after step 4. Default: one at a time, until they fit.
3. **Giving up before the line ends.** A line with two slots may be asked to give something up at the end of step 4 and then end in step 5. Default: asked all the same, so that the steps keep their order.
4. **Is the only Project asked about?** Default: yes, as everywhere the player picks even when there is one option. It cannot be declined.
5. **Neither a Resource nor another Character for the second Encounter.** Default: it is asked for as usual, and no Character is created. The sentence may be about someone dead or something lost; the app does not check. The rule that a step creates a missing Character is read as one for prompts.
6. **A death in the last prompt.** Default: the whole succession is played, and then the game ends. The other choice is to end at the death, which would leave the last wizard without a word.
7. **The prompt limit for a line that ends in step 5.** Default: that prompt is not counted, as with every other end part-way.
8. **Which counts are pack data.** Default: the Skills and the Encounters. That one Project is kept, one Experiment written and one Tradition or slot lost are rules.
9. **The constant `MIN_LINE_SLOTS`.** Default: a new line in `balance.gd`, because limits live there. Below 2 the rules would no longer hold.
10. **The concept of a new wizard.** Default: none is asked for. The first wizard's concept stays on the sheet, marked as theirs.
11. **A wizard still being made when this stage arrives.** Default: their game counts as begun before it, so a death ends it.
12. **The last wizard after `last_relationship_lost`.** The draft says that they "effectively die". Default: no death is recorded; the ending says what happened.
