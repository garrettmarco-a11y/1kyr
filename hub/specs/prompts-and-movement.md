# Spec: prompts, movement and the turn

Stage 1, brought up to Stage 3. Covers the dice, the prompt marker, repeat visits,
carrying out a prompt's steps one request at a time, and the end of the game. These
are headless rules in `scripts/sim/`. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `traits-and-costs.md`: traits, legal payments, death by cost.
- `projects-relationships-archive.md`: slots, entries, completion, giving up, the Archive.
- `prompt-pack-format.md`: the file format, the fields of each step, the ready-made wizard's data.
- `play-screen.md`: what the player sees.
- `wizard-creation.md`: the questions of creation, "Begin", and the created wizard.
- `save-and-resume.md`: the save file, and what is offered after the end.
- `succession.md`: what happens at a death with a living Heir, the step `die`, the line of wizards.

Where a rule below speaks of a death **with a living Heir**, the game also has
succession data. In a game without it every death ends the game (`succession.md`, 2.5).

"Entry" has two meanings in the draft. Here an **entry** is an Experiment or an
Encounter, and a **prompt entry** is the first, second or third part of a prompt.

## 1. What the player sees and does

1. The player rolls. The marker moves and one prompt entry is shown.
2. Its steps are carried out in the order written. The player answers one question at a time.
3. Every prompt entry leaves at least one new sentence on the record.
4. The player rolls again, until a wizard dies without a living Heir, the last Relationship is lost, or the pack's number of prompts has been answered.
5. The game ends with a summary: why it ended, everything the player wrote, and the final record. The game is saved after every action (`save-and-resume.md`), and the player can start another.

A game starts from the ready-made wizard or from a created one
(`wizard-creation.md`).

## 2. What comes from the pack

| Setting | Meaning | Stage 1 pack |
|---|---|---|
| length | how many prompts there are, numbered from 1 with no gaps | 8 |
| wraps | whether moving past the last prompt carries on from prompt 1 | yes |
| prompt limit | how many prompt entries are answered before the game ends; a pack may have no limit | 12 |
| prompts | each prompt's entries, one or more, each an ordered list of steps | prompt 2 has one entry, the others three |

How they are written in the file is in `prompt-pack-format.md`. The rules hold no
prompt text, no prompt numbers other than "the first" and "the last", and none of
the values in the last column.

Constants for `scripts/sim/balance.gd`:

| Constant | Value | Meaning |
|---|---|---|
| `FORWARD_DIE_SIDES` | 10 | the die that moves the marker forward |
| `BACK_DIE_SIDES` | 6 | the die that moves it back |

A game uses the values it began with, which its save keeps (`save-and-resume.md`,
2.3).

## 3. Rolling

- The rules are given one `RandomNumberGenerator` when the game is made. They never create one, seed one or call the global random functions. The one exception is opening a save, which sets the seed and then the state of the generator that was passed in; nothing else does.
- Each roll draws exactly twice: **the d10 first**, `randi_range(1, FORWARD_DIE_SIDES)`, then **the d6**, `randi_range(1, BACK_DIE_SIDES)`. Nothing else in Stage 1 draws from it.
- The move is d10 minus d6, from -5 to +9.

A test can fix the outcome in two ways:

- **By seed.** Pass in a generator with a set `seed`. The expected rolls are in case 25, or can be drawn in the same order from a second generator with the same seed.
- **By a known roll.** Roll with both dice given. The given values are used and nothing is drawn. A d10 outside 1 to 10 or a d6 outside 1 to 6 gives `bad_roll`, and nothing changes. The player's screen never uses this form.

## 4. Movement

The marker is the number of the current prompt. It starts on prompt 1, and
nothing is answered there until a roll lands on it. The first roll comes before
any prompt is answered.

After a roll, in this order:

1. **Add.** Target = marker + move. A move of 0 leaves the target on the same prompt.
2. **Too low.** A target below 1 becomes 1. Moving back never wraps.
3. **Too high.** If the target is past the last prompt:
   - the pack wraps: carry on counting from prompt 1, so target = ((target - 1) mod length) + 1. With 8 prompts, 9 is prompt 1 and 10 is prompt 2;
   - the pack does not wrap: the target becomes the last prompt.
4. **Pass forward.** While the target has no prompt entries left, go to the next higher prompt. After the last prompt comes prompt 1 if the pack wraps. The direction is always forward, even when the roll moved back.
5. **Land.** The marker is set to the prompt found, and its next prompt entry is shown. The next roll counts from here, not from where the dice pointed.

If step 4 finds nothing, the game ends with the reason `no_entries_left` (section
11). In a pack that wraps, this means that no prompt has any entries left. In one
that does not, it means that none has from the target to the last prompt. The
marker stays where it was before the roll.

Prompts that are passed are not visited: they use no prompt entry and add nothing
to the count.

The result of a roll holds both dice, the move, the prompt it started from, the
prompt landed on, the number of the prompt entry shown, the list of prompts passed
in step 4, and whether it was stopped at the first prompt or went past the last.

## 5. Visits

