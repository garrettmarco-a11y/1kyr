extends RefCounted
## The words of the start screen and about saving, compared with
## hub/specs/save-and-resume.md, hub/specs/play-screen.md and hub/specs/practice-pack.md.

const Words := preload("res://scripts/ui/start_wording.gd")
const SOURCE := "res://scripts/ui/start_wording.gd"

const FOLDER := "C:/Users/Ines/AppData/Roaming/Godot/app_userdata/Ritual/saves"
const ODD_NAMES := [
	"%s", "%d", "100%", "%%", "{0}", "{name}", "[b]Ines[/b]", "\"Ines\" 'M'", "\U01F600 Ines",
	"%s {0} [b] %d \"\U01F468\u200D\U01F469\u200D\U01F467\"",
]


# --- The line under "Continue": case 42 of play-screen.md, 13.2 ---


func test_continue_line_in_creation() -> String:
	return _all([
		[Words.continue_line(_saved("creation", {"position": 5, "positions": 17})),
			"A wizard you are making. Question 5 of 17."],
		[Words.continue_line(_saved("creation", {"position": 18, "positions": 18})),
			"A wizard you are making. Question 18 of 18."],
		[Words.continue_line(_saved("creation")),
			"A wizard you are making. Every question is answered."],
	])


func test_continue_line_in_a_game() -> String:
	return _all([
		[Words.continue_line(_saved("game", {"name": "Ines Marlow", "count": 3, "limit": 12})),
			"Ines Marlow. Prompts answered: 3 of 12."],
		[Words.continue_line(_saved("game", {"count": 3, "limit": 12})),
			"The ready-made wizard. Prompts answered: 3 of 12."],
		[Words.continue_line(_saved("game", {"count": 3})),
			"The ready-made wizard. Prompts answered: 3."],
		[Words.continue_line(_saved("game", {"count": 0, "limit": 12})),
			"The ready-made wizard. Prompts answered: 0 of 12."],
		[Words.continue_line(_saved("game", {"name": "Ines Marlow", "count": 40})),
			"Ines Marlow. Prompts answered: 40."],
	])


func test_continue_line_of_a_finished_game() -> String:
	return _all([
		[Words.continue_line(_saved("finished", {"name": "Ines Marlow", "count": 12, "limit": 12})),
			"Ines Marlow. This game is over. Open it to read what you wrote."],
		[Words.continue_line(_saved("finished", {"count": 7})),
			"The ready-made wizard. This game is over. Open it to read what you wrote."],
	])


# --- A saved game that cannot be opened: 8.4 ---


func test_problem_lines() -> String:
	return _all([
		[Words.problem_line("incomplete"),
			"Your saved game cannot be opened: part of the file is missing."],
		[Words.problem_line("damaged"),
			"Your saved game cannot be opened: the file is damaged."],
		[Words.problem_line("wrong_version"),
			"Your saved game cannot be opened: it was made by a different version of the game."],
		[Words.problem_line("cannot_open"),
			"Your saved game cannot be opened: the computer did not let the game read the file. Another program may be using it."],
		[Words.PROBLEM_ADVICE,
			"You can still start another game. This file is then kept under another name."],
	])


func test_problem_path_line() -> String:
	return _all([
		[Words.problem_path_line(FOLDER + "/game.sav", "Windows"),
			"The file has been left as it is: C:\\Users\\Ines\\AppData\\Roaming\\Godot\\app_userdata\\Ritual\\saves\\game.sav"],
		[Words.problem_path_line("/home/ines/saves/game.sav", "Linux"),
			"The file has been left as it is: /home/ines/saves/game.sav"],
	])


func test_shown_path() -> String:
	return _all([
		[Words.shown_path("C:/a b/saves", "Windows"), "C:\\a b\\saves"],
		[Words.shown_path("C:\\a/saves", "Windows"), "C:\\a\\saves"],
		[Words.shown_path("//server/share/saves", "Windows"), "\\\\server\\share\\saves"],
		[Words.shown_path("/home/a\\b/saves", "Linux"), "/home/a\\b/saves"],
		[Words.shown_path("/Users/ines/saves", "macOS"), "/Users/ines/saves"],
	])


# --- Starting another game: 9.2 and 9.3 ---


func test_start_another_game() -> String:
	return _all([
		[Words.ASIDE_TITLE, "Start another game?"],
		[Words.aside_text(_saved("creation")),
			"The wizard you are making will be put aside, and you can no longer go on with it from here."],
		[Words.aside_text(_saved("game")),
			"Your game will be put aside, and you can no longer go on with it from here."],
		[Words.aside_text(_saved("finished")),
			"Your finished game will be put aside, and you can no longer read it from here."],
		[Words.aside_text({}), "The file that cannot be opened will be put aside."],
		[Words.kept_line("old-game-1.sav", "C:/Ines/saves", "Windows"),
			"The file is kept as old-game-1.sav in C:\\Ines\\saves. Nothing is deleted."],
		[Words.kept_line("old-game-12.sav", "/home/ines/saves", "Linux"),
			"The file is kept as old-game-12.sav in /home/ines/saves. Nothing is deleted."],
	])


