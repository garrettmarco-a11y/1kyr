# Roadmap

The planner works on the earliest stage that is not finished, and only that one.
A stage is finished when every acceptance line is covered by a merged order in
`hub/ledger/`. The owner opens each stage by writing it here.

## Stage 1: Eight prompts and a record sheet (current)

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

## Later stages

- Stage 2: Your own wizard (creation, save and resume)
- Stage 3: The line continues (heirs, succession, lasting effects)
- Stage 4: The full ritual (prompts 9 to 67 and the nine endings)
- Stage 5: The journal (longer writing, export, presentation)
- Stage 6: Rule packs (load a second game, tested with a made-up pack)