- The first visit to a prompt shows its first entry. Each later visit shows the next one.
- A prompt entry **counts as used the moment it is shown**, at step 5 above, before any of its steps. It stays used however the visit turns out, and is never shown again in the same game.
- Rolling a 0 is a new visit like any other, so it shows the same prompt's next entry.

## 6. The count of prompts

- The **count** starts at 0. It is the number of prompt entries answered in full.
- It goes up by 1 when a prompt entry is **finished**: its last step is done or skipped, and its closing entry (section 9), if it needs one, has been placed with every follow-up settled.
- It does not go up when a prompt is shown, when one is passed, or when the game ends part-way through a prompt entry.
- Every visit counts, including repeat visits to one prompt.
- The starting entries of a created wizard do not raise the count.
- A prompt entry in which a wizard died and was succeeded is finished as in `succession.md`, 2.4.
- Straight after it goes up, it is compared with the pack's prompt limit. If they are equal the game ends with the reason `prompt_limit`. So the last prompt is always answered in full.

## 7. The turn

### 7.1 States

| State | Meaning | Legal actions |
|---|---|---|
| `ready_to_roll` | no question is open; the start of the game, and after each finished prompt entry | roll; declare a Mundane Character dead of age |
| `answering` | a prompt entry or a succession is being carried out and exactly one request is open | answer the open request |
| `game_over` | the game has ended | read the summary |

Reading the record, the open request or the history is legal in every state and
changes nothing.

Wizard creation comes before the game and is not one of its states. Starting another
game is not an action of the finished game (11.4).

### 7.2 From one roll to the next

1. `ready_to_roll`: the player rolls.
2. The marker moves and the prompt entry is marked as used. If there is none to show: `game_over`.
3. The steps run. The rules go on by themselves until something must be asked: `answering`.
4. Each valid answer is carried out, and the rules go on to the next request.
5. After the last step, the closing entry is asked for if it is needed.
6. The count goes up. At the prompt limit: `game_over`. Otherwise: `ready_to_roll`.

Between two actions the game is always in one of the three states. Moving, skipping
steps and counting are never states of their own, so a test never has to wait.

The whole state between two actions can be handed out as plain data, and a game made
again from it goes on exactly the same. The fields are in `save-and-resume.md`, 2.4.

A game that ends during step 3, 4 or 5 goes straight to `game_over`.
A death with a living Heir leads to the questions of a succession, still in
`answering`.

### 7.3 Declaring a Character dead of age

The rule is in `traits-and-costs.md`. It is offered only in `ready_to_roll`, any
number of times, including before the first roll. It uses no prompt and does not
make "a Magical Character was killed" true.

## 8. Carrying out steps

### 8.1 Order

- Steps run in the order they are written, one at a time.
- A step is judged when it is reached, never earlier, so it sees everything that earlier steps changed.
- A step's **follow-ups** are settled before the next step starts.
- The player cannot go back to an earlier step or change an answer that was accepted.

Each step ends in one of these ways:

| Result | Meaning | Then |
|---|---|---|
| `done` | it was carried out | next step |
| `skipped` | it was impossible, declined, or its condition was false | next step; reported with its step kind so the interface can say so |
| `died` | a cost killed the wizard, who was succeeded | the rest of the prompt entry is skipped |
| `game_over` | it killed a wizard without a living Heir, lost the last Relationship, or ended the line | nothing more runs |

Which steps are impossible and which kill is in section 7 of `traits-and-costs.md`
and in `projects-relationships-archive.md`. A skipped step opens no request.

### 8.2 Choice

- The step gives N and two or more options. Each option is a list of one or more steps.
- Picks are made **one at a time**. The steps of a picked option run to the end, follow-ups included, before the next pick is asked for.
- Only options that can be carried out now are offered, judged by their first step (`traits-and-costs.md`, 5.6). This is worked out again before each pick. The player is asked even if only one is left.
- **The same option may be picked again** when N is more than 1. For "Pick two: check a Skill, or lose a Resource" the player may check two Skills.
- If no option can be carried out at a pick: the wizard dies if any option is a cost (`succession.md`, section 2), and otherwise the picks that are left are skipped.
- An option that begins with `die` can always be carried out.

### 8.3 Optional

- If its first step can be carried out now, the player is asked yes or no. Otherwise it is skipped without a question.
- **No:** all its steps are skipped, at no cost.
- **Yes:** its steps run as if they were not optional. There is no second chance to decline.
- "Up to N" on a `move_entry` step is not this: that step has its own "none" option before each move.

### 8.4 Condition

The player is asked nothing. The condition is judged when it is reached. If it is
true its steps run in order. If it is false they are all skipped.

| Condition | True when |
|---|---|
| a Project was completed | a step already carried out **in this visit** completed at least one Project, whether by writing, moving or regaining an Experiment. Steps of a succession do not count |
| a Magical Character was killed | a `kill_character` step already carried out **in this visit** killed a Character whose type is Magical, including one created in order to be killed. Steps of a succession do not count |
| more Relationships than Experiments | the count of Relationships is greater than the count of Experiments, both counted now as in section 4 of `projects-relationships-archive.md`, but leaving out what a succession in this visit did to them (`succession.md`, 2.4); equal is not more |

