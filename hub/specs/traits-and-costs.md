# Spec: traits and costs

Stage 1, brought up to Stage 3. Covers Skills, Resources, Traditions, Characters,
every way of paying a cost, and death when a cost cannot be paid. These are headless
rules in `scripts/sim/`. `hub/decisions.md` wins over this file.

Owned by other specs, and only referred to here:

- `projects-relationships-archive.md`: slots, entries, completion, giving up, the Archive.
- `prompts-and-movement.md`: the order steps run in, the requests sent to the player, game end.
- `prompt-pack-format.md`: the fields of each step, and the ready-made wizard's data.
- `play-screen.md`: what the player sees.
- `wizard-creation.md`: the questions of creation, "Begin", and the created wizard.
- `save-and-resume.md`: the save file, and the fields of the saved state.
- `succession.md`: what happens at a death with a living Heir, and how wizards die.

Where a rule below speaks of a death **with a living Heir**, the game also has
succession data. In a game without it every death ends the game (`succession.md`, 2.5).

## 1. What the player sees and does

- The record holds every trait the wizard has ever had. Checked, lost and dead ones stay on it, marked as such.
- When a step costs something, the player is offered only the traits that can legally pay, each with what will happen to it: "check" or "lose". The player picks one.
- If the usual trait has run out, the offer says it is a substitute, for example losing a Resource because no Skill is unchecked.
- The player always picks, even when only one trait is offered. The rules never pay by themselves.
- If nothing can pay, there is nothing to pick: the wizard dies and the cause is reported.

## 2. Data

### 2.1 Fields

| Field | On | Values | Start value when gained in play |
|---|---|---|---|
| `id` | all | text, unique across all traits, never changed or reused | generated (2.2) |
| `name` | all | display name (2.3) | typed by the player |
| `kind` | all | `skill`, `resource`, `tradition`, `character` | set by the step |
| `type` | all | `mundane`, `magical` | from the step's filter, otherwise the player chooses; a Tradition is always `magical` |
| `checked` | Skill, Tradition | true, false | false |
| `lost` | Skill, Resource, Tradition | true, false | false |
| `stationary` | Resource | true, false | the player chooses, false if not given |
| `linked_id` | Tradition | id of a Skill, Resource or Character, or `""` | `""` |
| `disposition` | Character | `friendly`, `neutral`, `hostile` | from the step's filter, otherwise the player chooses |
| `alive` | Character | true, false | true |
| `death_cause` | Character | `""`, `killed`, `age` | `""` |
| `is_heir` | Character | true, false; true only on a Magical Character, and on at most one Character | false, unless the player makes them the Heir (4.4) |
| `became_wizard` | Character | true, false; true for good once they take over as the wizard (`succession.md`, section 3) | false |

Words used below:

- A Skill, Resource or Tradition is **held** when `lost` is false.
- A Skill or Tradition is **unchecked** when it is held and `checked` is false, and **checked** when it is held and `checked` is true.
- A Character is **living** when `alive` is true and `became_wizard` is false.

### 2.2 Ids and order

- Traits in the ready-made wizard keep the ids given in the pack, and those of a created wizard the ids given at "Begin" (`wizard-creation.md`, 9.2).
- A trait gained in play gets `<kind>_<n>`, such as `skill_1`. `n` starts at 1 for each kind and rises by 1; a number that would repeat an existing id is passed over. The last number given out for each kind is part of the saved state (`save-and-resume.md`, 2.6).
- Rules compare ids, never names. Two traits may have the same name.
- Traits are kept in the order they were gained. Every list of options runs Skills, then Resources, then Traditions, then Characters, each in that order.

### 2.3 Names and limits

Spaces at both ends are removed first, then the length is checked.

Constants for `scripts/sim/balance.gd`:

| Constant | Value | Meaning |
|---|---|---|
| `TRAIT_NAME_MIN_LENGTH` | 1 | shortest name after trimming, in characters |
| `TRAIT_NAME_MAX_LENGTH` | 80 | longest name after trimming, in characters |

