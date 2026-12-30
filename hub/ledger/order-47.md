# Order 47: Spec: the practice pack for trying succession

- Type: spec
- Maker: analyst-1

# Order: Spec: the practice pack for trying succession

- Type: spec
- Writes: hub/specs/practice-pack.md

## Goal
A builder can add the practice pack and its launch option from this spec. With it the owner can open a small game that kills the wizard within the first few prompts, play a succession, get a new Heir, lose the wizard again, and play a second succession, without touching the real game or its save.

Read first: the Stage 3 section of `hub/roadmap.md`, above all "Practice pack" in its proposed rules and the last acceptance line. These are settled. Then read `hub/specs/prompt-pack-format.md`, `hub/specs/prompts-and-movement.md` (sections 3 to 9 and 11), `hub/specs/save-and-resume.md` (sections 3 and 9), `hub/specs/play-screen.md` ("Giving folders" in 13.2, and what it says of the save and pack folders), and `scripts/ui/play_screen.gd`.

The spec must cover:
- **The pack in full:** every file, ready to copy, in the folder you name under `assets/packs/`. All text is made up for this pack and short, and says plainly that this is practice. It holds no text from the Ritual prompts and none from *Thousand Year Old Vampire*.
- **An order of events that no roll can upset:** some ordinary play, a death by the step "you die" with steps after it for the new wizard, a prompt that creates a Magical Character who may become the Heir, a second death, and at least one ordinary prompt entry after the second succession. Show for every possible roll that this order holds and that the prompt limit does not come first. One simple way is to have few prompts with several entries each, since a return visit shows the next entry.
- **The starting wizard:** a ready-made one with a living Heir, and enough Relationships, Projects and Traditions for each succession question to be worth answering. Between them the two successions should show both prices, a Tradition and a slot, where the player's choices allow it. Say when they do not. Say whether the pack also offers making a wizard, with the simplest default.
- **If the player makes nobody the Heir,** the second death ends the line. Say what the prompt's text tells them beforehand.
- **The launch option:** its exact form on the Godot command line and in the editor on Windows, what a misspelt or repeated option does, and that without it nothing about the game changes.
- **Its own save folder:** where it is, that every file the save rules make stays inside it, and that the practice game never reads or writes the real save. The reverse holds too.
- **What the player sees that tells practice from the real game,** with exact wording, on the start screen and in play.

## Shared terms (the same in both Stage 3 spec orders)
The two specs are written at the same time. Keep to these names, and refer to the other spec by file name instead of defining what it owns.
- `succession.md` owns the rules of succession, its pack data, the step "you die", the line of wizards, and what a save holds about them.
- `practice-pack.md` owns the practice pack's text and prompts, its folder, the launch option that opens it, and its own save folder.
- The step "you die" is `{"kind": "die"}`, with no other fields.
- The pack's succession data is a file of its own, `succession.json`, beside `creation.json`. `succession.md` alone gives its fields and the Ritual values. The practice pack uses a copy of the Ritual file.
- **Succession** = everything from a death with a living Heir to the next ordinary action. **Line** = all the wizards of one game, in order.

## Scope
`hub/specs/practice-pack.md` only. Do not change the existing specs, and do not create the pack itself. End with a section "Changes needed in other specs" that lists, by file and section, each change needed in `prompt-pack-format.md`, `play-screen.md` and `save-and-resume.md`, exactly enough for a later order to make it. Write "none" for a file that needs none.

Out of scope: a menu for choosing packs, a TYOV pack, lasting effects, and any change to the Ritual pack or to `scripts/sim/balance.gd`.

## Done when
- The file exists and no other file is changed.
- Nothing contradicts `hub/decisions.md` or the Stage 3 section of the roadmap, and nothing on that stage's out-of-scope list is included.
- Every JSON block of the pack parses and uses only fields and step kinds of `prompt-pack-format.md`, apart from the step `die`. `succession.json` is named and not written out.
- The report says how the order of events was checked for every possible roll from every place the marker can be.
- No cost before the first death can kill the starting wizard, whatever the player chooses, or the spec shows that such a death also leads to a succession and the rest still works.
- Numbered headless test cases, each with a start, actions and the expected result, cover: the pack loads without errors; several fixed seeds each reach both deaths and an ordinary prompt entry after the second; no new Heir ends the line at the second death; the launch option present, absent and misspelt; and a practice game that leaves a real save in another folder byte by byte as it was.
- The steps for the owner's own check are listed: open the practice pack, lose a wizard, answer every question as the heir, close the window part-way, and carry on.
- Choices the owner left open are under "Open questions" with the simplest default taken.
- The checks in the top-level README are run and their output is in the report.
