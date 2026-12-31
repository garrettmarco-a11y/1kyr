extends RefCounted
## What the launch option of the practice game means, without a scene. The case numbers
## are those of hub/specs/practice-pack.md, section 10.

const Options := preload("res://scripts/ui/launch_options.gd")
const SOURCE := "res://scripts/ui/launch_options.gd"

const REAL_PACK := "res://assets/packs/ritual"
const PRACTICE_PACK := "res://assets/packs/practice"
const MISSPELT := ["--pratice", "--Practice", "practice", "--practice=1", ""]

## A folder of the test's own. The process id keeps test runs apart.
static var D := "user://test_launch_options_%d" % OS.get_process_id()


# --- The given options, from Godot's two lists ---


func test_case_23_practice_without_the_dashes_before_it() -> String:
	return _same("given", Options.given_options(["--practice"], []), ["--practice"])


func test_case_24_other_words_of_the_engine_are_no_options() -> String:
	return _same("--scene", Options.given_options(["--scene", "res://scenes/main.tscn"], []), []) \
			+ _same("--pratice", Options.given_options(["--pratice"], []), [])


func test_everything_after_the_dashes_is_given() -> String:
	return _same("nothing", Options.given_options([], []), []) \
			+ _same("one", Options.given_options([], ["--practice"]), ["--practice"]) \
			+ _same("all, in order", Options.given_options(["--headless"], ["--fast", "", "--practice"]),
				["--fast", "", "--practice"])


## 6.2: "also together with a right --practice".
func test_practice_of_the_engine_with_a_misspelt_option_opens_nothing() -> String:
	var problem := ""
	for option: String in MISSPELT:
		var given := Options.given_options(["--practice"], [option])
		problem += _same("with \"%s\"" % option, Options.what_opens(given, D), {"unknown": option})
	return problem


# --- What they open ---


func test_case_18_no_option() -> String:
	return _opens([], false)


func test_case_19_practice() -> String:
	return _opens(["--practice"], true)


func test_case_20_practice_twice() -> String:
	return _opens(["--practice", "--practice"], true) \
			+ _opens(Options.given_options(["--practice"], ["--practice"]), true)


func test_case_21_a_misspelt_option() -> String:
	var problem := ""
	for option: String in MISSPELT:
		problem += _same("\"%s\"" % option, Options.what_opens([option], D), {"unknown": option})
	return problem


func test_case_22_practice_with_an_option_that_is_not_known() -> String:
	return _same("after", Options.what_opens(["--practice", "--fast"], D), {"unknown": "--fast"}) \
			+ _same("before", Options.what_opens(["--fast", "--practice"], D), {"unknown": "--fast"})


func test_the_first_of_two_unknown_options_is_named() -> String:
	return _same("two", Options.what_opens(["--fast", "--slow"], D), {"unknown": "--fast"}) \
			+ _same("the other way round", Options.what_opens(["--slow", "--fast"], D), {"unknown": "--slow"}) \
			+ _same("\"\" first", Options.what_opens(["--practice", "", "--fast"], D), {"unknown": ""})


## Section 7: neither folder is inside the other.
func test_the_save_folders_stand_side_by_side() -> String:
	for data_folder: String in ["user://", D, D + "/"]:
		var real: String = Options.what_opens([], data_folder)["save_folder"]
		var practice: String = Options.what_opens(["--practice"], data_folder)["save_folder"]
		if (practice + "/").begins_with(real + "/") or (real + "/").begins_with(practice + "/"):
			return "%s and %s" % [real, practice]
		if real.get_base_dir() != practice.get_base_dir():
			return "%s and %s are not side by side" % [real, practice]
	return ""


## Section 7: nothing is made or changed, whether the folder is empty or in use.
func test_the_data_folder_is_left_alone() -> String:
	_remove(D)
	DirAccess.make_dir_recursive_absolute(D)
	var problem := _data_folder_after_every_call("empty")
	for folder: String in ["saves", "practice-saves"]:
		DirAccess.make_dir_absolute(D.path_join(folder))
		var file := FileAccess.open(D.path_join(folder).path_join("game.sav"), FileAccess.WRITE)
		file.store_string("a game in " + folder)
		file.close()
	problem += _data_folder_after_every_call("in use")
	_remove(D)
	for options: Array in [[], ["--practice"], ["--fast"]]:
		Options.what_opens(options, D)
	if DirAccess.dir_exists_absolute(D):
		problem += "the data folder was made; "
	return problem


# --- The scripts ---


func test_case_35_where_practice_stands() -> String:
	var sim := _files_with("res://scripts/sim", "practice")
	var ui := _files_with("res://scripts/ui", "practice-saves")
	return _same("scripts/sim", sim, []) + _same("scripts/ui", ui, ["launch_options.gd"])


func test_the_script_only_answers() -> String:
	var source := FileAccess.get_file_as_string(SOURCE)
	if source == "":
		return "the script could not be read"
	for word: String in ["FileAccess", "DirAccess", "load(", ".new(", "extends Node", "extends Control"]:
		if source.contains(word):
			return "the script contains \"%s\"" % word
	for line in source.split("\n"):
		if line.contains("OS.") and not line.begins_with("##"):
			return "the script asks OS: " + line
	return ""


# --- Helpers ---


## Looks at the whole answer, with user:// and with D, with and without a slash.
func _opens(options: Array, practice: bool) -> String:
	var save_name := "practice-saves" if practice else "saves"
	var folders := {"user://": "user://" + save_name}
	folders[D] = D + "/" + save_name
	folders[D + "/"] = D + "/" + save_name
	var problem := ""
	for data_folder: String in folders:
		problem += _same("%s in %s" % [options, data_folder], Options.what_opens(options, data_folder), {
			"practice": practice,
			"pack_folder": PRACTICE_PACK if practice else REAL_PACK,
			"save_folder": folders[data_folder],
		})
	return problem


func _data_folder_after_every_call(name: String) -> String:
	var before := _below(D)
	for option: String in MISSPELT + ["--practice"]:
		Options.what_opens(Options.given_options([option], []), D)
		Options.what_opens(Options.given_options([], [option]), D + "/")
	return _same("the data folder, " + name, _below(D), before)


## The text of every file below the folder by its path, and "folder" for a folder.
func _below(folder: String) -> Dictionary:
	var found := {}
	for file_name in DirAccess.get_files_at(folder):
		found[folder.path_join(file_name)] = FileAccess.get_file_as_string(folder.path_join(file_name))
	for child in DirAccess.get_directories_at(folder):
		found[folder.path_join(child)] = "folder"
		found.merge(_below(folder.path_join(child)))
	return found


func _remove(folder: String) -> void:
	if not DirAccess.dir_exists_absolute(folder):
		return
	for path: String in _below(folder):
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	for child in DirAccess.get_directories_at(folder):
		_remove(folder.path_join(child))
	DirAccess.remove_absolute(folder)


func _files_with(folder: String, word: String) -> Array:
	var found := []
	for file_name in DirAccess.get_files_at(folder):
		if file_name.ends_with(".gd") and FileAccess.get_file_as_string(
				folder.path_join(file_name)).containsn(word):
			found.append(file_name)
	return found


func _same(what: String, found: Variant, expected: Variant) -> String:
	return "" if found == expected else "%s: expected %s, got %s; " % [what, expected, found]
