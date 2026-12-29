# Game design: Thousand Year Ritual

Written by the owner. The planner reads this before every plan. Rules that
fill gaps in the original draft are in `hub/decisions.md`, which wins over this
file. The original rules and all 67 prompts are in
`hub/reference/ritual-rules-draft.md`; fixes and new endings are in
`hub/reference/prompt-notes.md`.

## Premise

You are a wizard trying to keep hold of a human life while magic asks for more
of it. You roll dice, land on a prompt, answer its question in a sentence, and
pay what it costs. When your wizard dies, an heir takes up the work with less
than you had. Over a thousand years you write the history of one magical line.

It is a solo journaling game and openly a mod of Tim Hutchings' *Thousand Year
Old Vampire* (TYOV). It keeps that game's engine: prompts, dice movement, short
entries, and too little room to keep everything. The vampire loses the past by
forgetting it. The wizard loses it by choosing the work over people, or people
over the work.

The feeling to aim for: absorbed and proud of the work, then aware of what it
cost.

## Core loop

1. Roll d10 minus d6 and move that many prompts forward or back.
2. Read the prompt. A first visit shows its first entry; a return visit shows the next.
3. Do what it says: check, gain or lose Skills, Resources, Characters and Traditions.
4. Write one sentence as an Experiment (magical work) or an Encounter (mundane life).
5. Put that sentence in a Project or a Relationship. If there is no room, give one up.
6. Roll again, until the line ends.

A full game runs about 30 prompts. Each differs through the dice, the wizard
you invented, and what you have already given up.

## Systems

### Traits (in the first playable)

- **Skills** are checked when used, once each. **Resources** are lost when spent. **Traditions** are lasting magics that can be checked in place of either cost.
- **Characters** are people and creatures in the story. One Magical Character can be the Heir.
- Every trait is marked Mundane or Magical, because prompts ask for one or the other. Resources can also be stationary. Characters are friendly, neutral or hostile.
- The player sees all of it on one record sheet. Checked and lost things stay readable, because prompts can bring them back.

### Projects and Relationships (in the first playable)

This is the heart of the game and its main difference from TYOV.

- The two share five slots. Each holds up to three entries: Experiments in Projects, Encounters in Relationships.
- A Project with three Experiments is completed. It leaves its slot, joins the record of finished work, and lets you uncheck a Magical Skill or a Tradition.
- A Relationship never completes. It holds its slot for as long as you keep it, so people always look like the expensive choice.
- Lose your last Relationship and the wizard loses touch with reality. The line ends there, with no heir.

### Prompts and movement (in the first playable)

- Prompts are numbered, and some have second and third entries that continue the story on a return visit. Only about half of games ever reach a third entry, so those can be drastic.
- The app shows a prompt's instructions as steps, in order, and offers only the traits that can legally pay for each step. The player makes every choice. The app never writes for the player.

### Death by cost (in the first playable)

- If a cost cannot be paid with a Skill, a Resource or a Tradition, the wizard dies.
- In the first playable, any death ends the game with a summary. Succession comes later.

### Archive (in the first playable)

- When you give up a Project or Relationship you may save one entry from it. Saved entries still count, and heirs inherit them.

### Wizard creation (later)

- Concept, two Mundane Characters, one Magical Character (the Heir), three Skills, three Resources, one Tradition with a linked Magical trait, one Encounter, and three more entries of either kind, each in its own Project or Relationship.
- Until this is built, the game starts with a ready-made wizard.

### Heirs and succession (later)

- When a wizard dies with an Heir, the heir becomes the wizard. They keep the Resources, Characters and Archive, start with new Skills, lose every Relationship and all but one Project, and lose a Tradition or a permanent slot.
- The shrinking line is the game's clock. Early heirs inherit a great house; late ones inherit a cramped one.

### Lasting effects (later)

- Some prompts change the rules from then on: extra slots kept for one purpose, *Everlasting Life*, a Tradition that costs a Skill on every prompt, an heir who starts with less.

### Endings (later)

- The draft has no prompt that finishes the ritual. TYOV ends its list with nine closing prompts, and since the largest move is nine, no roll can jump past them. Ritual gets nine of its own, numbered 68 to 76.

### Journal (later)

- Every answer is kept in order with its prompt number and the wizard who wrote it. The player can add longer text to any entry and export the whole history as a Markdown file.

### Save and resume (later)

- A game can be put down for weeks and picked up in the same place.

### Rule packs (later)

The other goal is one app that can run Ritual or TYOV. Prompts, trait names,
limits and creation steps are data in a pack, and the engine reads the pack.
Ritual is the first pack. The engine must allow for these differences:

| | Ritual | TYOV |
|---|---|---|
| Containers | Projects and Relationships share five slots | Five Memories, one kind |
| Entries | Experiments, Encounters | Experiences |
| Full container | Projects complete, Relationships stay | Stays |
| Kept for later | Archive of single entries | Diary: whole Memories, and it can be lost |
| Characters | Mundane, Magical | Mortal, Immortal |
| Only in this game | Traditions, Heir | Marks |
| Death | Heir takes over | Game over |

TYOV's prompts belong to their author. They are never put in this repository or
shipped without his permission. The engine is tested with a small made-up pack
that has TYOV's structure and none of its text.

## What the game is not

- Not a game where an AI writes the story. The player writes every entry.
- Not a combat, spell-list or stat game. A Skill is a phrase, not a number.
- Not something to win on points. A short, disastrous line is a good game.
- Not multiplayer.
- Not strict about time. The app does not track years or ages.
