# Order 26: Rules: wizard creation, from the first question to "Begin"

- Type: code
- Maker: builder-1

# Order: Rules: wizard creation, from the first question to "Begin"

- Type: code
- Spec: hub/specs/wizard-creation.md (sections 1, 2, 4 to 9 and 11 to 13)

## Goal
A headless `RefCounted` class in `scripts/sim/creation.gd` asks the questions of creation one at a time, checks and keeps the answers, lets the player go back and change them, and at "Begin" gives the created wizard and its starting lines.

How it fits with the rest:
- It is made from three things: the pack's creation data, a dictionary of limits, and a draft if there is one. The creation data is the object of `creation.json` as the loader will give it: `{"steps": [...]}` with the fields of 3.1, where `text` and `linked_text` are always there (`""` if left out), counts are ints, and `type`, `is_heir` and `entry_kind` are absent when left out. It has already been checked, so the faults of 3.3 need no handling here.
- **The loader and `assets/packs/ritual/creation.json` are being built by another order now.** Do not create or edit them, and do not wait for them. Tests hold their own copy of the data in 3.2, in the loaded form.
- **Limits are passed in** as a dictionary keyed by constant name: `TRAIT_NAME_MIN_LENGTH`, `TRAIT_NAME_MAX_LENGTH`, `CONTAINER_NAME_MIN_LENGTH`, `CONTAINER_NAME_MAX_LENGTH`, `ENTRY_TEXT_MIN_LENGTH`, `ENTRY_TEXT_MAX_LENGTH`, `CONCEPT_MIN_LENGTH`, `CONCEPT_MAX_LENGTH`. More keys may be there and are ignored. The script does not read `Balance` and repeats none of its numbers, because a saved creation goes on with the limits it began with. `balance.gd` belongs to the other order.
- A draft that does not fit gives `bad_draft` and no creation. Choose a way to report this that a caller cannot overlook, and describe it in the comment at the top of the file.
- The class is given no random number generator and draws nothing.
- Everything passed in is copied, and everything handed out is a copy.

Things that are easy to miss:
- The order of the checks in 4.3 decides which error is given.
- After a changed answer, the first question without an answer opens, or `review`; not the next one in line.
- Ids are given out only at "Begin" (9.2). The starting lines keep the order of the questions, which can differ from the order of the containers.
- `turn`, `prompt` and `entry` in a starting line are the int 0.
- `wizard so far` and the open question (section 11) are what a screen will read. Give all their fields.

## Scope
- `scripts/sim/creation.gd`, and helpers named `scripts/sim/creation_<something>.gd` if needed
- `tests/test_creation.gd`, and more files named `tests/test_creation_<something>.gd` if useful
- the `.uid` files Godot makes for them

Change no other file.

## Done when
- These cases of section 13 are covered by tests whose names or comments give the case number, and they pass: 1, 2, 4 to 8, 10 to 53, 55 to 59, 61, 62, 65, 66 and 77 to 79. For 61, 62, 65 and 66, change the creation data in the test instead of a pack file.
- Case 9 is covered in part: the creation data passed in is unchanged after a whole creation. Case 54 is covered for the draft, the created wizard and the starting lines. Case 63 is covered in part: five starting entries give five containers.
- Cases 3, 60, 64 and 67 to 76 belong to other orders. The report says so.
- Case 2 compares both drafts, the created wizard and the starting lines with those printed in section 12, in full.
- After every kind of refused answer, refused opening and refused "Begin", a full copy of what can be read equals the copy taken before.
- A test makes creation with limits that differ from those in `balance.gd` and shows that they are the ones used.
- The script uses no scene, holds no text from the pack and no count of questions, and does not use `Balance`, `PackLoader` or `RandomNumberGenerator`.
- The checks in the top-level README are run and their output is in the report.
