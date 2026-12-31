class_name SavedGame
extends RefCounted
## The saved data of a running game or creation, and going on from it. The rules are
## in hub/specs/save-and-resume.md, sections 2 and 8.3. save_files.gd puts the data
## into a file and reads it back; nothing here touches a file. All calls are static.
##
## Starting: new_limits() gives the limits of a new game. Pass the same ones to
## Creation.new() and to Game.new(), and keep the pack beside the game.
##
## Saving: after every accepted action, hand one of these to SaveFiles.save():
##   of_creation(pack, limits, creation, generator, screen)   until "Begin"
##   of_game(pack, game, generator, screen)                   from "Begin" on
## screen is what the screen needs in order to look the same (2.8). It is kept as it
## is given:
##   in creation  {"reread_entries": bool}
##   in a game    {"roll": {...}, "visit_events": [...], "last_events": [...]}
##
## Going on: go_on(data, generator), with the data of SaveFiles.continue_game(). The
## result always has the same fields:
##   error      "", or "bad_draft" if the creation rules refuse the draft
##   phase      CREATION or GAME
##   creation   the Creation in the phase CREATION, otherwise null
##   game       the Game in the phase GAME, otherwise null
##   pack, limits, screen   those of the save, to go on with and to save again
## After an error every other field is null, so there is nothing to go on with, and
## the generator is unchanged. Otherwise the generator has the saved seed and state.
##
## The data has the form of version 2 (hub/specs/succession.md, 9.1). A file of version 1
## is brought to it when it is read, so nothing here sees the older form.
##
## The start screen: about(data) says what kind of game was saved.
##
## The data is trusted: whether it fits is for the caller to find out before. All
## that is handed out is a copy, and all that is passed in is copied, but for the
## generator. Nothing here is drawn.

const Game := preload("res://scripts/sim/game.gd")

## The phases (2.2).
const CREATION := "creation"
const GAME := "game"
## The third kind of saved game in about(). Its phase is GAME.
const FINISHED := "finished"

const _LIMITS := {
	"TRAIT_NAME_MIN_LENGTH": Balance.TRAIT_NAME_MIN_LENGTH,
	"TRAIT_NAME_MAX_LENGTH": Balance.TRAIT_NAME_MAX_LENGTH,
	"MAX_ACTIVE_CONTAINERS": Balance.MAX_ACTIVE_CONTAINERS,
	"MIN_LINE_SLOTS": Balance.MIN_LINE_SLOTS,
	"MAX_ENTRIES_PER_CONTAINER": Balance.MAX_ENTRIES_PER_CONTAINER,
	"MAX_ARCHIVE_ENTRIES": Balance.MAX_ARCHIVE_ENTRIES,
	"COMPLETION_UNCHECKS": Balance.COMPLETION_UNCHECKS,
	"CONTAINER_NAME_MIN_LENGTH": Balance.CONTAINER_NAME_MIN_LENGTH,
	"CONTAINER_NAME_MAX_LENGTH": Balance.CONTAINER_NAME_MAX_LENGTH,
	"ENTRY_TEXT_MIN_LENGTH": Balance.ENTRY_TEXT_MIN_LENGTH,
	"ENTRY_TEXT_MAX_LENGTH": Balance.ENTRY_TEXT_MAX_LENGTH,
	"CONCEPT_MIN_LENGTH": Balance.CONCEPT_MIN_LENGTH,
	"CONCEPT_MAX_LENGTH": Balance.CONCEPT_MAX_LENGTH,
	"FORWARD_DIE_SIDES": Balance.FORWARD_DIE_SIDES,
	"BACK_DIE_SIDES": Balance.BACK_DIE_SIDES,
}


## The limits for a new game, keyed by constant name (2.3).
static func new_limits() -> Dictionary:
	return _LIMITS.duplicate()


# --- Saving ---

## The data of a game, before its first roll, between two actions or after its end.
## The wizard and the limits are read from the game.
static func of_game(pack: Dictionary, game: Game, generator: RandomNumberGenerator,
		screen: Dictionary) -> Dictionary:
	var data := _data(GAME, pack, game.limits(), generator, screen)
	data["wizard"] = game.wizard()
	data["game"] = game.to_data()
	return data


## The data of a creation that has not begun its game. limits are those it was made
## with.
static func of_creation(pack: Dictionary, limits: Dictionary, creation: Creation,
		generator: RandomNumberGenerator, screen: Dictionary) -> Dictionary:
	var data := _data(CREATION, pack, limits, generator, screen)
	data["draft"] = creation.draft()
	return data


static func _data(phase: String, pack: Dictionary, limits: Dictionary,
		generator: RandomNumberGenerator, screen: Dictionary) -> Dictionary:
	# Exactly the limits of 2.3, also for a game that was given only some of them.
	var all_limits := new_limits()
	for limit: String in all_limits:
		all_limits[limit] = limits.get(limit, all_limits[limit])
	return {
		"phase": phase,
		"pack": pack.duplicate(true),
		"limits": all_limits,
		# As text, because a float cannot hold them (4.3).
		"random": {"seed": str(generator.seed), "state": str(generator.state)},
		"draft": null,
		"wizard": null,
		"game": null,
		"screen": screen.duplicate(true),
	}


# --- Going on ---

## Makes the game or the creation again; the result is described at the top.
static func go_on(data: Dictionary, generator: RandomNumberGenerator) -> Dictionary:
	var creation: Creation = null
	var game: Game = null
	if data["phase"] == CREATION:
		var made := _creation(data)
		if made["error"] != "":
			return {
				"error": made["error"], "phase": null, "creation": null, "game": null,
				"pack": null, "limits": null, "screen": null,
			}
		creation = made["creation"]
	else:
		game = Game.from_data(data["pack"], generator, data["wizard"], data["limits"], data["game"])
	# In this order, because setting the seed also sets the state.
	generator.seed = data["random"]["seed"].to_int()
	generator.state = data["random"]["state"].to_int()
	return {
		"error": "",
		"phase": data["phase"],
		"creation": creation,
		"game": game,
		"pack": data["pack"].duplicate(true),
		"limits": data["limits"].duplicate(),
		"screen": data["screen"].duplicate(true),
	}


static func _creation(data: Dictionary) -> Dictionary:
	return Creation.from_draft(data["pack"]["creation"], data["limits"], data["draft"])


# --- The start screen ---

## What the start screen says about a saved game (9.1), without its wording. Always
## has these fields:
##   kind       CREATION, GAME or FINISHED
##   position   of the open question in creation, from 1; 0 at the look over and
##              outside creation
##   positions  how many questions there are; 0 whenever position is
##   name       of the wizard, in creation as far as it is made, and in a game the last
##              of the line; "" if it has none
##   count      prompts answered; 0 in creation
##   limit      of prompts, from the saved pack; null if it has none and in creation
## A draft that is refused gives no positions and no name; go_on() reports it.
static func about(data: Dictionary) -> Dictionary:
	var said := {
		"kind": CREATION, "position": 0, "positions": 0, "name": "", "count": 0, "limit": null,
	}
	if data["phase"] == CREATION:
		var creation: Creation = _creation(data)["creation"]
		if creation != null:
			var question := creation.current_question()
			said["position"] = question["position"]
			said["positions"] = question["positions"]
			said["name"] = creation.wizard()["name"]
		return said
	said["kind"] = FINISHED if data["game"]["state"] == Game.GAME_OVER else GAME
	said["name"] = data["game"]["line"][-1]["name"]
	said["count"] = data["game"]["count"]
	said["limit"] = data["pack"]["prompt_limit"]
	return said