- Two completed Projects make the condition true once: its steps do not run twice.
- Nothing from an earlier visit counts, even to the same prompt.
- How a condition is written is in `prompt-pack-format.md`.

A choice, optional or condition may hold another of these. To judge one by its
first step: a choice can be carried out if any of its options can; an optional, if
its first step can; a condition, if it is true now and its first step can.

### 8.5 Follow-ups

| Caused by | Follow-up | When |
|---|---|---|
| a `create_character` marked "if none fits" | nothing, if a living Character fits; otherwise create one | in place of the step's own request |
| `kill_character` with nobody who fits | create a Character, who is killed at once | in place of picking one |
| `create_entry` with no room | give up a container | after the text, before the place |
| giving up a container that holds entries | save one entry or none | after the container is picked |
| saving to a full Archive | drop an archived entry, or save none after all | after the entry is picked |
| `move_entry` or `regain_entry` | pick the place | after the entry is picked |
| an Experiment that completes a Project | uncheck one trait or none | after the Experiment is placed; only if something can be unchecked |
| `die`, or an unpaid cost, with a living Heir | the five steps of `succession.md`, section 5 | at once |

A Character that another step needs, such as in "create a new Encounter with a
friendly Mundane Character, making a new one if necessary", is a
`create_character` step marked "if none fits", written before that step.

## 9. The entry every prompt produces

- If a `create_entry` step was carried out during the visit, that is the entry the prompt needed. Nothing is added. If there were several, they all stand.
- Otherwise a **closing entry** is asked for after the last step. The player chooses Experiment or Encounter, writes it and places it, exactly as for a `create_entry` step of open kind.
- This is judged by what happened, not by what the pack says. If the only `create_entry` step was in an option not picked, an optional that was declined, or a condition that was false, a closing entry is asked for.
- Moving, regaining, saving or losing an entry does not count as producing one.
- A closing entry can make the player give up a container, can lose the last Relationship, and can complete a Project with its uncheck. No condition is judged after it, so "if this completes a Project" never applies to it.
- It cannot be declined or skipped. A prompt entry with no steps goes straight to it.
- **Empty text is not accepted**, here or for any entry: text that is empty once white space is removed from both ends gives `empty_text`. The limits are in `projects-relationships-archive.md`.
- If the game ends part-way through, no closing entry is asked for.
- After a succession no closing entry is asked for (`succession.md`, 2.4).

In prompts 1 to 8, with first, second and third entries as letters, a closing entry
is always needed in 1b, 1c, 2a, 3b, 5c, 6c, 7c, 8a, 8b and 8c, and in 4a if the
player unchecks a Skill, unless a wizard was succeeded in that prompt entry.

## 10. Requests

### 10.1 Form

At most one request is open. It is plain data, holding no prompt text. Every
request holds:

- `kind`: one of the kinds below;
- `step_kind`: the step kind it comes from, `closing_entry` or `succession`;
- `step`: the position of that step in the prompt entry's list, from 1; for a step inside a choice, optional or condition, the position of the outer one; 0 for a closing entry;
- `options`: the legal options, by internal id, in the order set by the spec that owns them. It is empty where the answer is only text;
- only in a succession, `succession_step`, `number` and `total` (`succession.md`, 5.1).

`none`, `new`, `yes` and `no` are options of their own and never ids. Each is legal
only when it is listed.

### 10.2 Kinds

What each kind carries and offers in a succession is in `succession.md`, 5.1.

| Kind | Asked by | Carries, besides 10.1 | Valid answer |
|---|---|---|---|
| `choose_option` | choice | each option's number, from 1 as written, with its step kinds; the picks left | one listed number |
| `accept_optional` | optional | the step kinds inside it; options `yes`, `no` | `yes` or `no` |
| `pay_cost` | `check_skill`, `lose_resource`, `lose_skill` | for each trait: id, `action` (`check` or `lose`), `substitute` | one listed id |
| `choose_trait` | `uncheck`, `lose_tradition`, `kill_character`; a succession | for each trait: id, `action` (`uncheck`, `lose` or `kill`) | one listed id |
| `uncheck_after_completion` | follow-up of a completed Project, also in a succession | the Project's id; the trait ids and `none` | one listed id, or `none` |
| `create_trait` | `gain_skill`, `gain_resource`, `gain_tradition`; a succession | the trait kind; the type, if the step fixes it | a name; a type if none is fixed; for a Resource, whether it is stationary (no if left out) |
| `create_character` | `create_character`, or `kill_character` with nobody who fits | the type and disposition, where fixed; `to_be_killed`; `may_be_heir` | a name; a type and disposition where not fixed; whether they are the Heir (no if left out), only if `may_be_heir` |
| `choose_entry_kind` | `create_entry` of open kind, closing entry | options `experiment`, `encounter` | one of them |
| `write_entry` | `create_entry`, closing entry; a succession | the entry kind | a text within the limits |
| `keep_project` | a succession | the ids of the active Projects | one listed id |
| `give_up_container` | `lose_container`; follow-up when there is no room; a succession | the container ids, each with `ends_game`; `no_room`, true for the follow-up when there is no room and false in a succession; `too_many`, only in a succession | one listed id |
| `save_entry` | follow-up of giving up, also in a succession | the container's id; its entry ids and `none` | one listed id, or `none` |
| `drop_archived` | follow-up of saving, also in a succession | the id of the entry to be saved; the archived ids and `none` | one listed id, or `none` |
| `choose_entry` | `lose_entry`, `move_entry`, `regain_entry` | the entry ids; for "up to N", `none` and the moves left | one listed id, or `none` where listed |
| `place_entry` | `create_entry`, closing entry, `move_entry`, `regain_entry`; a succession | the entry's id; the container ids, and `new` where a new one is allowed | one listed id, or `new` with a name |

