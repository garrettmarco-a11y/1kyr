class_name SaveFiles
extends RefCounted
## The save folder: looks at it, opens the saved game, writes it safely and sets an
## old game aside. The rules are in hub/specs/save-and-resume.md, sections 3, 6, 8.1,
## 9.3 and 10; the bytes of a file are made and checked by save_files_format.gd.
##
## One object stands for one running program: it remembers which files it knows, and
## whether an old file is still to be put aside. Make one and keep it.
##
## The start screen calls look(), and hands the `sha256` it got back to
## continue_game(), set_aside() or start_without_saving(). That says which file the
## player saw. It is the SHA-256 of the file, UNREADABLE for a file that cannot be
## read, or "" for no saved game. After that, save() follows every accepted action.
##
## Two readings, which change nothing:
##   is_still(seen)    whether the saved game is still the one that was seen. Ask it
##                     when a button of the start screen is pressed.
##   was_ever_saved()  whether the present game has ever been saved. After save_failed
##                     it decides what the player would lose by closing the window.
##
## Errors: save_failed, save_changed, set_aside_failed. "" is none.
## Data is described in save_files_format.gd; everything handed out is a copy.

const SAVE_NAME := "game.sav"
const NEW_NAME := "game.sav.new"
const ASIDE_NAME := "old-game-%d.sav"

const UNREADABLE := "unreadable"

var _folder: String
var _fits: Callable

## The SHA-256 of each file this program knows (6.1), as keys.
var _known := {}

## What the player saw of the old file that is still to be put aside (9.3); "" if none.
var _to_put_aside := ""

## Whether the present game is in a file: it was opened from one or saved to one.
var _was_saved := false


## fits is given the data of a file and returns whether it fits (8.1, row 10).
func _init(folder: String, fits := Callable()) -> void:
	_folder = folder
	_fits = fits


# --- The start screen ---

## Changes nothing, here or in the folder. Returns:
##   result: no_save, cannot_open, incomplete, damaged, wrong_version or ready
##   path:   of the saved game; "" if there is none
##   sha256: see the top of this file
##   data:   the saved data if ready, otherwise null
func look() -> Dictionary:
	var found := _find()
	if found["name"] == "":
		return {"result": "no_save", "path": "", "sha256": "", "data": null}
	var checked := SaveFilesFormat.check_bytes(found["bytes"], _fits)
	return {
		"result": checked["result"],
		"path": _path(found["name"]),
		"sha256": found["sha256"],
		"data": checked["data"],
	}


## "Continue". Returns what look() does, and `error`: save_changed if the saved game
## is not the ready file that was seen. From here on this program knows the file.
func continue_game(seen: String) -> Dictionary:
	var now := look()
	var same: bool = now["result"] == "ready" and now["sha256"] == seen
	now["error"] = "" if same else "save_changed"
	if same:
		_known[seen] = true
		_to_put_aside = ""
		_was_saved = true
	return now


## Whether the saved game is still the one that was seen, by the `sha256` that look()
## returned (9.1). No saved game stays the same while there is none, and one that
## cannot be read while it cannot be read.
func is_still(seen: String) -> bool:
	return _find()["sha256"] == seen


## The name that a game set aside now would get, for the question to the player.
func next_aside_name() -> String:
	var n := 1
	while _is_taken(_path(ASIDE_NAME % n)):
		n += 1
	return ASIDE_NAME % n


## Call this before every other game that is started, also with no saved game (""):
## then nothing is moved and the name is "", unless there is one by now.
## Returns {"error": "", "name": the new name}, or save_changed or set_aside_failed.
func set_aside(seen: String) -> Dictionary:
	var found := _find()
	if found["sha256"] != seen:
		return {"error": "save_changed", "name": ""}
	var new_name := ""
	if found["name"] != "":
		new_name = _move_aside(found)
		if new_name == "":
			return {"error": "set_aside_failed", "name": ""}
	_known.clear()
	_to_put_aside = ""
	_was_saved = false
	return {"error": "", "name": new_name}


## After set_aside_failed: every save of the new game first tries again.
func start_without_saving(seen: String) -> void:
	_known.clear()
	_to_put_aside = seen
	_was_saved = false


# --- Saving ---

## Goes through the steps of 6.1. The first that fails ends it.
func save(data: Dictionary) -> Dictionary:
	var made := make_bytes(data)
	var error: String = made["error"]
	var bytes: PackedByteArray = made["bytes"]
	var steps: Array[Callable] = [
		put_old_file_aside,
		check_known,
		make_folder,
		finish_earlier_save,
		write_new.bind(bytes),
		check_new.bind(bytes),
		replace_save,
	]
	for step in steps:
		if error != "":
			break
		error = step.call()
	if error == "":
		_was_saved = true
	return {"error": error}


## True once continue_game() or a save() has worked. False for a new object, and
## again once set_aside() has worked or start_without_saving() was called.
func was_ever_saved() -> bool:
	return _was_saved


## Step 1. Returns {"error": ..., "bytes": ...}.
func make_bytes(data: Dictionary) -> Dictionary:
	return SaveFilesFormat.make_bytes(data)


