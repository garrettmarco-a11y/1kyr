# Spec: the play screen

Stage 1. Covers the one screen of the game: starting, rolling, carrying out a
prompt's steps, writing, the record sheet, and the end. Interface code goes in
`scripts/ui/`. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `traits-and-costs.md`: traits, legal payments, death by cost.
- `projects-relationships-archive.md`: slots, entries, completion, giving up, the Archive.
- `prompts-and-movement.md`: dice, the marker, visits, the order steps run in, the requests, game end.
- `prompt-pack-format.md`: the files, the fields of each step, the ready-made wizard's data.

An **entry** is an Experiment or an Encounter. A **prompt entry** is the first,
second or third part of a prompt.

## 1. The screen shows, the rules decide

- The screen reads the state, the open request and the record from the rules, shows them, and sends back the player's answer. After every accepted action it reads them all again. It never changes the record itself.
- It offers exactly the options in the request, in the request's order. It never adds, removes, greys out or picks one, even when there is only one.
- It does not check an answer first. Names, texts and missing types are sent as they are, and the rules' error is shown (section 7.4).
- It draws nothing at random. It makes one `RandomNumberGenerator` when the program starts, calls `randomize()` on it, and passes it to the rules.
- Ids are never shown. Everything is shown by its display name.
- Names and entries typed by the player are shown as plain text: `[b]` appears as `[b]`.
- Wording in quotation marks below is what the screen says. Names, numbers and texts in the examples are filled in from the record.

What the screen reads:

| From | What |
|---|---|
| `prompts-and-movement.md` | the state (7.1), the roll result (4), the open request (10), the count (6), the summary (11.3) |
| the result of the last action | for each step finished since then, in order: its position, its kind, and `done` or `skipped`; and the traits, containers and entries changed |
| the record | every trait, container and entry in every state, and the Archive |
| the rules, in `ready_to_roll` | which Characters can be declared dead of age |
| the loaded pack | prompt texts, step lists, the prompt limit, whether it wraps, the concept, the Characters' `description` |
| `balance.gd` | limits it displays, such as the number of slots |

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
- **Roll area:** as tall as its text. Never scrolls.
- **Prompt area** and **request area** share the rest of the left column, 45 to 55. Each scrolls by itself when its content is too tall.
- **Record sheet:** scrolls by itself. The page as a whole never scrolls, and nothing scrolls sideways: long lines wrap, and a long word without spaces is broken.
- So the prompt, its steps, the request and the sheet are all on the screen at once, at every size.
- When a new request opens, the prompt area scrolls to show the step marked "Now", and the request area scrolls to its top. The record sheet stays where the player left it.

## 3. The start

The game opens straight on this screen, with a new game in `ready_to_roll`. There
is no title screen or menu.

| Area | Shows |
|---|---|
| Roll area | "No roll yet. You start on prompt 1." |
| Prompt area | heading "Your wizard"; the pack's concept; "Your Characters, Skills, Resources and first entries are on the record sheet. Roll to find your first prompt." |
| Request area | the button "Roll", with the focus; "Someone has died of age" (section 5.3); the line "This version does not save. Closing the window ends the game." |
| Record sheet | the whole ready-made wizard |

**If the pack does not load,** no game starts. In place of the whole screen there is
the heading "The prompt pack has mistakes" and every error, one to a line, in the
form and order given in `prompt-pack-format.md`. The list scrolls. There is no
"Roll" button. The player corrects the file and launches again.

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

- Only the numbered rows have marks. Indented lines have none, because requests and reports name the outer step.
- When a step inside a row is skipped but the row itself is done, the row reads "Done" and the reason is added at its end: "Part skipped: you have no Experiment to lose."
- A `create_character` that finished without a request, because somebody fits, reads "Done. You already have one."
- A **closing entry** gets a row of its own at the end, "Write about this prompt", marked "Now" when its first request opens. It is not shown earlier, because the rules decide only then whether it is needed.

Reasons for a skip:

| Skipped | Reason shown |
|---|---|
| `condition` | "no Project was completed on this visit", "no Magical Character was killed on this visit" or "you do not have more Relationships than Experiments" |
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

The screen only words the reason. That the step was skipped comes from the rules.

### 5.3 Someone has died of age

In `ready_to_roll`, if the rules say that anyone can be declared dead of age, the
button "Someone has died of age" is under "Roll". It opens the list "Who has died
of age?" in the request area, with a button for each Character the rules name and
"Nobody". Picking one declares it; "Nobody" or Esc goes back. Either way "Roll" is
shown again.

## 6. The request area

From top to bottom:

1. **What just happened:** one line for each change made by the last answer, for example "A Modest Savings Account is lost." (6.1).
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

They are listed in the order they happened and replaced after the next accepted
answer. After the last step they stay above the "Roll" button.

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

If nothing can pay there is no request: the game is over (section 9).

### 7.3 Typing requests

Each is a small form, sent with one button.

