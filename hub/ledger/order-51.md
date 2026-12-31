# Order 51: Spec: bring the rule, pack and save specs up to Stage 3

- Type: spec
- Maker: analyst-1

# Order: Spec: bring the rule, pack and save specs up to Stage 3

- Type: spec
- Writes: hub/specs/prompts-and-movement.md, traits-and-costs.md, projects-relationships-archive.md, prompt-pack-format.md, save-and-resume.md, wizard-creation.md

## Goal
The earlier specs agree with `succession.md` and `practice-pack.md`, so that a builder who reads any one of them is not misled.

The changes are already decided and listed. Make them; do not redesign them:
- `hub/specs/succession.md`, section 17: the tables for the six files above.
- `hub/specs/practice-pack.md`, section 14: the tables for `prompt-pack-format.md` and `save-and-resume.md`.

The tables for `play-screen.md` belong to another order being done now. The row for `README.md` is for the owner.

### Settled here
- **Keep every existing section number and test case number.** Code comments, tests and other specs cite them. New test cases go after the last existing number, wherever they stand in the text.
- **One owner for each rule.** Where a table says to add cases or fields that `succession.md` or `practice-pack.md` already gives in full, refer to them by file, section and case number. Do not copy them. The Ritual `succession.json` stays in `succession.md`, 4.2 only.
- Both tables change some of the same places, such as the lists of owners. Carry out both.
- Builders are working from `succession.md` at the same time, so change no name, value, code or word that it gives.
- If you find a fault in a listed change, make the smallest correction that works and name it in the report. If the fault is in `succession.md` or `practice-pack.md`, leave the file alone and describe the fault in the report.

## Scope
Only the six files named above.

## Done when
- Only those six files are changed.
- Every row of the listed tables for these files has been carried out. The report lists each row with the section where it now stands.
- No existing section or test case has a new number, and every cross-reference in the six files points to a section or case that exists, also those into `succession.md` and `practice-pack.md`.
- Every JSON block in the six files still parses.
- Searching the six files finds no statement that any death ends the game, that a living Heir changes nothing, that the save version is 1, or that the number of slots is always five, unless it is about a game without succession data, a version 1 file or the number a line begins with. The report names the words that were searched for and each match that was kept, with the reason.
- Nothing contradicts `hub/decisions.md` or the Stage 3 section of `hub/roadmap.md`, and nothing on that stage's out-of-scope list is added.
- The checks in the top-level README are run and their output is in the report.
