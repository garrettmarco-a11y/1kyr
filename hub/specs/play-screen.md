# Spec: the play screen

Stages 1 to 3. Covers everything the player sees: the start screen, the creation
screens, and the screen of play with rolling, a prompt's steps, writing, succession,
the record sheet and the end. Interface code goes in `scripts/ui/`. `hub/decisions.md`
wins over this file.

Sections 1 to 11 describe the screen of play. Sections 16 to 22 add Stage 2: how the
screens follow each other, the start screen, creation, and saving. Sections 23 to 26 add
Stage 3: the succession, the line of wizards on the sheet and at the end, and the practice
game.

Owned by other specs, and only referred to here:

- `traits-and-costs.md`: traits, legal payments, death by cost.
- `projects-relationships-archive.md`: slots, entries, completion, giving up, the Archive.
- `prompts-and-movement.md`: dice, the marker, visits, the order steps run in, the requests, game end.
- `prompt-pack-format.md`: the files, the fields of each step, the ready-made wizard's data.
- `wizard-creation.md`: the questions of creation, their wording, their answers and errors, "Begin", the created wizard.
- `save-and-resume.md`: the save file, when it is written, what the start screen offers, and the wording of every message about saving.
- `succession.md`: what happens when a wizard dies, the questions of a succession and their wording, the step `die`, the line of wizards, the number of slots.
- `practice-pack.md`: the practice pack, its launch option, its save folder, and how it is told from the real game.

An **entry** is an Experiment or an Encounter. A **prompt entry** is the first,
second or third part of a prompt.

From `succession.md`: a **succession** is everything from a death with a living Heir to
the next ordinary action, and the **line** is all the wizards of one game. A game **has
succession data** if the rules say so (`succession.md`, 8.2). One begun before Stage 3,
or with a pack without `succession.json`, has none, and any death ends it. Such a game
looks as it did before Stage 3.

## 1. The screen shows, the rules decide

- The screen reads the state, the open request and the record from the rules, shows them, and sends back the player's answer. After every accepted action the state is saved (`save-and-resume.md`, section 5), and then the screen reads them all again and shows them. It never changes the record itself.
- It offers exactly the options in the request, in the request's order. It never adds, removes, greys out or picks one, even when there is only one.
- It does not check an answer first. Names, texts and missing types are sent as they are, and the rules' error is shown (section 7.4).
- It draws nothing at random. It makes one `RandomNumberGenerator` when the program starts, calls `randomize()` on it, and passes it to the rules. It is made once and serves every game of that run; "Continue" sets its seed and state from the save.
- Ids are never shown. Everything is shown by its display name.
- Names and entries typed by the player are shown as plain text: `[b]` appears as `[b]`.
- Wording in quotation marks below is what the screen says. Names, numbers and texts in the examples are filled in from the record.

What the screen reads:

| From | What |
|---|---|
| `prompts-and-movement.md` | the state (7.1), the roll result (4), the open request (10), the count (6), the summary (11.3) |
| the result of the last action | for each step finished since then, in order: its position, its kind, and `done` or `skipped`; and the traits, containers and entries changed |
| the record | every trait, container and entry in every state, the Archive, and `slots`: how many slots the line has |
| `succession.md`, 8.2 | the line of wizards; whether this game has succession data; the succession that is going on (section 21) |
| the rules, in `ready_to_roll` | which Characters can be declared dead of age |
| the pack of this game, from its save | its name, prompt texts, step lists, the prompt limit, whether it wraps, the questions of creation |
| the wizard the game started with, ready-made or created | the name, if there is one; the concept; the Characters' `description` |
| the game's own limits (`save-and-resume.md`, 2.3), not `balance.gd` | limits it displays, such as the longest name. How many slots there are now comes from the record; only the number the line began with is a limit |
| the save | the last roll, the events since it, and those of the last action (`save-and-resume.md`, 2.8), after "Continue" |
| the creation rules (`wizard-creation.md`, section 11) | the open question, the list of questions, the draft, the wizard so far |

## 2. Layout

### 2.1 Window

| | Value |
|---|---|
| Size at launch | 1280 x 720 |
| Smallest size | 1024 x 600; the window cannot be made smaller |
| Resizing | allowed, and maximising too. Text keeps its size; the areas grow |
| Text size | 16 px; headings 20 px. Nothing is smaller than 14 px |

These are measures of the screen, not limits of the rules, so they are named
constants in `scripts/ui/` or project settings, not in `balance.gd`.

Only plain Godot controls and the default theme are used, with changes to size,
spacing and colour. There are no pictures, animations or sounds.

### 2.2 Areas

```
+--------------------------------------------------------------------------+
| Thousand Year Ritual                  Prompt 5     Answered: 1 of 12     |  top bar
+------------------------------------+-------------------------------------+
| d10: 10   d6: 5                    | RECORD SHEET                      ^ |
| Move: +5, forward from prompt 8.   | A competent city professional...  | |
| That is past the last prompt, so...|                                   | |
| You land on prompt 5, first entry. |                                   | |  roll area
+------------------------------------+ Projects and Relationships        | |
| PROMPT 5, FIRST ENTRY            ^ | 4 of 5 slots used                 | |
| An opportunity presents itself...| |   Relationship: Family (1 of 3)   | |
|                                  | |     Dana finds chalk on my...     | |
| 1. Done     Create a Magical...  | |   ...                             | |
| 2. Now      Pick 1: ...          | |   Free slot                       | |
| 3. Waiting  Write an Encounter   | |                                   | |
| 4. Waiting  Gain a Magical...    v | Skills                            | |  prompt area
+------------------------------------+   [ ] Read the Room - Mundane     | |
| Orla Finch is created.             |   [ ] Draw a Warding Circle -     | |
| Pick 1.                          ^ |       Magical                     | |
| [ Check a Skill                ] | | Resources ...                     | |
| [ Lose a Resource              ] | | Traditions ...                    | |
|                                  v | Characters ...                    v |  request area
+------------------------------------+-------------------------------------+
```