| Request | Question | Form | Button |
|---|---|---|---|
| `create_trait` | "Name your new Skill" / "Resource" / "Tradition" | name; type; for a Resource, the tick box "Stationary: it cannot be moved" | "Gain this Skill" / "Resource" / "Tradition" |
| `create_character` | "Who are they?" With `to_be_killed`: "Nobody fits. Create the Character who dies." | name; type; disposition; if `may_be_heir`, the tick box "Make them the Heir (Magical Characters only)", followed by "Wren is the Heir now." if there is one | "Create this Character", or "Create them, and they die" |
| `write_entry` | "Write one sentence: an Experiment" or "... an Encounter" | the writing box (7.3.1) | "Keep this sentence" |
| `place_entry` | "Which Project does this go in?" or "Which Relationship ...", then the entry's text | a button for each container listed, "Family (1 of 3)"; if `new` is listed, a name box after them with the button "Start a new Project" or "Start a new Relationship" | the buttons themselves |

- **Type** is two radio buttons, "Mundane" and "Magical"; **disposition** is three, "Friendly", "Neutral" and "Hostile". None is chosen to begin with. If the step fixes one, it is shown as text and cannot be changed. A Tradition has no type choice.
- Tick boxes start empty.
- The boxes are empty to begin with, with a label beside them and no example text in them.

#### 7.3.1 The writing box

- Four lines high; it scrolls inside when there is more.
- Under it: "One sentence is enough." and a count, "62 of 500 characters", from the limit in `balance.gd`. It counts as the rules do, without white space at the ends.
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

Nothing else asks for confirmation: not paying, losing, killing (even the Heir),
declining, saving nothing, rolling, declaring a death of age, starting over, or
closing the window. The screen does not foresee a death by cost. It cannot be
picked, and the rules report it only when a cost cannot be paid.

## 9. The end

When the state becomes `game_over` the end is shown at once. The top bar and the
record sheet keep their places. The left column holds, from the top:

1. The heading "The game is over".
2. The cause, from the summary:

   | Reason | Text |
   |---|---|
   | `unpaid_cost` | "Prompt 3, third entry asked for a cost: lose a Resource. You had nothing left that could pay it, so your wizard died." For a choice, its costs are joined with "or" |
   | `last_relationship_lost` | "On prompt 3, second entry you gave up your last Relationship. Your wizard lost touch with reality." |
   | `prompt_limit` | "You have answered all 12 prompts of this game." |
   | `no_entries_left` | "No prompt has an entry left for you." |

3. "Prompts answered: 7 of 12".
4. The heading "What you wrote", and every line of the summary's history, oldest first, each as "Prompt 8, first entry - Encounter" and the whole text under it. This list scrolls; everything else in the column stays in view.
5. The button "Start over".

- Sentences whose entry was later lost, dropped or never placed are in the list like the others.
- With no history, the list reads "The game ended before you wrote anything."
- The record sheet shows the final record from the summary, headed "The record at the end".
- The ready-made wizard's first entries are on the sheet and not in the list, since the player did not write them.
- The focus is on the list, not on "Start over", so that a stray key press does not throw the text away.

**Start over** makes a new game from the same pack with the same generator, not
seeded again. The screen is then as in section 3: nothing from the last game is left
in the roll area, the prompt area, the forms or the sheet, and both columns are
scrolled to the top. It is offered only here.

## 10. The record sheet

It is always shown, in every state, and is for reading only: nothing on it can be
pressed.

### 10.1 Sections, in order

| Section | Shows |
|---|---|
| Concept | the pack's concept |
| Projects and Relationships | "4 of 5 slots used"; each active container in the order made; then "Free slot" once for each slot not used |
| Skills, Resources, Traditions, Characters | one section each: every trait there has ever been |
| Archive | "2 of 4 entries"; each entry, oldest first, with its kind |
| Completed Projects | each with its three Experiments |
| Given up and lost | the names of lost containers, with their kind; then every lost entry, with its kind and the container it was last in |

- A container reads "Relationship: Family (1 of 3)" with its entries, whole, indented under it. With none, "empty". A Relationship with three entries reads "(3 of 3, full)".
- An empty section stays, with "None".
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
| linked trait of a Tradition | "linked to A Water-Stained Grimoire" |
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
| Esc | "Go back" in section 8, "Nobody" in 5.3; otherwise nothing |

- **Rolling:** in `ready_to_roll` "Roll" has the focus, so Enter or Space rolls. There is no single-letter shortcut.
- **A new request** puts the focus on its first control: the first option, or the first box to type in. The exceptions are section 8 and section 9.
- **One key press gives at most one answer.** Holding Enter down does not answer the next request too.
- The control with the focus has a visible outline.

## 12. One full turn

The Stage 1 pack and the ready-made wizard, with a generator whose seed is 1. The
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

- The play screen is the project's main scene. Made without parameters, it uses the Stage 1 pack and a generator of its own.
- Before it enters the tree, a test can give it another pack folder and another generator. Nothing else is needed: a small pack in `user://` can hold any wizard and any steps. A pack of one prompt that wraps makes every roll land on prompt 1.
- After an action the screen is up to date before the call returns, except for sizes, which Godot sets on the next frame.
- These nodes have these names. The builder chooses the rest:

