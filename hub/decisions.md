# Decisions and open questions

The owner's word on anything a spec could get wrong. This file overrides every
spec. Add a dated line whenever you settle something.

## Working decisions

- **Engine:** Godot 4.8, GDScript.
- **Development style:** a small complete playable loop first, then systems added in stages.
- **Rules and interface are separate.** Rules live in `scripts/sim/` as `RefCounted` classes and never need a scene. Interface code in `scripts/ui/` calls the rules and shows the result; it does not implement rules.
- **Randomness is injected.** One `RandomNumberGenerator` is passed into the rules, so a test can fix the seed.
- **Limits live in one script** (`scripts/sim/balance.gd`) as named constants, so the owner can tune them after playing.
- **Display names and internal ids are distinct** wherever behaviour depends on identity.
- **Dependencies:** no addons without a concrete need.
- **Prompts are data.** Packs live in `assets/packs/<pack>/`. Each entry holds its text and an ordered list of steps.

## Decisions for this game

Where each rule comes from: **[owner]** said by Garrett, **[draft]** the rules
draft, **[sheet]** the draft's play template, **[TYOV]** taken from Thousand
Year Old Vampire, **[proposed]** suggested by Claude on 2026-12-29 to fill a gap. A
proposed rule stands until the owner changes it.

### Direction

- 2026-12-29 [owner] Ritual is a mod of TYOV. Use TYOV for missing rules and themes, and lean into the similarities.
- 2026-12-29 [owner] An app that can run either game is the alternate goal.
- [proposed] No TYOV prompt text or PDF goes into this repository.

### Movement

- [sheet, TYOV] Roll d10 minus d6. Positive moves forward, negative moves back, 0 stays on the same prompt.
- [TYOV] The marker starts on prompt 1 and the first roll is made before any prompt is answered.
- [proposed] A move below prompt 1 stops at prompt 1.
- [TYOV] Each return to a prompt uses its next entry. If all its entries are used, move forward to the next prompt that has one.

### Costs and death

- [sheet, TYOV] Told to check a Skill with none available: lose a Resource instead. Told to lose a Resource with none left: check a Skill instead.
- [draft] For either cost the player may check an unchecked Tradition instead, at any time, not only as a last resort.
- [draft, TYOV] If none of these can pay, the wizard dies.
- [proposed] If a step asks for a Magical Skill or Magical Resource and there is none, the same swap applies and any trait of the other type will do.
- [TYOV] Told to lose a Skill with none left: lose a Resource instead.
- [proposed] A step that is impossible for any other reason is skipped, for example "lose an Experiment" with no Experiments.
- [TYOV] A step that needs a Character when none fits creates one first.
- [TYOV] Characters die only when a prompt says so or when the player decides an old Mundane Character has died of age.

### Entries, Projects and Relationships

- [draft] Projects and Relationships share five slots, with up to three entries each.
- [draft] Experiments go only in Projects, Encounters only in Relationships.
- [TYOV] Every prompt produces at least one entry. [proposed] If the prompt already tells you to create one, that is the one; otherwise it is written last and the player chooses its kind.
- [proposed] Steps are carried out in the order they are written.
- [draft] A completed Project is no longer active. [proposed] It frees its slot, and it and its Experiments can no longer be lost.
- [draft] Completing a Project unchecks one Magical Skill or Tradition, as well as any effect of the prompt.
- [proposed] A full Relationship stays active and keeps its slot.
- [proposed] A Project or Relationship whose entries are all gone stays, empty, until it is lost.
- [draft] Losing the last Relationship ends the game even if there is an Heir.

### Archive

- [draft] When a Project or Relationship is lost, one of its entries may be saved to the Archive. Saved entries still count as Experiments or Encounters.
- [proposed] The Archive holds four entries (a TYOV Diary holds four Memories). When it is full, saving means dropping one.
- [proposed] Unlike a TYOV Diary, the Archive is not a Resource and cannot be lost.

### Heirs (Stage 3)

- [draft] The succession steps in the draft stand, in the order written. Losing all Relationships during succession does not end the game.
- [proposed] When a prompt says "you die", succession happens at that point and the new wizard carries out the rest of the entry. When a cost causes the death, the rest of the entry is skipped.
- [proposed] There is one Heir at a time. Naming a new one replaces the old one, who stays as a Character.
- 2026-12-30 [owner] A new wizard does not get an Heir automatically. They start without one, and get one only when a prompt creates a Magical Character and the player makes them the Heir.
- 2026-12-30 [proposed] A line needs two slots, one for a Project and one for a Relationship. If a succession would take a slot from a line that has two, the line ends there.

## Not yet decided

The planner plans nothing listed here. None of it is needed for Stages 1 to 3.

- **The nine endings**, prompts 68 to 76. Drafts are in `hub/reference/prompt-notes.md`.
- **Prompts that need a rewrite or a ruling:** 12, 14, 34 and 67. See `hub/reference/prompt-notes.md`. Also 22, second entry: it says that you "no longer automatically generate an Heir", but no wizard does.
- **Do wizards carry a visible sign of magic**, like a TYOV Mark? The draft has nothing like it.
- **Platforms** beyond a Windows desktop build.
- **Can the player override the app** and edit the record sheet freely, as at a table?
- **Release and permission.** Before any public release, ask Tim Hutchings about both Ritual and a TYOV pack. When a commenter asked to hack the mechanics he answered "Yeah, hack away!" (https://timhutchings.itch.io/tyov), which is encouraging but is not a licence. A free fan tool says it had his permission, and automates only the dice and prompt order (https://ocb934.itch.io/tyov-app).