- An entry of open kind asks `choose_entry_kind`, then `write_entry`, then `give_up_container` and its follow-ups if there is no room, then `place_entry`. With a fixed kind the first is left out.
- `to_be_killed` is true only for the `kill_character` follow-up, and then `may_be_heir` is false. `may_be_heir` is also false when the step fixes the type as Mundane.
- The legal options, name limits and effects are in the two specs that own them. This spec sets only the envelope and the order.

### 10.3 Answers

- An answer is checked against freshly worked out options.
- **An invalid answer changes nothing:** not the record, the history, the marker, the used prompt entries, the count, the state or the random generator. The error is returned and the same request stays open with the same options.
- A valid answer is carried out, and the rules run on to the next request, to `ready_to_roll` or to `game_over`.

Errors added by this spec:

| Error | When |
|---|---|
| `game_over` | any action but reading, once the game has ended |
| `wrong_state` | rolling, or declaring a death of age, while a request is open; answering when none is open |
| `bad_roll` | a given die is out of range |
| `bad_value` | the answer has the wrong form for the request, such as a number for a text. A name, type or disposition left out is judged by the spec that owns it, in its own order |
| `not_legal` | an option number, or one of `yes`, `no`, `none`, `new`, `experiment` and `encounter`, that is not listed |

They are tested in that order. Then come the errors in `traits-and-costs.md`
(section 8) and `projects-relationships-archive.md` (section 11), in the order
given there.

## 11. The end of the game

### 11.1 Causes

| Reason | When | Count goes up for the current prompt |
|---|---|---|
| `unpaid_cost` | a cost cannot be paid (`traits-and-costs.md`) and there is no living Heir | no |
| `prompt_death` | the step `die`, with no living Heir | no |
| `no_slot_to_lose` | a succession would take a slot from a line with two (`succession.md`, 5.7) | no |
| `last_relationship_lost` | the last active Relationship is given up (`projects-relationships-archive.md`) | no |
| `prompt_limit` | the count reaches the pack's prompt limit | yes |
| `no_entries_left` | a roll finds no prompt entry to show | there is none |

- The first cause to happen is the only one. A death that ends the game during the twelfth prompt is a death, not `prompt_limit`. A wizard with a living Heir who dies in it is succeeded; then the count goes up and the reason is `prompt_limit`, unless the line ends in the succession with `no_slot_to_lose` (`succession.md`, 2.4).
- After a death by cost or by `die` without a living Heir, or the loss of the last Relationship, **the rest of the prompt entry is skipped**: no more steps, follow-ups or closing entry. What was already done stands.
- With a living Heir a death leads to a succession; the loss of the last Relationship still ends the game. In a game without succession data any death ends it.
- `no_entries_left` is found by rolling, not before. If the last prompt entry of all is also the one that reaches the prompt limit, the reason is `prompt_limit`.

### 11.2 The history

Each accepted `write_entry` answer adds one line to the history, at once, in the
order written. A line holds:

- the turn: the count at that moment plus 1;
- the prompt number, and which of its entries was shown;
- the entry's id, kind and text;
- `wizard`: the number of the wizard who lived it (`succession.md`, section 3).

The history begins with the starting lines the game is given when it is made
(`wizard-creation.md`, 9.4), or empty if it is given none. In a starting line the
turn, the prompt and the entry are 0, meaning before the first prompt, and `wizard`
is 1. In a line written in play each is at least 1.

The ready-made wizard's starting entries are not in the history, since the player
did not write them. They are in the final record. A sentence stays in the history
whatever happens to its entry later, including one still `pending` when the game
ended.

### 11.3 The summary

| Part | Holds |
|---|---|
| cause | the reason; for `unpaid_cost`, also what `traits-and-costs.md` section 6 lists; for any end part-way through a prompt entry, the prompt number and which entry it was |
| count | prompt entries answered in full |
| line | every wizard, in order (`succession.md`, section 3) |
| history | every line, oldest first, the starting lines before all others |
| final record | every trait, container and entry in every state, and the Archive, as they stood at the end |

The summary exists only in `game_over`, and is a copy: changing it changes nothing
in the game.

### 11.4 Another game