The limits also apply to names typed in creation, and to the wizard's own name. A
game uses the limits it began with (`save-and-resume.md`, 2.3).

There is no limit on how many traits of any kind a wizard holds. The traits of the
ready-made wizard, and how many creation asks for, are pack data, not constants.

## 3. Filters

A step may carry these filters. Its field names are in `prompt-pack-format.md`.

| Filter | Applies to | Fits |
|---|---|---|
| none | all | any trait of the right kind and state |
| Magical or Mundane | all | `type` is the same |
| friendly, neutral or hostile | Characters | `disposition` is the same |
| stationary | Resources | `stationary` is true |

Filters given together must all fit. Without a stationary filter, stationary and
other Resources are treated alike, and either can pay.

The state a trait must be in:

| Step kind | Must be |
|---|---|
| `check_skill` | an unchecked Skill |
| `lose_skill` | a held Skill, checked or unchecked |
| `lose_resource` | a held Resource |
| `lose_tradition` | a held Tradition, checked or unchecked |
| `uncheck` | a checked Skill or a checked Tradition, whichever the step names (it may name both) |
| `kill_character` | a living Character |

When an `uncheck` names both kinds, a Magical filter lets in Magical Skills and
all Traditions. This is the form that completing a Project uses.

When nothing fits:

| Step kind | Result |
|---|---|
| `check_skill`, `lose_skill`, `lose_resource` | substitution (section 5), then death |
| `lose_resource` with a stationary filter | skipped if no held Resource is stationary; see 5.4 |
| `uncheck`, `lose_tradition` | skipped |
| `kill_character` | a fitting Character is created first (4.4) |
| `gain_skill`, `gain_resource`, `gain_tradition`, `create_character` | cannot happen; these need nothing |

## 4. Changes to traits

Each change either happens completely or is refused with an error and alters
nothing (section 8).

### 4.1 Skills

- **Gain:** adds a Skill, unchecked and held. The player gives a name, and a type if the step does not fix one.
- **Check:** needs an unchecked Skill. Sets `checked` to true. A checked Skill cannot be checked again until it is unchecked.
- **Uncheck:** needs a checked Skill. Sets `checked` to false. It can then be checked again.
- **Lose:** needs a held Skill. Sets `lost` to true and leaves `checked` as it was. **Checked Skills can be lost.** A lost Skill cannot be checked, unchecked or lost again.
- In a succession all held Skills are lost at once (`succession.md`, 5.3).

### 4.2 Resources

- **Gain:** adds a held Resource. The player gives a name, a type if the step does not fix one, and whether it is stationary.
- **Lose:** needs a held Resource. Sets `lost` to true. A lost Resource cannot be lost again.
- Resources are never checked.

### 4.3 Traditions

- **Gain:** adds a Tradition: Magical, unchecked, held, with no linked trait. The player gives a name.
- **Check**, **uncheck** and **lose** work as they do for Skills.
- **Linked trait:** a record of which trait came with the Tradition. It is made with the Tradition in wizard creation, or given by the ready-made wizard. It has no effect in Stages 1 to 3. Losing or killing the linked trait does not change the Tradition or its `linked_id`, and losing the Tradition does not change the linked trait.

### 4.4 Characters

