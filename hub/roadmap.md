# Roadmap

The planner works on the earliest stage that is not finished, and only that one.
A stage is finished when every acceptance line is covered by a merged order in
`hub/ledger/`. The owner opens each stage by writing it here.

## Stage 1: Eight prompts and a record sheet

**Goal:** Play a ready-made wizard through prompts 1 to 8 of the draft, with
every cost, slot and repeat visit handled. This proves that choosing between
Projects and Relationships is interesting before anything else is built.

Order of work:

1. Specs first: traits and costs; Projects, Relationships and Archive; prompts and movement; the prompt pack format; the play screen.
2. The rules, with no interface, covered by headless tests.
3. The prompt pack for prompts 1 to 8, in `assets/packs/ritual/`.
4. The interface that shows them.
5. Remove the placeholder `Counter` script, its test and the placeholder scene.

The ready-made wizard, from the example in the draft:

- **Concept:** a competent city professional in Portland, Oregon, who turns to the occult out of boredom with a life they never chose.
- **Characters:** Dana, a sister (Mundane, friendly); Marcus, a manager (Mundane, neutral); Wren, a bookseller's apprentice (Magical, friendly, Heir).
- **Skills:** Read the Room (Mundane); Work Through the Night (Mundane); Draw a Warding Circle (Magical).
- **Resources:** A Rented Apartment (Mundane, stationary); A Modest Savings Account (Mundane); My Grandmother's Fountain Pen (Mundane); A Water-Stained Grimoire (Magical).
- **Tradition:** Patient Book-Magic, with the grimoire as its linked trait.
- **Relationships:** "Family", with the Encounter "Dana finds chalk on my floorboards; I tell her it is for yoga." "The Office", with "Marcus praises a report I do not remember writing; I thank him and go home early."
- **Projects:** "Learn to Read the Grimoire", with the Experiment "I copy one page of the grimoire until the ink moves; I do not sleep." "Prove It Was Real", with "Wren and I ward an empty room; something knocks from inside."

Acceptance (each line is something a test or a person can check):

- Checking a Skill, losing a Resource, and checking a Tradition in place of either follow `hub/decisions.md`, including what happens when none is left.
- A Skill or Tradition that is already checked cannot be checked again.
- Only traits that fit a step (Magical, Mundane, friendly, stationary) are offered for it.
- A third Experiment completes a Project, frees its slot, and lets the player uncheck one Magical Skill or Tradition.
- A new entry with no room makes the player give up a Project or Relationship first, with the option to save one entry to the Archive.
- Losing the last Relationship ends the game.
- With a fixed seed, d10 minus d6 moves as expected; a result below prompt 1 stops at prompt 1; a repeat visit shows the next entry; a prompt with no entries left passes the player to the next one that has some.
- For this stage only, moving past prompt 8 carries on counting from prompt 1, and the game ends with a summary after 12 prompts. (Without this, eight prompts would last about three rolls.) Both numbers are pack settings.
- Every entry of prompts 1 to 8 can be resolved from start to finish in a headless test.
- The rules contain no prompt text and no prompt numbers: changing a prompt means changing only the pack.
- The game launches to a screen where the owner can read the current prompt, carry out its steps, type an entry, see the whole record sheet, and roll again.
- When the game ends, the owner sees everything they wrote, in order, and can start over.

Out of scope for this stage: wizard creation, heirs, lasting effects, saving,
export, the other 59 prompts, endings, sound, final art, and any TYOV pack.

## Stage 2: Your own wizard

**Goal:** Invent your own wizard, play them, close the game at any moment, and
find everything in the same place when you come back. This proves that players
care more about losing things they made up themselves.

This stage starts once every acceptance line of Stage 1, the play screen
included, is covered in the ledger.

Order of work:

1. Specs first: wizard creation; save and resume; then the changes these make to the prompt pack format, the turn and the play screen. They use the proposed rules below.
2. Creation rules, with no interface, covered by headless tests. The steps, their counts and any wording from the draft are data in `assets/packs/ritual/`, as the design document asks.
3. Save and resume rules, with no interface, covered by headless tests.
4. The interface: the start screen, then the creation screens, then saving and resuming.