- The player gets there from the start screen, and the finished game's file is set aside first. What is offered after the end is in `save-and-resume.md`, section 9.
- A new game is made from a pack and a wizard, with that wizard's starting lines if it was created. The marker is on prompt 1, no prompt entry is used, the count is 0, the history holds only the starting lines, if any, no request is open, and the state is `ready_to_roll`.
- The record is that wizard's again, unchanged by the last game, and the numbering of new ids starts again.
- Nothing in the data of the pack or the wizard may be altered by play, or this would not hold.
- The generator is the one passed to the new game. The rules do not seed it again. If the same one is passed, its sequence carries on, so the rolls differ from the last game's. A test that wants the same game twice passes a new generator with the same seed.

## 12. Worked examples

Both use the ready-made wizard in `hub/roadmap.md`. Names stand for ids here. The
step lists show what the pack is expected to hold; `prompt-pack-format.md` decides.

### 12.1 Prompt 1, first entry

Steps: 1 `lose_entry` Experiment; 2 `kill_character` friendly Mundane; 3
`gain_skill`; 4 `create_entry` Encounter.

New game, known roll d10 = 4, d6 = 4. The move is 0, so prompt 1's first entry is
shown and is now used.

| # | Request | Options | Answer | Effect |
|---|---|---|---|---|
| 1 | `choose_entry` (step 1) | the Experiments in "Learn to Read the Grimoire" and in "Prove It Was Real" | the first | it is lost; its Project stays, empty |
| 2 | `choose_trait` (step 2) | Dana, `kill` | Dana | Dana is dead. Marcus is neutral and Wren is Magical, so neither was offered |
| 3 | `create_trait` (step 3) | none; a Skill, type not fixed | "Lie to Firemen", Mundane | a new unchecked Skill |
| 4 | `write_entry` (step 4) | none; an Encounter | "I tell the firemen it was the boiler; Marcus drives me to the funeral." | the entry is `pending`; history line: turn 1, prompt 1, entry 1 |
| 5 | `place_entry` (step 4) | "Family", "The Office", `new` | "The Office" | it holds two Encounters |

A `create_entry` step was carried out, so there is no closing entry. The count
becomes 1 and the state is `ready_to_roll`.

### 12.2 Prompt 3, third entry, with a condition

Steps: 1 `create_entry` Experiment; 2 condition, a Project was completed:
`gain_tradition`; 3 `check_skill`; 4 `lose_resource`.

The ready-made wizard, except that "Prove It Was Real" holds two Experiments, and
Draw a Warding Circle and Patient Book-Magic are checked. The count is 6, and a
roll has just landed on prompt 3 for the third time.

| # | Request | Options | Answer | Effect |
|---|---|---|---|---|
| 1 | `write_entry` (step 1) | none; an Experiment | "I leave the ward open; the knocking comes in and sits down." | `pending`; history line: turn 7, prompt 3, entry 3 |
| 2 | `place_entry` (step 1) | "Learn to Read the Grimoire", "Prove It Was Real", `new` | "Prove It Was Real" | its third Experiment: the Project is completed and its slot is free |
| 3 | `uncheck_after_completion` (step 1) | Draw a Warding Circle, Patient Book-Magic, `none` | Draw a Warding Circle | it is unchecked. Step 1 is done |
| | *step 2: the condition is true, so nothing is asked* | | | |
| 4 | `create_trait` (step 2) | none; a Tradition | "The Open Door" | a new unchecked Tradition |
| 5 | `pay_cost` (step 3) | Read the Room, Work Through the Night, Draw a Warding Circle: `check`. The Open Door: `check`, `substitute` | Draw a Warding Circle | it is checked again |
| 6 | `pay_cost` (step 4) | the four Resources: `lose`. The Open Door: `check`, `substitute` | A Modest Savings Account | it is lost |

The count becomes 7. Had the Experiment gone into "Learn to Read the Grimoire", no
Project would be complete: requests 3 and 4 would not be asked, step 2 would be
reported as skipped, and request 5 would offer only Read the Room and Work Through
the Night.

## 13. Test cases

Unless a case says otherwise, the pack has the Stage 1 shape: 8 prompts, wrapping,
a limit of 12, one entry in prompt 2 and three in each other prompt. Tests use a
small made-up pack of this shape, or the real one. "Used 5:1" means that one entry
of prompt 5 has been used; prompts not listed have none used. A roll is written
d10, d6.

### Movement

