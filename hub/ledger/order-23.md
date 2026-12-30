# Order 23: Spec: bring the pack, turn, trait and container specs up to Stage 2

- Type: spec
- Maker: analyst-1

# Order: Spec: bring the pack, turn, trait and container specs up to Stage 2

- Type: spec
- Writes: hub/specs/prompt-pack-format.md, prompts-and-movement.md, traits-and-costs.md, projects-relationships-archive.md, wizard-creation.md

## Goal
The Stage 1 rule specs agree with `wizard-creation.md` and `save-and-resume.md`, so that a builder who reads any one of them is not misled.

The changes are already decided and listed. Make them; do not redesign them:
- `hub/specs/wizard-creation.md`, section 16: the tables for the four Stage 1 rule specs.
- `hub/specs/save-and-resume.md`, section 15: the tables for the same four, and the one for `wizard-creation.md`.

The tables for `play-screen.md` belong to another order being done now. So do the rows under "Outside the specs", which wait for a later code order.

### Settled here
- The file `creation.json` and its fields are adopted exactly as proposed in `wizard-creation.md`, 3.1 to 3.3. Builders are using that form now, so change no name, value, code or place. In 3.1 of that spec, replace the sentence that calls it a proposal with a pointer to its place in `prompt-pack-format.md`.
- **Keep every existing section number and test case number.** Code comments, tests and other specs cite them. The new part of `prompt-pack-format.md` that the table calls "new section after 7" therefore becomes section 7.5. New test cases go after the last existing number, wherever they stand in the text.
- Do not copy long passages that would then have two owners. The format and the Ritual file belong in `prompt-pack-format.md`, 7.5; `wizard-creation.md` may keep its copy, and the two must be identical. For the fields of the saved state, refer to `save-and-resume.md`.

## Scope
Only the five files named above. In `wizard-creation.md`, change only the introduction of section 10 and the sentence in 3.1. If you find a fault in a listed change, make the smallest correction that works and name it in the report.

## Done when
- Only those five files are changed.
- Every row of the listed tables for these files has been carried out. The report lists each row with the section where it now stands.
- No existing section or test case has a new number, and every cross-reference in the five files points to a section that exists.
- The JSON of the Ritual `creation.json` in `prompt-pack-format.md` parses, and equals the one in `wizard-creation.md`, 3.2.
- Searching the five files finds no statement that the game cannot be saved, that a game always starts from the ready-made wizard, or that starting over is an action of a finished game.
- Nothing contradicts `hub/decisions.md` or the Stage 2 section of `hub/roadmap.md`, and nothing on that stage's out-of-scope list is added.
- The checks in the top-level README are run and their output is in the report.
