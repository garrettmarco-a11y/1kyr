class_name StartWording
extends RefCounted
## The exact words of the start screen and of every message about saving, as in
## hub/specs/save-and-resume.md sections 7, 8.4 and 9, hub/specs/play-screen.md
## sections 17 and 19, and hub/specs/practice-pack.md sections 6.3 and 8. Constants and static functions only: data from the rules in,
## text out. Nothing passed in is changed.
##
## "saved" describes a saved game that can be opened:
##   {"kind": "creation" | "game" | "finished", "position": int, "positions": int,
##    "name": text, "count": int, "limit": int or null}
## All keys are always there. In creation, position 0 means the look over. A wizard
## without a name is the ready-made one.
##
## "system" is the name of the system as OS.get_name() gives it. Paths are real ones,
## as from ProjectSettings.globalize_path().

# The start screen (17.2).
const CONTINUE := "Continue"
const NEW_WIZARD := "Make a new wizard"
const READY_MADE := "Play the ready-made wizard"
const CHANGED := "The saved game has changed. This is how it is now."
const PROBLEM_ADVICE := "You can still start another game. This file is then kept under another name."
const PACK_ERRORS_HEADING := "The prompt pack has mistakes"

## In each of the questions below.
const GO_BACK := "Go back"

# "Start another game?" (17.3).
const ASIDE_TITLE := "Start another game?"
const PUT_ASIDE := "Put it aside and start"

# When the old game could not be put aside (17.4).
const ASIDE_FAILED_TITLE := "The old game could not be put aside."
const ASIDE_FAILED_TEXT := "Another program may be using the file. If you start another game now, it is not saved until the old file can be moved."
const START_UNSAVED := "Start without saving"

# "Start over" when the end is not saved (19.4).
const LEAVE_TEXT := "The end of this game is not saved. If you leave it now, you cannot read it again."
const LEAVE := "Leave it"

## The text of SaveNote (19.2).
const SAVE_NOTE := "The game saves by itself after every answer and roll. You can close the window at any time."

## The text of PracticeLine (practice-pack.md, 8).
const PRACTICE_LINE := "This is the practice game. It has its own save and never touches your real game. To play your real game, close this window and start again without --practice."

## The two lines of UnknownOption (practice-pack.md, 6.3).
const _UNKNOWN_OPTION := "The option \"%s\" is not known, so nothing was opened. No save was read or changed."
const _UNKNOWN_OPTION_ADVICE := "For the practice game, start with: -- --practice. For your real game, start with no option."

## By the result of looking at the saved game (8.4).
const _PROBLEMS := {
	"incomplete": "Your saved game cannot be opened: part of the file is missing.",
	"damaged": "Your saved game cannot be opened: the file is damaged.",
	"wrong_version": "Your saved game cannot be opened: it was made by a different version of the game.",
	"cannot_open": "Your saved game cannot be opened: the computer did not let the game read the file. Another program may be using it.",
}
## By the kind of the saved game (9.2).
const _ASIDE_TEXTS := {
	"creation": "The wizard you are making will be put aside, and you can no longer go on with it from here.",
	"game": "Your game will be put aside, and you can no longer go on with it from here.",
	"finished": "Your finished game will be put aside, and you can no longer read it from here.",
}
const _ASIDE_TEXT_UNOPENED := "The file that cannot be opened will be put aside."

const _SAVE_FAILED := "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, it opens again where it was last saved."
const _SAVE_FAILED_NEVER_SAVED := "The game could not be saved. You can go on playing, and it tries again after your next answer or roll. If you close it now, this game is lost."
const _SAVE_CHANGED := "This window no longer saves, because the saved game was changed by another window or program. You can go on playing here, but it is not kept. To go on with the saved game, close this window and start the game again."


## The line under "Continue" (9.1).
static func continue_line(saved: Dictionary) -> String:
	if saved["kind"] == "creation":
		if saved["position"] == 0:
			return "A wizard you are making. Every question is answered."
		return "A wizard you are making. Question %d of %d." % [saved["position"], saved["positions"]]
	var who: String = "The ready-made wizard" if saved["name"] == "" else saved["name"]
	if saved["kind"] == "finished":
		return "%s. This game is over. Open it to read what you wrote." % who
	if saved["limit"] == null:
		return "%s. Prompts answered: %d." % [who, saved["count"]]
	return "%s. Prompts answered: %d of %d." % [who, saved["count"], saved["limit"]]


## Why the saved game cannot be opened (8.4). result is "incomplete", "damaged",
## "wrong_version" or "cannot_open".
static func problem_line(result: String) -> String:
	return _PROBLEMS[result]


## Where the file is that cannot be opened.
static func problem_path_line(path: String, system: String) -> String:
	return "The file has been left as it is: %s" % shown_path(path, system)


## The sentence of "Start another game?" for this saved game (9.2), or for one that
## cannot be opened if saved is {}.
static func aside_text(saved: Dictionary) -> String:
	return _ASIDE_TEXT_UNOPENED if saved.is_empty() else _ASIDE_TEXTS[saved["kind"]]


## Under what name, and in which folder, the old game is kept.
static func kept_line(new_name: String, folder: String, system: String) -> String:
	return "The file is kept as %s in %s. Nothing is deleted." % [new_name, shown_path(folder, system)]


## The line about a save that failed with this error (7), or "" if there is no error.
## saved_before is whether this game has ever been saved.
static func save_failure_line(error: String, saved_before: bool) -> String:
	match error:
		"":
			return ""
		"save_changed":
			return _SAVE_CHANGED
	return _SAVE_FAILED if saved_before else _SAVE_FAILED_NEVER_SAVED


## The text of UnknownOption: its two lines, with the option as typed.
static func unknown_option_text(option: String) -> String:
	return _UNKNOWN_OPTION % option + "\n" + _UNKNOWN_OPTION_ADVICE


## A real path with the separators of the system. Elsewhere than on Windows a "\" can
## be part of a name, so it stays.
static func shown_path(path: String, system: String) -> String:
	return path.replace("/", "\\") if system == "Windows" else path