| # | Marker, used | Roll | Expected prompt and entry | Why |
|---|---|---|---|---|
| 1 | new game | 5, 5 | prompt 1, entry 1 | 0 stays, and nothing was answered before the roll |
| 2 | new game | 7, 4 | prompt 4, entry 1 | forward 3 |
| 3 | 5; used 5:1 | 3, 3 | prompt 5, entry 2 | a roll of 0 is a repeat visit |
| 4 | 6; used 6:1, 4:1 | 2, 4 | prompt 4, entry 2 | back 2, repeat visit |
| 5 | new game | 2, 6 | prompt 1, entry 1 | -3 stops at 1 |
| 6 | 3; used 3:1, 1:1 | 1, 6 | prompt 1, entry 2 | -2 stops at 1 |
| 7 | 6; used 6:1 | 3, 1 | prompt 8, entry 1 | exactly the last prompt; no wrap |
| 8 | 7; used 7:1 | 4, 1 | prompt 2, entry 1 | 10 wraps to 2 |
| 9 | 8; used 8:1 | 10, 1 | prompt 1, entry 1 | 17 wraps twice, to 1 |
| 10 | 1; used 1:1, 2:1 | 2, 1 | prompt 3, entry 1 | prompt 2 is used up; passed: 2 |
| 11 | 4; used 4:3 | 6, 6 | prompt 5, entry 1 | a roll of 0 on a used-up prompt |
| 12 | 5; used 5:1, 8:3, 1:1 | 4, 1 | prompt 1, entry 2 | prompt 8 is used up; on past the last prompt; passed: 8 |
| 13 | 6; used 6:1, 7:3, 8:3, 1:3 | 2, 1 | prompt 2, entry 1 | passed: 7, 8, 1 |
| 14 | 6; used 6:1, 4:3 | 1, 3 | prompt 5, entry 1 | moved back, passed forward |
| 15 | 2; used 1:3, 2:1 | 1, 6 | prompt 3, entry 1 | stopped at 1, then passed: 1, 2 |
| 16 | case 12, then | 2, 1 | prompt 2, entry 1 | the roll counts from 1, where the marker landed |
| 17 | 3; every entry of every prompt used; no prompt limit | 4, 2 | none | the game ends: `no_entries_left`; the marker stays on 3 |
| 18 | 7; used 7:1; a pack that does not wrap | 10, 1 | prompt 8, entry 1 | stops at the last prompt |
| 19 | 7; used 7:1, 8:3; a pack that does not wrap | 10, 1 | none | the game ends: `no_entries_left`, though earlier prompts have entries |
| 20 | 3; used 3:1; a wrapping pack of 3 prompts | 10, 1 | prompt 3, entry 2 | 12 wraps to 3: the length comes from the pack |

### Dice

| # | Start | Action | Expected |
|---|---|---|---|
| 21 | new game, any seed | roll; compare with a second generator with that seed, drawing 1 to 10, then 1 to 6 | the same d10 and d6; both generators have the same `state` afterwards |
| 22 | new game | known roll 7, 4 | prompt 4; the generator's `state` has not changed |
| 23 | new game | known rolls 0, 3; 11, 3; 5, 0; 5, 7 | `bad_roll` each time; nothing changes |
| 24 | new game, any seed | roll; answer every request; compare the generator's `state` after the roll and at `ready_to_roll` | the same: steps draw nothing |

**25. A whole game from a seed.** Seed 1, a new game, and a pack of the Stage 1
shape in which nothing can end the game early, for example one whose prompt entries
have no steps, with every closing entry an Experiment put in the first place
offered. (Projects complete and free their slots, so there is always room.) Worked
out with Godot 4.8 stable:

| Turn | d10, d6 | From | Prompt, entry | Note |
|---|---|---|---|---|
| 1 | 8, 1 | 1 | 8, 1 | |
| 2 | 10, 5 | 8 | 5, 1 | past the last prompt |
| 3 | 10, 6 | 5 | 1, 1 | past the last prompt |
| 4 | 6, 6 | 1 | 1, 2 | 0 stays |
| 5 | 2, 6 | 1 | 1, 3 | stopped at 1 |
| 6 | 6, 5 | 1 | 2, 1 | |
| 7 | 9, 4 | 2 | 7, 1 | |
| 8 | 4, 4 | 7 | 7, 2 | 0 stays |
| 9 | 9, 1 | 7 | 7, 3 | 15 wraps to 7 |
| 10 | 9, 4 | 7 | 4, 1 | past the last prompt |
| 11 | 8, 3 | 4 | 3, 1 | 9 wraps to 1; passed: 1, 2 |
| 12 | 10, 2 | 3 | 3, 2 | 11 wraps to 3; then the game ends: `prompt_limit` |

### Count and limit

| # | Start | Action | Expected |
|---|---|---|---|
| 26 | count 11, marker 4, used 4:1 | roll 3, 2; look before answering | prompt 5, entry 1 is shown; the count is 11; the state is `answering` |
| 27 | the same | finish the prompt entry | the count is 12; `game_over`, `prompt_limit`; rolling gives `game_over` |
| 28 | count 10 | finish a prompt entry | the count is 11; `ready_to_roll` |
| 29 | a pack with a limit of 2 | finish two prompt entries | the game ends after the second |
| 30 | count 0, marker 1, used 1:1, 2:1 | roll 2, 1 and finish prompt 3 | the count is 1: passing prompt 2 added nothing |
| 31 | count 11; no living Heir; a step that cannot be paid | reach that step | `unpaid_cost`, not `prompt_limit`; the count stays 11 |
| 32 | a pack with one prompt of one entry and a limit of 1 | finish it | `prompt_limit`, not `no_entries_left` |

### States and answers

