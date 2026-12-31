# Spec: Projects, Relationships and Archive

Stage 1, brought up to Stage 3. Covers the shared slots, entries, completing a
Project, giving things up, and the Archive. These are headless rules in `scripts/sim/`.
`hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `traits-and-costs.md`: traits, legal payments, death by cost, and what an `uncheck` does to a trait.
- `prompts-and-movement.md`: the order steps run in, the requests sent to the player, the entry every prompt must produce, game end and the summary.
- `prompt-pack-format.md`: the fields of each step and the ready-made wizard's data.
- `play-screen.md`: what the player sees.
- `wizard-creation.md`: the questions of creation, "Begin", and the created wizard.
- `save-and-resume.md`: the save file, and the fields of the saved state.
- `succession.md`: what happens at a death with a living Heir, and how the line loses a slot.

## 1. What the player sees and does

- The record shows the active Projects and Relationships, at most as many as the line has slots (five to begin with), the Archive, the completed Projects, and everything lost. Nothing the player wrote is ever deleted.
- The player writes a sentence, then puts it in a Project or Relationship that has space, or starts and names a new one.
- With no room, the player first gives up one Project or Relationship, and may save one of its entries to the Archive.
- A third Experiment completes a Project. Its slot is free again and the player may uncheck one Magical Skill or Tradition.
- A Relationship never completes. When the last one is lost outside a succession, the game is over.
- The player makes every choice, even when there is only one option. Projects and Relationships are given up only when a step says so, when there is no room, or when a succession leaves too few slots, never freely.

## 2. Limits

Constants for `scripts/sim/balance.gd`:

| Constant | Value | Meaning |
|---|---|---|
| `MAX_ACTIVE_CONTAINERS` | 5 | slots a line begins with, shared by active Projects and Relationships |
| `MIN_LINE_SLOTS` | 2 | the fewest slots a line can go on with (`succession.md`, section 6) |
| `MAX_ENTRIES_PER_CONTAINER` | 3 | entries in one container; a Project that reaches it is completed |
| `MAX_ARCHIVE_ENTRIES` | 4 | entries in the Archive, Experiments and Encounters together |
| `COMPLETION_UNCHECKS` | 1 | traits that may be unchecked for each completed Project |
| `CONTAINER_NAME_MIN_LENGTH` | 1 | shortest container name, in characters |
| `CONTAINER_NAME_MAX_LENGTH` | 80 | longest container name |
| `ENTRY_TEXT_MIN_LENGTH` | 1 | shortest entry |
| `ENTRY_TEXT_MAX_LENGTH` | 500 | longest entry |

The number of slots now is part of the state and can fall (`succession.md`, section 6).
Below, "five" and `MAX_ACTIVE_CONTAINERS` mean that number.

Names and texts have white space removed from both ends before their length is
checked, and are otherwise kept as typed. These limits also apply to what is typed in
creation.

A game uses the limits it began with (`save-and-resume.md`, 2.3), and
`COMPLETION_UNCHECKS` is one of them.

## 3. Data

### 3.1 Container

| Field | Values |
|---|---|
| `id` | text, unique, never changed or reused |
| `name` | display name; two containers may share one |
| `kind` | `project`, `relationship` |
| `entries` | ids of the entries it holds, in the order they arrived |
| `state` | `active`, `completed` (Projects only), `lost` |

A **slot** is not an object. The slots used are the number of active containers.
Empty containers use a slot; completed and lost ones do not.

A container **has space** when it is active and holds fewer than
`MAX_ENTRIES_PER_CONTAINER` entries. A Relationship with three entries is **full**.

### 3.2 Entry

| Field | Values |
|---|---|
| `id` | text, unique, never changed or reused |
| `text` | what the player wrote; never changed by the rules |
| `kind` | `experiment`, `encounter`; never changes |
| `state` | see below |
| `container_id` | see below |

| `state` | Where the entry is | `container_id` |
|---|---|---|
| `pending` | written, not yet placed | `""` |
| `active` | in an active container | that container |
| `archived` | in the Archive | the container it was saved from |
| `completed` | in a completed Project | that Project |
| `lost` | gone from play, still on the record | the last container it was in |

An entry is in the `entries` list of a container only while it is `active` or
`completed`. The Archive is an ordered list of entry ids, oldest first.

### 3.3 Ids and order

- Containers and entries in the ready-made wizard keep the ids given in the pack, and those of a created wizard the ids given at "Begin" (`wizard-creation.md`, 9.2).
- Those made in play get `<kind>_<n>`, such as `project_1` or `encounter_1`. `n` starts at 1 for each kind and rises by 1; a number that would repeat an existing id is passed over.
- Rules compare ids, never names.
- Options that are containers are listed in the order the containers were made. Options that are entries are listed in the order the entries were made, wherever they are now.

### 3.4 Always true

These hold for the starting data and between any two steps. Tests can check them
after every change.

1. Experiments are only ever in Projects, and Encounters only in Relationships.
2. At most as many containers are active as the line has slots, except during steps 3 to 5 of a succession.
3. An active Project holds 0, 1 or 2 entries. A completed one holds exactly 3. So **every active Project has space**.
4. An active Relationship holds 0 to 3 entries.
5. A lost container's `entries` list is empty.
6. The Archive holds at most `MAX_ARCHIVE_ENTRIES` entries.
7. No entry is in two places, and none is `pending` unless the game ended while it was being placed (section 9).

## 4. Counting

Used by conditions such as prompt 3's "more Relationships than Experiments".
Counts are taken at the moment the condition is reached. What a succession in the
same visit did to them is left out (`succession.md`, 2.4).

| Counted | Includes | Leaves out |
|---|---|---|
| Relationships | active ones, empty or full | lost |
| Projects | active ones, empty or not | completed, lost |
| Experiments | `active` and `archived` | `completed`, `lost`, `pending` |
| Encounters | `active` and `archived` | `lost`, `pending` |

"More than" is strict: equal counts are not more.

## 5. Placing a new entry (`create_entry`)

The step gives the kind, or lets the player choose it. It always can be carried
out: it is never skipped. In order:

1. **Kind**, if the step leaves it open.
2. **Text.** The entry now exists, `pending`.
3. **Make room**, only if there is no room (5.2). The player gives up one container (section 6).
4. **Place it.** The player picks one legal place (5.1). For a new container the player also gives its name.
5. The entry is added at the end of the container's list and becomes `active`.
6. If that was a Project's third Experiment, the Project is completed (section 7).

### 5.1 Legal places

- every active container of the matching kind that has space; and
- a new container of the matching kind, if fewer than `MAX_ACTIVE_CONTAINERS` are active.

An Experiment's matching kind is a Project; an Encounter's is a Relationship. A
full Relationship is not offered, so a fourth Encounter is refused. A new
container starts `active` with only this entry in it.

In a succession a new container is always a legal place, however many are active
(`succession.md`, section 6).

### 5.2 Room

There is **no room** exactly when both are true:

- `MAX_ACTIVE_CONTAINERS` containers are active; and
- no active container of the matching kind has space.

For a new Experiment:

| Active containers | Result |
|---|---|
| fewer than 5 | room: any active Project, or a new one |
| 5, at least one of them a Project | room: an active Project only |
| 5, all Relationships | **no room** |

For a new Encounter:

| Active containers | Result |
|---|---|
| fewer than 5 | room: any Relationship with space, or a new one |
| 5, at least one Relationship with space | room: a Relationship with space only |
| 5, every Relationship full | **no room** |

When there is room, nothing may be given up. With five slots used and one
Relationship with space, the player cannot give up a Project in order to start a
new Relationship.

After a container is given up there is one free slot and still no other place, so
the only legal place is a new container. The player still names it.

In a succession there is always room.

## 6. Giving up a container

This happens in three ways:

| Cause | May be chosen |
|---|---|
| no room for a new entry | any active Project or Relationship, of either kind, empty or not |
| a `lose_container` step | any active container of the kind the step names, or of either kind if it names none; skipped if there is none |
| too few slots in a succession (`succession.md`, section 6) | any active container but the last Relationship |

Completed and lost containers are never offered. The player cannot decline.

The questions, one at a time:

1. **Which container?** An option that is the last active Relationship is marked `ends_game`, so the interface can warn.
2. **Which entry to save?** One entry of that container, or none. Not asked if the container is empty.
3. **Which archived entry to drop?** Asked only if an entry was picked and the Archive is full. The options are the entries in the Archive, or saving none after all.

Nothing changes until the last question is answered. Then, all together:

- the dropped entry, if any, leaves the Archive and becomes `lost`;
- the saved entry, if any, goes to the end of the Archive and becomes `archived`;
- every other entry of the container becomes `lost`;
- the container becomes `lost`, with an empty `entries` list, and its slot is free.

Then, if the container was a Relationship and none is active now, the game ends
(section 9).

At most one entry is saved for each container given up. The `pending` entry that
needed the room is not part of the container and cannot be saved this way.

In steps 3 and 4 of a succession containers are lost without being given up, and
nothing can be saved (`succession.md`, 5.4 and 5.5).

## 7. Completing a Project

A Project is completed the moment it holds `MAX_ENTRIES_PER_CONTAINER`
Experiments. It makes no difference whether the last one was written, moved or
regained. In order:

1. The Project's `state` becomes `completed`, and so does that of its three entries. Its slot is free.
2. The player may uncheck up to `COMPLETION_UNCHECKS` traits: a checked, held Magical Skill or a checked, held Tradition. The offer and its effect are the Magical Skill or Tradition form of `uncheck` in `traits-and-costs.md`. The player may decline.
3. The step that added the Experiment is done. Its result names the completed Project.

Rules:

- **Nothing to uncheck:** no question is asked and nothing is unchecked. The Project is completed all the same, and conditions on it are true. The uncheck is not kept for later; nor is one that was declined.
- **Order against the prompt:** completion belongs to the step that caused it, so it is finished before the prompt's next step. In prompt 4's second entry, "Create an experiment and check a Skill", the player may uncheck a Magical Skill by completing a Project and then check that Skill. In prompt 3's third entry the uncheck comes before "gain a Tradition".
- **"If this completes a Project"** is true if a step the condition refers to completed at least one. If two moves complete two Projects, the player gets one uncheck for each, straight after each move, but the condition's own steps run once.
- **Protected:** a completed Project cannot be given up, and its Experiments cannot be lost, moved, saved or dropped. Nothing can be added to it. It never becomes active again.
- **In a succession** a Project is completed in the same way, and that cancels the price (`succession.md`, 5.6).
- Relationships never complete. A third Encounter only makes one full: it stays active, keeps its slot, and gives no uncheck.

## 8. Losing, moving and regaining single entries

### 8.1 Losing an entry (`lose_entry`)

- The player picks one entry of the kind the step names, or of either kind if it names none.

| Entry is | Can be chosen |
|---|---|
| `active` | yes |
| `archived` | yes |
| `completed` | no |
| `lost`, `pending` | no |

- It becomes `lost` and leaves its container or the Archive. It cannot be saved to the Archive instead.
- With nothing to choose, the step is skipped, even if there are completed Experiments.
- **An emptied container stays** active, keeps its slot and name, and can take entries again. It goes only when it is given up, or lost in a succession. An empty Relationship still counts, so losing its last Encounter does not end the game.

### 8.2 Moving an entry (`move_entry`)

- **What can move:** an entry of the step's kind that is `active` or `archived`, as the step allows, and has somewhere to go.
- **Where to:** an active container of the matching kind that has space, other than the one it is in. **A move never starts a new container** and never makes the player give one up.
- The player picks the entry, then the place. The entry leaves the container or the Archive and goes to the end of the new list. A container emptied this way stays.
- An entry that is moved to a Project as its third Experiment completes it (section 7).
- If no entry has anywhere to go, the step is skipped. For Experiments this means: no active Project; or only one, and nothing in the Archive that the step allows.
- **"Up to N":** moves are made one at a time. Before each, the options are worked out again and the player may stop. The same entry cannot be moved twice in one step.

### 8.3 Regaining a lost entry (`regain_entry`)

- The player picks a `lost` entry of the step's kind. It does not matter how it was lost: chosen by a step, gone with its container, also in a succession, or dropped from the Archive.
- It is then placed as a new entry is (5.1): in an active container with space, or in a new named one if a slot is free. It keeps its id and text. Regaining an entry never brings back its old container.
- **With no room (5.2), or no lost entry, the step is skipped.** The player is not made to give anything up. For an Experiment, no room means that all five slots hold Relationships.
- A regained third Experiment completes the Project (section 7).

### 8.4 No Project with space

Since every active Project has space, this only happens with no active Project.

| Step | A slot is free | All five slots are Relationships |
|---|---|---|
| write an Experiment | start a new Project | give one up, then start a new Project |
| move an Experiment | skipped | skipped |
| regain an Experiment | start a new Project | skipped |

## 9. Losing the last Relationship

- When a Relationship is given up and no active Relationship is left, the game ends at once with the reason `last_relationship_lost`. A living Heir makes no difference.
- "At once" means after the changes in section 6, including any save, and before anything else: the entry that needed the room is not placed, no Project is completed, and the prompt's other steps are not carried out.
- **Giving it up for a new Encounter** ends the game too, even though that Encounter would have started a new Relationship. The Encounter stays on the record as `pending`, so the summary can still show it.
- Only giving up a Relationship triggers this. Losing or moving its last Encounter does not.
- After the game ends, every change here is refused with `game_over`.
- Ending the game and the summary are in `prompts-and-movement.md`. In a succession losing all Relationships does not end the game (`succession.md`).

## 10. The Archive

- It holds up to `MAX_ARCHIVE_ENTRIES` entries, of both kinds together.
- Entries get in only by being saved when their container is given up. They leave only by being dropped for another, lost by a `lose_entry` step, or moved out by a `move_entry` step.
- Archived entries still count as Experiments or Encounters (section 4).
- The Archive uses no slot, is not a container and is not a Resource. No step offers it, so it cannot be lost as a whole and cannot pay a cost.
- An archived Encounter does not stand in for a Relationship: outside a succession, with no active Relationship the game ends, whatever the Archive holds.

## 11. What the rules offer to callers

These live in a `RefCounted` class in `scripts/sim/`, with no scene and no
prompt text. The builder may choose other names; the behaviour is fixed. The
form matches `traits-and-costs.md`.

- **Status of a step:** `ready` or `skipped`, without changing anything. Nothing here causes death by cost. An option inside a choice, or an optional step, is offered only when `ready`.
- **Next question for a step:** what is being asked, and the legal options by id. "New container" and "none" are options of their own, not ids.
- **Carry out an answer:** the next question; or `done`, with the ids of entries and containers changed and of any Project completed; or `skipped`; or `game_over`, with its reason; or an error.
- **For a succession:** lose all Relationships, or all active Projects but one; ask `keep_project`; offer places without regard to slots; lose a slot; give up a container without offering the last Relationship (`succession.md`, section 16, part 3).
- **Hand out the whole state** as plain data, the number of slots (`slots`), the open question and a container half given up included, and be made again from it. The fields are in `save-and-resume.md`, 2.7.

| Step | Skipped when |
|---|---|
| `create_entry` | never |
| `lose_entry` | no `active` or `archived` entry of that kind |
| `move_entry` | no allowed entry has anywhere to go (8.2) |
| `regain_entry` | no `lost` entry of that kind, or no room (8.3) |
| `lose_container` | no active container of that kind |

An answer is checked against freshly worked out options. On an error nothing
changes and the same question stands. The first of these that applies is returned:

| Error | When |
|---|---|
| `game_over` | the game has ended |
| `unknown_id` | no container or entry has that id |
| `not_legal` | it exists but is not an option now: full, completed, lost, wrong kind; or "new" or "none" when not offered |
| `empty_name`, `name_too_long` | a container name is outside its limits |
| `empty_text`, `text_too_long` | an entry's text is outside its limits |

Nothing in this spec uses chance, so its tests need no seed.

## 12. Prompts 1 to 8

The entry and container steps, to show that the rules above cover them. Letters
are first, second and third entries. The pack's exact data is in
`prompt-pack-format.md`. Entries with none of these steps (1b, 2a, 6c, 7c, 8a,
8c) get the closing entry described in `prompts-and-movement.md`, which is placed by
section 5; so do those marked *.

| Entry | Steps covered by this spec |
|---|---|
| 1a | `lose_entry` Experiment; `create_entry` Encounter |
| 1c * | `move_entry` Experiment, up to 2, active or archived; condition: a Project was completed |
| 3a | `create_entry` Encounter |
| 3b * | optional choice of 1: `move_entry` Experiment, archived only, or `regain_entry` Experiment; condition: more Relationships than Experiments, then `lose_container` Relationship |
| 3c | `create_entry` Experiment; condition: it completed a Project |
| 4a | choice of 1: `create_entry` Experiment or `uncheck` (* if `uncheck` is picked) |
| 4b | `create_entry` Experiment |
| 4c | `create_entry` of either kind |
| 5a | `create_entry` Encounter |
| 5b | `create_entry` Experiment |
| 5c * | choice of 1: `lose_entry` Experiment or `lose_resource` |
| 6a | `create_entry` Experiment |
| 6b | `create_entry` Encounter |
| 7a, 7b | `create_entry` Encounter |
| 8b * | `lose_entry` Experiment |

In 3b the condition is counted after the choice, so an Experiment regained there
can save a Relationship. One moved out of the Archive changes nothing, unless it
completes a Project: then three Experiments stop counting.

## 13. Where each decision is covered

| Rule in `hub/decisions.md` | Covered in |
|---|---|
| five shared slots, three entries each | 2, 5 |
| Experiments only in Projects, Encounters only in Relationships | 3.4, 5.1 |
| every prompt produces at least one entry | `prompts-and-movement.md`; placed by 5 |
| steps in the order written | `prompts-and-movement.md`; completion against it in 7 |
| a completed Project frees its slot and is protected | 7 |
| completion unchecks one Magical Skill or Tradition | 7 |
| a full Relationship stays and keeps its slot | 5.1, 7 |
| an emptied container stays until lost | 8.1 |
| losing the last Relationship ends the game | 9 |
| saving one entry; saved entries still count | 4, 6 |
| the Archive holds four; dropping one | 2, 6 |
| the Archive is not a Resource and cannot be lost | 10 |

## 14. Test cases

`P(n)` is an active Project and `R(n)` an active Relationship with `n` entries;
letters tell them apart, and PA's entries are `a1`, `a2` and so on. `Arc(n)` is
an Archive with `n` entries, `x1` to `xn`. Whatever is not listed is absent.
"T checked" is a checked Tradition; "SG checked" a checked Magical Skill; "SM
checked" a checked Mundane Skill. Every case also checks section 3.4 at the end.

### Placing

| # | Start | Action | Expected |
|---|---|---|---|
| 1 | PA(1), RB(1) | write an Experiment | Places offered: PA, new. RB is not offered |
| 2 | PA(1), RB(1) | write an Encounter; new, named "  Work  " | `relationship_1`, named "Work", active, holding `encounter_1`; 3 slots used |
| 3 | PA(1), RB(3) | write an Encounter | Offered: new only |
| 4 | the same | answer RB | `not_legal`; the Encounter is still `pending`, and RB still holds 3 |
| 5 | RB(2) | write an Encounter in RB | RB holds 3, is active and keeps its slot; no uncheck, even with T checked |
| 6 | PA(1), PC(1), PD(1), RB(3), RE(2) | write an Encounter | Offered: RE only. Nothing is given up |
| 7 | PA(0), four R(3) | write an Experiment | Offered: PA only. Nothing is given up |
| 8 | RB(1) | text of three spaces; of 501 letters; of 500 letters | `empty_text`; `text_too_long`; accepted |
| 9 | RB(1) | new container with an empty name; of 81 letters; of 80 letters | `empty_name`; `name_too_long`; accepted |
| 10 | RB(1) | write an Encounter in id `nope` | `unknown_id` |

### No room and giving up

| # | Start | Action | Expected |
|---|---|---|---|
| 11 | PA(2), PC(1), PD(1), RB(3), RE(3) | write an Encounter; give up PA; save `a1`; new "Club" | Give-up options: all five. PA is lost, `a1` archived, `a2` lost; "Club" holds the Encounter; 5 slots used |
| 12 | five R(1) | write an Experiment; give up RB; save none; new "Ward" | RB and its entry are lost, the Archive is empty; "Ward" holds the Experiment |
| 13 | five R(1) | write an Experiment; before giving up, answer with a new container | `not_legal`; the give-up question stands |
| 14 | PA(0), PC(1), PD(1), RB(3), RE(3) | write an Encounter; give up PA | No save question; PA is lost and its slot is free |
| 15 | PA(2), RB(1), Arc(4) | `lose_container` Project; PA; save `a1`; drop `x2` | Archive: `x1`, `x3`, `x4`, `a1`. `x2` and `a2` are lost |
| 16 | the same | the same, but at the drop question answer none | The Archive is unchanged; `a1` and `a2` are lost; PA is lost |
| 17 | PA(2), RB(1), Arc(3) | `lose_container` Project; PA; save `a2` | No drop question; the Archive holds 4 |
| 18 | PA(1), RB(1), RC(1) | `lose_container` Relationship | Offered: RB, RC |
| 19 | PA(1), RB(1) | `lose_container` naming no kind | Offered: PA, RB. RB is marked `ends_game` |
| 20 | RB(1), a completed Project | `lose_container` Project | Skipped |
| 21 | PA(1), RB(1), a completed Project PC | `lose_container` Project; answer PC | Offered: PA. `not_legal`; PC is still completed |

### Completion

| # | Start | Action | Expected |
|---|---|---|---|
| 22 | PA(2), RB(1), SG, SM and T checked | write an Experiment in PA; uncheck SG | PA and its entries are `completed`; 1 slot used. Uncheck options: SG, T, none. SG is unchecked, T still checked |
| 23 | the same | the same; answer none | PA is completed; SG and T stay checked |
| 24 | PA(2), RB(1), SM checked, SG and T unchecked | write an Experiment in PA | PA is completed, with no uncheck question. The result names PA |
| 25 | PA(2), PC(1), RB(1), T checked | `move_entry`: `c1` to PA; uncheck T | PA is completed. PC is active and empty. 2 slots used |
| 26 | PA(2), RB(1), Arc(4), `x1` an Experiment | `move_entry`: `x1` to PA | PA is completed; the Archive holds 3 |
| 27 | PA(2), RB(1), a lost Experiment | `regain_entry` into PA | PA is completed and an uncheck is offered if one fits |
| 28 | PA(2), PC(2), RB(1), Arc(2) of Experiments, SG and T checked | `move_entry` up to 2: `x1` to PA, `x2` to PC; then a condition on completion that gains one Resource | The order is: move, uncheck, move, uncheck, one Resource gained |
| 29 | PA(2), RB(1), one Skill SG checked, no Resource, no Tradition | write an Experiment in PA; uncheck SG; then `check_skill` | SG pays. No death |
| 30 | PA(2), four R(3) | write an Experiment in PA; then write an Encounter | After completion 4 slots are used, so a new Relationship is offered and nothing is given up |
| 31 | a completed Project PC, RB(1) | write an Experiment; answer PC | Offered: new only. `not_legal` |

### Losing a single entry

| # | Start | Action | Expected |
|---|---|---|---|
| 32 | PA(1), RB(1), Arc(2) with `x1` an Experiment and `x2` an Encounter, a completed Project | `lose_entry` Experiment | Offered: `a1`, `x1` |
| 33 | PA(1), RB(1) | `lose_entry` Experiment `a1`; then write an Experiment | `a1` is lost with no save question. PA is active, empty, and offered as a place |
| 34 | RB(1), a completed Project PC | `lose_entry` Experiment | Skipped; PC keeps its 3 entries |
| 35 | PA(1), RB(1), a completed Project PC | `lose_entry` Experiment; answer `c1` | Offered: `a1`. `not_legal`; nothing changes |
| 36 | RB(1) only | `lose_entry` Encounter `b1` | RB is active and empty. The game goes on; Relationships count 1 |
| 37 | RB(1), Arc(1) | `lose_entry`: `x1` | The Archive is empty; `x1` is lost |

### Moving and regaining

| # | Start | Action | Expected |
|---|---|---|---|
| 38 | PA(1), RB(1) | `move_entry` Experiment, active or archived | Skipped: `a1` has nowhere to go |
| 39 | RB(1), Arc(1) an Experiment | the same | Skipped. No new Project is offered |
| 40 | PA(1), PC(1), RB(1) | up to 2: `a1` to PC; then look at the options | Offered: `c1` (to PA), or stop. `a1` is not offered again |
| 41 | PA(1), PC(1), RB(1), Arc(1) an Experiment | `move_entry`, archived only | Offered: `x1`, to PA or PC |
| 42 | PA(1), RB(1), a lost Experiment `y` from a lost Project | `regain_entry`; new "Again" | Places offered: PA, new. `y` is active in "Again" with its old id and text; the lost Project stays lost |
| 43 | five R(1), a lost Experiment | `regain_entry` | Skipped; nothing is given up |
| 44 | PA(1), RB(1), nothing lost | `regain_entry` | Skipped |
| 45 | case 15, afterwards, with `x2` an Experiment | `regain_entry` Experiment; `x2`; new "Return" | Offered: `a2`, `x2`, in the order they were made. `x2` is active in "Return" |

### Counting

| # | Start | Action | Expected |
|---|---|---|---|
| 46 | RB(1), RC(0), PA(1), Arc(2) with one of each kind, a completed Project, a lost Experiment | count | Relationships 2, Projects 1, Experiments 2, Encounters 2 |
| 47 | the same | "more Relationships than Experiments" | False: 2 is not more than 2 |
| 48 | RB(1), RC(1), a completed Project | the same condition, then `lose_container` Relationship | True: 2 against 0. The player gives up RB or RC, and the game goes on |

### The last Relationship

| # | Start | Action | Expected |
|---|---|---|---|
| 49 | RB(2), PA(1), a living Heir | `lose_container` Relationship; RB; save `b1` | `b1` is archived, `b2` and RB are lost, and the game is over: `last_relationship_lost` |
| 50 | RB(3), four P(1) | write an Encounter; give up RB; save none | RB is marked `ends_game`. The game is over. No place is asked for; the new Encounter is `pending` with its text kept |
| 51 | the same | write an Encounter; give up a Project instead; new "Club" | The game goes on with two Relationships |
| 52 | case 50, afterwards | write, lose, move, regain or give up anything | `game_over`; nothing changes |
| 53 | RB(1), RC(1) | `lose_container` Relationship; RB | The game goes on |
| 54 | RB(1), Arc(1) an Encounter | `lose_container` Relationship; RB; save none | The game is over: an archived Encounter is not a Relationship |

### The ready-made wizard

| # | Start | Action | Expected |
|---|---|---|---|
| 55 | the roadmap's wizard | count and look | 4 slots used; Relationships 2, Projects 2, Experiments 2, Encounters 2; the Archive is empty |
| 56 | the same | write one Encounter in a new Relationship, then two Experiments in "Prove It Was Real" | 5 slots used, then 4 when the Project completes. Nothing can be unchecked, so nothing is asked |

## 15. Open questions

Each has a default, used above, so building can go on.

1. **Do Experiments in completed Projects count?** The draft calls them no longer active and calls archived ones still active. Default: they do not count. So finishing a Project makes "more Relationships than Experiments" more likely, and prompt 3 can then cost a Relationship.
2. **Can "lose an Experiment" take an archived one?** The decisions say the Archive cannot be lost, which is read here as the Archive as a whole. Default: a single archived entry can be chosen, because it still counts. The other reading makes the Archive a safe place.
3. **Giving up the last Relationship to make room.** Default: the game ends before the new Encounter is placed. The other choice is to let the new Encounter start a Relationship first, which would save the wizard.
4. **Saving an entry as the game ends.** Default: the player is still asked, so that giving up always works the same way.
5. **Giving something up when there is room.** Default: not allowed, even to start a fresh container with all five slots used.
6. **Can a move start a new Project?** Prompt 1 says "among your Projects" and prompt 3 "to an active Project". Default: no.
7. **Where a regained Experiment goes.** The draft does not say. Default: placed like a new entry, but never at the cost of giving something up.
8. **When the completion uncheck happens.** Default: at once, before the prompt's next step, and it is lost if not used.
9. **Two Projects completed by prompt 1's third entry.** Default: two unchecks, but one Resource and one Skill.
10. **Moving one Experiment twice in prompt 1.** Default: not allowed; "up to two Experiments" means two different ones.
11. **Longest name and entry.** Default: 80 and 500 characters.