What creation asks for, in this order:

1. **Concept:** who the wizard is, when and where they live, and how they meet the arcane.
2. **Characters:** two Mundane, then one Magical, who is the Heir. The player chooses each one's disposition.
3. **Skills:** three, each Mundane or Magical.
4. **Resources:** three, each Mundane or Magical, and stationary or not.
5. **Tradition:** one, and with it one new Magical Character, Skill or Resource, linked to it. This comes on top of the traits above, like the grimoire in Stage 1. If it is a Character, they are not the Heir.
6. **Entries:** one Encounter, then three more, each an Experiment or an Encounter as the player chooses. Each goes in its own new Project or Relationship, which the player names. That fills four of the five slots.

Proposed rules. The documents did not settle these, so Claude suggested them on
2026-12-29. They stand once the owner merges this section, until the owner
changes them:

- **Ready-made wizard:** it stays, as a second choice beside making your own.
- **Name:** creation also asks for the wizard's name, before the concept. The same length limits apply as for a trait.
- **Concept length:** one text box, required, up to 1,500 characters.
- **Changing your mind:** until the player presses "Begin", they can go back and change any answer. After that, accepted answers stand, as in Stage 1.
- **Starting entries:** sentences written in creation come first in "What you wrote", marked as written before the first prompt. They do not count towards the prompt limit. The ready-made wizard's entries stay out of the list, as now.
- **Saving:** it is automatic, after every roll and every accepted answer, in creation as well as in play. There is no save button and no undo. Text typed but not yet accepted is not saved.
- **One game at a time:** a finished game can still be opened and read. Starting another asks first, then sets the old save file aside in the same folder instead of deleting it.
- **Changed packs:** a save keeps its own copy of the pack it began with, so later edits to prompts affect new games only.
- **Game length:** moving past prompt 8 still carries on from prompt 1, and the game still ends after 12 prompts, until Stage 4 brings the other prompts.

Acceptance (each line is something a test or a person can check):

- The game opens on a start screen that offers a new wizard and the ready-made one, and "Continue" first when there is a saved game.
- A headless test can create a wizard from the first question to the last. The result has exactly the traits, Heir, link, entries, Projects and Relationships listed above, with nothing checked or lost and an empty Archive.
- Creation cannot finish with a part missing, a trait without a type, a Tradition without its linked Magical trait, or no Relationship.
- Going back and changing an earlier answer keeps the other answers. If the linked trait is changed to another kind, the old one is gone.
- While writing each starting entry the player can see the traits made so far. The app reminds them to use at least one, but does not check, and never suggests text.
- Every entry of prompts 1 to 8 can be resolved with a created wizard in a headless test.
- Changing how many Skills creation asks for means changing only the pack.
- For every kind of question the game can ask, in creation and in play, a test saves there, loads into a new game, and finds the same question, options, record, history, marker, used prompts and count.
- With the same answers, a game saved and loaded after every action ends exactly like one that was never closed, dice included. Closing the game cannot change a roll.
- Text comes back exactly as typed, including quotation marks, line breaks, accents and emoji.
- If the program stops while saving, the last complete save still opens.
- A save that is damaged, or from a version the game cannot read, gives a plain message. It is never deleted or overwritten, and a new game can still be started.
- If saving fails, for example because the disk is full, the player is told and can go on playing.
- A finished game reopens on its ending, with everything the player wrote.
- The owner can create a wizard, answer two prompts, close the window in the middle of a third, launch again, and carry on from the same question.

Out of scope for this stage: the heir taking over (any death still ends the
game), lasting effects, several saved games side by side, export, longer journal
writing, changing a wizard after "Begin", saving a wizard for reuse, random or
suggested ideas, the other 59 prompts, endings, sound, final art, and any TYOV
pack. No balance changes either: the numbers in `scripts/sim/balance.gd` and the
Stage 1 pack settings stay as they are.

## Later stages

- Stage 3: The line continues (heirs, succession, lasting effects)
- Stage 4: The full ritual (prompts 9 to 67 and the nine endings)
- Stage 5: The journal (longer writing, export, presentation)
- Stage 6: Rule packs (load a second game, tested with a made-up pack)
