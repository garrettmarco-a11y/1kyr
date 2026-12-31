class_name LaunchOptions
extends RefCounted
## What the launch option of the practice game means, as in hub/specs/practice-pack.md,
## sections 6, 7 and 9. Constants and static functions only: lists and a folder in, the
## answer out. No file is opened, no folder is made, and Godot is not asked for its
## lists here: the caller passes them in.
##
## play_screen.gd goes by it. The option, the folders of the packs, the names of the save
## folders and the owner's data folder are written here and in no other script.

const PRACTICE := "--practice"

const REAL_PACK := "res://assets/packs/ritual"
const PRACTICE_PACK := "res://assets/packs/practice"

## Where the program keeps the owner's save folders. Only the program: a test gives a
## data folder of its own.
const OWNERS_DATA := "user://"

## Side by side in the data folder.
const REAL_SAVES := "saves"
const PRACTICE_SAVES := "practice-saves"


## The given options (6.2). engine_args is what OS.get_cmdline_args() gives, and
## user_args what OS.get_cmdline_user_args() gives: everything after the "--". Of the
## first only the right option counts, because the editor puts words of its own there.
static func given_options(engine_args: PackedStringArray, user_args: PackedStringArray) -> Array[String]:
	var given: Array[String] = []
	given.assign(Array(user_args))
	if PRACTICE in engine_args:
		given.append(PRACTICE)
	return given


## What these given options open (6.2, 7), either
##   {"practice": bool, "pack_folder": path, "save_folder": path}
## or, if one of them is not known, only the first such option, as typed:
##   {"unknown": text}
## The text can be "", so ask has("unknown"). data_folder is where both save folders
## stand, with or without a slash at its end.
static func what_opens(options: PackedStringArray, data_folder: String) -> Dictionary:
	for option in options:
		if option != PRACTICE:
			return {"unknown": option}
	var practice := not options.is_empty()
	return {
		"practice": practice,
		"pack_folder": PRACTICE_PACK if practice else REAL_PACK,
		"save_folder": data_folder.path_join(PRACTICE_SAVES if practice else REAL_SAVES),
	}