func test_the_old_game_could_not_be_put_aside() -> String:
	return _all([
		[Words.ASIDE_FAILED_TITLE, "The old game could not be put aside."],
		[Words.ASIDE_FAILED_TEXT,
			"Another program may be using the file. If you start another game now, it is not saved until the old file can be moved."],
	])


# --- The rest ---


func test_buttons() -> String:
	return _all([
		[Words.CONTINUE, "Continue"],
		[Words.NEW_WIZARD, "Make a new wizard"],
		[Words.READY_MADE, "Play the ready-made wizard"],
		[Words.GO_BACK, "Go back"],
		[Words.PUT_ASIDE, "Put it aside and start"],
		[Words.START_UNSAVED, "Start without saving"],
		[Words.LEAVE, "Leave it"],
	])


func test_other_fixed_texts() -> String:
	return _all([
		[Words.CHANGED, "The saved game has changed. This is how it is now."],
		[Words.PACK_ERRORS_HEADING, "The prompt pack has mistakes"],
		[Words.LEAVE_TEXT,
			"The end of this game is not saved. If you leave it now, you cannot read it again."],
		[Words.SAVE_NOTE,
			"The game saves by itself after every answer and roll. You can close the window at any time."],
	])


## Section 7.
func test_save_failure_lines() -> String:
	var changed := "This window no longer saves, because the saved game was changed by another window or program. You can go on playing here, but it is not kept. To go on with the saved game, close this window and start the game again."
	return _all([
		[Words.save_failure_line("save_failed", true),
			"The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, it opens again where it was last saved."],
		[Words.save_failure_line("save_failed", false),
			"The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, this game is lost."],
		[Words.save_failure_line("save_changed", true), changed],
		[Words.save_failure_line("save_changed", false), changed],
		[Words.save_failure_line("", true), ""],
		[Words.save_failure_line("", false), ""],
	])


# --- The practice game: practice-pack.md, 8 and 6.3 ---


## The line of cases 19, 32 and 33.
func test_practice_line() -> String:
	return _all([
		[Words.PRACTICE_LINE,
			"This is the practice game. It has its own save and never touches your real game. To play your real game, close this window and start again without --practice."],
	])


## The text of cases 21 and 22.
func test_unknown_option() -> String:
	var pairs := []
	for option: String in ["--pratice", "--Practice", "practice", "--practice=1", "", "--fast"] + ODD_NAMES:
		pairs.append([Words.unknown_option_text(option),
			"The option \"" + option + "\" is not known, so nothing was opened. No save was read or changed."
			+ "\nFor the practice game, start with: -- --practice. For your real game, start with no option."])
	return _all(pairs)


# --- For all of them ---


func test_names_come_out_as_typed() -> String:
	var pairs := []
	for odd: String in ODD_NAMES:
		pairs.append_array([
			[Words.continue_line(_saved("game", {"name": odd, "count": 3, "limit": 12})),
				odd + ". Prompts answered: 3 of 12."],
			[Words.continue_line(_saved("game", {"name": odd, "count": 3})),
				odd + ". Prompts answered: 3."],
			[Words.continue_line(_saved("finished", {"name": odd})),
				odd + ". This game is over. Open it to read what you wrote."],
			[Words.problem_path_line("/" + odd, "Linux"),
				"The file has been left as it is: /" + odd],
			[Words.kept_line("old-game-1.sav", "/" + odd, "Linux"),
				"The file is kept as old-game-1.sav in /" + odd + ". Nothing is deleted."],
		])
	return _all(pairs)


func test_nothing_passed_in_is_changed() -> String:
	var saved := _saved("game", {"name": "Ines Marlow", "count": 3, "limit": 12})
	var before := saved.duplicate(true)
	Words.continue_line(saved)
	Words.aside_text(saved)
	return "" if saved == before else "the saved game was changed"


func test_the_script_only_makes_text() -> String:
	var source := FileAccess.get_file_as_string(SOURCE)
	if source == "":
		return "the script could not be read"
	for word: String in ["Balance", "balance.gd", "user://", "FileAccess", "DirAccess", "load(",
			".new(", "extends Node", "extends Control"]:
		if source.contains(word):
			return "the script contains \"%s\"" % word
	return ""


# --- Helpers ---


func _saved(kind: String, changes: Dictionary = {}) -> Dictionary:
	var saved := {"kind": kind, "position": 0, "positions": 0, "name": "", "count": 0, "limit": null}
	saved.merge(changes, true)
	return saved


## pairs are [found, expected].
func _all(pairs: Array) -> String:
	var problems: Array[String] = []
	for pair: Array in pairs:
		if pair[0] != pair[1]:
			problems.append("expected \"" + pair[1] + "\", got \"" + pair[0] + "\"")
	return "; ".join(problems)