- **Create:** adds a living Character. The player gives a name, and a type and disposition where the step does not fix them.
- **Heir:** if the new Character is Magical, the player may also make them the Heir; the default is no. If they do, `is_heir` becomes false on any earlier Heir, living or dead, who otherwise stays as they were.
- **Create if none fits:** a `create_character` step can be marked so. If a living Character fits its filters, nothing is created, nothing is asked, and the step counts as done. Otherwise it is an ordinary create with those filters. Any other step that needs a Character, such as "create an Encounter with a friendly Mundane Character", uses this same rule before it runs.
- **Kill:** the player picks one living Character that fits. `alive` becomes false and `death_cause` becomes `killed`. The result gives the Character's id and type, so that a condition such as "if you killed a Magical Character" can use it.
- **Kill when none fits:** the player creates a Character who fits, and that Character is killed at once with no second question. The option to make them the Heir is not given. They stay on the record, dead.
- **Killing the Heir** is allowed. It only marks the Character dead: `is_heir` stays true, nobody replaces them, and the game goes on. A death after that ends the game, unless a new Character was made the Heir in between.
- **Dead of age:** the player may declare a living Mundane Character dead of age. `alive` becomes false and `death_cause` becomes `age`. "Old" is the player's judgement, since the game tracks no ages. It is not a step: it pays for nothing and does not count as a kill. When it is offered is in `prompts-and-movement.md`. Any open list of options must be worked out again afterwards.
- A dead Character is never offered, killed or brought back. Characters die only in the two ways above. A Character who became the wizard is never offered or killed; how wizards die is in `succession.md`, section 2.

## 5. Paying a cost

The three costs are `check_skill`, `lose_resource` and `lose_skill`.

### 5.1 The rule

Work out the offer in this order, from the traits as they are at that moment:

1. **First offer.** The traits that fit the step exactly. For `check_skill` and `lose_resource`, add every unchecked Tradition. Use this offer if at least one trait *other than a Tradition* fits.
2. **Substitute offer.** Otherwise, offer all of these together:
   - every Skill in the state the step needs, of either type: unchecked for `check_skill` and `lose_resource`, held for `lose_skill`;
   - every held Resource, of either type;
   - every unchecked Tradition.
3. **Death.** If the substitute offer is empty, the wizard dies (section 6).

The player picks one trait from the offer. What happens to it depends on its kind:

| Step | A Skill is | A Resource is | A Tradition is |
|---|---|---|---|
| `check_skill` | checked | lost | checked |
| `lose_resource` | checked | lost | checked |
| `lose_skill` | lost | lost | checked |

One trait pays the whole cost. The player cannot decline an offer.

### 5.2 Available against offered

"Tradition" here means an unchecked one. A dash means none.

| Step | Skills that fit | Resources that fit | Offered |
|---|---|---|---|
| `check_skill` | some | any or none | those Skills, or a Tradition |
| `check_skill` | none unchecked | some | any Resource, or a Tradition |
| `check_skill` | none unchecked | none | a Tradition; with none, death |
| `lose_resource` | any or none | some | those Resources, or a Tradition |
| `lose_resource` | some unchecked | none | any unchecked Skill, or a Tradition |
| `lose_resource` | none unchecked | none | a Tradition; with none, death |
| `lose_skill` | some held | any or none | those Skills only, checked or not |
| `lose_skill` | none held | some | any Resource, or a Tradition |
| `lose_skill` | none held | none | a Tradition; with none, death |

With a Magical filter and nothing Magical that fits:

| Step | Offered |
|---|---|
| `check_skill`, Magical | any unchecked Mundane Skill, any Resource of either type, or a Tradition; with none of these, death |
| `lose_resource`, Magical | any Mundane Resource, any unchecked Skill of either type, or a Tradition; with none of these, death |
| `lose_skill`, Magical | any held Mundane Skill, any Resource of either type, or a Tradition; with none of these, death |

A Mundane filter works the same way with the types exchanged.

### 5.3 Traditions as payment

- A Tradition may pay for `check_skill` or `lose_resource` at any time, even when Skills or Resources are left.
- A Tradition may **not** pay for `lose_skill` while a Skill that fits is held. Once the cost has moved to the substitute offer it includes "lose a Resource", so a Tradition may pay.
- Paying with a Tradition checks it. It is never lost as payment, and a checked Tradition cannot pay.

### 5.4 Stationary filter

A `lose_resource` step that asks for a stationary Resource is skipped if none is
held, whatever else the wizard has. If one is held, 5.1 applies: a Tradition may
pay instead. If a type is also asked for and no stationary Resource has that
type, the substitute offer includes only stationary Resources; its Skills and
Traditions are unchanged.