| Name | Is |
|---|---|
| `TopBar`, `RollArea`, `PromptArea`, `RequestArea`, `RecordSheet` | the areas in 2.2 |
| `RollButton`, `AgeButton`, `StartOverButton` | their buttons |
| `Options` | the holder of the option buttons. Each has the metadata `answer`: the id, number, or word such as `none` that it sends |
| `NameBox`, `WritingBox`, `SendButton`, `ErrorLine` | the form's parts. For `place_entry`, `SendButton` is "Start a new ..." |
| `TypeChoice`, `DispositionChoice`, `StationaryBox`, `HeirBox` | the form's other parts |
| `GoBackButton`, `EndGameButton` | the two in section 8 |
| `EndArea`, `HistoryList` | the end |
| `PackErrors` | the list in section 3 |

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

The two interface acceptance lines of Stage 1 are cases 1 to 9 (**launch**) and 31 to
37 (**end**).

| # | Start | Do | Expected |
|---|---|---|---|
| 1 | real pack | load the main scene | concept, three Characters, three Skills, four Resources, one Tradition and four entries are on the sheet; "4 of 5 slots used"; "Free slot" once; `RollButton` has the focus; no `Options` |
| 2 | real pack, seed 1 | press `RollButton` | "d10: 8", "d6: 1", "+7", "prompt 8, first entry"; the prompt's text equals the pack's; no `RollButton` |
| 3 | the same | play section 12 | every step as in its table; after it the count shown is 2 and `RollButton` has the focus |
| 4 | case 3 | press `RollButton` | "d10: 10", "d6: 6", prompt 1, first entry |
| 5 | one prompt for each request kind in 7.2 and 7.3 | open the request | the `answer` values of the buttons, `new` included as `SendButton`, equal the request's options, in order |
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
| 33 | one prompt: `check_skill`; a wizard with no Skill, Resource or Tradition | roll | the end, with "check a Skill"; "The game ended before you wrote anything."; `StartOverButton` is there |
| 34 | the same: a choice of `check_skill` or `lose_resource` | roll | the cause reads "check a Skill or lose a Resource" |
| 35 | one prompt, two entries: write, then `lose_entry` that sentence and write again; limit 2 | play | the lost sentence is in the list, and on the sheet as lost |
| 36 | case 31 or 33 | look at the focus; press `StartOverButton` | the focus was not on it. Afterwards everything shown equals the same pack freshly loaded: count 0, no roll, no history, empty forms |
| 37 | case 36 | roll and play to the end again | the second list holds only the second game's sentences |
| 38 | a pack folder with two mistakes | load the scene | `PackErrors` shows both; there is no `RollButton` |
| 39 | the files in `scripts/ui/` | search them | no call to `randi`, `randf`, `randi_range` or `randf_range` |

### 13.3 Checks for a person

Needed because a test cannot judge whether something can be read or feels right. Use a
Windows desktop build or run the project.

**Launch and play** (acceptance: read the prompt, carry out its steps, type an entry,
see the sheet, roll again)

1. Launch the game. The wizard's concept and the record sheet are there, and it is plain that the first thing to do is roll.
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
13. Press "Start over". The ready-made wizard is back as in check 1, with nothing left of the last game.
14. Listen and look throughout: no sound, no picture, and no text offered for you to use as your own.

## 14. Not in this stage

Wizard creation, heirs taking over, lasting effects, saving, export, sound, final
art, undo, settings, a menu, and editing the record by hand.

## 15. Open questions

Each has a default, used above, so building can go on.

1. **Window size.** Default: 1280 x 720 at launch, 1024 x 600 at the smallest.
2. **Text size.** Default: fixed at 16 px, with no setting. On a very sharp display this may be small.
3. **Picking an option answers at once.** Default: yes, with no undo, since only a choice that ends the game is confirmed. A slip of the mouse therefore stands.
4. **Closing the window or starting over loses the game's text.** Default: not confirmed, and the start says that nothing is saved. A confirmation would be a small addition.
5. **Enter in the writing box.** Default: a new line, with Ctrl+Enter to finish, because an accepted sentence cannot be changed.
6. **The order of the record sheet.** Default: the five slots first, since they are the choice this stage tests, then traits.
7. **The sheet cannot be pressed.** Default: options are picked only in the request area. Picking a trait on the sheet itself could come later.
8. **Declaring a death of age.** Default: a button under "Roll", in keeping with `prompts-and-movement.md`.
9. **Warning of a death by cost.** Default: none before it happens. The rules mark only the last Relationship.
10. **The ready-made wizard's first entries at the end.** Default: on the final record, not in "What you wrote".
11. **Two things the screen needs that the rules' specs do not promise outright:** the position of each finished or skipped step (`prompts-and-movement.md`, 8.1, promises only its kind), and the list of Characters who can be declared dead of age. Default: the rules give both, the position in the same form as a request's `step`.