- The left column and the record sheet each take half of the width.
- **Top bar:** the pack's name, the marker's prompt number, and "Answered: 1 of 12" (the count and the pack's limit; "Answered: 1" if there is no limit).
- **Roll area:** as tall as its text. Never scrolls. During a succession `SuccessionArea` stands in its place (23.1).
- **Prompt area** and **request area** share the rest of the left column, 45 to 55; during a succession 20 to 80 (23.1). Each scrolls by itself when its content is too tall.
- **Record sheet:** scrolls by itself. The page as a whole never scrolls, and nothing scrolls sideways: long lines wrap, and a long word without spaces is broken.
- So the prompt, its steps, the request and the sheet are all on the screen at once, at every size.
- When a new request opens, except in a succession (23.2), the prompt area scrolls to show the step marked "Now", and the request area scrolls to its top. The record sheet stays where the player left it.

## 3. The start

The program opens on the start screen (section 17), and this screen follows. A new
game begins here in `ready_to_roll`, with the ready-made wizard or, after "Begin",
with the created one.

| Area | Shows |
|---|---|
| Roll area | "No roll yet. You start on prompt 1." |
| Prompt area | heading "Your wizard"; a created wizard's name, on a line of its own; the wizard's concept; "Your Characters, Skills, Resources and first entries are on the record sheet. Roll to find your first prompt." |
| Request area | the button "Roll", with the focus; "Someone has died of age" (section 5.3); the line "The game saves by itself after every answer and roll. You can close the window at any time." It is left out while a save has failed (section 19) |
| Record sheet | the whole wizard |

A concept can have 1,500 characters and line breaks. It is shown whole, and the prompt
area scrolls.

**If the pack does not load,** no new game starts. On the start screen, in place of
the two ways to start another game, there is the heading "The prompt pack has mistakes"
and every error, one to a line, in the form and order given in `prompt-pack-format.md`.
The list scrolls. "Continue" stays if there is a saved game that opens, because that
has its own pack (section 17.2). The player corrects the file and launches again.

## 4. The roll

Pressing "Roll" rolls once. The result appears at once and stays in the roll area
until the next roll. It is these lines, in this order:

| # | Line | Shown |
|---|---|---|
| 1 | "d10: 7   d6: 4" | always |
| 2 | "Move: +3, forward from prompt 1." / "Move: -3, back from prompt 4." / "Move: 0, staying on prompt 5." | always, one of them |
| 3 | "That is below prompt 1, so you stop at prompt 1." | the result says it was stopped at the first prompt |
| 4 | "That is past the last prompt, so you carry on from prompt 1." With a pack that does not wrap: "That is past the last prompt, so you stop there." | the result says it went past the last |
| 5 | "Prompt 2 has no entries left, so you move on." / "Prompts 7, 8 and 1 have no entries left, so you move on." | any prompts were passed; all are named, in the order passed |
| 6 | "You land on prompt 3, first entry." | always |

- The words are "first", "second" and "third"; from the fourth on, "entry 4".
- Lines 3 to 5 can appear together, for example stopped at prompt 1 and then passed it.
- If the roll finds no prompt entry at all, the game is over and the end is shown (section 9).
- If the roll leads to a prompt entry in which the wizard dies at once and is succeeded, the lines are shown when the succession is over (23.7).

"Roll" is there only in `ready_to_roll`. While a request is open there is no
"Roll" button at all.

## 5. The prompt area

### 5.1 Content

After a roll: the heading "Prompt 5, first entry", the prompt entry's text, whole
and unchanged, and its steps as a numbered list in the order written.

It stays after the last step is finished, so that the player can still read it
beside the "Roll" button. The next roll replaces it.

### 5.2 Steps

Each row is a number, a mark, and what the step says. The mark is always a word:

| Mark | When |
|---|---|
| "Done" | the rules reported it `done` |
| "Now" | the open request comes from this step (the request's `step`). The row also has a border |
| "Waiting" | not reached yet |
| "Skipped" | the rules reported it `skipped`. The reason follows |
| "Not paid: the wizard died" | the rules reported it `died`: an unpaid cost has killed a wizard who was succeeded. It reads so from the death on, also while the succession asks its questions with this step's number |
| "Not carried out" | a step after one that reads "Not paid: the wizard died" |

What a step says is made from its kind and fields, never from the prompt's text.
Words in brackets appear only if the step has that field:

| Step kind | Reads |
|---|---|
| `check_skill` | "Check a [Magical] Skill" |
| `uncheck` | "Uncheck a [Magical] Skill", "... Tradition" or "... Skill or Tradition" |
| `gain_skill`, `gain_resource` | "Gain a [Magical] Skill", "Gain a [Magical] Resource" |
| `lose_skill`, `lose_resource` | "Lose a [Magical] Skill", "Lose a [Magical] [stationary] Resource" |
| `gain_tradition`, `lose_tradition` | "Gain a Tradition", "Lose a Tradition" |
| `create_character` | "Create a [friendly] [Mundane] Character"; with `if_none_fits`, then ", if you have none" |
| `kill_character` | "Kill a [friendly] [Mundane] Character" |
| `create_entry` | "Write an Experiment", "Write an Encounter" or "Write an Experiment or an Encounter" |
| `lose_entry` | "Lose an Experiment", "Lose an Encounter" or "Lose an Experiment or an Encounter" |
| `move_entry` | "Move an Experiment", or "Move up to 2 Experiments"; from one place only, then "from the Archive" or "between your Projects" |
| `regain_entry` | "Regain a lost Experiment" |
| `lose_container` | "Give up a Project", "Give up a Relationship" or "Give up a Project or Relationship" |
| `choice` | "Pick 1:", then each option on an indented line. An option of several steps is joined with ", then " |
| `optional` | "You may:", then its steps, indented |
| `condition` | "If a Project was completed:", "If a Magical Character was killed:" or "If you have more Relationships than Experiments:", then its steps, indented |
| `die` | "You die" |

- Only the numbered rows have marks. Indented lines have none, because requests and reports name the outer step.
- When a step inside a row is skipped but the row itself is done, the row reads "Done" and the reason is added at its end: "Part skipped: you have no Experiment to lose."
- A `create_character` that finished without a request, because somebody fits, reads "Done. You already have one."
- A **closing entry** gets a row of its own at the end, "Write about this prompt", marked "Now" when its first request opens. It is not shown earlier, because the rules decide only then whether it is needed.
- A step `die`, or the step that holds it, is "Now" while its succession asks, and "Done" when the rules report it so.

Reasons for a skip:

| Skipped | Reason shown |
|---|---|
| `condition` | "no Project was completed on this visit", "no Magical Character was killed on this visit" or "you do not have more Relationships than Experiments" |
| the same, if a succession came before it in this visit | "not counting the succession, no Project was completed on this visit" or "not counting the succession, you do not have more Relationships than Experiments". The reason about a Magical Character stays as above |
| `optional`, and the player answered "no" | "you chose not to" |
| `optional`, without having been asked | "it cannot be done now" |
| `choice` | "none of these can be done now" |
| `uncheck` | "nothing that fits is checked" |
| `lose_tradition` | "you have no Tradition to lose" |
| `lose_resource` | "you have no stationary Resource" |
| `lose_entry` | "you have no Experiment to lose" (or Encounter, or entry) |
| `move_entry` | "no Experiment has anywhere to go"; if the player answered `none`, "you chose not to" |
| `regain_entry` | "you have no lost Experiment, or no room for one" |
| `lose_container` | "you have no Relationship to give up" (or Project, or either) |
| anything else | "it cannot be done now" |

The screen only words the reason. That the step was skipped comes from the rules. A
succession came before it if a `wizard` event with `took_over` stands earlier among the
events since the last roll.

After "Continue" the roll area, the prompt entry, the marks and the reasons are made
from the saved data and look as before (section 19.3).

### 5.3 Someone has died of age

In `ready_to_roll`, if the rules say that anyone can be declared dead of age, the
button "Someone has died of age" is under "Roll". It opens the list "Who has died
of age?" in the request area, with a button for each Character the rules name and
"Nobody". Picking one declares it; "Nobody" or Esc goes back. Either way "Roll" is
shown again.

## 6. The request area

From top to bottom:

1. **What just happened:** one line for each change made by the last answer, for example "A Modest Savings Account is lost." (6.1). At the first question of a succession the pack's text follows (23.4).
2. **The question,** as a heading.
3. **The answer controls** (section 7).
4. **The error line,** empty unless the last answer was refused (7.4).

Pressing an option's button is the answer. There is no separate confirm button,
except as section 8 says. An accepted answer cannot be taken back.

### 6.1 What just happened

| Change | Line |
|---|---|
| a trait is checked, unchecked, gained or lost | "Read the Room is checked.", "... is unchecked.", "... is gained.", "... is lost." |
| a Character is created or dies | "Orla Finch is created.", "Dana is dead." |
| an entry is placed, moved or regained | "Your Encounter is in The Office." |
| an entry is lost, or saved | "An Experiment is lost.", "An entry is saved to the Archive." |
| a container is given up | "Family is given up." |
| a Project is completed | "Prove It Was Real is complete. Its slot is free." |
| a step is skipped | "Skipped: Lose a Tradition." |
| anything in a succession | the lines of `succession.md`, 10.2, by the table in 23.6 |

They are listed in the order they happened and replaced after the next accepted
answer. After the last step they stay above the "Roll" button. After "Continue" they
are made from the saved events and are there again.

The line about a failed save is not in this area. It has a place of its own above both
columns, so that it is seen in creation, in play and at the end (section 19.1).

## 7. Requests

### 7.1 Step kinds and how the player carries them out

| Step kind | Requests the player answers |
|---|---|
| `check_skill`, `lose_resource`, `lose_skill` | `pay_cost` |
| `uncheck`, `lose_tradition` | `choose_trait` |
| `kill_character` | `choose_trait`; or `create_character` when nobody fits |
| `gain_skill`, `gain_resource`, `gain_tradition` | `create_trait` |
| `create_character` | `create_character`, or none if somebody fits already |
| `create_entry`, and the closing entry | `choose_entry_kind` if it is open, `write_entry`, the giving-up requests if there is no room, `place_entry` |
| `lose_entry` | `choose_entry` |
| `move_entry`, `regain_entry` | `choose_entry`, `place_entry` |
| `lose_container` | `give_up_container`, `save_entry`, `drop_archived` |
| `choice` | `choose_option`, then those of the picked steps |
| `optional` | `accept_optional`, then those of its steps if accepted |
| `condition` | none of its own; those of its steps if it is true |
| `die`; also a cost that cannot be paid, with a living Heir | those of a succession (23.4) |
| after a completed Project | `uncheck_after_completion` |

### 7.2 Picking requests

Every option is a full-width button whose text wraps. A trait's button reads as its
line on the record sheet does (section 10.2), after what will happen to it.

| Request | Question | Options |
|---|---|---|
| `choose_option` | "Pick 1." or "Pick 2.", from the picks left; after the first pick, "Pick 1 more." | one for each listed option, worded as in 5.2 |
| `accept_optional` | "You may do this:", then the steps inside it, worded as in 5.2 | "Yes", "No, skip it" |
| `pay_cost` | "Check a Skill", "Lose a Resource" or "Lose a Skill", from `step_kind` | see 7.2.1 |
| `choose_trait` | "Uncheck which?", "Lose which Tradition?" or "Who is killed?" | "Uncheck: Draw a Warding Circle (Magical, checked)"; "Lose: ..."; "Kill: Dana (Mundane, friendly)" |
| `uncheck_after_completion` | "Prove It Was Real is complete. You may uncheck one Magical Skill or Tradition." | "Uncheck: ..." for each; "Uncheck nothing" |
| `choose_entry_kind` | "What will you write?" | "An Experiment: magical work, kept in a Project"; "An Encounter: mundane life, kept in a Relationship" |
| `choose_entry` | "Lose which Experiment?", "Move which Experiment?" (then "2 moves left.") or "Regain which Experiment?" | the entry's whole text, then where it is: "in Prove It Was Real", "in the Archive" or "lost". `none` is "Stop moving" |
| `give_up_container` | "Give up which?" With `no_room`: "There is no room for this. Give up one Project or Relationship first.", then the sentence waiting to be placed | "Give up the Relationship Family", then the text of each of its entries, or "empty". With `ends_game`, the first line ends "- THIS ENDS THE GAME" |
| `save_entry` | "Family is being given up. Save one entry to the Archive?" | each entry's text; "Save nothing" |
| `drop_archived` | "The Archive is full. Which entry makes room for this one?", then the entry to be saved | each archived entry's text; "Keep the Archive as it is, and save nothing" |
| `keep_project`, only in a succession | "Keep which Project? The others are lost, and nothing goes to the Archive." With only one: "You keep your only Project." | "Keep Prove It Was Real (2 of 3)", then the text of each of its entries, or "empty" |

Requests with the `step_kind` `succession` have the wording of `succession.md`, 10.3. It
differs from the table above for `give_up_container` and `choose_trait`, and is the same
for `uncheck_after_completion`, `save_entry` and `drop_archived` (23.4).

- The wording says Encounter in place of Experiment where that is the kind, and "entry" where a step names neither.
- `choose_option` lists only the options in the request. The full list is still in the prompt area. To word an option, the screen looks up its number in the `choice` in the pack. If the step holds more than one `choice`, it uses the step kinds in the request instead, without filters.
- While something is being given up, the sheet still shows it as it was, because nothing changes until the last question is answered (`projects-relationships-archive.md`, section 6).

#### 7.2.1 Paying a cost

Options are in up to two groups, split by the request's `substitute`:

1. Those that are not substitutes, under the question itself: "Check: Read the Room (Mundane)", "Lose: A Rented Apartment (Mundane, stationary)".
2. Substitutes, under the line "Or pay with one of these instead:": "Check: Patient Book-Magic (Tradition, Magical)".

If the first group is empty, the second line reads "You have nothing left of the kind
asked for. Pay with one of these instead:". In the second group each button also says
Skill, Resource or Tradition. "Check" or "Lose" comes from the option's `action`. So a
Tradition is always shown as an alternative, and what it costs is always plain. The
order inside each group is the request's.

If nothing can pay there is no request. With a living Heir the succession begins (section
23); without one, or without succession data, the game is over (section 9).

### 7.3 Typing requests

Each is a small form, sent with one button.

| Request | Question | Form | Button |
|---|---|---|---|
| `create_trait` | "Name your new Skill" / "Resource" / "Tradition" | name; type; for a Resource, the tick box "Stationary: it cannot be moved" | "Gain this Skill" / "Resource" / "Tradition" |
| `create_character` | "Who are they?" With `to_be_killed`: "Nobody fits. Create the Character who dies." | name; type; disposition; if `may_be_heir`, the tick box "Make them the Heir (Magical Characters only)", and under it `HeirNote`: "Wren is the Heir now." or, with no living Heir, "You have no Heir. If you die without one, the line ends." In a game without succession data the second is not shown | "Create this Character", or "Create them, and they die" |
| `write_entry` | "Write one sentence: an Experiment" or "... an Encounter" | the writing box (7.3.1) | "Keep this sentence" |
| `place_entry` | "Which Project does this go in?" or "Which Relationship ...", then the entry's text | a button for each container listed, "Family (1 of 3)"; if `new` is listed, a name box after them with the button "Start a new Project" or "Start a new Relationship" | the buttons themselves |

- **Type** is two radio buttons, "Mundane" and "Magical"; **disposition** is three, "Friendly", "Neutral" and "Hostile". None is chosen to begin with. If the step fixes one, it is shown as text and cannot be changed. A Tradition has no type choice.
- Tick boxes start empty.
- The boxes are empty to begin with, with a label beside them and no example text in them.
- In a succession `create_trait` and `write_entry` have the questions of `succession.md`, 10.3, with the number and the pack's text, over the same forms (23.4).

#### 7.3.1 The writing box

- Four lines high; it scrolls inside when there is more.
- Under it: "One sentence is enough." and a count, "62 of 500 characters", from the game's own limits. It counts as the rules do, without white space at the ends.
- **One sentence is asked for, never enforced.** Several sentences or lines are accepted.
- The app never writes, suggests, completes or corrects text. No spelling marks, no random ideas, no example sentence.
- **Empty text,** or only white space, is refused by the rules. The error reads "Write something first."
- **Long text** can be typed and pasted without being cut. Over the limit the count reads "512 of 500 characters: 12 too many". Sending it is refused, and the text stays in the box, whole, to be shortened.

### 7.4 A refused answer

The rules change nothing and the same request stays open. The screen keeps
everything typed, ticked and chosen, keeps the focus, and shows one line:

| Error | Line |
|---|---|
| `empty_text` | "Write something first." |
| `text_too_long` | "That is too long. The limit is 500 characters." |
| `empty_name` | "Give it a name first." |
| `name_too_long` | "That name is too long. The limit is 80 characters." |
| `bad_value` in `create_trait` | "Choose Mundane or Magical." |
| `bad_value` in `create_character` | "Choose a type and a disposition. Only a Magical Character can be the Heir." |
| any other | "That cannot be done now." The controls are built again from the open request |

The line begins with "Not accepted:" and goes away with the next accepted answer. The
last row cannot happen in ordinary use.

## 8. Choices that need confirming

**Only one kind: a `give_up_container` option marked `ends_game`.** Pressing it sends
nothing yet. The request area shows instead:

> **This ends the game.**
> Family is your last Relationship. Without one, your wizard loses touch with
> reality and the line ends, even with an Heir.
>
> [ Go back ]   [ Give it up and end the game ]

- The focus is on "Go back". Esc does the same: the list is shown again, and the rules have been told nothing.
- "Give it up and end the game" sends the answer. The question about saving an entry still follows if the rules ask it, and then the end.
- If every option listed is marked, going back leads only to the same list. That is right: the step cannot be declined.
- In a succession no option is marked, so nothing there needs confirming.

Nothing else asks for confirmation: not paying, losing, killing (even the Heir),
declining, saving nothing, rolling, declaring a death of age, or closing the window,
because everything accepted is saved. Putting a saved game aside is confirmed on the
start screen (17.3), and leaving an ending that could not be saved is confirmed too
(19.4). The screen does not foresee a death by cost. It cannot be
picked, and the rules report it only when a cost cannot be paid.

## 9. The end

When the state becomes `game_over` the end is shown at once. The top bar and the
record sheet keep their places. The left column holds, from the top:

1. The heading "The game is over".
2. The cause, from the summary:

   | Reason | Text |
   |---|---|
   | `unpaid_cost` | "Prompt 3, third entry asked for a cost: lose a Resource. Wren had nothing left that could pay it, and died. There was no living Heir, so the line ends." For a choice, its costs are joined with "or" |
   | the same, without succession data | "Prompt 3, third entry asked for a cost: lose a Resource. You had nothing left that could pay it, so your wizard died." |
   | `prompt_death` | "Prompt 3, third entry said that you die, and Wren died. There was no living Heir, so the line ends." Without succession data the last sentence is left out |
   | `no_slot_to_lose` | "The first wizard died on prompt 5, second entry, and Wren took over. The line had 2 slots and had to lose one. It cannot go on with fewer than 2, so it ends here." |
   | `last_relationship_lost` | "On prompt 3, second entry you gave up your last Relationship. Your wizard lost touch with reality." |
   | `prompt_limit` | "You have answered all 12 prompts of this game." |
   | `no_entries_left` | "No prompt has an entry left for you." |

3. "Prompts answered: 7 of 12".
4. The heading "What you wrote", and every line of the summary's history, oldest first, each as "Prompt 8, first entry - Encounter" and the whole text under it. A line whose prompt is 0 was written in creation and is headed "Before the first prompt - Encounter", or "- Experiment". In a game with succession data the lines are grouped by the wizard who lived them (25.2). This list scrolls; everything else in the column stays in view.
5. The button "Start over".

- Sentences whose entry was later lost, dropped or never placed are in the list like the others.
- With no history, the list reads "The game ended before you wrote anything."
- The record sheet shows the final record from the summary, headed "The record at the end".
- The ready-made wizard's first entries are on the sheet and not in the list, since the player did not write them. A created wizard's starting entries are in the list, before all others.
- The focus is on the list, not on "Start over", so that a stray key press does not throw the text away.

**Start over** goes to the start screen. It writes nothing and asks nothing, unless the
end of the game could not be saved (19.4). The finished game is still the saved game, so
"Continue" is first there and leads back to this ending. The next game is started from
the start screen, with the pack and the numbers as they are on disk by then and the
same generator, not seeded again. Nothing from the last game is left in the roll area,
the prompt area, the forms or the sheet, and both columns are scrolled to the top.

## 10. The record sheet

It is always shown, in every state, and is for reading only: nothing on it can be
pressed.

### 10.1 Sections, in order

| Section | Shows |
|---|---|
| Name | the name of the wizard now playing, or at the end of the last one. The section is there only if they have one |
| Concept | the concept of the first wizard. Once there is a second, the heading is "Concept of the first wizard" |
| Projects and Relationships | "4 of 5 slots used", with the slots the line has now; once a slot is lost, then "The line began with 5."; each active container in the order made; then "Free slot" once for each slot not used |
| Skills, Resources, Traditions, Characters | one section each: every trait there has ever been, but no Character who became the wizard. Under the Characters the line on the Heir (24.2) |
| The line of wizards | every wizard, in order (24.1). Like the line on the Heir, only in a game with succession data |
| Archive | "2 of 4 entries"; each entry, oldest first, with its kind |
| Completed Projects | each with its three Experiments |
| Given up and lost | the names of lost containers, with their kind; then every lost entry, with its kind and the container it was last in |

- A container reads "Relationship: Family (1 of 3)" with its entries, whole, indented under it. With none, "empty". A Relationship with three entries reads "(3 of 3, full)".
- An empty section stays, with "None". Only "Name" is left out, and in a game without succession data "The line of wizards".
- During a succession more containers can be active than the line has slots. The line then reads, for example, "6 of 5 slots used", and there is no "Free slot".
- In the trait sections, those held or living come first, in the order gained, then the lost or dead.
- An entry not yet placed is shown in the request area, not on the sheet. If the game ended before it was placed, it is in "Given up and lost" as "never placed".

### 10.2 Telling things apart

Everything is said in words. Colour may be added but is never the only sign.

| Property | Sign |
|---|---|
| Mundane, Magical | the word, on every trait except a Tradition on its own section's line, where all are Magical and the heading says so: "Traditions (all Magical)" |
| can be checked | a box before the name: `[ ]` or `[x]`. Skills and Traditions only |
| checked | `[x]` and the word "checked" |
| lost | the word "LOST" before the name; no box |
| dead | "DEAD" before the name, and "killed" or "of age" after |
| stationary | the word "stationary" |
| disposition | the word "friendly", "neutral" or "hostile" |
| the Heir | the word "Heir" |
| linked trait of a Tradition | "linked to A Water-Stained Grimoire"; also a Character who became the wizard, by name |
| Project, Relationship | the word before the name |
| Experiment, Encounter | the word, in the Archive and among lost entries |

Examples:

```
[ ] Read the Room - Mundane
[x] Draw a Warding Circle - Magical, checked
LOST Work Through the Night - Mundane, checked
A Rented Apartment - Mundane, stationary
[ ] Patient Book-Magic - linked to A Water-Stained Grimoire
Wren, a bookseller's apprentice - Magical, friendly, Heir
DEAD Dana, a sister - Mundane, friendly, killed
```

- Checked, lost and dead things keep the normal text size, are not struck through, and have a contrast of at least 4.5 to 1 with the background, like all other text.
- A Character's `description` from the pack follows the name. One made in play has none.

## 11. Keyboard

Everything can be done without a mouse.

| Key | Does |
|---|---|
| Tab, Shift+Tab | next and previous control: the request area from top to bottom, then the prompt area, then the record sheet, then round again |
| Up, Down | between option buttons; between radio buttons |
| Enter or Space | presses the button with the focus, ticks a box, chooses a radio button |
| Enter in a name box | the same as the form's button; in "Start a new Project", that button |
| Enter in the writing box | a new line |
| Ctrl+Enter in the writing box | the same as "Keep this sentence" |
| Tab in the writing box | moves on; it does not type a tab |
| Up, Down, Page Up, Page Down, Home, End | scroll the prompt area, the record sheet or the list at the end, when it has the focus |
| Esc | "Go back" in section 8 and wherever a button of that name is shown (17.3, 17.4, 19.4); "Nobody" in 5.3; otherwise nothing |

- **Rolling:** in `ready_to_roll` "Roll" has the focus, so Enter or Space rolls. There is no single-letter shortcut.
- **A new request** puts the focus on its first control: the first option, or the first box to type in. The exceptions are section 8 and section 9. The new screens of Stage 2 are in 17.5, 18.8 and 19. The questions of a succession are in 23.5.
- **One key press gives at most one answer.** Holding Enter down does not answer the next request too, also when a wizard dies in between.
- The control with the focus has a visible outline.

## 12. One full turn

The Ritual pack and the ready-made wizard, with a generator whose seed is 1. The
first turn is given only as the start:

*Turn 1.* The roll is 8 and 1: prompt 8, first entry. The player creates Ellis Crane
(Mundane, hostile). The closing entry is an Encounter, "Ellis waits by my tram stop
with a flower I have already dreamt about.", placed in The Office.

*Turn 2.* The top bar reads "Prompt 8" and "Answered: 1 of 12". "Roll" has the focus.

**The roll.** The player presses Enter. The roll area reads:

```
d10: 10   d6: 5
Move: +5, forward from prompt 8.
That is past the last prompt, so you carry on from prompt 1.
You land on prompt 5, first entry.
```

The prompt area shows prompt 5's first text and four steps: "Create a Magical
Character", marked "Now"; "Pick 1:" with "Check a Skill" and "Lose a Resource";
"Write an Encounter"; "Gain a Magical Resource". The last three are "Waiting".

| # | The request area | The player | Afterwards |
|---|---|---|---|
| 1 | "Who are they?" Type is fixed: Magical. Name, disposition and the Heir box are open; "Wren is the Heir now." | types "Orla Finch", chooses Neutral, presses "Create this Character" | "Orla Finch is created." She is on the sheet. Step 1 is "Done", step 2 "Now" |
| 2 | "Pick 1." "Check a Skill", "Lose a Resource" | "Check a Skill" | step 2 stays "Now" |
| 3 | "Check a Skill": Read the Room, Work Through the Night, Draw a Warding Circle. "Or pay with one of these instead:" Patient Book-Magic | "Check: Draw a Warding Circle (Magical)" | the sheet shows `[x] Draw a Warding Circle - Magical, checked`. Step 2 is "Done", step 3 "Now" |
| 4 | "Write one sentence: an Encounter" | "Orla shows me the jar over soup; she wants to know who else has asked.", then Ctrl+Enter | step 3 stays "Now" |
| 5 | "Which Relationship does this go in?" Family (1 of 3), The Office (2 of 3), and a name box for a new one | types "The Night Market" in the box and presses Enter | "Your Encounter is in The Night Market." The sheet reads "5 of 5 slots used". Step 3 is "Done", step 4 "Now" |
| 6 | "Name your new Resource". Type is fixed: Magical | "A Jar of Quiet", box not ticked, "Gain this Resource" | "A Jar of Quiet is gained." All four steps are "Done" |

An Encounter was written, so there is no closing entry. The top bar reads "Answered:
2 of 12", the prompt stays readable, and "Roll" has the focus.

**The next roll.** The player presses Enter: 10 and 6, "Move: +4, forward from prompt
5.", past the last prompt, prompt 1, first entry.

## 13. How to test

### 13.1 What the scene must offer to tests

- There is one scene, the project's main scene, for every screen. Started as the program, it uses a generator of its own and, by the launch option, the Ritual pack with the owner's save folder or the practice pack with the practice save folder (`practice-pack.md`, sections 6 and 7).
- Before it enters the tree, a test can give it another pack folder and another generator, and **must give it a save folder or a data folder**. It can also go straight to a new game. All of this is in section 20. A small pack in `user://` can hold any wizard and any steps. A pack of one prompt that wraps makes every roll land on prompt 1.
- After an action the screen is up to date before the call returns, except for sizes, which Godot sets on the next frame.
- These nodes have these names. Those of the Stage 2 screens are in 17.2 to 17.4, 18.3 and 19, and those of Stage 3 in 23.3, 23.4, 24, 25 and 26. The builder chooses the rest:

| Name | Is |
|---|---|
| `TopBar`, `RollArea`, `PromptArea`, `RequestArea`, `RecordSheet` | the areas in 2.2 |
| `RollButton`, `AgeButton`, `StartOverButton` | their buttons |
| `Options` | the holder of the option buttons. Each has the metadata `answer`: the id, number, or word such as `none` that it sends |
| `NameBox`, `WritingBox`, `SendButton`, `ErrorLine` | the form's parts. For `place_entry`, `SendButton` is "Start a new ..." |
| `TypeChoice`, `DispositionChoice`, `StationaryBox`, `HeirBox`, `HeirNote` | the form's other parts. `HeirNote` is the line under `HeirBox` (7.3) |
| `GoBackButton`, `EndGameButton` | the two in section 8 |
| `EndArea`, `HistoryList` | the end |
| `PackErrors` | the list in section 3, on the start screen |
| `PracticeLine`, `UnknownOption` | the line that says this is the practice game (17.2), and the message about an option that is not known (26.2) |

**The runner.** `tests/run_tests.gd` calls the tests inside `_initialize`, when the
root is not yet in the tree, so a scene added there never gets `_ready`. Checked with
Godot 4.8 stable: after one `await process_frame` it does, and focus and key events
work headless too. The order that builds this screen must add that wait before the
first test, and wait for tests that themselves wait. A headless window is only 64 x
64, so size tests set the screen's size themselves.

### 13.2 Headless cases

Tests press buttons, type and send key events. They read the text shown and compare
it with the state of the rules. "Real pack" is `assets/packs/ritual`; "one prompt" is
a made-up pack with one prompt and the steps given, and the ready-made wizard unless
a case says otherwise.

Every case has an empty save folder of its own unless it says otherwise. Cases 1 to 37
begin with `start_with` set to `"ready_made"` (20.2), so that they open on the screen of
play. From case 40 on, a case opens on the start screen unless it says otherwise. Cases
94 to 138 say how they begin at the head of their table.

The two interface acceptance lines of Stage 1 are cases 1 to 9 (**launch**) and 31 to
37 (**end**). Those of Stages 2 and 3 are listed after the last case.

| # | Start | Do | Expected |
|---|---|---|---|
| 1 | real pack | load the main scene | concept, three Characters, three Skills, four Resources, one Tradition and four entries are on the sheet; "4 of 5 slots used"; "Free slot" once; `RollButton` has the focus; no `Options`. The texts of section 3 are shown, "The game saves by itself after every answer and roll. You can close the window at any time." among them, and there is no section "Name" on the sheet |
| 2 | real pack, seed 1 | press `RollButton` | "d10: 8", "d6: 1", "+7", "prompt 8, first entry"; the prompt's text equals the pack's; no `RollButton` |
| 3 | the same | play section 12 | every step as in its table; after it the count shown is 2 and `RollButton` has the focus |
| 4 | case 3 | press `RollButton` | "d10: 10", "d6: 6", prompt 1, first entry |
| 5 | one prompt for each request kind in 7.2 and 7.3 but `keep_project`, which is in case 103 | open the request | the `answer` values of the buttons, `new` included as `SendButton`, equal the request's options, in order |
| 6 | the same | give a valid answer with the controls | the rules accept it, and the sheet shows the record's new state |
| 7 | one prompt, `create_entry` Encounter | send an empty `WritingBox`; three spaces; 501 letters; 500 letters | "Write something first." twice; "too long", with all 501 letters still there; accepted |
| 8 | one prompt, `gain_skill` | type a name, choose no type, send | "Choose Mundane or Magical."; the name is still in the box; the record is unchanged |
| 9 | real pack, any seed | play until `game_over`, always giving the first option, and the same valid name, type and sentence in every form | it ends; no request is left without a control; the end is shown |
| 10 | roll results given as data to the code that words them: stopped at 1; past the last; passed 2; passed 7, 8 and 1; stopped at 1 and passed 1 and 2; move 0 | read the lines | the lines of section 4, in order |
| 11 | one prompt: `gain_skill`, `check_skill`, `create_entry` | after each answer, read the marks | "Now", "Waiting", "Waiting"; "Done", "Now", "Waiting"; and so on; all "Done" |
| 12 | one prompt: a condition on a completed Project; an optional `check_skill`; `gain_skill` | answer "No, skip it" | rows 1 and 2 read "Skipped", with "no Project was completed on this visit" and "you chose not to" |
| 13 | one prompt: `lose_tradition` twice; one Tradition | lose it | row 2 reads "Skipped" and "you have no Tradition to lose"; the row "Write about this prompt" is "Now" |
| 14 | one prompt: `create_character` friendly Mundane, `if_none_fits`; `create_entry` | roll | row 1 reads "Done. You already have one." |
| 15 | one prompt: `check_skill` | roll | the three Skills are in the first group; Patient Book-Magic is under "instead" |
| 16 | the same, a wizard with no Skill and one Resource | roll | "nothing left of the kind asked for"; "Lose:" and "Resource" on the button |
| 17 | one prompt: choice, 2 picks | pick and pay once | "Pick 2.", then "Pick 1 more." |
| 18 | one prompt: `lose_container` Relationship; a wizard with one Relationship and an Heir | press its button | "This ends the game."; the request is still open and the record unchanged; `GoBackButton` has the focus |
| 19 | case 18 | `GoBackButton`; or Esc | the list is back; the rules got no answer |
| 20 | case 18 | `EndGameButton`, then "Save nothing" | the end, with the text for `last_relationship_lost` |
| 21 | one prompt: `lose_container` Relationship; the ready-made wizard | press Family's button | no confirmation; `save_entry` opens |
| 22 | one prompt: `kill_character` | kill Wren, the Heir | no confirmation; the sheet reads "DEAD Wren", "Heir" and "killed" |
| 23 | one prompt: `create_entry` Encounter; five containers, every Relationship full | write | "There is no room for this.", and the sentence is shown |
| 24 | one prompt: `check_skill`, `lose_resource`, `lose_skill` | pay with a Skill, then a Resource, then the same Skill | the Skill reads "LOST" and "checked"; the Resource "LOST"; both still show their names and types |
| 25 | one prompt: `create_entry` Experiment; a Project with two | write and place it | the Project is under "Completed Projects" with three Experiments; one more "Free slot" |
| 26 | one prompt: `gain_skill` | name it `[b]Hum[/b]` | the sheet shows it exactly so |
| 27 | real pack, seed 1 | press Enter and send eight repeats (`echo`) of it | one roll; the request that opened has no answer |
| 28 | one prompt: `create_entry` | type a line, Enter, a line, Tab; then Ctrl+Enter in the box | the text has two lines and no tab; the focus moved; then it is accepted |
| 29 | real pack | `AgeButton`; "Nobody"; `AgeButton`; Dana | the list holds Dana and Marcus only; nothing changes; then "DEAD Dana", "of age" |
| 30 | every area, at 1024 x 600 and 1280 x 720, with 80-letter names and 500-letter entries without spaces | wait a frame, measure | the five areas are inside the window, do not overlap, and nothing is wider than its area |
| 31 | one prompt with two entries, each only `create_entry`, and a limit of 2 | write two sentences, one each turn | the end: "all 2 prompts"; `HistoryList` holds both, in order, each with its prompt number, entry and kind |
| 32 | case 31 | compare with the summary | the same lines and the same record; the wizard's first entries are on the sheet and not in the list |
| 33 | one prompt: `check_skill`; a wizard with no Skill, Resource, Tradition or Heir | roll | the end, with "check a Skill"; "The game ended before you wrote anything."; `StartOverButton` is there |
| 34 | the same, also without an Heir: a choice of `check_skill` or `lose_resource` | roll | the cause reads "check a Skill or lose a Resource" |
| 35 | one prompt, two entries: write, then `lose_entry` that sentence and write again; limit 2 | play | the lost sentence is in the list, and on the sheet as lost |
| 36 | case 31 or 33 | look at the focus; press `StartOverButton`; then `ReadyMadeButton` and `PutAsideButton` | the focus was not on it. It leads to the start screen, with `ContinueButton` first and focused, and the generator unchanged. After the other two, everything shown equals the same pack freshly started: count 0, no roll, no history, empty forms |
| 37 | case 36 | roll and play to the end again | the second list holds only the second game's sentences |
| 38 | a pack folder with two mistakes, no saved game | load the scene | `PackErrors` shows both and has the focus; there is no `RollButton`, `NewWizardButton`, `ReadyMadeButton` or `ContinueButton`. With a saved game: case 44 |
| 39 | the files in `scripts/ui/` | search them | no call to `randi`, `randf`, `randi_range` or `randf_range` |

#### The start screen

"Ines" is the created wizard at the end of `wizard-creation.md`, section 12, with her
starting lines. "Byte by byte" means that every file in the save folder has the name and
bytes it had before. A saved game may be put in the folder with the save rules, without
playing it on the screen. "The question" is `StartQuestion`.

| # | Start | Do | Expected |
|---|---|---|---|
| 40 | real pack, empty folder | open | the heading "Thousand Year Ritual", then `NewWizardButton` and `ReadyMadeButton`; no `ContinueButton`, `TopBar`, `RecordSheet` or `CreationScreen`; `NewWizardButton` has the focus; the folder holds no file |
| 41 | case 40 | `ReadyMadeButton`; free the scene and open a new one | no question is asked; the screen is that of section 3, and `game.sav` is there before the first roll. The new one has `ContinueButton` first and focused, and `ContinueLine` reads "The ready-made wizard. Prompts answered: 0 of 12." |
| 42 | each saved game in turn: creation at question 5; creation at the look over; Ines after 3 prompts; Ines finished; the ready-made wizard after 3 prompts; the same with a pack without a limit; the ready-made wizard after 7 prompts, succeeded by Wren in the last of them; the same game, finished | open | `ContinueLine` reads "A wizard you are making. Question 5 of 17."; "A wizard you are making. Every question is answered."; "Ines Marlow. Prompts answered: 3 of 12."; "Ines Marlow. This game is over. Open it to read what you wrote."; "The ready-made wizard. Prompts answered: 3 of 12."; "The ready-made wizard. Prompts answered: 3."; "Wren. Prompts answered: 7 of 12."; "Wren. This game is over. Open it to read what you wrote." |
| 43 | a pack without `creation.json` | open | no `NewWizardButton`; `ReadyMadeButton` has the focus |
| 44 | a game in progress; then a mistake is put into the pack's `prompts.json` | open; `ContinueButton` | `ContinueButton` is first and focused; `PackErrors` lists the mistake; there is no `NewWizardButton`, `ReadyMadeButton` or `StartHeading`. The game then opens and can be played on |
| 45 | a `game.sav` that gives `incomplete`; `damaged`; `wrong_version`; and one that the reading function refuses, `cannot_open` | open | `SaveProblem` reads the line of `save-and-resume.md`, 8.4, for each; `SavePath` holds the whole real path of `game.sav`; no `ContinueButton`; `NewWizardButton` has the focus; byte by byte |
| 46 | the first three of case 45 | `ReadyMadeButton`, `PutAsideButton` | the question reads "The file that cannot be opened will be put aside."; then the game starts, `old-game-1.sav` has the old bytes, and the new game can be continued |
| 47 | a game in progress | `ReadyMadeButton`, then `GoBackButton`; the same with Esc | the question reads "Your game will be put aside, and you can no longer go on with it from here." and names `old-game-1.sav` and the real folder; `GoBackButton` has the focus; then the start screen as before; byte by byte |
| 48 | the same | `ReadyMadeButton`, `PutAsideButton` | `old-game-1.sav` has the old bytes, `game.sav` is the new game, and `RollButton` has the focus |
| 49 | creation in progress; then a finished game | `NewWizardButton`, `PutAsideButton` | the question reads "The wizard you are making will be put aside, ..."; "Your finished game will be put aside, ..."; then `CreationScreen` with the first question, empty |
| 50 | a game in progress; renaming refuses | `ReadyMadeButton`, `PutAsideButton`; then `GoBackButton` | `AsideFailed` is shown, with `GoBackButton` focused; then the start screen; byte by byte |
| 51 | the same | the same, but `StartUnsavedButton`; `RollButton`; then renaming works; one more answer | the game starts, and `SaveLine` ends "If you close it now, this game is lost." at the start and after the roll, and the old file is unchanged; after the answer there is no `SaveLine`, `old-game-1.sav` has the old bytes and `game.sav` the new game |
| 52 | two scenes, A and B, on one empty folder | A: `ReadyMadeButton`; B: `ReadyMadeButton` | B starts nothing: `ChangedLine` reads "The saved game has changed. This is how it is now.", and `ContinueButton` is there and focused |
| 53 | A and B on one saved game | A: `ContinueButton` and an answer; B: `ContinueButton` | B opens nothing and shows `ChangedLine`; the file is A's, byte by byte |
| 54 | A in a game; B shows the question for it | A answers; B: `PutAsideButton` | nothing is moved; B shows the start screen with `ChangedLine` |
| 55 | cases 42, 44, 47 and 50 | Tab as often as there are controls, then Shift+Tab; Up and Down; Esc on the start screen itself | the order of 17.5, round and back; Up and Down move between the buttons and stop at the ends; Esc does nothing |

#### Creation

"At X" and "Full" are those of `wizard-creation.md`, section 13, opened with
`ContinueButton`.

| # | Start | Do | Expected |
|---|---|---|---|
| 56 | real pack, empty folder | `NewWizardButton`; then answer all 17 questions with the controls | at each question: `QuestionNumber`, `QuestionHeading`, the text of `SendButton`, and the controls and fixed texts of 18.3; `Guidance` equals the pack's text, and is not there for the name; the first control has the focus; the boxes are empty and nothing is chosen or ticked |
| 57 | the same | carry out rows 1 to 22 of `wizard-creation.md`, section 12, with the controls; go back with the buttons in `AnswerList` | after row 8 and row 22 the draft in `game.sav` equals the one shown there; row 6 shows "Not accepted: Choose Mundane or Magical." with the name still in the box; row 19 shows "A Resource" chosen and "The Ninth Table"; after row 20 `RereadLine` is shown; after row 22 it is gone |
| 58 | case 57 | `SendButton`, which reads "Begin" | the wizard and the history equal those shown there. The prompt area reads "Your wizard", "Ines Marlow", the concept. The sheet has "Name" with "Ines Marlow" before "Concept", four Characters, "4 of 5 slots used". `RollButton` has the focus; "Answered: 0 of 12" |
| 59 | At `name` | send an empty box; 81 letters | "Not accepted: Give your wizard a name first."; "Not accepted: That name is too long. The limit is 80 characters.", with all 81 letters still there. The focus stays, and the file is unchanged, byte by byte |
| 60 | At `concept` | send three spaces; 1,501 letters; 1,500 letters | "Not accepted: Write something first."; "1501 of 1500 characters: 1 too many" and "Not accepted: That is too long. The limit is 1500 characters.", with the text whole; accepted |
| 61 | At `character_1`; At `skill_1`; At `resource_1`; At `tradition` | send with an empty name; then, where they are asked for, with a name and no disposition, or no type | "Give it a name first."; "Choose friendly, neutral or hostile."; "Choose Mundane or Magical.", each after "Not accepted:". What was typed, chosen and ticked stays |
| 62 | At `linked` | `SendButton`; choose "A Character", type a name, send; choose "A Skill" and look; choose "A Resource", tick `StationaryBox`; choose "A Skill" and send | `SendButton` reads "Keep this", and "Not accepted: Choose what kind of trait it is."; "Choose friendly, neutral or hostile."; the name is still in the box, and there is no `DispositionChoice`; the tick box is there; accepted, and the draft holds only `kind`, `name` and `type` |
| 63 | At `entry_2` | `SendButton`; choose "An Encounter ..."; send; write; send; 501 letters; a sentence and a name of 81 letters | "Choose an Experiment or an Encounter."; `WritingHeading` and `NameHeading` change to "Write one sentence: an Encounter" and "Name the new Relationship for it"; "Write something first."; "Name the Project or Relationship first."; "The limit is 500 characters."; "The limit is 80 characters." |
| 64 | At `entry_1` | read `TraitArea`; type a sentence that names no trait; click on a trait | 11 lines in the order of 18.5, among them "[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk" and "Pim - Magical, neutral, Heir"; `Reminder` reads its line before and after; the click puts nothing in the box |
| 65 | At `skill_3` | read `AnswerList` | the 17 rows of 18.4, in order: 7 with their answers whole; "Skill 3: not answered yet" is a button; the 9 after it are text and cannot be pressed |
| 66 | At `skill_3`, with a name typed | `BackButton`; then the button "Skill 3: not answered yet" | `skill_2` opens, filled in, and `BackNote` was shown before; `skill_3` is empty again. The other answers are unchanged. At `name` there is no `BackButton` |
| 67 | At `skill_3`, with a name typed | its own button in `AnswerList` | the typed name is still there, the focus is on `NameBox`, and the file is unchanged, byte by byte |
| 68 | Full | from `AnswerList` open `character_3`, rename "Pim" to "Oona", send; open `skill_1`; send it unchanged | the look over, with `RereadLine`; it stays when `skill_1` opens; it is gone after that answer. `entry_4` still says "Pim" |
| 69 | Full | read `QuestionArea` | the name, the concept, all 11 traits, and the four entries in the order of the questions, each under its container, such as "Relationship: The Night Shift"; `BeginNote`; `SendButton` reads "Begin"; there is no `QuestionNumber`; `QuestionArea` has the focus, and Enter does nothing |
| 70 | a pack whose `entries` ask for `[{"count": 2}]` | answer everything, both entries Experiments; `SendButton` at the look over; then change `entry_2` to an Encounter and send; `SendButton` | "Not accepted: You cannot begin without a Relationship. Make at least one starting entry an Encounter."; the form of `entry_2` keeps its text and name when the kind is changed; the game starts |
| 71 | a copy of the real pack with 4 Skills | answer up to the Skills | "Skill 1 of 4", and "Question 6 of 18" |
| 72 | each of the 17 questions open in turn, and the look over; once with `RereadLine` showing | read everything on the screen; free the scene; open a new one; `ContinueButton` | the same question, form, rows and lines. The new scene's generator has the first one's seed and state |
| 73 | At `name`; At `concept`; At `entry_2` | type, and press Enter in `NameBox`; Enter, then Ctrl+Enter in `WritingBox`; Tab in `WritingBox`; hold Enter with eight repeats | Enter in `NameBox` sends the form; in `WritingBox` Enter makes a line break and Ctrl+Enter sends; Tab moves on; one press gives one answer, and the next form is empty |
| 74 | every question, and the look over | Tab round and back; Esc | the order of 18.8; every control reached is in view inside its area and outlined; Esc does nothing, and what was typed stays |
| 75 | every question and the look over, at 1024 x 600 and 1280 x 720, with 80-letter names, 500-letter entries and a 1,500-letter concept without spaces, with `SaveLine`, `RereadLine` and an error shown | wait two frames, measure | the parts that 18.2 says are always visible are inside the window and do not overlap; nothing is wider than its area |
| 76 | At `entry_2`, with the traits of `wizard-creation.md`, section 12, at both sizes, with and without `SaveLine` and `RereadLine` | focus `WritingBox`, wait two frames, measure | all 11 lines of `TraitArea`, `Reminder` and the whole `WritingBox` are inside the window at once, without scrolling `TraitArea` |

#### Saving and coming back

The numbers in brackets are the cases of `save-and-resume.md` that are done here with the
real controls.

| # | Start | Do | Expected |
|---|---|---|---|
| 77 | real pack, seed 1, Ines, the first option at every choice and "Orla Finch", neutral, for each new Character | play two prompts, 8 and 5; roll 10 and 6 to prompt 1, first entry; lose the first Experiment; kill Tomas Reik. The question "Name your new Skill" is open. Type half a name. Read everything on the screen, free the scene, and make a new one on the same folder with a generator of seed 99; `ContinueButton` | `ContinueLine` reads "Ines Marlow. Prompts answered: 2 of 12." Then the screen reads as before, but `NameBox` is empty: the dice, the move, the marks "Done", "Done", "Now", "Waiting", "Tomas Reik is dead.", the sheet, "Answered: 2 of 12". `NameBox` has the focus. Finished with the same answers, the next roll is that of a game never closed |
| 78 | (26) real pack, any point in the middle of a prompt with a skipped step | free, open, `ContinueButton` | the same roll lines, marks, reasons and lines on what just happened |
| 79 | (43) each form of play and creation, with text typed, a box ticked and an option chosen | free, open, `ContinueButton` | the question is open and the form is as it first opened; the typed text is not in the file |
| 80 | real pack, before the first roll; and in `ready_to_roll` after a prompt | free, open, `ContinueButton` | the texts of section 3, `SaveNote` included; the prompt just answered with all its marks. `RollButton` has the focus both times |
| 81 | the list "Who has died of age?" is shown; the warning "This ends the game." is shown | free, open, `ContinueButton` | "Roll" and "Someone has died of age"; the list of what to give up. No answer was given |
| 82 | in creation, in play, and at the last answer of a game: a folder named `game.sav.new` is made in the save folder | give an accepted answer | the answer stands and the next screen is shown; `SaveLine` holds the first text of `save-and-resume.md`, section 7; it is above both columns, inside the window, and `SaveNote` is not shown |
| 83 | case 82, in play | a refused answer; then the folder is removed and an answer is accepted | `SaveLine` stays; then it is gone, and the save holds all the answers |
| 84 | (90) A and B continue the same saved game | A answers; B answers twice | B's `SaveLine` holds the text for `save_changed`; B's game goes on; the file is A's, byte by byte |
| 85 | (70) a game whose last answers failed to save, now at the end | `StartOverButton`; `GoBackButton`; `StartOverButton`; `LeaveButton` | `LeaveQuestion` with its text, and `GoBackButton` focused; the ending again, with `HistoryList` focused; the question; the start screen with what the file holds |
| 86 | the same, but saving works again | `StartOverButton` | the start screen at once; `ContinueLine` says "This game is over. Open it to read what you wrote." |
| 87 | (72) a finished game, for each reason in section 9 | free, open, `ContinueButton` | the "This game is over. ..." line; then the end with the same cause, count, list and sheet; `HistoryList` has the focus |
| 88 | (73) a finished game | `StartOverButton`; `ContinueButton` | the start screen; byte by byte; then the same end |
| 89 | Ines, a pack with a limit of 1 | play to the end | `HistoryList` begins with her four starting entries, in the order written, headed "Before the first prompt - Encounter" or "- Experiment"; then "Prompt 1, first entry - ..."; the count is 1 |
| 90 | the end, `LeaveQuestion` and the screen of play with the longest `SaveLine`, at both sizes, with the content of case 30 | wait two frames, measure | as case 30; `SaveLine` is whole, and does not overlap anything |

`save-and-resume.md`, section 15, names more of its cases for this table. They are here:
76 in case 44; 79 in 40 and 41; 80 in 47; 81 in 48; 88 in 42; 89 in 43; 91 in 52; 92 in
53; 93 in 54.

#### Giving folders

| # | Start | Do | Expected |
|---|---|---|---|
| 91 | the main scene, added by a test without a save folder | open; compare `user://saves` before and after | the one line "No save folder was given."; none of `StartScreen`, `CreationScreen`, `RecordSheet`; `game` and `creation` are `null`; the folder has the same files, byte by byte, or is still not there |
| 92 | `start_with` `"ready_made"`; `"new_wizard"`, each with an empty folder | open | the screen of case 41 before its first roll; the first question of case 56 |
| 93 | `start_with` `"ready_made"`, with a saved game; with a pack with mistakes | open | the question of 17.3, with nothing moved; the start screen of case 38 |

Cases 18 to 37 of `practice-pack.md`, section 10, belong here too: the launch option, two
games in two folders, and closing and coming back in the practice game. They keep the
numbers they have there, and are written "practice case 18" below.

#### Succession

**How these cases begin.** "Bare", "P(n)", "R(n)", "T", "N slots", "usual answers" and
"Spread" are those of `succession.md`, section 13, and "S: ..." is its made-up pack of one
prompt with these steps, two more entries without steps, no prompt limit, and the Ritual
succession data. S opens on the screen of play (`start_with` `"ready_made"`), and
`RollButton` has been pressed. "S without data" is the same pack without
`succession.json`. A game that the scene cannot start by itself, such as one with N slots
or in the middle of a line, is made with the rules, saved in the case's folder, and opened
with `ContinueButton`. Every answer is given with the controls.

**In every case of this group,** each time the screen of play or the end opens, and after
each roll and each accepted answer there:

- `SuccessionArea` is shown exactly while the open request has the `step_kind` `succession`, and `RollArea` exactly when neither `SuccessionArea` nor `EndArea` is.
- While a request is open, the `answer` values of the buttons, `new` included as `SendButton`, equal the request's options, in order.
- **Until the game is over** the focus is in `RequestArea`: on `RollButton` in `ready_to_roll`, otherwise on the first control of the open request (section 11; in a succession 23.5). **At the end** it is on `HistoryList`, in `EndArea`.

This is not checked on the start screen, nor while the question of section 8 waits for its
confirmation, because no answer has been given then.

| # | Start | Do | Expected |
|---|---|---|---|
| 94 | the Ritual pack with the wizard of `succession.md`, 11.1; its turns 1 to 6 played with the rules, and saved with a new generator of seed 72, whose next roll is 2 and 1 | `ContinueButton`, `RollButton`, turn 7; then the ten answers of `succession.md`, 11.2 | every text of 23.9, row by row; then the sheet shows the record of 11.2 afterwards, and the history and the line of the rules equal those given there. The next press of `RollButton` rolls |
| 95 | S: `create_entry` Experiment, `check_skill`, `gain_resource`; Bare | write and place it | `WhoLine` "The first wizard has died."; `HowLine` "Prompt 1, first entry asked for a cost: check a Skill. Nothing was left that could pay it."; `NowLine` "You are now Wren."; `StepLine` "Succession, step 2 of 5: Skills". The rows read "Done", "Not paid: the wizard died", "Not carried out". `HappenedLines` has the placed Experiment, then the line that begins "Wren takes over", and no line on lost Skills, since Bare has none. `SuccessionText` equals the pack's text |
| 96 | case 95 | usual answers | "The succession is over. The rest of the prompt is skipped. Roll to go on." is the last of `HappenedLines`; `RollArea` shows the roll again; the rows read as before; `RollButton` has the focus; "Answered: 1"; no question about a Resource and no row "Write about this prompt" |
| 97 | S: a choice of `check_skill` or `lose_resource`; Bare | look | `HowLine` ends "asked for a cost: check a Skill or lose a Resource. Nothing was left that could pay it." |
| 98 | S: `die`, `gain_resource` | look; then usual answers | `HowLine` "Prompt 1, first entry said that you die."; row 1 reads "You die" and is "Now", row 2 "Waiting". Afterwards `HappenedLines` ends "The succession is over. The prompt goes on."; `RollArea` shows the dice and the move; row 1 is "Done", row 2 "Now"; the question is "Name your new Resource", and `NameBox` has the focus |
| 99 | S: `die` | usual answers | "The succession is over. Roll to go on."; `RollButton` has the focus; "Answered: 1" |
| 100 | S: `die`; a condition on a completed Project; R(1), P(1). S: `die`; the condition on more Relationships than Experiments; R(1), P(2), and the new Experiment completes the kept Project | usual answers; Spread | "The succession is over. The prompt goes on.", then the "Skipped: ..." line. Row 2 reads "Skipped: not counting the succession, no Project was completed on this visit."; "Skipped: not counting the succession, you do not have more Relationships than Experiments." |
| 101 | S: `die`, before the roll; and case 95 with the name of the new Project typed | hold Enter: one press and eight repeats (`echo`); in another game the same with Space on `RollButton`. Then let go, and press Enter once | after the holding the first question is open, `NameBox` is empty and `ErrorLine` too, and the rules got no answer for it. The new press sends the empty form: "Not accepted: Give it a name first." |
| 102 | S: `die`, with `skills` of `[{"count": 1, "type": "magical"}, {"count": 1}]`, and every optional text left out | look; answer the first; look | "Name your new Skill: 1 of 2", `FixedType` "Magical", no `TypeChoice`; then "2 of 2" and `TypeChoice` with nothing chosen. There is no `SuccessionText`, and `QuestionNotes` is empty |
| 103 | S: `die`; R(1), P(2), P(1), P(0). S: `die`; R(1), P(1) | go to `keep_project`; keep the empty one; keep the only one | "Keep which Project? The others are lost, and nothing goes to the Archive.", and three buttons: "(2 of 3)" with two texts, "(1 of 3)" with one, "(0 of 3)" with "empty"; then one "... is lost." line for each of the other two and none for their Experiments. "You keep your only Project." and one button, which is not pressed by itself |
| 104 | S: `die`; R(1), a completed Project | go to step 4 | no question about keeping; "Write one sentence: an Experiment"; then no option buttons, and `NameBox` has the focus |
| 105 | S: `die`; R(1), P(2), T checked | keep the Project, place the Experiment in it; "Uncheck nothing"; again with "Uncheck: ..." | `StepLine` reads step 4; "... is complete. You may uncheck one Magical Skill or Tradition."; afterwards "The new Experiment completed a Project, so the line loses neither a Tradition nor a slot." and then the line that it is over. "5 slots" on the sheet, no `SlotsBeganLine` |
| 106 | S: `die`; 3 slots, R(1), P(1) | Spread; give up a Relationship and save its entry; give up a Project and save nothing | in step 4 "The line has 3 slots, and 4 Projects and Relationships. Give one up." with four buttons; the usual question about saving; then "The line loses a slot for good. It has 2 slots now.", `StepLine` "Succession, step 5 of 5: The price", "The line has 2 slots, and 3 Projects and Relationships. Give one up.", "Your last Relationship stays." and only the two Projects. No button says "THIS ENDS THE GAME", and no `EndGameButton` appears |
| 107 | S: `die`; 2 slots, R(1), P(1), two T | Spread, to the first give-up; give up one of the two new Relationships, not the first option, and save nothing; look; give up a Project and save nothing | first "The line has 2 slots, and 4 ...", with four buttons and no line about the last Relationship; then "The line has 2 slots, and 3 ...", with "Your last Relationship stays." and only the two Projects; then "The first wizard held 2 Traditions. Lose which?" |
| 108 | S: `die`; 4 slots, R(1), P(1), a full Archive | Spread; give one up and save its entry | the question of `drop_archived`, the entry to be saved under it, four entries and "Keep the Archive as it is, and save nothing" |
| 109 | S: `die`; two T, one of them checked | usual answers to step 5; lose the checked one | "The first wizard held 2 Traditions. Lose which?"; "Lose: ... (Magical)" and "Lose: ... (Magical, checked)"; then "... is lost." and no line about a slot |
| 110 | S: `die`, `create_character` Magical, `die` | usual answers; "Orla", neutral, `HeirBox` ticked; usual answers | at the Character `HeirNote` reads "You have no Heir. If you die without one, the line ends." Then `WhoLine` "Wren has died.", `NowLine` "You are now Orla."; `HappenedLines` "Orla is created.", "Orla takes over and is no longer a Character. You have no Heir now. If you die without one, the line ends.", "Every Skill of Wren is lost."; `SuccessionText` again; row 3 "Now". Afterwards three `WizardRow`s, and the count is 1 |
| 111 | S with two entries: `die`; `create_character` Magical, `die` | usual answers; `RollButton`; then as in case 110 | the same in a later prompt. Before the second death `HeirLine` reads "Heir: none. If you die now, the line ends." |
| 112 | S: `die`; Wren named `[b]Wren[/b]` | usual answers | the name is shown exactly so in `NowLine`, `HappenedLines` and `WizardRow2` |

**Refused answers.** After each, the same question is open, `SuccessionArea` reads as
before, everything typed and chosen is still there, the focus is where it was, the
rules' state is unchanged and the save file is the same, byte by byte. S: `die`, with
R(1), P(1).

| # | Question | Send | `ErrorLine`, after "Not accepted: " |
|---|---|---|---|
| 113 | a Skill | nothing; three spaces; 81 letters and a type; a name without a type | "Give it a name first." twice; "That name is too long. The limit is 80 characters."; "Choose Mundane or Magical." |
| 114 | each of the two Encounters and the Experiment | nothing; three spaces; 501 letters, once with `SendButton` and once with Ctrl+Enter | "Write something first." twice; "That is too long. The limit is 500 characters.", with all 501 letters there |
| 115 | the place of each of the three | `SendButton` with an empty `NameBox`; 81 letters | "Give it a name first."; "That name is too long. The limit is 80 characters." |

The other questions have only buttons, and every button is a legal answer, so nothing
there can be refused with the controls.

**The end of a line.**

| # | Start | Do | Expected |
|---|---|---|---|
| 116 | S: `die`, `die` | usual answers | the end: "Prompt 1, first entry said that you die, and Wren died. There was no living Heir, so the line ends."; "Prompts answered: 0". `HistoryList` has `WriterHeading2`, "Wren, wizard 2 of the line", over three sentences, and no `WriterHeading1`. Both `WizardRow`s end "died on prompt 1, first entry, because the prompt said so" |
| 117 | S: `check_skill`; Bare, Wren not the Heir. The same with a wizard named "Ines Marlow" | roll | "Prompt 1, first entry asked for a cost: check a Skill. The first wizard had nothing left that could pay it, and died. There was no living Heir, so the line ends."; with "Ines Marlow had nothing left ...". `WizardRow1` ends "died on prompt 1, first entry, unable to check a Skill" |
| 118 | S: `die`; 2 slots, R(1), P(1), one T | Spread; give up two | after the last give-up the end, with the text for `no_slot_to_lose` in section 9, filled in for prompt 1, first entry. "2 of 2 slots used"; no `SlotsBeganLine`; the three sentences are under `WriterHeading2`; `WizardRow2` reads "2. Wren: the last of the line" |
| 119 | Bare; S: `check_skill`, with a limit of 1 | usual answers | every question is asked; then "You have answered all 1 prompts of this game."; "2. Wren: the last of the line" |
| 120 | S: `lose_container` Relationship; R(1), P(1), Wren the Heir | give it up, confirm, save nothing | the text for `last_relationship_lost`, unchanged; "1. The first wizard: the last of the line" |
| 121 | the game of case 94, played on until it ends | compare `HistoryList` with the summary | the same lines in the same order, each under the heading of its `wizard`: `WriterHeading1` "The first wizard" over the first 7, then `WriterHeading2` "Wren, wizard 2 of the line". With the created wizard of `wizard-creation.md`, section 12, in S: `die`, `die`: "Ines Marlow, wizard 1 of the line" over her four starting entries, and "Pim, wizard 2 of the line" |

**The record sheet.**

| # | Start | Do | Expected |
|---|---|---|---|
| 122 | the Ritual pack; S; each before the first roll | read the sheet | "The line of wizards", "1. The first wizard: the wizard now"; `HeirLine` "Heir: Wren"; "4 of 5 slots used"; no `SlotsBeganLine`; the heading "Concept"; no "Name" |
| 123 | case 94, during the succession and after it | read the sheet | at once "Name" with "Wren", "Concept of the first wizard", Wren not among the Characters, `HeirLine` "Heir: none. If you die now, the line ends.", and "1. The first wizard: died on prompt 5, second entry, unable to lose a Resource", "2. Wren: the wizard now". At the end of it "4 of 4 slots used" and "The line began with 5." |
| 124 | S: `die`; four P(1), R(1) | Spread | "6 of 5 slots used" before a Project is kept, with six containers and no "Free slot" |
| 125 | a wizard whose Tradition is linked to Wren; S: `die` | usual answers | the Tradition still reads "linked to Wren" |
| 126 | the game of `succession.md`, case 61; and a line of five made with it, the fifth still playing, given to the sheet as data | read the sheet | five `WizardRow`s in order; the last reads "5. ...: the last of the line"; "5. ...: the wizard now" |

**A game without succession data.**

| # | Start | Do | Expected |
|---|---|---|---|
| 127 | S without data: `check_skill`, Bare; `die`; both with Wren the Heir | roll | no question; "... You had nothing left that could pay it, so your wizard died."; "Prompt 1, first entry said that you die, and the first wizard died." Nothing about an Heir or a line follows |
| 128 | S without data: `create_character` Magical, with Wren the Heir and with no Heir; then play to an end | read everything | "Wren is the Heir now."; no `HeirNote`. At no time is there a `HeirLine`, a `WizardRow`, a `SlotsBeganLine`, a `WriterHeading` or a `SuccessionArea`. Beside a program from before Stage 3 the texts are the same |
| 129 | a version 1 save from before Stage 3, with Wren living | `ContinueButton`; play to an unpaid cost | as case 127 |

**Coming back, saving, sizes and keys.**

| # | Start | Do | Expected |
|---|---|---|---|
| 130 | each question in turn: the Skills 1 to 3, both Encounters and their places, `keep_project`, the Experiment and its place, `uncheck_after_completion`, `give_up_container`, `save_entry` and `drop_archived` in both steps, `choose_trait`; after an unpaid cost and after "you die"; and each question of the second succession of case 110 | type or choose something where that is possible; read everything on the screen; free the scene, make a new one with a generator of seed 99 on the same folder; `ContinueButton` | `ContinueLine` names the wizard now playing. Then everything reads as before, `SuccessionArea`, `HappenedLines`, `SuccessionText` and the marks included, but the form is as it first opened. The focus is on the control of 23.5. Answered the same way to its end, the game equals one that was never closed |
| 131 | cases 96, 98, 99, and 105 with "Uncheck nothing" | the same, right after the succession | the lines that end it are there again, the one about the price in case 105 too |
| 132 | case 95; a folder named `game.sav.new` is made in the save folder before the last answer | the answer that kills; two more; then the folder is removed; one more | `SaveLine` stands above both columns and `SuccessionArea` below it; the succession goes on; then `SaveLine` is gone, and the save holds every answer |
| 133 | every question of case 130 at 1024 x 600 and 1280 x 720, with and without the longest `SaveLine`: once with the names and texts of 23.9, once with 80-letter names and 500-letter entries without spaces, four containers of three such entries to give up, and three such Projects to keep. The sheet with five wizards of 80 letters, and the end with two of them | wait two frames, measure | the areas are inside the window and do not overlap, and nothing is wider than its area. All four lines of `SuccessionArea` are whole. With the first set and no `SaveLine`, everything from the first of `HappenedLines` to the first box or the top 80 pixels of the first option is in view. With the second set the first box, or those 80 pixels, is in view, and `HistoryList` is at least 100 pixels high |
| 134 | every question of case 130 | Tab round and back; Up and Down; Esc; Ctrl+Enter in `WritingBox` | the order of 23.5; the arrows stop at the ends; each option that gets the focus is in view, or its top if it is taller than the area; Esc changes nothing; Ctrl+Enter sends |
| 135 | the Ritual pack, seeds 1 to 5 | play to the end: always the first option, and valid forms; where there is a `HeirBox`, "Magical" and the box ticked | every game ends. No request is without a control, and "What you wrote" holds every sentence of the summary |
| 136 | `assets/packs/ritual/succession.json`; the scripts | load; search `scripts/` | cases 105 and 106 of `succession.md` |

#### The practice game

| # | Start | Do | Expected |
|---|---|---|---|
| 137 | the first screen of practice cases 18, 19, 21 and 33, and the question of practice case 32, each at both sizes | wait two frames, measure; Tab round; in practice case 21 every key of section 11 | Practice case 18: no `PracticeLine` and no `UnknownOption`; the Tab order is that of 17.5. Practice cases 19, 32 and 33: `PracticeLine` is whole, right under `StartHeading` in 19 and first in 32 and 33, and never has the focus; the Tab order is that of 17.5. Practice case 21: `UnknownOption` is whole and inside the window; there is no focus, and no key does anything |
| 138 | the practice pack, opened with `--practice`, seed 1, the usual answers of `practice-pack.md`, section 10, given with the controls | play to the end | both successions, with "Bram" and "Ona" in `NowLine`; the first ends with a lost Tradition, the second with "The line loses a slot for good. It has 4 slots now."; `HistoryList` has three `WriterHeading`s. `TopBar` shows the practice name throughout |

| Stage 2 acceptance in `hub/roadmap.md`, on the screen | Cases |
|---|---|
| opens on a start screen; "Continue" first when there is a saved game | 40 to 44 |
| a wizard from the first question to the last | 56 to 58 |
| cannot finish with a part missing, without a type, a linked trait or a Relationship | 59 to 63, 70 |
| going back keeps the other answers; the old linked trait is gone | 57, 66 to 68 |
| the traits and the reminder are seen while writing | 64, 76 |
| found again as it was, in creation and in play | 72, 77 to 81 |
| a damaged file: a plain message, not touched, and a new game can start | 45, 46, 50, 51 |
| told when saving fails, and can go on | 51, 82 to 86 |
| a finished game reopens on its ending | 87, 88 |
| close in the middle of a third prompt and carry on | 77; check 23 |

| Stage 3 acceptance in `hub/roadmap.md`, as far as the player or owner sees or does it | Cases | Checks |
|---|---|---|
| an unpaid cost with a living Heir is succeeded; the rest is skipped; the next action is a roll | 94 to 97 | 35 |
| "you die": the succession comes there, and the new wizard carries out the steps after it | 98 to 100, 110 | 35, 44 |
| no living Heir ends the game; so does the last Relationship | 116, 117, 120 | 44 |
| the record afterwards is as the five steps say | 94, 103 to 109, 123 | 36, 44 |
| a new Magical Character can be made the Heir, and the player is told that a death without one ends the line | 110, 111, 123 | 39, 44 |
| a new wizard who dies before getting an Heir ends the game | 116 | 44 |
| two Traditions, one or none, a completed Project: the price is shown | 94, 105, 106, 109 | 37, 44 |
| the sheet shows how many slots the line has | 94, 106, 122 to 124 | 38, 44 |
| a line with two slots ends, and the summary says why | 118 | |
| at least three wizards in one line | 110, 111, 126, 138 | 44 |
| at every question: the same question, options, record and line after coming back | 130, 131; practice cases 36, 37 | 43, 44 |
| a save made in Stage 2 opens and plays to its end | 129 | |
| always who died, how, who they are now, and which step | 94 to 98, 110, 130, 132, 133 | 35, 36 |
| the sheet lists every wizard in order; the summary is grouped | 116, 121 to 123, 126 | 40 |
| the owner opens the practice pack, loses a wizard, answers every question, closes the window part-way, and carries on | 137, 138; practice cases 18 to 37 | 43, 44 |

The other lines, such as the number of Skills in the pack, are covered by the cases of
`succession.md`, section 15; on the screen the number is seen in case 102.

### 13.3 Checks for a person

Needed because a test cannot judge whether something can be read or feels right. Use a
Windows desktop build or run the project.

**Launch and play** (acceptance: read the prompt, carry out its steps, type an entry,
see the sheet, roll again)

1. Launch the game and choose the ready-made wizard. The wizard's concept and the record sheet are there, and it is plain that the first thing to do is roll.
2. Press Enter. Both dice, the move and the prompt landed on are shown, and make sense together.
3. Read the prompt. The text, its steps and the record sheet can be seen at the same time.
4. Carry out the steps. At each one it is clear which step you are on, what is asked, and what each button will do.
5. Write a sentence and place it. It is on the record sheet at once, whole.
6. Roll again.
7. Play one whole turn without touching the mouse. You can always see where the focus is.
8. Make the window as small as it goes. Everything can still be read and reached. Then maximise it.
9. Check a Skill, lose a Resource and let a Character die. Each is still easy to read, and you can tell which is which. Look again at a greyscale screenshot: you still can.
10. Give up Relationships until one is left and a step makes you choose again, if a game leads there. The warning is hard to miss, and "Go back" works.

**End and start over** (acceptance: see everything written, in order, and start over)

11. Play until the game ends. The reason is clear.
12. Read "What you wrote". Every sentence you typed is there, in order, with its prompt number, and nothing you did not write.
13. Press "Start over". The start screen is shown, with "Continue" first. Choose the ready-made wizard and put the finished game aside: the wizard is back as in check 1, with nothing left of the last game.
14. Listen and look throughout: no sound, no picture, and no text offered for you to use as your own.

**Creation** (`wizard-creation.md`, section 14)

15. At each question it is clear what is asked, how far along you are, and how to go back.
16. While writing a starting entry the traits, the reminder and the writing box can be seen together, also in the smallest window, and the reminder reads as help and not as an error.
17. The pack's guidance is easy to read and does not push you towards a particular wizard.
18. After you rename a trait, the line about your starting entries is noticed.
19. It is plain that going back drops what was typed and not kept, before you do it.
20. Before "Begin" you can read your whole wizard, and it is plain that the answers will stand.
21. "What you wrote" at the end begins with your starting entries, and you can tell them from those written in play.
22. Nowhere does the app offer a name, an idea or a sentence.

**Saving and coming back** (`save-and-resume.md`, section 13)

23. Make a wizard, answer two prompts, and close the window in the middle of a third, with a question open. Start the game again. "Continue" is first, and it leads to the same question. The roll, the marks on the steps, the lines on what just happened and the record sheet look as they did.
24. Do the same with half a sentence typed. The sentence is gone, and nothing else is.
25. Close the window during creation, after going back to an earlier question. You come back to it.
26. End the program from the Task Manager in the middle of a prompt. "Continue" still works.
27. Restart the computer between two prompts. "Continue" still works.
28. Finish a game, close the window and start again. The ending and everything you wrote are there.
29. Put a game aside. The question makes plain what happens to it, and the file is where it says.
30. Open `game.sav` in an editor, change a word and save it. The message is plain and does not alarm, and another game can be started.
31. Open the game in two windows, and play in both. The line in the second one is noticed and tells you what to do.
32. Hold `game.sav` open in a program that locks it, and start the game. The message says that another program may be using the file. Start another game without saving, close the other program, and answer once more: the line about saving goes away, and the old game is in the folder under its new name.
33. Saving is never felt: no pause after an answer.
34. Make a wizard and play one prompt without touching the mouse. You can always see where the focus is.

**Succession** (`succession.md`, section 14, in the same order)

35. When the wizard dies it is plain who died, why, and who you are now, before the first question is read. Try it with a wizard who cannot pay, and with "you die" right after a roll.
36. At each question it is clear which of the five steps you are in, and what was just taken from you.
37. Before you write the Experiment, it is clear that completing a Project would spare the line.
38. When the slots do not suffice, it is clear why something must go, and that your last Relationship is safe.
39. After a succession you notice that you have no Heir, and what that means.
40. The line of wizards and the grouped summary read as one history.
41. Losing a wizard feels like a turn in the story, and not like a form to fill in.
42. Nowhere does the app offer a name, an idea or a sentence.
43. In the practice pack, lose a wizard, answer every question, close the window part-way, and carry on. Do it once without the mouse and once in the smallest window.

**The practice game**

44. Carry out the 14 steps of `practice-pack.md`, section 11. At no point could you have taken one game for the other.

## 14. Not in this stage

Lasting effects, new ways to change the Heir during play, a menu of packs, several saved
games side by side, a save button, export, sound, final art, undo, settings, random or
suggested ideas, changing a wizard after "Begin", and editing the record by hand.

## 15. Open questions

Each has a default, used above, so building can go on.

1. **Window size.** Default: 1280 x 720 at launch, 1024 x 600 at the smallest.
2. **Text size.** Default: fixed at 16 px, with no setting. On a very sharp display this may be small.
3. **Picking an option answers at once.** Default: yes, with no undo, since only a choice that ends the game is confirmed. A slip of the mouse therefore stands.
4. **Closing the window.** Settled in Stage 2: accepted answers are saved, so closing the window is not confirmed.
5. **Enter in the writing box.** Default: a new line, with Ctrl+Enter to finish, because an accepted sentence cannot be changed.
6. **The order of the record sheet.** Default: the five slots first, since they are the choice this stage tests, then traits.
7. **The sheet cannot be pressed.** Default: options are picked only in the request area. Picking a trait on the sheet itself could come later.
8. **Declaring a death of age.** Default: a button under "Roll", in keeping with `prompts-and-movement.md`.
9. **Warning of a death by cost.** Default: none before it happens. The rules mark only the last Relationship.
10. **The ready-made wizard's first entries at the end.** Default: on the final record, not in "What you wrote". A created wizard's starting entries are in "What you wrote".
11. **Two things the screen needs that the rules' specs do not promise outright:** the position of each finished or skipped step (`prompts-and-movement.md`, 8.1, promises only its kind), and the list of Characters who can be declared dead of age. Default: the rules give both, the position in the same form as a request's `step`.
12. **Where the traits stand while a starting entry is written.** Default: at the top of the right column, beside the form, with the reminder under them. `wizard-creation.md`, 10.3, lists them between the kind and the writing box; under each other the form and 11 traits need about 740 pixels, and the smallest window leaves 379.
13. **The list "Your answers so far" while a starting entry is written.** Default: it stays, in the lower part of the right column, and scrolls.
14. **The writing box for the concept.** Default: four lines high, like the other, and it scrolls inside. A taller box would show more of a long concept and less of the guidance.
15. **What has the focus at the look over.** Default: the text and not "Begin", so that a stray key press does not end creation. Tab leads to "Begin".
16. **Esc in creation.** Default: nothing. It is not a second "Back", because going back drops typed text.
17. **"Your answers so far" at the look over.** Default: it stays, although the look over shows the same answers, because its rows are how an answer is opened.
18. **The line about failed saves.** Default: above both columns, for as long as saving fails. It cannot be closed.
19. **A scene that is given no save folder.** Default: it opens nothing and says so. Playing on without saving would hide the mistake in a test.
20. **A screen of its own for the succession.** Default: no. It is the screen of play with other content in the left column. The record sheet is needed at every question, and a second screen would hold the same request area and sheet.
21. **A pause between the death and the first question,** such as a button "Go on". Default: none. The death stands in a bordered area above the question instead. The rules have no such pause, so it could not be saved, and `succession.md` has no words for it.
22. **The roll during a succession.** Default: `RollArea` is not shown until the succession is over. If "you die" is a prompt entry's first step, the dice are then seen only afterwards; `HowLine` names the prompt meanwhile. In the smallest window both areas do not fit.
23. **Where "The line of wizards" stands on the sheet.** Default: under the Characters and the line on the Heir, so that the slots stay where they were.
24. **The line of wizards and the headings in "What you wrote" in a game without succession data.** `succession.md`, 10.6, does not say. Default: neither is shown, so that such a game looks as before. There is only ever one wizard in it.
25. **The heading of a first wizard with a name.** `succession.md` gives only "The first wizard" and "Wren, wizard 2 of the line". Default: "Ines Marlow, wizard 1 of the line".
26. **The line on the Heir at the end.** Default: it stays, since `succession.md`, 10.5, shows it at all times, although "If you die now" no longer applies.
27. **Steps after "you die" that are all skipped.** Default: "The succession is over. The prompt goes on.", then the lines that say what was skipped, then "Roll".
28. **Options taller than the request area.** Default: whole, and the area scrolls. With the keys alone the rest of such an option cannot be scrolled to, but the same entries are on the record sheet, which can.

## 16. The screens

### 16.1 One scene, three screens

Exactly one of these is in the tree at a time; the others are not there at all:

| Screen | Node | Section |
|---|---|---|
| the start screen | `StartScreen` | 17 |
| the creation screen, one for all questions and the look over | `CreationScreen` | 18 |
| the screen of play, also during a succession and at the end | `RecordSheet` with the areas beside it | 2 to 10, 23 to 25 |

- `TopBar` and `SaveLine` (19.1) stand above the creation screen and the screen of play. The start screen has neither.
- Window, text sizes, wrapping and plain controls are those of section 2. No screen scrolls as a whole, and nothing scrolls sideways.
- Typed text and names are plain text everywhere: `[b]` appears as `[b]`.

### 16.2 How one screen leads to another

"First control" is the first in the Tab order of the screen it leads to.

| # | From | By | To | Focus there |
|---|---|---|---|---|
| 1 | the program opens | | the start screen | first control (17.5) |
| 2 | start screen | `ContinueButton`, creation in progress | the open question, or the look over | first control of the form; at the look over `QuestionArea` |
| 3 | | `ContinueButton`, game in progress | play, as it was left | `RollButton`, or the first control of the open request |
| 4 | | `ContinueButton`, finished game | the end | `HistoryList` |
| 5 | | `NewWizardButton`, no saved game | creation, first question | first control of the form |
| 6 | | `ReadyMadeButton`, no saved game | play, before the first roll | `RollButton` |
| 7 | | either of the two, any saved game | "Start another game?" | `GoBackButton` |
| 8 | "Start another game?" | `GoBackButton`, Esc | the start screen | first control |
| 9 | | `PutAsideButton` | as 5 or 6, whichever was chosen | as there |
| 10 | | `PutAsideButton`, a rename is refused | "The old game could not be put aside." | `GoBackButton` |
| 11 | "The old game could not be put aside." | `GoBackButton`, Esc | the start screen | first control |
| 12 | | `StartUnsavedButton` | as 5 or 6, with `SaveLine` if the first save fails | as there |
| 13 | start screen, or either question | any button, when the saved game has changed | the start screen as it is now, with `ChangedLine` | first control |
| 14 | a question of creation | `SendButton`, accepted | the first question without an answer, or the look over | as 2 |
| 15 | | `SendButton`, refused | the same question, with `ErrorLine` | stays where it was |
| 16 | a question, or the look over | `BackButton` | the question before; from the look over the last one | first control of the form |
| 17 | | a button in `AnswerList` | its question | first control of the form |
| 18 | the look over | `SendButton` ("Begin"), accepted | play, before the first roll | `RollButton` |
| 19 | | the same, refused | the look over, with `ErrorLine` | stays where it was |
| 20 | play | a roll or an answer that ends the game | the end | `HistoryList` |
| 21 | the end | `StartOverButton` | the start screen | first control, "Continue" |
| 22 | | `StartOverButton`, the last save failed and fails again | "The end of this game is not saved." | `GoBackButton` |
| 23 | that question | `GoBackButton`, Esc | the end | `HistoryList` |
| 24 | | `LeaveButton` | the start screen | first control |
| 25 | play | a roll or an answer in which the wizard dies and has a living Heir | the first question of the succession | `NameBox` |
| 26 | a question of a succession | an accepted answer, with another question to come | that question | first control of the request (23.5) |
| 27 | | a refused answer | the same question, with `ErrorLine` | stays where it was |
| 28 | the last question of a succession | an accepted answer, after an unpaid cost | play, before the next roll | `RollButton` |
| 29 | | the same, after "you die", and a later step asks something | play, that request | first control of the request |
| 30 | | the same, after "you die", and nothing more is asked | play, before the next roll | `RollButton` |
| 31 | | an accepted answer, and the line ends or the prompt limit is reached | the end | `HistoryList` |
| 32 | start screen | `ContinueButton`, game in a succession | the open question of the succession | first control of the request |
| 33 | the program opens with an option that is not known | | `UnknownOption` and nothing else (26.2) | none |

There is no way from creation or play to the start screen. Closing the window and
starting again leads there, and loses nothing that was accepted.

Rows 25 to 30 stay on the screen of play: only what the left column holds changes (23.1).

A new screen is scrolled to its top, except that the prompt area shows the step marked
"Now", and the form is scrolled as in 18.2. In a succession both are scrolled as in 23.2.

## 17. The start screen

What it offers, when, and every word in it are in `save-and-resume.md`, 8.4 and 9.

### 17.1 Layout

One column, 700 pixels wide, in the middle of the window, from the top. Every button
has the full width of the column. Only `PackErrors` scrolls, and it takes the height
that is left; everything else is always visible, at every size. A long path wraps.

```
+--------------------------------------------------------------------------+
|               Thousand Year Ritual                                       |
|               [ Continue                                       ]         |
|               Ines Marlow. Prompts answered: 3 of 12.                    |
|               [ Make a new wizard                              ]         |
|               [ Play the ready-made wizard                     ]         |
+--------------------------------------------------------------------------+
```

### 17.2 The controls and texts, from the top

| Name | Is | There when |
|---|---|---|
| `StartHeading` | the pack's name, from the pack on disk | the pack has no mistakes |
| `PracticeLine` | the line of `practice-pack.md`, section 8 | the program was started with `--practice`, also if the pack has mistakes |
| `ChangedLine` | "The saved game has changed. This is how it is now." | the button just pressed found another file (16.2, row 13). It goes with the next button pressed |
| `ContinueButton` | "Continue" | the result is `ready` |
| `ContinueLine` | the line under it | the same |
| `SaveProblem` | the line of 8.4 for `incomplete`, `damaged`, `wrong_version` or `cannot_open` | that is the result |
| `SavePath` | "The file has been left as it is: ..." with the path | the same |
| `SaveAdvice` | "You can still start another game. This file is then kept under another name." | the same |
| `NewWizardButton` | "Make a new wizard" | the pack has no mistakes, and has creation data |
| `ReadyMadeButton` | "Play the ready-made wizard" | the pack has no mistakes |
| `PackErrorsHeading`, `PackErrors` | "The prompt pack has mistakes", and the list of section 3 | the pack has mistakes |

So the states of `save-and-resume.md`, 9.1, are:

| Saved game | Pack in order | Pack with mistakes |
|---|---|---|
| none | heading; the two buttons | heading of the mistakes; list |
| `ready` | heading; "Continue" and its line; the two buttons | "Continue" and its line; heading of the mistakes; list |
| cannot be opened | heading; the three lines; the two buttons | the three lines; heading of the mistakes; list |

- In the practice game `PracticeLine` comes right after the heading in every one of these states, or first where there is no heading.
- The pack on disk is read each time the start screen opens.
- With mistakes in the pack, `SaveAdvice` stays, since another game can be started once the pack is corrected.
- The path is the real one, whole, with the separators of the system: `\` on Windows. `ProjectSettings.globalize_path()` gives `/`, so they are replaced.
- What is shown under "Continue" is read from the saved data. The name is that of the last wizard in the saved line, who is the one now playing. For creation in progress, creation is made from the saved pack, limits and draft, and its open question gives the two numbers.

### 17.3 "Start another game?"

It replaces everything on the start screen. `StartQuestion` holds, from the top, and in
the practice game after `PracticeLine`, which comes first:

| Name | Is |
|---|---|
| `QuestionTitle` | the heading "Start another game?" |
| `QuestionText` | the sentence of 9.2 for this saved game |
| `KeptLine` | "The file is kept as old-game-1.sav in C:\...\saves. Nothing is deleted.", with the name it will get and the real folder |
| `GoBackButton` | "Go back" |
| `PutAsideButton` | "Put it aside and start" |

### 17.4 "The old game could not be put aside."

It takes the place of `StartQuestion`. `AsideFailed` holds, from the top, and in the
practice game after `PracticeLine`, which comes first: `QuestionTitle`,
"The old game could not be put aside."; `QuestionText`, "Another program may be using the
file. If you start another game now, it is not saved until the old file can be moved.";
`GoBackButton`, "Go back"; and `StartUnsavedButton`, "Start without saving".

### 17.5 Keyboard and focus

- **On opening,** the first of these that is there has the focus: `ContinueButton`, `NewWizardButton`, `ReadyMadeButton`, `PackErrors`. In 17.3 and 17.4 it is `GoBackButton`.
- **Tab:** `ContinueButton`, `NewWizardButton`, `ReadyMadeButton`, `PackErrors`, and round again. In 17.3 and 17.4 the two buttons.
- **Up and Down** move between the buttons. In `PackErrors` they scroll, as in section 11.
- **Enter or Space** presses the button. Ctrl+Enter does nothing more than Enter.
- **Esc** is "Go back" in 17.3 and 17.4. On the start screen itself it does nothing.
- **Nothing can be refused here.** The two outcomes other than success are rows 10 and 13 of 16.2.

## 18. The creation screens

The questions, the wording and the errors are those of `wizard-creation.md`, 4 to 6, 8
and 10. Numbers and limits in the texts come from the pack and the limits this creation
was made with.

### 18.1 Layout

```
+--------------------------------------------------------------------------+
| Thousand Year Ritual                                  Question 15 of 17  |  top bar
| (the line about a failed save, if there is one)                          |
+------------------------------------+-------------------------------------+
| (read your entries again)          | Your traits so far                ^ |
| Starting entry 2 of 4              | [ ] Read the Tide Tables - Mundane| |
+------------------------------------+ ...                               | |
| Use strong verbs and concrete... ^ | Pim - Magical, neutral, Heir      v |  only for
| ( ) An Experiment: magical...    | | Use at least one of these traits... |  an entry
| ( ) An Encounter: mundane...     | +-------------------------------------+
| Write one sentence               | | Your answers so far                 |
| [                              ] | | [ Name: Ines Marlow               ]^|
| One sentence is enough.  0 of 500| | [ Concept: Ines keeps the night...]||
| Name the new Project or...       | | ...                                ||
| [                              ] v |   Starting entry 3: not answered... v|
+------------------------------------+                                     |
| Not accepted: ...                  |                                     |
| [ Keep this entry                ] |                                     |
| [ Back                           ] |                                     |
| Going back drops what you have...  |                                     |
+------------------------------------+-------------------------------------+
```

The two columns each take half of the width, as in 2.2. From the top:

- **Left:** `RereadLine`; `QuestionHeading`; `QuestionArea`, which scrolls; `ErrorLine`; `SendButton`; `BackButton`; `BackNote`. At the look over `BeginNote` stands between `QuestionArea` and `ErrorLine`.
- **Right:** "Your answers so far" and `AnswerList`, which scrolls. While a starting entry is asked for, the column has two parts: above, `TraitArea`, which scrolls, and `Reminder`; below, the heading and `AnswerList`. `TraitArea` and `AnswerList` share the height that is left 80 to 20.

### 18.2 What scrolls, and what always stays visible

This holds at 1280 x 720, at 1024 x 600 and at every size between and above.

| Always visible | Scrolls by itself |
|---|---|
| `TopBar`, `SaveLine`, `RereadLine`, `QuestionHeading`, `BeginNote`, `ErrorLine`, `SendButton`, `BackButton`, `BackNote`; `Reminder`; the heading "Your answers so far" | `QuestionArea`, `TraitArea`, `AnswerList`, and the inside of `WritingBox` |

- `ErrorLine` keeps the height of one line when it is empty, so that nothing moves when it is filled.
- When a question opens, `QuestionArea` is scrolled to its top, and then no further down than needed to show the control with the focus whole, and for `WritingBox` the count under it. The same happens whenever a control in it gets the focus.
- When a question opens, `AnswerList` is scrolled no further than needed to show the row of the open question.

**Measured** with Godot 4.8 and the default theme, in pixels:

| | 1024 x 600 | 1280 x 720 |
|---|---|---|
| height of `QuestionArea`; with the longest `SaveLine`, and `RereadLine` | 379; 271 | 499; 391 |
| the form of a starting entry | 395 | 395 |
| the form of the concept: the pack's guidance, box and count | 460 | 434 |
| height of `TraitArea`; with both lines | 360; 317 | 476; 434 |
| the 11 traits of `wizard-creation.md`, section 12 | 281 | 281 |
| `AnswerList` during a starting entry; with both lines | 90; 80 | 120; 108 |

- **The starting entry with 11 traits:** all 11 traits, the reminder and the writing box are seen together at both sizes, also while a save has failed. With names near 80 letters the traits need more, and `TraitArea` scrolls; the reminder stays.
- **A concept of 1,500 characters:** in its form the box is four lines high and scrolls inside. In `AnswerList`, at the look over, in the prompt area before the first roll, and on the record sheet it is shown whole, and that area scrolls.
- In the smallest window the first lines of the pack's guidance on the concept are above the edge of `QuestionArea` when the question opens. It can be scrolled with the mouse and with the keys.

### 18.3 The parts of a question

In `CreationScreen`, or `TopBar` where it says so:

| Name | Is | There when |
|---|---|---|
| `QuestionNumber` | "Question 5 of 17", in `TopBar`, where the prompt number and the count are in play | not at the look over |
| `RereadLine` | "Your starting entries were not changed. Read them again in case they mention what you changed." | from an answer with `reread_entries` true to the next accepted answer, also after "Continue" |
| `QuestionHeading` | the heading | always |
| `Guidance` | the pack's text for the question | it is not empty |
| `ErrorLine` | the line of a refused answer (18.7) | always; empty unless the last answer was refused |
| `SendButton` | the form's button; at the look over "Begin" | always |
| `BackButton` | "Back" | not at the first question |
| `BackNote` | "Going back drops what you have typed here and not kept." | with `BackButton` |

In `QuestionArea`, after `Guidance`, from the top. The headings and the texts of
`SendButton` are in `wizard-creation.md`, 10.2:

| Question | Controls and texts |
|---|---|
| `name` | `NameBox` |
| `concept` | `WritingBox`; `CharacterCount` |
| `character` | `NameBox`; `TypeChoice` or `FixedType`; `DispositionChoice` |
| `skill` | `NameBox`; `TypeChoice` or `FixedType` |
| `resource` | `NameBox`; `TypeChoice` or `FixedType`; `StationaryBox` |
| `tradition` | `NameBox`; `KindNote`, "A Tradition is always Magical." |
| `linked` | `KindChoice`: "A Character", "A Skill", "A Resource", as many as the pack allows, in its order; `KindNote`, "It is new and Magical, and comes on top of what you have made."; then, once a kind is chosen: `NameBox`; for a Character `DispositionChoice` and `HeirNote`, "They are not your Heir."; for a Resource `StationaryBox` |
| `entry` | `KindChoice` with the two kinds, each on a line of its own, or `FixedKind`; `WritingHeading`; `WritingBox`; "One sentence is enough." and `CharacterCount`; `NameHeading`; `NameBox` |
| the look over | `ReviewText` (18.6) |

- **Reused names** are the same controls as in 7.3 and 13.1. `KindChoice` is a holder of radio buttons like `TypeChoice`. Every radio button has the metadata `answer`: the value it sends.
- `FixedType` and `FixedKind` are the fixed value as text, "Mundane" or "An Encounter: mundane life, kept in a Relationship". With one of them there is no choice of that name.
- If the question has an accepted answer the form is filled with it: boxes, choices and tick box. Otherwise boxes are empty, nothing is chosen or ticked, also when only one kind can be chosen.
- `WritingHeading`, `NameHeading`, and for `linked` the text of `SendButton`, change at once when a kind is chosen.
- **Choosing another kind in `linked`** keeps the typed name. The controls of the other kind go away, and what was chosen or ticked in them is not sent.
- **Choosing another kind in `entry`** keeps the text and the name.
- `SendButton` sends what the form holds, without checking it. What was not chosen is left out of the answer, and the rules say what is missing.

### 18.4 "Your answers so far"

`AnswerList` has one row for each question, in order. The look over has no row.

| Question | Its row |
|---|---|
| answered | a button with the label and the answer, whole |
| the first one without an answer | a button, "Skill 3: not answered yet" |
| any later one | the same words as plain text, which cannot be pressed |

Each button has the metadata `answer`: the id of the question it opens. The row of the
open question has a border, like the step marked "Now" in 5.2.

| Kind | Reads, for example |
|---|---|
| `name` | "Name: Ines Marlow" |
| `concept` | "Concept: " and the text |
| `character` | "Character 3: Pim - Magical, neutral, Heir" |
| `skill` | "Skill 3: Call Fog - Magical" |
| `resource` | "Resource 1: The Ferry Office - Mundane, stationary" |
| `tradition` | "Tradition: Tidal Arithmetic" |
| `linked` | "Linked trait: a Character, The Drowned Clerk - Magical, hostile"; "a Skill, ..."; "a Resource, ..." |
| `entry` | "Starting entry 1: an Encounter in The Night Shift", and the text on the next line |

- Pressing a button opens its question. Text typed in the form and not kept is dropped without asking.
- **The row of the question that is already open** changes nothing: what is typed stays, nothing is saved, and the focus goes to the first control of the form.

### 18.5 The traits while writing a starting entry

`TraitArea` begins with the heading "Your traits so far". Under it is one line for each
trait of the wizard so far: Skills, Resources, the Tradition, Characters, each in the
order of the wizard's lists, so that the linked trait is the last of its kind. The lines
follow each other without extra space.

- A line is worded as in 10.2. There are no headings between the kinds, so the Tradition's line has the word Magical too: "[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk".
- The lines are text. They cannot be pressed, and nothing done to them puts text in the box.
- `Reminder` is right under the area: "Use at least one of these traits in your sentence. The game does not check." It never changes.

### 18.6 The look over

The heading is "Your wizard". `ReviewText` in `QuestionArea` has the headings and lines
of the record sheet (section 10) for "Name", "Concept", "Skills", "Resources",
"Traditions (all Magical)" and "Characters". A kind the pack does not ask for reads
"None". Then the heading "Starting entries", and for each, in the order of the questions,
its container, "Relationship: The Night Shift" or "Project: Make the Sums Hold", with the
text indented under it.

`BeginNote` reads "You can still change any answer. Once you begin, they stand." The rules
decide whether "Begin" succeeds; the button is always there and is never greyed out.

### 18.7 Refused answers

`ErrorLine` shows the line of `wizard-creation.md`, 10.5, beginning "Not accepted:".

- Everything typed, chosen and ticked stays, and so does the focus.
- The line goes away with the next accepted answer, or when another question is opened.
- For an error that 10.5 calls "any other", the form is also built again from the open question.

### 18.8 Keyboard and focus

| | At a question | At the look over |
|---|---|---|
| **On opening** | the first control of the form: `NameBox`, `WritingBox`, or the first button of `KindChoice` | `QuestionArea` |
| **Tab** | the controls of the form from top to bottom; `SendButton`; `BackButton`; `QuestionArea`; `TraitArea`; `AnswerList`; its buttons from top to bottom; round again | `QuestionArea`; `SendButton`; `BackButton`; `AnswerList`; its buttons; round again |
| **Enter in `NameBox`** | the same as `SendButton` | |
| **Enter in `WritingBox`** | a new line | |
| **Ctrl+Enter in `WritingBox`** | the same as `SendButton` | |
| **Enter or Space** elsewhere | presses the button, chooses, ticks | the same |
| **Esc** | nothing | nothing |
| **After an accepted answer** | the first control of what opens next (16.2, row 14) | `RollButton` |
| **After a refused one** | stays where it was | stays where it was |

- `QuestionArea`, `TraitArea` and `AnswerList` can have the focus themselves, so that they can be scrolled with the keys of section 11. A part that is not there is left out of the order.
- Up and Down move between the radio buttons of one choice, and between the buttons of `AnswerList`. A button that gets the focus is scrolled into view.
- After a choice in `KindChoice` the focus stays on the radio button that was chosen.
- One key press gives at most one answer, as in section 11. The Enter that keeps the last starting entry does not press "Begin".

## 19. Saving in the interface

When it is saved is in `save-and-resume.md`, section 5, and what is said when it fails in
its section 7. There is no save button, and nothing is shown when saving works.

### 19.1 The line about a failed save

`SaveLine` stands under `TopBar`, over the whole width of the window and above both
columns. It is the same node in creation, in play and at the end.

- It is there from a save that fails to the next one that works. It holds one of the three texts of `save-and-resume.md`, section 7, whole, wrapped. It is replaced when a later save fails with another text.
- It takes its height from the columns. It never scrolls and is never covered. It has at most two lines, also in the smallest window.
- It is a text: it does not take the focus, cannot be closed, and holds up nothing.
- A refused answer saves nothing, so it leaves the line as it is.

### 19.2 The line that says the game saves

`SaveNote` is the last line of the request area before the first roll (section 3). It is
left out while `SaveLine` is there.

### 19.3 After "Continue"

| Opens | Shown |
|---|---|
| creation in progress | the open question as in section 18, its form filled with its accepted answer if there is one; `RereadLine` if the save says so |
| a game before its first roll | section 3 |
| a game between two prompts | the roll area with the last roll; the prompt just answered, all its marks and reasons; the lines on what just happened; "Roll" |
| a game in a prompt | the same, with the open request and its step marked "Now" |
| a game in a succession | section 23: who died, how, who the player is now and the step; the open question; the lines on what just happened (23.8) |
| a finished game | section 9, with the cause, the count, the list and the final record |

- All of it comes from the save: the texts and steps from its copy of the pack, the marks from the events since the last roll, the lines on what just happened from those of the last action.
- **Not back:** typed text, ticks and choices not sent, an error line, the list "Who has died of age?", and the warning "This ends the game." What is shown is the open question itself, as when it was first asked.
- `SaveLine` is not there after "Continue", since no save has failed yet.
- The record sheet is at its top. The prompt area shows the step marked "Now"; in a succession it is at its top.

### 19.4 "Start over" when the end is not saved

If the last save failed, `StartOverButton` first saves once more. If that works, the start
screen follows. If not, `LeaveQuestion` takes the place of `EndArea`, beside the record
sheet and under `SaveLine`:

| Name | Is |
|---|---|
| `QuestionText` | "The end of this game is not saved. If you leave it now, you cannot read it again." |
| `GoBackButton` | "Go back". It has the focus, and Esc does the same: the ending is shown again |
| `LeaveButton` | "Leave it": the start screen |

Tab goes through the two buttons and the record sheet; Up and Down between the buttons.

## 20. What a test gives the scene

### 20.1 Before it enters the tree

| Property | Is | If it is not given |
|---|---|---|
| `pack_folder` | the folder of the pack | the pack of the launch option; without one the Ritual pack |
| `rng` | the generator | one is made, and `randomize()` is called on it |
| `save_folder` | the save folder. **Every test gives this or `data_folder`** | 20.3 |
| `launch_options` | the given options of `practice-pack.md`, 6.2, as a list of texts | the program reads them from Godot; any other scene has none |
| `data_folder` | the folder in which `saves` and `practice-saves` stand | `user://`, for the program only |
| `saves` | an object of the save rules for that folder, prepared by the test, for example with the reading, writing or renaming of `save-and-resume.md`, section 7, made to refuse | it is made from `save_folder` |
| `start_with` | `"ready_made"` or `"new_wizard"` (20.2) | `""`: the start screen |

A `save_folder` that is given wins, and then the options are not looked at. A
`pack_folder` that is given wins over the pack of the option (`practice-pack.md`,
section 9).

For reading, the scene has `game` and `creation`. Each is `null` while there is none.

Each test uses a save folder of its own under `user://`, with the process id and a number
in its name, and removes it at the end. To imitate closing and opening the program, a test
frees the scene and makes a new one with the same `save_folder` and `pack_folder` and a
**new** generator with another seed. Freeing the scene saves nothing.

### 20.2 Straight to a new game

With `start_with` the scene opens the start screen and at once does what pressing
`ReadyMadeButton` or `NewWizardButton` does, with the same code. It is not a way round
anything: with a saved game in the folder "Start another game?" is shown, and if the
button is not there nothing is pressed. In an empty folder the screen of play, or the
first question, is up to date when `add_child()` returns, and the first save is written.

### 20.3 A test that forgets the save folder

The owner's folders, `user://saves` and `user://practice-saves`, are used only if
`save_folder` and `data_folder` are empty **and the scene is the one the program was
started with**: in `_ready`, `get_tree().current_scene` is the scene itself. A scene that a test adds to the tree is not. (Both were tried with Godot
4.8.) The paths stand in one file in `scripts/ui/`.

Otherwise, with both empty, the scene reads and writes no save, loads no pack,
and shows only the text `NoSaveFolder`, "No save folder was given." None of the controls a
test looks for are there, so the test fails. It never plays on without saving, because
that would hide the mistake.

## 21. What the screens need from the rules

These are not promised, or not clearly, by the lists of what the rules offer
(`save-and-resume.md`, section 11, and `wizard-creation.md`, section 11). The interface
must not work them out itself.

| Needed | For | Asked of |
|---|---|---|
| The name a saved game would get if it were set aside now, `old-game-<n>.sav`, without renaming anything | `KeptLine` (17.3) | the save rules |
| Whether the saved game is still the one that was looked at before, by the rule at the end of `save-and-resume.md`, 9.1; "no saved game" and "could not be read" included | every button of the start screen (16.2, row 13) | the save rules. Setting aside already checks this for itself |
| With `save_failed`: whether this game has ever been saved. A game opened with "Continue" has been | which of the two texts `SaveLine` holds | the save rules |
| The limits a game or a creation uses, to read | the slots a line began with, the count under the box, the lines on a text or name that is too long | the saved data, or the game itself |

These are promised by the specs and not yet in `scripts/sim/game.gd`: a game made with a
given wizard, starting lines and limits, and a game made from a saved state. They come
with the rules orders.

**For Stage 3.** `succession.md`, 8 and 9.1, already gives the line, `slots` in the record,
whether the game has succession data, `line` in the summary, the events `wizard`, `slots`,
`container` `lost` and `step` `died`, and `succession_step`, `number`, `total` and
`too_many` in the requests. These are not in it:

| Needed | For | Asked of |
|---|---|---|
| **An event when a succession is over:** `{"event": "succession_over", "price", "steps_left"}`, described below | the lines "The succession is over. ..." and "The new Experiment completed a Project, ..." (23.6) | the game, and the check of a save, which must accept it in `visit_events` and `last_events` |
| **A reading of the succession that is going on:** a copy of `game.succession` as in `succession.md`, 9.1; `{}` when there is none; legal in every state | `traditions_held`, for the question of `choose_trait` | the game |
| `MIN_LINE_SLOTS` among the limits a game hands out | "fewer than 2" in the text for `no_slot_to_lose` | the game |
| The name of the last wizard of the line in a saved game | `ContinueLine` | the saved data, `game.line` |

The event `succession_over`:

- It is given once for each succession, in the action that ends it: after the last change the succession made, and before the `step` event of the step `die` and anything that follows. It is not given if the line ends in the succession.
- `price`: `"tradition"` or `"slot"` if one was lost, `"none"` if the new Experiment completed a Project.
- `steps_left`: true if, after "you die", a step or a pick is still to come in the prompt entry, inside the step that held `die` or after it, whether or not it can be carried out then. Otherwise false, and always false after an unpaid cost.
- It belongs to version 2 of the save, like the other new events, so it must be there before a save with a succession in it is made outside a test.

The interface cannot do without it. After "Uncheck nothing" the last action has no event
of its own at all, and after "Continue" nothing else would say that a succession has just
ended.

## 22. Building it in parts

Each part is one order, in this sequence, and leaves a game that can be played. Tests are
in `tests/`, with the scene helper in `tests/test_play_screen.gd`.

| # | Part | Needs first | Files in `scripts/ui/` | Cases |
|---|---|---|---|---|
| 1 | **The wizard and the limits of this game.** Name and concept from the wizard the game started with; "Name" on the sheet; "Before the first prompt"; limits passed in instead of read from `balance.gd`, by the fourth row of section 21; the wording of a trait moved to where creation can use it too | a game made with a given wizard, starting lines and limits | `wording.gd`, `record_sheet.gd`, `prompt_area.gd`, `request_area.gd`, `end_area.gd`, `play_screen.gd` | 1 to 39 as before; 89, with the wizard given to the game directly |
| 2 | **The start screen, saving and "Continue".** The three states of 17.2, the question of 17.3, saving after every action of play, coming back, "Start over", and section 20 with a save folder for every test. `NOT_SAVED` goes. "Make a new wizard" is left out until part 4. Until part 3, a button that finds a changed file, or cannot set the old one aside, only shows the start screen again | 1; the save rules; the first two rows of section 21 | new `start_screen.gd`; `play_screen.gd`, `wording.gd`, `ui_parts.gd` | 1, 36 to 38 as changed; 40 to 48, 78 to 81, 87, 88, 91 to 93, but for what needs creation |
| 3 | **When saving goes wrong.** `SaveLine`, `AsideFailed`, "Start without saving", `ChangedLine`, `LeaveQuestion` | 2; the third row of section 21 | `start_screen.gd`, `play_screen.gd`, `wording.gd` | 50 to 55, 82 to 86, 90, but for what needs creation |
| 4 | **The questions of creation.** The frame, every form, refused answers, the look over and "Begin", saving in creation. "Make a new wizard" appears | 2; the creation rules | new `creation_screen.gd` and `creation_form.gd`; `ui_parts.gd` and `request_area.gd`, to share the boxes and choices; `play_screen.gd`, `wording.gd` | 49, 56, 58 to 63, 69, 71, 73; what parts 2 and 3 left of creation |
| 5 | **Going back, and the traits in view.** `AnswerList`, `BackButton`, `RereadLine`, `TraitArea` and `Reminder`, the layout at both sizes, the whole keyboard path, and the third prompt | 3 and 4 | new `answer_list.gd`; `creation_screen.gd`, `creation_form.gd`, `wording.gd` | 57, 64 to 68, 70, 72, 74 to 77 |

When part 2 is merged, `README.md` must no longer say that games cannot be saved
(`save-and-resume.md`, section 15).

**Stage 3.** "Rules part 4" is part 4 of `succession.md`, section 16. The texts come from
`scripts/ui/succession_wording.gd`; one that is missing there is added there. The cases of
the parts before must still pass.

| # | Part | Needs first | Files in `scripts/ui/` | Cases |
|---|---|---|---|---|
| 6 | **The line on the sheet, at the end and on the start screen.** Section 24, section 25, the name under "Continue". A test plays the succession with the rules and opens the game between two prompts or at its end | rules part 4; `MIN_LINE_SLOTS` among the limits | `record_sheet.gd`, `end_area.gd`, `start_screen.gd`, `play_screen.gd`, `wording.gd`, `succession_wording.gd` | 33, 34 and 42 as changed; 117, 120, 121, 125 to 129; 122 with S |
| 7 | **What a prompt entry says about a death.** "You die", "Not paid: the wizard died", "Not carried out", the two reasons that leave out the succession, the lines of 23.6, `HeirNote`. The code that words them is tested with events and records given as data | 6; the event `succession_over` | `wording.gd`, `succession_wording.gd`, `request_area.gd` | the marks, reasons and lines of 95, 96, 98 to 100, 105 and 110, as data |
| 8 | **The succession.** `SuccessionArea`, every question of 23.4, what follows when it is over, the focus, holding a key. Adds `assets/packs/ritual/succession.json`, as in `succession.md`, 4.2 | 7; the reading of the succession; rules part 5 | new `succession_area.gd`; `play_screen.gd`, `request_area.gd`, `prompt_area.gd`, `succession_wording.gd` | 94 to 116, 118, 119, 122 to 124, 135, 136 |
| 9 | **Coming back, sizes and keys.** Mostly tests, and what they find: "Continue" at every question, a failed save, both window sizes, the whole keyboard path | 8 | those of parts 6 to 8, for faults | 130 to 134 |
| 10 | **The practice game.** As in `practice-pack.md`, section 13, with the pack and `README.md` | 9 | new `launch_options.gd`; `play_screen.gd`, `start_screen.gd`, `start_wording.gd` | 137, 138; practice cases 1 to 37 |

- Until part 8 the Ritual pack has no succession data, so a death on the screen still ends the game, and no question of a succession can come up in it.
- When part 8 is merged, "What you can play now" in `README.md` must say that an Heir takes over. Now it says that a game lasts 12 prompts only "if your wizard lasts that long".

## 23. The succession on the screen

What happens, the questions and every word are in `succession.md`, sections 5 and 10. This
section says where they stand. It is not a screen of its own: it is the screen of play,
with other content in the left column. The top bar and the record sheet stay as they are,
and the sheet shows after each answer what is left.

### 23.1 Layout

```
+--------------------------------------------------------------------------+
| Thousand Year Ritual                  Prompt 5     Answered: 6 of 12     |  top bar
+------------------------------------+-------------------------------------+
|+----------------------------------+| Record sheet                      ^ |
|| The first wizard has died.       || Name                              | |
|| Prompt 5, second entry asked...  || Wren                              | |  succession
|| You are now Wren.                || Concept of the first wizard       | |  area
|| Succession, step 2 of 5: Skills  || ...                               | |
|+----------------------------------+| Projects and Relationships        | |
+------------------------------------+ 5 of 5 slots used                 | |
| Prompt 5, second entry           ^ | ...                               | |
| The item is defective in some... v |                                   | |  prompt area
+------------------------------------+                                   | |
| Wren takes over and is no...     ^ |                                   | |
| Every Skill of the first...      | |                                   | |
| Your new wizard will have...     | |                                   | |
| Name your new Skill: 1 of 3      | |                                   | |  request area
| These can represent mundane...   | |                                   | |
| Name  [                        ] | |                                   | |
| Type  ( ) Mundane ( ) Magical    | |                                   | |
| [ Gain this Skill              ] v |                                   v |
+------------------------------------+-------------------------------------+
```

- `SuccessionArea` stands at the top of the left column from the first question of a succession to its last. It takes the place of `RollArea`, which is hidden meanwhile.
- `PromptArea` stays below it, with the prompt's heading, whole text and steps. So the text that said "you die" can be read during the succession.
- `RequestArea` is at the bottom, as always. The two share the height that is left 20 to 80.
- When the succession is over, `SuccessionArea` goes, `RollArea` is back with the last roll, and the shares are 45 to 55 again.

**So the death is noticed first.** The first question comes in the same moment as the
death, with no page or button between. What makes the death plain is the area at the
top: it was not there before, it has a border like the step marked "Now", its first line
is a heading, and it stands above the question. Between it and the question stand the
prompt's text and the lines on what was just taken away.

### 23.2 What scrolls, and what always stays visible

This holds at 1280 x 720, at 1024 x 600 and at every size between and above.

| Always visible, whole | Scrolls by itself |
|---|---|
| `TopBar`, `SaveLine`, `SuccessionArea` | `PromptArea`, `RequestArea`, `RecordSheet`, and the inside of `WritingBox` |

- `SuccessionArea` is as tall as its text and never scrolls. Long names wrap in it, and the other two areas get less.
- **`PromptArea`** is scrolled to its top when a succession begins, not to the step marked "Now", so that the prompt's text is seen. After that it stays where the player left it until the succession is over.
- **`RequestArea`** is scrolled to its top at each question, and then no further down than needed to show the first control: a box whole; an option button whole, or its top 80 pixels if it is taller than that.
- An option that gets the focus later is scrolled into view, or its top if it is taller than the area. It can be read to its end with the mouse wheel. With the keys, the same entries are read on the record sheet, which shows everything as it was until the question is answered.
- The record sheet stays where the player left it.

**Measured** with Godot 4.8 and the default theme, in pixels. "Usual" is a succession with
names like those of 23.9; "long names" are two of nearly 80 letters, and "wide names" two of
80 times the letter W.

| | 1024 x 600 | 1280 x 720 |
|---|---|---|
| `SuccessionArea`: usual; long names; wide names | 131; 188; 302 | 131; 188; 245 |
| `PromptArea`: usual; long names; wide names | 79; 68; 45 | 103; 92; 80 |
| `RequestArea`: usual; long names; wide names | 319; 273; 182 | 415; 369; 324 |
| the same three with the longest `SaveLine` | 276; 231; 140 | 372; 327; 281 |
| first question, from the first line to the end of `NameBox` | 292 | 266 |
| an Encounter, to the end of `WritingBox` | 267 | 241 |
| the Experiment, to the end of `WritingBox` | 296 | 270 |
| four containers of three entries of 500 letters each to give up: to the top of the first option; the whole question | 156; 2,815 | 156; 2,263 |
| four Projects of two such entries to keep: the same | 98; 1,929 | 98; 1,561 |
| "The line of wizards" with five wizards: usual; long; wide names | 267; 397; 657 | 267; 397; 553 |

- **With usual names and no failed save,** everything from the lines on what just happened to the first box is seen without scrolling, at both sizes. With `SaveLine` in the smallest window, the first of those lines is partly above the edge at the first question and at the Experiment.
- **Four containers to give up:** the question, the line about the last Relationship and at least 80 pixels of the first option are seen when it opens. The rest scrolls, and `SuccessionArea` stays.
- **Several Projects to keep:** the same.
- **A sheet with five wizards:** with wide names the section alone is taller than the smallest window. It scrolls with the sheet, and nothing beside it moves.

### 23.3 Who died, how, who you are now, and the step

`SuccessionArea` has a border and holds four texts, from the top. The first is a heading.
They are texts: none takes the focus.

| Name | Is, in `succession.md`, 10.1 | Made from |
|---|---|---|
| `WhoLine` | who: "The first wizard has died." | the last wizard but one of the line |
| `HowLine` | how: "Prompt 5, second entry asked for a cost: lose a Resource. Nothing was left that could pay it." or "Prompt 5, second entry said that you die." | that wizard's `death` |
| `NowLine` | now: "You are now Wren." | the last wizard of the line |
| `StepLine` | where: "Succession, step 2 of 5: Skills" | `succession_step` of the open request |

- They are made again from the rules after every answer, and are there at every question, also after a refused answer and after "Continue".
- The names of the steps are "The Heir takes over", "Skills", "Relationships", "Projects" and "The price". Step 1 asks nothing, so `StepLine` never shows its name. The line that it has happened is the one that begins "Wren takes over" (23.6).
- In a second succession they name the second wizard and the third.

### 23.4 The questions

`RequestArea` holds, from the top. The first four names hold in every request of play, not
only in a succession:

| Name | Is | There when |
|---|---|---|
| `HappenedLines` | holds the lines on what just happened (6.1, 23.6) | always; it can be empty |
| `SuccessionText` | the pack's `text` | at the first question of a succession, that is `succession_step` 2 and `number` 1, and the text is not empty |
| `QuestionHeading` | the question | a request is open |
| `QuestionNotes` | holds the lines under the question, in the order of the table below | a request is open; it can be empty |
| the controls | those below | |
| `ErrorLine` | "Not accepted: ...", as in 7.4 | empty unless the last answer was refused |

Every request of `succession.md`, 5.1. The control names are those of 13.1 and 18.3:

| Request | `QuestionHeading` | `QuestionNotes` | Controls, from the top |
|---|---|---|---|
| `create_trait` | "Name your new Skill: 2 of 3" | the pack's text for Skills | `NameBox`; `TypeChoice` with "Mundane" and "Magical", none chosen, or `FixedType` if the pack fixes the type; `SendButton` "Gain this Skill" |
| `write_entry`, step 3 | "Write one sentence: an Encounter, 1 of 2" | the pack's text for this Encounter | `WritingBox`; "One sentence is enough." and `CharacterCount`; `SendButton` "Keep this sentence" |
| `write_entry`, step 4 | "Write one sentence: an Experiment" | the pack's text for the Experiment; "If it completes a Project, the line loses neither a Tradition nor a slot." | the same |
| `place_entry`, step 3 | "Which Relationship does this go in?" | the sentence | `Options`: "The Bookshop (1 of 3)" for each; `NameBox`; `SendButton` "Start a new Relationship" |
| `place_entry`, step 4 | "Which Project does this go in?" | the sentence | the same, with "Start a new Project" |
| **`keep_project`** | "Keep which Project? The others are lost, and nothing goes to the Archive." With only one: "You keep your only Project." | none | `Options`: "Keep Prove It Was Real (2 of 3)", then each entry's text on a line of its own, or "empty" |
| `uncheck_after_completion` | "Prove It Was Real is complete. You may uncheck one Magical Skill or Tradition." | none | `Options`: "Uncheck: ..." for each; "Uncheck nothing" |
| `give_up_container` | "The line has 3 slots, and 4 Projects and Relationships. Give one up." | "Your last Relationship stays.", if an active Relationship is not among the options | `Options`: "Give up the Project Answer the Knocking", then each entry's text, or "empty" |
| `save_entry` | "Family is being given up. Save one entry to the Archive?" | none | `Options`: each entry's text; "Save nothing" |
| `drop_archived` | "The Archive is full. Which entry makes room for this one?" | the entry to be saved | `Options`: each archived entry's text; "Keep the Archive as it is, and save nothing" |
| `choose_trait` | "The first wizard held 2 Traditions. Lose which?" | none | `Options`: "Lose: Patient Book-Magic (Magical, checked)" for each |

- The numbers of `create_trait` and `write_entry` are `number` and `total` of the request, and are shown also when `total` is 1. The place of an Encounter has no number.
- The first number in `give_up_container` is the record's `slots`, and the second that number and `too_many` together. The number in `choose_trait` is `traditions_held` (section 21).
- A pack text that is empty is left out, and leaves no gap.
- `Options` has the buttons in the request's order, each with its `answer`. `new` is never one of them: it is `SendButton`, as in 13.1. If `new` is the only place, there are no option buttons.
- Nothing is chosen, filled in or pressed for the player, also when there is only one option. Boxes hold no example.
- Which entry goes in which box, whether the first Encounter is about the previous wizard, and whether the second names a Resource or a Character are not checked, and nothing says so.
- Nothing can be declined but where the table has a "nothing" or "Keep the Archive as it is" button, and nothing asks for confirmation.

### 23.5 Keyboard and focus

As in section 11. For each question:

| Question | Focus on opening | Tab, then round again | Enter | Ctrl+Enter |
|---|---|---|---|---|
| `create_trait` | `NameBox` | `NameBox`, "Mundane", "Magical", `SendButton`, `PromptArea`, `RecordSheet`. With `FixedType` the two are left out | in `NameBox` as `SendButton`; on a radio button chooses it; on `SendButton` sends | as Enter |
| `write_entry` | `WritingBox` | `WritingBox`, `SendButton`, `PromptArea`, `RecordSheet` | in `WritingBox` a new line; on `SendButton` sends | in `WritingBox` as `SendButton` |
| `place_entry` | the first option; if there is none, `NameBox` | the options, `NameBox`, `SendButton`, `PromptArea`, `RecordSheet` | on an option gives that answer; in `NameBox` as `SendButton` | as Enter |
| `keep_project`, `uncheck_after_completion`, `give_up_container`, `save_entry`, `drop_archived`, `choose_trait` | the first option | the options, `PromptArea`, `RecordSheet` | gives that answer | as Enter |

- **Esc** does nothing at any question of a succession. There is no way back.
- **Space** does the same as Enter on buttons and radio buttons, and types a space in a box.
- **Up and Down** move between the options, and between the two radio buttons, and stop at the ends. In `PromptArea` and `RecordSheet` they scroll.
- **After an accepted answer** the focus is on the first control of what opens next: the next question, `RollButton`, or `HistoryList` at the end (16.2, rows 26 and 28 to 31).
- **After a refused answer** it stays where it was, and `RequestArea` scrolls to show `ErrorLine`.
- **Holding a key through the death answers nothing.** From the press that leads to the death until the next new press, repeats of a held key reach no control: they do not send the first form, choose a type or type anything into its box. This is the rule of section 11, and it holds for "Roll", an option, `NameBox` and Ctrl+Enter in `WritingBox` alike.

### 23.6 What just happened

`HappenedLines` has the lines of 6.1, in the order of the events, with these for a
succession. The words are those of `succession.md`, 10.2:

| Event of the last action | Line |
|---|---|
| `wizard`, `died`; `step` with `died` | none: `SuccessionArea` says it |
| `wizard`, `took_over` | "Wren takes over and is no longer a Character. You have no Heir now. If you die without one, the line ends." |
| `trait`, `lose`, of Skills, after `took_over` in the same action | one line for all of them, where the first stands: "Every Skill of the first wizard is lost." |
| `container`, `lost`, of Relationships | one line for all of them, where the first stands: "Every Relationship of the first wizard is lost. Nothing goes to the Archive." |
| `container`, `lost`, of a Project | "Learn to Read the Grimoire is lost." for each |
| `entry`, `lost`, if its container has `lost` in the same action | none |
| `trait`, `lose`, of a Tradition | "Patient Book-Magic is lost.", as in 6.1 |
| `slots` | "The line loses a slot for good. It has 4 slots now." |
| `succession_over` with `price` `"none"` | "The new Experiment completed a Project, so the line loses neither a Tradition nor a slot.", then the next line |
| `succession_over`, after an unpaid cost | "The succession is over. The rest of the prompt is skipped. Roll to go on." |
| the same, after "you die", with `steps_left` | "The succession is over. The prompt goes on." |
| the same, without `steps_left` | "The succession is over. Roll to go on." |

- What happened before the death in the same action comes first: "Your Experiment is in Starve the Lodger."
- A container that is given up for lack of slots has the lines of 6.1, and so have its entries.
- "The first wizard" in these lines is the wizard who died in this succession, by name if they have one. Which kind of death it was is in their `death`.
- After an answer that changes nothing yet, such as a sentence that waits for its place, there is no line.
- If the game ends in the action, the end is shown and not these lines.

### 23.7 When it is over

| | After an unpaid cost | After "you die", a later step asks | After "you die", nothing more is asked |
|---|---|---|---|
| Left column | `RollArea` with the last roll, `PromptArea`, `RequestArea`, in the shares of 2.2 | the same | the same |
| The step that killed | "Not paid: the wizard died"; those after it "Not carried out" | "Done". If the step that held `die` has more to do, "Now" | "Done" |
| `PromptArea` | at its top | shows the step marked "Now" | at its top |
| `HappenedLines` | those of the last answer, ending with the line that it is over | the same, then "Skipped: ..." for steps that were skipped on the way | the same |
| Below them | "Roll", and "Someone has died of age" if the rules allow it | the question of that step, in its usual words | as after an unpaid cost |
| Focus | `RollButton` | the first control of that question | `RollButton` |
| Count in `TopBar` | one higher | unchanged until the prompt entry is finished | one higher |

- Nothing more is asked after "you die" if no step follows, or if all that follow are skipped or need no answer.
- There is no closing entry, and so no row "Write about this prompt".
- If a later step kills the new wizard too, and there is an Heir by then, the next succession begins as in 23.1. Without one the end is shown.
- If the prompt limit is reached, or the line ends for want of a slot, the end is shown at once.

### 23.8 Coming back in the middle

"Continue" opens the screen of play with the question that was open, as in 19.3.

| Shown | Made from |
|---|---|
| `SuccessionArea` | the line and the open request |
| `HappenedLines` | the events of the last action |
| `SuccessionText` | the open request and the saved copy of the pack |
| the question and its controls | the open request, the record, and `traditions_held` |
| the marks in `PromptArea` | the events since the last roll |

- Everything reads as before the window was closed. What was typed, chosen and not sent is gone, and so is an error line.
- `PromptArea`, `RequestArea` and the record sheet are at their tops, `RequestArea` as in 23.2. The focus is as on opening in 23.5.
- Under "Continue" on the start screen stands the name of the wizard now playing: during Wren's succession of the first wizard, "Wren. Prompts answered: 6 of 12."
- Right after a succession, before the next roll, the lines that it is over are there again.

### 23.9 One succession on the screen

The succession of `succession.md`, section 11, with the same answers. In turn 7 the player
writes the Experiment and presses "Starve the Lodger (1 of 3)". The first wizard cannot
lose a Resource and dies. `RollArea` gives way to `SuccessionArea`:

```
The first wizard has died.
Prompt 5, second entry asked for a cost: lose a Resource. Nothing was left that could pay it.
You are now Wren.
Succession, step 2 of 5: Skills
```

The first three lines stay until question 10 is answered. In `PromptArea` step 1 reads
"Done" and step 2 "Not paid: the wizard died".

| # | `StepLine` | `HappenedLines` | `QuestionHeading` | The player |
|---|---|---|---|---|
| 1 | step 2 of 5: Skills | "Your Experiment is in Starve the Lodger." "Wren takes over and is no longer a Character. You have no Heir now. If you die without one, the line ends." "Every Skill of the first wizard is lost." Under them `SuccessionText`, "Your new wizard will have access to the same Resources and Characters as well as the Archive." | "Name your new Skill: 1 of 3" | types "Mend a Spine", Tab, Enter on "Mundane", `SendButton` |
| 2 | the same | "Mend a Spine is gained." | "Name your new Skill: 2 of 3" | "Hear Paper Breathe", Magical |
| 3 | the same | "Hear Paper Breathe is gained." | "Name your new Skill: 3 of 3" | "Lie About the Till", Mundane |
| 4 | step 3 of 5: Relationships | "Lie About the Till is gained." "Every Relationship of the first wizard is lost. Nothing goes to the Archive." | "Write one sentence: an Encounter, 1 of 2", with "Create an Encounter involving your previous wizard." | the sentence, Ctrl+Enter |
| 5 | the same | none | "Which Relationship does this go in?" No options, and the focus in `NameBox` | "The Bookshop", Enter |
| 6 | the same | "Your Encounter is in The Bookshop." | "Write one sentence: an Encounter, 2 of 2", with "Create an Encounter with either a Resource or another Character." | the sentence, Ctrl+Enter |
| 7 | the same | none | "Which Relationship does this go in?" "The Bookshop (1 of 3)" | Tab to `NameBox`, "People Who Ask", Enter |
| 8 | step 4 of 5: Projects | "Your Encounter is in People Who Ask." | "Keep which Project? The others are lost, and nothing goes to the Archive." "Keep Learn to Read the Grimoire (2 of 3)", "Keep Prove It Was Real (2 of 3)", "Keep Starve the Lodger (2 of 3)", each with its two Experiments | Down, Enter |
| 9 | the same | "Learn to Read the Grimoire is lost." "Starve the Lodger is lost." | "Write one sentence: an Experiment", with "Create a new Experiment." and "If it completes a Project, the line loses neither a Tradition nor a slot." | the sentence, Ctrl+Enter |
| 10 | the same | none | "Which Project does this go in?" "Prove It Was Real (2 of 3)" | Tab to `NameBox`, "Answer the Knocking", Enter |

Then `SuccessionArea` is gone. `RollArea` shows "d10: 2   d6: 1" and the rest of the roll
of turn 7. The request area reads:

```
Your Experiment is in Answer the Knocking.
The line loses a slot for good. It has 4 slots now.
The succession is over. The rest of the prompt is skipped. Roll to go on.
[ Roll                          ]
[ Someone has died of age       ]
```

"Roll" has the focus, and the top bar reads "Answered: 7 of 12". The sheet has "Name" with
"Wren", "4 of 4 slots used", "The line began with 5." and "Heir: none. If you die now, the
line ends."

## 24. The line on the record sheet

The words are those of `succession.md`, 10.5 and 10.6. Every text is one line of the sheet,
and none can be pressed or takes the focus.

### 24.1 The line of wizards

A section right under "Characters" and the line on the Heir, with the heading "The line of
wizards" and one row for each wizard, in order. It is there from the start of the game, with
one row.

| The wizard | Row |
|---|---|
| died by an unpaid cost | "1. The first wizard: died on prompt 5, second entry, unable to lose a Resource". The costs of a choice are joined with "or": "unable to check a Skill or lose a Resource" |
| died by "you die" | "2. Wren: died on prompt 7, first entry, because the prompt said so" |
| is playing | "3. Orla Finch: the wizard now" |
| is the last after the end, and did not die | "3. Orla Finch: the last of the line" |

- All rows are shown, however many there are. They wrap, and the sheet scrolls. Heights with five wizards are in 23.2.
- During a succession the new wizard is already "the wizard now", and "Name" at the top of the sheet is theirs.

### 24.2 The names, the Heir and the slots

| Name | Is | There when |
|---|---|---|
| `ConceptHeading` | "Concept", or "Concept of the first wizard" once there is a second | always |
| `SlotsLine` | "3 of 4 slots used": the active containers, and the record's `slots` | always |
| `SlotsBeganLine` | "The line began with 5.", on a line of its own under `SlotsLine`. The number is the game's limit `MAX_ACTIVE_CONTAINERS` | `slots` is less than that |
| `HeirLine` | "Heir: Wren", or "Heir: none. If you die now, the line ends.", right under the last Character, or under "None" | the game has succession data |
| `LineHeading`, `WizardRow1`, `WizardRow2` and so on | the heading and the rows of 24.1; the number is the wizard's | the game has succession data |

- The Heir is the living Character with `is_heir`. The word "Heir" in the Character's own line stays (10.2).
- A Character who became the wizard is in no trait section, neither among the living nor the dead. As the linked trait of a Tradition they are still named.
- A dead Heir is not the Heir any more, so the line reads "Heir: none. ...", while their own line keeps the word, as before.
- When a new Heir is named, `HeirLine` names the new one.
- What a succession took away is under "Given up and lost" like everything else, Skills under "Skills" with "LOST".

## 25. The end of a line

### 25.1 The parts

`EndArea` keeps the parts and the order of section 9. Two more texts have names:

| Name | Is |
|---|---|
| `CauseLine` | why the game ended, from the table in section 9 |
| `CountLine` | "Prompts answered: 7 of 12" |

- The wizard named for `unpaid_cost` and `prompt_death` is the last of the line. For `no_slot_to_lose` the first name is that of the last wizard but one, and the second the last. A wizard without a name is "the first wizard", with a capital at the start of a sentence.
- In the text for `no_slot_to_lose`, "had 2 slots" is the record's `slots` and "fewer than 2" the limit `MIN_LINE_SLOTS`.
- Only `HistoryList` scrolls. With two wide names of 80 letters and the text for `no_slot_to_lose`, all that stands above the list takes 328 pixels in the smallest window.

### 25.2 "What you wrote", by wizard

In a game with succession data `HistoryList` has a heading over the lines of each wizard who
wrote something, in the order of the line: `WriterHeading1`, `WriterHeading2` and so on,
with the wizard's number.

| The wizard | Heading |
|---|---|
| has no name | "The first wizard" |
| has a name | "Wren, wizard 2 of the line"; a first wizard with a name, "Ines Marlow, wizard 1 of the line" |

- Which wizard a line belongs to is its `wizard`. The sentences of a succession are the new wizard's.
- Under the heading the lines read as in section 9: "Prompt 5, second entry - Encounter" and the text, and "Before the first prompt - ..." for starting entries. Oldest first.
- A wizard who wrote nothing has no heading. They are still in "The line of wizards" on the sheet.
- The headings are text size 20, like the others, and take no focus. The list has the focus, as before.

## 26. The practice game

What it is, and every word, is in `practice-pack.md`. Without the option nothing in this
section is seen.

### 26.1 `PracticeLine`

It is a text on the start screen, in "Start another game?" and in "The old game could not be
put aside.", at the places given in 17.2 to 17.4.

- It has the width of the column, wraps, and is two lines high at both window sizes (49 pixels). It never scrolls, and takes its height from `PackErrors` if that is there.
- It takes no focus. Focus, Tab and keys are those of 17.5.
- In play and at the end the pack's name in `TopBar` says which game it is.

### 26.2 `UnknownOption`

If the program was started with an option that is not known, the scene holds only this text:
the two lines of `practice-pack.md`, 6.3, from the top of the window and over its whole
width, wrapped. The option is shown as plain text, as it was typed.

- There is no `StartScreen`, no `TopBar`, no button and no other control. `game` and `creation` are `null`.
- Nothing has the focus, and no key does anything. The player closes the window.
