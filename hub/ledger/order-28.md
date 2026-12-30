# Order 28: Rules: the save file: safe writing, checked reading and setting old games aside

- Type: code
- Maker: builder-1

# Order: Rules: the save file: safe writing, checked reading and setting old games aside

- Type: code
- Spec: hub/specs/save-and-resume.md (sections 3, 4.1, 4.2, 6, 7, 8.1, 9.3, 10 and 11)

## Goal
Headless `RefCounted` rules in `scripts/sim/save_files.gd` turn plain data into the bytes of a save file and back, write it so that a stop at any point leaves the last complete save readable, tell every kind of bad file apart, and set an old game aside without ever deleting or overwriting it.

How it fits with the rest:
- **It does not know what is in the data.** It takes a dictionary of dictionaries, lists, text, ints, true, false and null, and gives the same back. The state of a game and of creation is being built by other orders now, so tests use made-up data.
- Row 10 of 8.1, data that does not fit, needs those orders. Let the caller pass in a `Callable` that is given the data and says whether it fits. Without one, everything fits. A test uses a stand-in that refuses, which gives `damaged`.
- The save folder is a parameter. `user://` appears nowhere in the script.
- One object stands for one running program: it remembers which files it knows (6.1), and whether an old file is still to be put aside ("Start without saving", 9.3).
- The steps of 6.1 can be called one by one. All reading, all writing and all renaming each go through one function that a test can replace, as section 7 asks.
- It gives the error words and results. The lines shown to the player belong to the interface.

Things that are easy to miss:
- Godot writes U+000B as `\v`, which its own parser refuses (4.2). A typed backslash followed by "v" must stay as it is.
- Every number read becomes an int, at any depth. A fraction or a number outside the range of 4.1 means `damaged`, and a float in data to be saved gives `save_failed`.
- A file that is locked is there, and only opening it fails. It must not be taken for no save.
- `game.sav` is never opened for writing. Looking never writes, renames or deletes.
- Godot's rename replaces a file that exists, so look for a free `old-game-<n>.sav` just before renaming.
- What a copy knows includes its own save whose writing or checking then failed.

## Scope
- `scripts/sim/save_files.gd`, and helpers named `scripts/sim/save_files_<something>.gd` if needed
- `tests/test_save_files.gd`, and more files named `tests/test_save_files_<something>.gd` if useful
- the `.uid` files Godot makes for them

Change no other file.

## Done when
In the cases of section 12, read "answer", "roll" and "act" as saving the next piece of made-up data, and "start a game" as setting aside if there is a saved game, then saving with a new object. Parts about screens, games and creation wait for a later order; the report lists them.

- These cases are covered in that sense by tests whose names or comments give the case number, and they pass: 38 to 41, 44 to 60, 62 to 69, 81 to 87, 90, 93, 94, and 96 to 115. Case 96 searches every script in `scripts/sim/`.
- Case 51 calls the real steps one by one and stops after each. For every row of the table in 6.2 a test opens the folder with new objects.
- Wherever a case says "byte by byte", the test compares the names and bytes of all files in the folder.
- A test compares a small file with a header, length and SHA-256 worked out apart from the code that writes it. Another shows that saving opened data again gives the same bytes.
- Text with every character from U+0001 to U+001F, quotation marks, backslashes, line breaks, accents, "e" with U+0301, Japanese and emoji comes back with the same code points.
- The script draws nothing at random and does not read the clock.
- Every test uses an empty folder of its own under `user://` and removes it afterwards. None uses `user://saves`.
- The tests pass on Windows, and nothing in them depends on Windows alone, because GitHub Actions runs them too. Tests of damaged files leave no script errors in the output; if Godot itself prints a parser error that cannot be avoided, the report says which.
- The checks in the top-level README are run and their output is in the report.