### 5.5 Several costs

- Costs are paid one at a time, in the order the steps are written. Each offer is worked out after the previous payment. "Check a Skill and lose a Resource" is two costs.
- A payment already made stands even if the next cost kills the wizard.

### 5.6 Costs inside a choice

- An option is offered if it can be carried out now: a cost with a non-empty offer, or another step that would not be skipped. An option of several steps is judged by its first step.
- The option the player picks then behaves exactly as that step does alone, substitution and Traditions included.
- So for prompt 4's "Lose any Resource or Skill", a Tradition can pay if the player picks "lose a Resource", and cannot pay for "lose a Skill" while a Skill is held.
- If no option can be carried out: the wizard dies if any option is a cost, and otherwise the choice is skipped.
- When a choice asks for several picks, this is worked out again before each pick. Whether an option can be picked twice is in `prompts-and-movement.md`.

### 5.7 Optional costs

An optional step is offered only if it can be carried out now. An optional cost
that nothing can pay is passed over and never kills. Declining costs nothing.
Once accepted, a cost must be paid.

## 6. Death by cost

- Death is a result of trying to pay, not of running low. A wizard with no unchecked Skill, no Resource and no unchecked Tradition lives until the next cost.
- The result is `death` with a cause that holds: `reason` = `unpaid_cost`, the step kind, and the step's filters. For a choice, the step kind is `choice` and the kinds of its cost options are listed.
- No trait changes when the wizard dies. No Character is marked dead. A succession then changes them, by its own steps.
- With a living Heir the death leads to a succession, otherwise it ends the game (`succession.md`). In both cases the rest of the prompt entry is not carried out. Ending the game and the summary are in `prompts-and-movement.md`.
- After the game has ended every change to traits is refused with `game_over`.

## 7. Death or skipped

| Situation | Result |
|---|---|
| `check_skill`, `lose_resource` or `lose_skill`, and the substitute offer is empty | death |
| `lose_tradition` with no held Tradition | skipped |
| `uncheck` with nothing checked that fits | skipped |
| `lose_resource` asking for a stationary Resource, with none held | skipped |
| `lose_entry`, `move_entry`, `regain_entry` or `lose_container` with nothing to act on | skipped; see `projects-relationships-archive.md` |
| `kill_character` with nobody who fits | not skipped: a Character is created first |
| a choice with no possible option, at least one of them a cost | death |
| a choice with no possible option, none of them a cost | skipped |
| an optional step that cannot be carried out | skipped, never death |

A skipped step changes nothing, asks nothing, and is reported as `skipped` with
its step kind, so the interface can say so. The next step then runs.

## 8. What the rules offer to callers

These live in a `RefCounted` class in `scripts/sim/`, with no scene and no text
from prompts. The builder may choose other names; the behaviour is fixed.