| # | Start | Action | Expected |
|---|---|---|---|
| 33 | `ready_to_roll` | answer anything | `wrong_state`; nothing changes |
| 34 | `answering` | roll; declare a Character dead of age | `wrong_state` both times; the marker and the generator are unchanged |
| 35 | a new game | declare Marcus dead of age, then roll | he is dead of age; the roll works; the count is still 0 |
| 36 | `pay_cost` open for `check_skill` | answer with a checked Skill; then an unknown id; then a legal Skill | `not_legal`; `unknown_id`; accepted. After each error, a copy of the whole game state from before equals the state now, and the request is the same |
| 37 | `write_entry` open | answer with three spaces | `empty_text`; no history line; the request stands |
| 38 | `choose_trait` open for `kill_character` | answer `none` | `not_legal`: it was not listed |
| 39 | `create_trait` open, type not fixed | answer with a name only | `bad_value`; no trait is added |
| 40 | any prompt entry | carry it out, looking after each answer | exactly one request is open in `answering`, and none in the other states |

### Steps

| # | Start | Steps | Expected |
|---|---|---|---|
| 41 | one unchecked Skill, one Resource, no Tradition | `check_skill`; `check_skill` | the first offers the Skill; the second offers the Resource, because it is judged after the first |
| 42 | two unchecked Skills, one Resource | choice, 2 picks: `check_skill` or `lose_resource`; pick 1, pay, pick 1, pay | both Skills are checked. The second pick is asked only after the first is paid. Picks left: 2, then 1 |
| 43 | one unchecked Skill, nothing else, no living Heir | the same; pick 1, pay | no second pick is asked: the wizard dies, `unpaid_cost`, step kind `choice`. The Skill stays checked |
| 44 | one Experiment, nothing lost, one active Project | optional `regain_entry` | skipped with no request |
| 45 | one Skill unchecked | optional `check_skill`; answer `no` | skipped; the Skill stays unchecked |
| 46 | the same | optional `check_skill`; answer `yes` | `pay_cost` opens, with no way to decline |
| 47 | no Tradition | `lose_tradition` | skipped and reported; the next request is the closing entry's `choose_entry_kind` |
| 48 | no friendly Mundane Character is living | `create_character` friendly Mundane if none fits; `create_entry` Encounter | `create_character`, then `write_entry`. With Dana living, only `write_entry` |
| 49 | five slots used, no Project, Archive full | `create_entry` Experiment | `write_entry`, `give_up_container` with `no_room`, `save_entry`, `drop_archived`, `place_entry` offering only `new` |

### Conditions

| # | Start | Steps | Expected |
|---|---|---|---|
| 50 | a Project with two Experiments | `create_entry` Experiment in it; condition, a Project was completed: `gain_resource` | the condition is true; one Resource is asked for |
| 51 | the same, and another empty Project | the same, but the Experiment goes in the empty one | false; the step is reported as skipped |
| 52 | a Project completed in an earlier visit | `create_entry` that completes nothing; the same condition | false |
| 53 | two Projects with two Experiments each, two archived Experiments | `move_entry` up to 2, completing both; the same condition | true, and one Resource is asked for, not two |
| 54 | Wren living | `kill_character` Wren; condition, a Magical Character was killed: `gain_resource` | true |
| 55 | Marcus living | the same with Marcus | false |
| 56 | nobody living | `kill_character`; create "Ash", Magical; the same condition | true: Ash is created and killed |
| 57 | 2 Relationships, 1 Experiment | condition, more Relationships than Experiments: `lose_container` Relationship | true; `give_up_container` opens, without `no_room` |
| 58 | 2 Relationships, 2 Experiments | the same | false: equal is not more |
| 59 | 2 Relationships, 1 active and 1 lost Experiment, a free slot | `regain_entry` Experiment; the same condition | false: it is judged after the Experiment is regained |

### The entry every prompt produces

| # | Start | Steps | Expected |
|---|---|---|---|
| 60 | any | `gain_resource` only (prompt 2) | then `choose_entry_kind`, `write_entry`, `place_entry` with step kind `closing_entry`; one history line |
| 61 | any | `create_entry` Encounter; `gain_resource` | no closing entry |
| 62 | a checked Skill | choice of `create_entry` Experiment or `uncheck` (4a); pick `uncheck` | a closing entry is asked for last |
| 63 | the same | the same; pick `create_entry` | no closing entry |
| 64 | any | a false condition that holds the only `create_entry` | a closing entry is asked for |
| 65 | an Experiment and two Projects | `move_entry` Experiment | a closing entry is asked for: moving is not creating |
| 66 | a Project with two Experiments, a checked Magical Skill | no steps; closing Experiment in that Project | the Project is completed and `uncheck_after_completion` is asked; then the count goes up |

### The end