## Between steps 1 and 2, after start_without_saving(), until it has worked (9.3).
func put_old_file_aside() -> String:
	if _to_put_aside == "":
		return ""
	var found := _find()
	if found["name"] != "":
		# The player agreed to put an unreadable file aside whatever it turns out to be.
		if _to_put_aside != UNREADABLE and found["sha256"] != _to_put_aside:
			return "save_failed" if found["sha256"] == UNREADABLE else "save_changed"
		if _move_aside(found) == "":
			return "save_failed"
	_to_put_aside = ""
	return ""


## Step 2.
func check_known() -> String:
	var found := _find()
	if found["name"] == "" or found["is_failed_write"]:
		return ""
	if found["sha256"] == UNREADABLE:
		return "save_failed"
	return "" if _known.has(found["sha256"]) else "save_changed"


## Step 3.
func make_folder() -> String:
	if DirAccess.dir_exists_absolute(_folder):
		return ""
	# Godot logs an error for a path that runs through a file, so look for one first.
	var path := _folder
	while path != path.get_base_dir():
		if FileAccess.file_exists(path):
			return "save_failed"
		path = path.get_base_dir()
	return _failed_unless_ok(DirAccess.make_dir_recursive_absolute(_folder))


## Step 4.
func finish_earlier_save() -> String:
	var path := _path(NEW_NAME)
	if not FileAccess.file_exists(path):
		return ""
	var bytes: Variant = read_file(path)
	if bytes == null:
		return "save_failed"
	return replace_save() if SaveFilesFormat.is_whole(bytes) else ""


## Step 5. The file is known even if writing it fails.
func write_new(bytes: PackedByteArray) -> String:
	_known[SaveFilesFormat.sha256(bytes)] = true
	return _failed_unless_ok(write_file(_path(NEW_NAME), bytes))


## Step 6.
func check_new(bytes: PackedByteArray) -> String:
	var written: Variant = read_file(_path(NEW_NAME))
	return "" if written != null and written == bytes else "save_failed"


## Step 7.
func replace_save() -> String:
	return _failed_unless_ok(rename_file(_path(NEW_NAME), _path(SAVE_NAME)))


# --- Touching files: a test can replace each of these three ---

## All reading. Returns the bytes, or null if the file cannot be read.
func read_file(path: String) -> Variant:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var length := file.get_length()
	var bytes := file.get_buffer(length)
	var error := file.get_error()
	file.close()
	if bytes.size() != length or not error in [OK, ERR_FILE_EOF]:
		return null
	return bytes


## All writing.
func write_file(path: String, bytes: PackedByteArray) -> Error:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		return FileAccess.get_open_error()
	var stored := file.store_buffer(bytes)
	file.flush()
	var error := file.get_error()
	file.close()
	return error if stored or error != OK else ERR_FILE_CANT_WRITE


## All renaming. Godot replaces a file that has the new name.
func rename_file(from: String, to: String) -> Error:
	return DirAccess.rename_absolute(from, to)


# --- Helpers ---

## The saved game (3.4). Its name is "" if there is none; sha256 is as at the top of
## this file; bytes is null if it cannot be read. is_failed_write is rule 4: only a
## damaged game.sav.new, which is not in the way of a save.
func _find() -> Dictionary:
	var new_bytes: Variant = null
	var has_new := FileAccess.file_exists(_path(NEW_NAME))
	if has_new:
		new_bytes = read_file(_path(NEW_NAME))
		if new_bytes == null or SaveFilesFormat.is_whole(new_bytes):
			return _found(NEW_NAME, new_bytes)
	# A file that is locked is there all the same: only reading it fails.
	if FileAccess.file_exists(_path(SAVE_NAME)):
		return _found(SAVE_NAME, read_file(_path(SAVE_NAME)))
	if has_new and not SaveFilesFormat.is_cut_off(new_bytes):
		return _found(NEW_NAME, new_bytes, true)
	return {"name": "", "bytes": null, "sha256": "", "is_failed_write": false}


func _found(file_name: String, bytes: Variant, is_failed_write := false) -> Dictionary:
	return {
		"name": file_name,
		"bytes": bytes,
		"sha256": UNREADABLE if bytes == null else SaveFilesFormat.sha256(bytes),
		"is_failed_write": is_failed_write,
	}


## Steps 2 to 4 of 9.3. Returns the new name, or "" if a rename was refused.
func _move_aside(found: Dictionary) -> String:
	if found["name"] == NEW_NAME:
		# It may be only the first part of a save, and would replace a good game.sav.
		if found["bytes"] == null:
			return ""
		if replace_save() != "":
			return ""
	var new_name := next_aside_name()
	if rename_file(_path(SAVE_NAME), _path(new_name)) != OK:
		return ""
	return new_name


func _path(file_name: String) -> String:
	return _folder.path_join(file_name)


func _is_taken(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)


func _failed_unless_ok(error: Error) -> String:
	return "" if error == OK else "save_failed"