- **Status of a step:** `ready`, `skipped` or `death`, without changing anything. Sections 5.6 and 5.7 use this.
- **Offer for a step:** the list of legal options. Each has the trait's `id`, the `action` (`check`, `lose`, `uncheck` or `kill`) and `substitute` (true for an option from the substitute offer that is not the kind and type asked for). An unchecked Tradition offered for a cost always has `substitute` true.
- **Carry out a step with an answer:** the result is `done` (with the trait's id, the action and its type), `skipped`, `death` (with its cause) or `error`.
- **Hand out the whole state** as plain data, and be made again from it. The fields are in `save-and-resume.md`, 2.6.
- **For a succession:** find the living Heir and make them the wizard; lose all held Skills. Changes are not refused after a death that is succeeded (`succession.md`, section 16, part 3).

An answer is checked against a freshly worked out offer. On an error nothing
changes and the same request stands. The first of these that applies is returned:

| Error | When |
|---|---|
| `game_over` | the game has ended |
| `unknown_id` | no trait has that id |
| `not_legal` | the trait exists but is not in the offer: already checked, lost, dead, or filtered out |
| `empty_name` | the name is shorter than `TRAIT_NAME_MIN_LENGTH` after trimming |
| `name_too_long` | the name is longer than `TRAIT_NAME_MAX_LENGTH` after trimming |
| `bad_value` | a type or disposition is missing, is not one of the listed values, or differs from the one the step fixes; or a Mundane Character is made the Heir |

Declaring a Character dead of age uses the same errors. A Character who is
Magical or already dead gives `not_legal`.

Nothing in this spec uses chance, so its tests need no seed.

## 9. Prompts 1 to 8

Every cost, gain and Character step, to show that the behaviour above covers
them. Letters are first, second and third entries. The pack's exact data is in
`prompt-pack-format.md`. Entry and container steps are left out unless they share
a choice with a cost.

| Entry | Steps covered by this spec |
|---|---|
| 1a | `kill_character` friendly Mundane; `gain_skill` |
| 1b | choice of 1: `check_skill` or `lose_resource` |
| 1c | if a Project was completed: `gain_resource` Magical, `gain_skill` Magical |
| 2a | `gain_resource` |
| 3a | `create_character` friendly Mundane, if none fits; `gain_skill` Magical |
| 3b | none |
| 3c | if a Project was completed: `gain_tradition`; then `check_skill`; `lose_resource` |
| 4a | choice of 1: `create_entry` or `uncheck` a Skill; choice of 1: `lose_resource` or `lose_skill` |
| 4b | `create_character` hostile Magical, if none fits; `check_skill` |
| 4c | `check_skill`; `kill_character`; if they were Magical: `gain_resource` Magical |
| 5a | `create_character` Magical; choice of 1: `check_skill` or `lose_resource`; `gain_resource` Magical |
| 5b | `lose_resource` |
| 5c | choice of 1: `lose_entry` (Experiment) or `lose_resource` |
| 6a | `gain_skill` |
| 6b | `gain_resource` |
| 6c | `lose_tradition` |
| 7a | none |
| 7b | `create_character` Mundane |
| 7c | choice, 2 picks: `check_skill` or `lose_resource` |
| 8a | `create_character` |
| 8b | none |
| 8c | `kill_character` |

## 10. Test cases

Each case starts from exactly the traits listed. Traits are unchecked, held or
living unless stated. `SM` is a Mundane Skill, `SG` a Magical Skill, `RM` a
Mundane Resource, `RG` a Magical Resource, `T` a Tradition; a number tells two
apart. "Offer" means the full list of ids, in order.

### Checking a Skill

| # | Start | Action | Expected |
|---|---|---|---|
| 1 | SM, SG, RM, T | `check_skill`; answer SM | Offer SM, SG, T. SM is checked; nothing else changes |
| 2 | SM, RM, T | `check_skill`; answer T | T is checked; SM stays unchecked, RM stays held |
| 3 | SM checked, RM, RG | `check_skill`; answer RM | Offer RM, RG, both substitutes. RM is lost |
| 4 | SM checked, T | `check_skill`; answer T | Offer T. T is checked, not lost |
| 5 | SM checked, T checked | `check_skill` | Death: `unpaid_cost`, `check_skill`. No request, no trait changed |
| 6 | SM1 checked, SM2 | `check_skill`; answer SM1 | Offer SM2. `not_legal`; nothing changes |
| 7 | SM, T checked | `check_skill`; answer T | Offer SM. `not_legal`; nothing changes |
| 8 | SM, RM | `check_skill`; answer RM | Offer SM. `not_legal`; RM stays held |

### Losing a Resource

| # | Start | Action | Expected |
|---|---|---|---|
| 9 | SM, RM, RG, T | `lose_resource`; answer RG | Offer RM, RG, T. RG is lost and still on the record |
| 10 | SM, RM, T | `lose_resource`; answer T | T is checked; RM stays held |
| 11 | SM1, SM2 checked, RM lost | `lose_resource`; answer SM1 | Offer SM1, a substitute. SM1 is checked, not lost |
| 12 | T | `lose_resource`; answer T | Offer T. T is checked |
| 13 | SM checked, RM lost, T lost | `lose_resource` | Death: `unpaid_cost`, `lose_resource` |

### Losing a Skill

| # | Start | Action | Expected |
|---|---|---|---|
| 14 | SM checked, SG, RM, T | `lose_skill`; answer SM | Offer SM, SG; no T. SM is lost and still marked checked |
| 15 | SM lost, RM, T | `lose_skill`; answer RM | Offer RM, T. RM is lost |
| 16 | SM lost, T | `lose_skill`; answer T | Offer T. T is checked |
| 17 | SM lost, T checked | `lose_skill` | Death: `unpaid_cost`, `lose_skill` |

### Filters

| # | Start | Action | Expected |
|---|---|---|---|
| 18 | SM, SG, RM, T | `check_skill` Magical | Offer SG, T |
| 19 | SM, SG checked, RM, RG, T | `check_skill` Magical; answer SM | Offer SM, RM, RG, T. SM is checked |
| 20 | SM, RM (only Mundane traits) | `lose_resource` Magical; answer RM | Offer SM, RM. RM is lost |
| 21 | SM, RM (only Mundane traits) | `lose_resource` Magical; answer SM | SM is checked, not lost |
| 22 | SM checked, RM lost, T checked | `check_skill` Magical | Death; the cause includes the Magical filter |
| 23 | SM checked, RM, T | `lose_skill` Magical; answer SM | Offer SM, RM, T. SM is lost |
| 24 | RM1 stationary, RM2, T | `lose_resource` stationary | Offer RM1, T |
| 25 | SM, RM2 not stationary | `lose_resource` stationary | Skipped; nothing changes |
| 26 | RM1 stationary, RM2 | `lose_resource` | Offer RM1, RM2 |

### Several costs, choices and options

| # | Start | Action | Expected |
|---|---|---|---|
| 27 | SM checked, RM, T checked | `check_skill`, then `lose_resource` | RM pays the first; the second is death. RM stays lost |
| 28 | SM, RM, T | choice `lose_resource` or `lose_skill`; pick `lose_resource`; answer T | T is checked; SM and RM stay held |
| 29 | SM, RM, T | the same choice; pick `lose_skill` | Offer SM only |
| 30 | SM checked, T checked | choice `check_skill` or `lose_resource` | Death; step kind `choice`, listing both costs |
| 31 | no Experiment; SM checked | choice `lose_entry` (Experiment) or `lose_resource` | Death; the Experiment option is not offered |
| 32 | one Experiment; SM checked | the same choice | Only `lose_entry` is offered; no death |
| 33 | SM checked, T checked | an optional `check_skill` | Passed over; no death |
| 34 | no Experiment; T checked | choice of `lose_entry` or `lose_tradition` | Only `lose_tradition` is offered; T is lost |

### Uncheck, gain, and Traditions

| # | Start | Action | Expected |
|---|---|---|---|
| 35 | SM checked, SG | `uncheck` a Skill; answer SM; then `check_skill`, answer SM | Offer SM. SM is unchecked, then checked again |
| 36 | SM, T | `uncheck` a Skill or Tradition | Skipped |
| 37 | SM checked, SG checked, T checked | `uncheck` a Magical Skill or a Tradition | Offer SG, T |
| 38 | SM checked and lost | `uncheck` a Skill | Skipped |
| 39 | nothing | `gain_skill` Magical, name "  Hum  " | Id `skill_1`, name "Hum", Magical, unchecked, held |
| 40 | nothing | `gain_skill` with a name of three spaces; of 81 letters; of 80 letters | `empty_name`; `name_too_long`; gained |
| 41 | nothing | `gain_skill` with no filter and no type given | `bad_value`; nothing is added |
| 42 | nothing | `gain_resource` Magical, stationary | Held Magical Resource, `stationary` true |
| 43 | T checked | `gain_tradition` "Smoke" | A second Tradition: Magical, unchecked, no link. It can pay for the next cost |
| 44 | T1, T2 checked | `lose_tradition`; answer T2 | Offer T1, T2. T2 is lost |
| 45 | T lost | `lose_tradition` | Skipped; no death |
| 46 | RG, T linked to RG | `lose_resource`; answer RG | RG is lost; T is unchanged and still linked |
| 47 | two Skills gained, the first then lost | `gain_skill` | Id `skill_3`; the lost Skill is still on the record |

### Characters

| # | Start | Action | Expected |
|---|---|---|---|
| 48 | A friendly Mundane; B neutral Mundane; C friendly Magical | `kill_character` friendly Mundane; answer A | Offer A. A is dead, cause `killed` |
| 49 | B neutral Mundane | `kill_character` friendly Mundane; create "Ada" | "Ada" is created friendly and Mundane, then is dead with no second question. B is living |
| 50 | nobody | `create_character` hostile Magical, if none fits; create "Mire" | "Mire" is living, hostile and Magical |
| 51 | M hostile Magical | the same step | Nothing is asked or created |
| 52 | M hostile Magical, dead | the same step | A new Character is asked for |
| 53 | C Magical, Heir | `kill_character`; answer C | C is dead and `is_heir` stays true. The result's type is Magical. The game goes on |
| 54 | C Magical, Heir | `create_character` Magical "Ivo", made the Heir | Ivo is the Heir; C is living and no longer the Heir |
| 55 | nobody | `create_character` Mundane, made the Heir | `bad_value`; nobody is added |
| 56 | A Mundane; C Magical | declare A dead of age; then C | A is dead, cause `age`. For C, `not_legal` |
| 57 | A Mundane, dead | declare A dead of age; `kill_character` | `not_legal`; A is not in the offer, so a Character is created first |

### After death

| # | Start | Action | Expected |
|---|---|---|---|
| 58 | nothing, no cost asked | none | The wizard is alive |
| 59 | nobody is the Heir; then death as in case 5 | `gain_skill` | The game is over. `game_over`; nothing is added |

A death with a living Heir is tested by the cases of `succession.md`, section 13.

## 11. Open questions

Each has a default, used above, so building can go on.

1. **What "any trait of the other type will do" covers.** `hub/decisions.md` says that with no Magical trait "the same swap applies and any trait of the other type will do". That could mean Mundane instead of Magical, or a Resource instead of a Skill. Default: both, offered together, so neither reading is refused. A narrower rule would offer Mundane Skills first and Resources only when those run out.
2. **A Mundane filter with nothing Mundane left.** The decision mentions only Magical. Default: the same rule with the types exchanged.
3. **Can checked Skills be lost?** Default: yes. The draft's prompt 42 asks for an "Unchecked" Skill specially, which suggests that others may be checked.
4. **Can a Tradition pay for "lose a Skill"?** The draft names only the other two costs. Default: no while a fitting Skill is held, yes once the cost has become "lose a Resource".
5. **Choices with a cost that has run out.** With Skills but no Resources, a player told "Lose any Resource or Skill" can pick "lose a Resource" and check a Skill instead of losing one. Default: allowed, because each option behaves as it does alone.
6. **A stationary Resource when none is held.** Default: skipped. No prompt from 1 to 8 asks for one.
7. **Prompt 4, "Create a new Experiment or Uncheck an old one".** Experiments are never checked. Default: uncheck one Skill of either type.
8. **Linked trait for a Tradition gained in play.** The draft gives one only at wizard creation. Default: none.
9. **Naming an Heir in Stage 1.** Default: offered whenever a Magical Character is created and will live. The Heir takes over at the wizard's death (`succession.md`).
10. **Longest name.** Default: 80 characters.