| # | Start | Action | Expected |
|---|---|---|---|
| 67 | count 3; one unchecked Skill, no Resource, no Tradition, no living Heir; steps `create_entry`, `check_skill`, `lose_resource`, `gain_skill` | write and place the entry, check the Skill | the third step kills: `game_over`, `unpaid_cost`, `lose_resource`. No `gain_skill` request and no closing entry. The Skill stays checked, the new entry is in the history and the record, and the count is 3 |
| 68 | one Relationship with three Encounters, four Projects; a prompt entry with `create_entry` Encounter, `gain_skill` | write it; give up the Relationship; save none | `last_relationship_lost`. No `place_entry` or `gain_skill` request. The sentence is in the history, and its entry is `pending` |
| 69 | case 25, at the end | read the summary | `prompt_limit`; count 12; 12 history lines, turns 1 to 12, with the prompts and entries of case 25; the record includes the ready-made wizard's four entries, which are not in the history |
| 70 | any game that is over | alter the summary, then read it again | the second reading is unaltered |
| 71 | an entry written on turn 1 and lost on turn 2 | finish the game | its line is still in the history at turn 1; its state in the record is `lost` |

### Another game

| # | Start | Action | Expected |
|---|---|---|---|
| 72 | the game after case 67 | make a new game from the same pack and wizard; compare with a game made from a fresh load of the pack | equal in every part: marker 1, count 0, nothing used, no history, no request, `ready_to_roll`, and the ready-made wizard's record |
| 73 | the same | make a new game from the same pack and wizard, roll 5, 5 | prompt 1, entry 1, whatever was used before |
| 74 | two games with the same seed, the second made after the first ended | the same answers to both | the same rolls, ids, history and final record |

### A created wizard

"Ines" is the created wizard at the end of `wizard-creation.md`, section 12, with her
four starting lines. These are cases 71 to 76 of that spec.

| # | Start | Action | Expected |
|---|---|---|---|
| 75 | a game with Ines | gain a Skill; a Character; write an Encounter in a new Relationship | `skill_4`; `character_5`; `encounter_3` in `relationship_3` |
| 76 | a game with Ines, and one with the ready-made wizard | roll both with seed 1 | the same dice: creation drew nothing |
| 77 | a game with Ines, before the first roll | read the history | the four starting lines, with 0 for `turn`, `prompt` and `entry`, and 1 for `wizard`, each an int |
| 78 | a game with Ines, on a pack with a limit of 2 and two prompt entries without steps | answer both | the game ends after the second, not sooner; the count is 2; the summary holds 6 lines: four with turn 0, then turns 1 and 2 |
| 79 | case 78, but `encounter_1` is lost in play | read the summary | its line is still first |
| 80 | the ready-made wizard, on the same pack as case 78 | the same | 2 lines, turns 1 and 2; none of its own entries |

### Saving and opening

Cases 1 to 28 of `save-and-resume.md`, section 12, test these rules too: a game saved
and opened at every kind of request, between two actions, and after every action of
a whole game.

### Succession

What happens at a death with a living Heir, the step `die`, and the two endings that
come with them are tested by the cases of `succession.md`, section 13.

## 14. Where each rule is covered

| `hub/decisions.md`, Movement | Section | Cases |
|---|---|---|
| d10 minus d6; forward, back, 0 stays | 3, 4 | 1 to 4, 21, 25 |
| the marker starts on 1; the first roll comes before any prompt | 4 | 1, 2, 5 |
| below prompt 1 stops at prompt 1 | 4 | 5, 6, 15 |
| each return uses the next entry; with none left, move forward to a prompt that has one | 4, 5 | 3, 4, 10 to 16 |

| Stage 1 acceptance in `hub/roadmap.md` | Cases |
|---|---|
| a fixed seed moves as expected; stop at 1; next entry; pass forward | 1 to 16, 21, 25 |
| past the last prompt carries on from 1; ends after 12 with a summary; both are pack settings | 7 to 9, 12, 20, 25 to 29, 69 |
| every entry of prompts 1 to 8 can be resolved headless | 8, 9, 10 |
| everything written, in order, at the end; start another | 69 to 74 |

## 15. Open questions

Each has a default, used above, so building can go on.

1. **When does a prompt entry count as used?** Default: when it is shown.
2. **When does the count go up?** Default: when the prompt entry is finished, so the twelfth is answered in full.
3. **No prompt has an entry left.** Default: the game ends with a summary. It cannot happen in Stage 1, where 22 prompt entries outlast a limit of 12.
4. **A pack that does not wrap.** Default: a move past the last prompt stops there, and if nothing is left ahead the game ends. Stage 1 does not use this; the endings in Stage 4 may settle it.
5. **Picking the same option twice.** Prompt 7 says "Pick two: Check a skill, or lose a Resource". Default: allowed. If it were not, the prompt would just mean "do both".
6. **What "if this completes a Project" looks at.** Default: every step so far in the same visit. In prompts 1 to 8 this is the same as the step just before. A succession does not count.
7. **Does a moved or regained entry count as the prompt's entry?** Default: no. The player writes a new sentence.
8. **When a Character can be declared dead of age.** Default: only between prompts, so it cannot change a question that is open.
9. **Is the history only entries?** Default: yes, the sentences written in play and the starting entries of a created wizard. The names the player gave to traits, Projects and Relationships are in the final record.
10. **Another game before the end.** Default: not from inside a game. Another game can be started from the start screen, which sets the old one aside.
11. **Undo.** Default: none. An accepted answer stands. Closing the program and opening it again undoes nothing.
