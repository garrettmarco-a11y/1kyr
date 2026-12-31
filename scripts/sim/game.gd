extends RefCounted
## Game: one whole game played from a loaded pack, as in sections 6 to 13 of
## hub/specs/prompts-and-movement.md. It rolls, carries out a prompt entry's steps
## one request at a time, asks for the closing entry, counts prompts and ends the
## game. What a single step does is decided by Traits and Containers, where the marker
## goes by Movement, and what comes next in a succession by Succession.
##
## There is no class_name, because a test has an inner class called Game and Godot
## refuses the pair. Load it with:
##   const Game := preload("res://scripts/sim/game.gd")
##
## Actions: roll(), roll_known(), answer() and declare_dead_of_age(). Each returns
## {"error": "", "events": [...]}, with "roll" (the Movement result) after a roll,
## or only {"error": <word>}, and then nothing has changed.
##
## An event is one of these, in the order they happened since the action began:
##   {"event": "trait", "id", "action"}
##   {"event": "entry", "id", "change"}      placed, moved, regained, lost, saved
##   {"event": "container", "id", "change"}  given_up, completed, lost (in a succession,
##       without being given up)
##   {"event": "step", "step", "step_kind", "result", "inner", "declined",
##       "asked", "written"}                 done, skipped, died
##   {"event": "wizard", "number", "change"}  died, took_over
##   {"event": "slots", "slots"}              one was lost; how many are left
##   {"event": "succession_over", "price", "steps_left"}
## "asked" on a choice, optional or condition covers the steps inside it too. A
## Character created only to be killed gives a "create" and then a "kill".
##
## Starting: Game.new(pack, rng) plays the pack's own wizard. Three more arguments
## may follow, and an empty one means the same as leaving it out:
##   wizard          played in place of pack["wizard"], with the same fields
##   starting_lines  what the history begins with (wizard-creation.md, 9.4). They
##                   are not counted, so the first line written in play has turn 1.
##                   Each is given to the first wizard: "wizard" 1
##   limits          numbers keyed by the constant names of Balance. One left out
##                   has Balance's value; one the game does not use is only kept
## wizard() and limits() hand back what the game plays with.
##
## The line: line() hands out every wizard of this game in order, as in section 3 of
## hub/specs/succession.md. The last is the one playing. has_succession_data() says
## whether the pack holds what an Heir is to be asked.
##
## A death, by an unpaid cost or by the step "die", ends the game if there is no living
## Heir or the pack has no succession data. Otherwise a succession begins. It asks its
## questions in the state "answering", as requests with the step_kind "succession", and
## succession() hands out how far it is. Afterwards an unpaid cost has skipped the rest
## of the prompt entry, and after "die" the new wizard carries it out.
##
## Succession (succession.gd) knows the five steps, their order and the price, and says
## one task at a time. This file does each task with Traits and Containers. It owns the
## state, the requests, the events, the line, the count and the endings, so everything a
## succession changes is changed here. While one goes on, _lists stays as it was at the
## death, and _step is the step of the task. Containers is told of it with every call.
##
## In a game with succession data every death gives the event "wizard", "died", also one
## that ends the game. Without the data no event of a succession is ever given.
##
## Saving: to_data() hands out the whole state between two actions as plain data,
## the object "game" of save-and-resume.md, 2.4, with the fields of succession.md, 9.1.
## It holds only dictionaries, lists, text, ints, true and false.
## Game.from_data(pack, rng, wizard, limits, data) makes a game from it that goes on exactly like the first. Numbers that were in a file
## must be ints again before that, and the data is trusted, not checked. The pack,
## wizard, limits, and the generator's seed and state are the caller's to keep.
##
## Everything handed out is a copy and everything passed in is copied, but for the
## generator. The pack is never changed, so starting over means making a new Game
## from it.

const READY_TO_ROLL := "ready_to_roll"
const ANSWERING := "answering"
const GAME_OVER := "game_over"

const UNPAID_COST := "unpaid_cost"
const PROMPT_DEATH := "prompt_death"
const PROMPT_LIMIT := "prompt_limit"
const NO_ENTRIES_LEFT := "no_entries_left"
const NO_SLOT_TO_LOSE := "no_slot_to_lose"

const CLOSING_ENTRY := "closing_entry"

const _CLOSING_STEP := {"kind": "create_entry"}
## What completing a Project may uncheck.
const _COMPLETION_UNCHECK := {
	"kind": "uncheck", "traits": ["skill", "tradition"], "type": "magical",
}
## The trait kind each of these steps makes.
const _GAINS := {
	"gain_skill": "skill", "gain_resource": "resource", "gain_tradition": "tradition",
}
## What placing an entry is called in an event, by step kind.
const _PLACED_AS := {
	"create_entry": "placed", "move_entry": "moved", "regain_entry": "regained",
}
## The fields that may describe a new trait, and the form of each.
const _TRAIT_FIELDS := {
	"name": TYPE_STRING, "type": TYPE_STRING, "disposition": TYPE_STRING,
	"stationary": TYPE_BOOL, "is_heir": TYPE_BOOL,
}
## The limits that concern play, for a game that is not given its own.
const _DEFAULT_LIMITS := {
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
	"FORWARD_DIE_SIDES": Balance.FORWARD_DIE_SIDES,
	"BACK_DIE_SIDES": Balance.BACK_DIE_SIDES,
}

# What the game was made with. None of it changes.
var _rng: RandomNumberGenerator
var _prompts: Array
var _wraps: bool
var _prompt_limit: Variant  # an int, or null for no limit
var _succession_data: Variant  # what the pack asks of an Heir, or null
var _wizard: Dictionary
var _limits: Dictionary

var _traits: Traits
var _containers: Containers
var _movement: Movement

var _state := READY_TO_ROLL
var _request := {}
var _count := 0
var _history := []
var _line := []  # every wizard, in order; the last is playing
var _succession := {}  # the one going on, or {}
var _ending := {}  # the summary without its history, record and line
var _events := []

# The visit to a prompt entry.
var _entry := 0
var _position := 0  # of the step in the prompt entry's list, from 1
var _closing := false
var _entry_created := false
var _project_completed := false
var _magical_character_killed := false
var _margin_ignored := 0  # what successions of this visit did to _margin()

## The step lists being run, outermost first. The first belongs to the prompt
## entry and the others to a choice, optional or condition. Each holds "step" (the
## step that holds the list), "steps", "at" (how many were begun), "picks_left"
## and "asked".
var _lists: Array[Dictionary] = []

# The trait or container step being carried out, or the "die" that ended the game.
var _step := {}
var _asked := false

# The follow-up of a completed Project.
var _completed_id := ""
var _unchecks_left := 0
var _after_uncheck := {}  # the Containers result to go on with


## pack is the "pack" value from PackLoader.load_pack(). The others are described
## at the top. All of them are copied, but for the generator.
func _init(pack: Dictionary, rng: RandomNumberGenerator, wizard: Dictionary = {},
		starting_lines: Array = [], limits: Dictionary = {}) -> void:
	_rng = rng
	_prompts = pack["prompts"].duplicate(true)
	_wraps = pack["wraps"]
	_prompt_limit = pack["prompt_limit"]
	# A pack made without the loader may lack the field.
	if pack.get("succession") != null:
		_succession_data = pack["succession"].duplicate(true)
	_wizard = (pack["wizard"] if wizard.is_empty() else wizard).duplicate(true)
	_limits = limits.merged(_DEFAULT_LIMITS)
	_line = [{"name": _wizard.get("name", ""), "character_id": "", "death": {}}]
	_history = starting_lines.duplicate(true)
	for written: Dictionary in _history:
		written["wizard"] = 1
	_traits = Traits.new(_limits, _wizard)
	_containers = Containers.new(_limits, _wizard["relationships"], _wizard["projects"])
	_movement = Movement.new(_entry_counts(), _wraps, rng, _limits)


## Makes a game again from what to_data() gave, with the pack, wizard and limits it
## was playing with. Runs no step, asks nothing anew and draws nothing. The caller
## sets the generator's seed and then its state, before or after this.
static func from_data(pack: Dictionary, rng: RandomNumberGenerator, wizard: Dictionary,
		limits: Dictionary, data: Dictionary) -> RefCounted:
	var made := new(pack, rng, wizard, [], limits)
	made._take(data.duplicate(true))
	return made


func _take(data: Dictionary) -> void:
	_state = data["state"]
	_request = data["request"]
	_count = data["count"]
	_history = data["history"]
	_line = data["line"]
	_succession = data["succession"]
	_ending = data["ending"]
	var visit: Dictionary = data["visit"]
	_entry = visit["entry"]
	_position = visit["position"]
	_closing = visit["closing"]
	_entry_created = visit["entry_created"]
	_project_completed = visit["project_completed"]
	_magical_character_killed = visit["magical_character_killed"]
	_margin_ignored = visit["margin_ignored"]
	# A list that comes from a file is untyped, and assign() takes it all the same.
	_lists.assign(data["lists"])
	_step = data["step"]
	_asked = data["asked"]
	var completion: Dictionary = data["completion"]
	_completed_id = completion["project_id"]
	_unchecks_left = completion["unchecks_left"]
	_after_uncheck = completion["then"]
	_movement = Movement.from_data(_entry_counts(), _wraps, _rng, _limits, data["movement"])
	_traits = Traits.from_data(_limits, data["traits"])
	_containers = Containers.from_data(_limits, data["containers"])


func _entry_counts() -> Array:
	return _prompts.map(func(prompt: Dictionary) -> int: return prompt["entries"].size())


# --- Reading ---


## "ready_to_roll", "answering" or "game_over".
func state() -> String:
	return _state


## The open request, or {} if there is none.
func request() -> Dictionary:
	return _request.duplicate(true)


## Every trait, container and entry in every state, the Archive, and how many slots
## the line has.
func record() -> Dictionary:
	var all := {"traits": _traits.all_traits()}
	all.merge(_containers.record())
	return all


## The number of the current prompt.
func marker() -> int:
	return _movement.marker()


## How many prompt entries have been answered in full.
func count() -> int:
	return _count


## Every sentence the player wrote, oldest first, after the starting lines.
func history() -> Array:
	return _history.duplicate(true)


## Every wizard of this game, in order: "name" ("" if the first has none),
## "character_id" ("" for the first) and "death". That is {} for a wizard who has not
## died, or else "reason", "cause", "prompt", "entry" and "turn".
func line() -> Array:
	return _line.duplicate(true)


## Whether the pack this game is played with says what an Heir is asked. Without it
## every death ends the game.
func has_succession_data() -> bool:
	return _succession_data != null


## The succession going on, with the fields of succession.md, 9.1, or {} if there is
## none.
func succession() -> Dictionary:
	return _succession.duplicate(true)


## The ids of the Characters who can be declared dead of age now. Empty unless
## the state is "ready_to_roll".
func can_die_of_age() -> Array:
	return _traits.can_die_of_age() if _state == READY_TO_ROLL else []


## Why and how the game ended, or {} before the end.
func summary() -> Dictionary:
	if _ending.is_empty():
		return {}
	return _ending.duplicate(true).merged(
			{"history": history(), "record": record(), "line": line()})


## The wizard the game started from, whole.
func wizard() -> Dictionary:
	return _wizard.duplicate(true)


## The limits this game plays with, keyed by constant name.
func limits() -> Dictionary:
	return _limits.duplicate()


## The whole state as plain data, for from_data(). What is left over from a
## finished step or visit is in it as it stands.
func to_data() -> Dictionary:
	return {
		"state": _state,
		"request": request(),
		"count": _count,
		"history": history(),
		"line": line(),
		"succession": succession(),
		"ending": _ending.duplicate(true),
		"visit": {
			"entry": _entry,
			"position": _position,
			"closing": _closing,
			"entry_created": _entry_created,
			"project_completed": _project_completed,
			"magical_character_killed": _magical_character_killed,
			"margin_ignored": _margin_ignored,
		},
		"lists": _lists.duplicate(true),
		"step": _step.duplicate(true),
		"asked": _asked,
		"completion": {
			"project_id": _completed_id,
			"unchecks_left": _unchecks_left,
			"then": _after_uncheck.duplicate(true),
		},
		"movement": _movement.to_data(),
		"traits": _traits.to_data(),
		"containers": _containers.to_data(),
	}


# --- Actions ---


func roll() -> Dictionary:
	var error := _action_error(READY_TO_ROLL)
	return _error(error) if error != "" else _visit(_movement.roll())


## Uses the given dice and draws nothing.
func roll_known(forward_die: int, back_die: int) -> Dictionary:
	var error := _action_error(READY_TO_ROLL)
	return _error(error) if error != "" else _visit(_movement.roll_known(forward_die, back_die))


## The player's own decision that an old Mundane Character has died.
func declare_dead_of_age(id: Variant) -> Dictionary:
	var error := _action_error(READY_TO_ROLL)
	if error != "":
		return _error(error)
	if not id is String:
		return _error("bad_value")
	var result := _traits.declare_dead_of_age(id)
	if result["result"] == "error":
		return _error(result["error"])
	_events = []
	_add_trait_event(result["id"], result["action"])
	return _accepted()


## Answers the open request.
func answer(value: Variant) -> Dictionary:
	var error := _action_error(ANSWERING)
	if error != "":
		return _error(error)
	_events = []
	match _request["kind"]:
		"choose_option":
			error = _answer_option(value)
		"accept_optional":
			error = _answer_optional(value)
		"pay_cost", "choose_trait":
			error = _answer_trait(value)
		"create_trait", "create_character":
			error = _answer_new_trait(value)
		"uncheck_after_completion":
			error = _answer_uncheck(value)
		_:
			error = _answer_containers(value)
	if error != "":
		return _error(error)
	_run()
	return _accepted()


func _action_error(needed_state: String) -> String:
	if _state == GAME_OVER:
		return "game_over"
	return "" if _state == needed_state else "wrong_state"


func _accepted() -> Dictionary:
	return {"error": "", "events": _events}


func _error(code: String) -> Dictionary:
	return {"error": code}


# --- A visit to a prompt entry ---


func _visit(rolled: Dictionary) -> Dictionary:
	if rolled["error"] != "":
		return _error(rolled["error"])
	_events = []
	if rolled["no_entries_left"]:
		_end(NO_ENTRIES_LEFT)
	else:
		_state = ANSWERING
		_entry = rolled["entry"]
		_position = 0
		_closing = false
		_entry_created = false
		_project_completed = false
		_magical_character_killed = false
		_margin_ignored = 0
		var prompt: Dictionary = _prompts[rolled["prompt"] - Movement.FIRST_PROMPT]
		_open_list({}, prompt["entries"][_entry - 1]["steps"])
		_run()
	var result := _accepted()
	result["roll"] = rolled
	return result


## Goes on until something must be asked or the visit is over.
func _run() -> void:
	while _state == ANSWERING and _request.is_empty():
		if _is_succession():
			_go_on_with_succession()
		else:
			_go_on()


func _go_on() -> void:
	var list: Dictionary = _lists.back()
	var outermost := _lists.size() == 1
	if list["at"] < list["steps"].size():
		list["at"] += 1
		if outermost:
			_position = list["at"]
		_begin(list["steps"][list["at"] - 1])
	elif outermost:
		if _entry_created:
			_finish_visit()
		else:
			_closing = true
			_position = 0
			_begin(_CLOSING_STEP)
	elif list["picks_left"] > 0:
		_ask_pick(list)
	else:
		_close_list("done")


func _finish_visit() -> void:
	_lists.clear()
	_count += 1
	if _prompt_limit != null and _count == _prompt_limit:
		_end(PROMPT_LIMIT)
	else:
		_state = READY_TO_ROLL


## The wizard playing has died. The reason is UNPAID_COST, with the cost that nothing can
## pay as its cause, or PROMPT_DEATH.
func _die(reason: String, cause: Dictionary = {}) -> void:
	_line.back()["death"] = {
		"reason": reason,
		"cause": cause.duplicate(true),
		"prompt": marker(),
		"entry": _entry,
		"turn": _count + 1,
	}
	if has_succession_data():
		_add_wizard_event("died")
		if not _traits.living_heir().is_empty():
			_begin_succession(reason)
			return
	_end(reason, cause)


## Ends the game. cause is only for a death by cost.
func _end(reason: String, cause: Dictionary = {}) -> void:
	var part_way := not _lists.is_empty()
	_state = GAME_OVER
	_request = {}
	_lists.clear()
	_traits.end_game()
	_ending = {
		"reason": reason,
		"cause": cause,
		"prompt": marker() if part_way else 0,
		"entry": _entry if part_way else 0,
		"count": _count,
	}


# --- A succession ---


func _is_succession() -> bool:
	return not _succession.is_empty()


## Step 1: the Heir becomes the wizard.
func _begin_succession(reason: String) -> void:
	_succession = Succession.begun(
			_traits.traditions_held(), _margin(), reason == PROMPT_DEATH)
	_entry_created = true
	if reason == UNPAID_COST:
		# The step of the prompt entry's own list, which may hold the one that killed.
		var asked: bool = _lists[1]["asked"] if _lists.size() > 1 else _asked
		_add_step_event(_lists[0]["steps"][_position - 1], "died", asked, false)
	var heir := _traits.make_heir_the_wizard()
	_line.append({"name": heir["name"], "character_id": heir["id"], "death": {}})
	_add_wizard_event("took_over")


## Does the next task, which may open a request.
func _go_on_with_succession() -> void:
	var task := Succession.next(_succession, _succession_data, _containers,
			_limits["MIN_LINE_SLOTS"])
	match task["task"]:
		Succession.STEP:
			_begin(task["step"])
		Succession.LOSE_SKILLS:
			for id: String in _traits.lose_all_skills()["ids"]:
				_add_trait_event(id, "lose")
		Succession.LOSE_RELATIONSHIPS:
			var before := _containers.record()
			_containers.lose_relationships()
			_add_losses(before, _containers.record(), "lost")
		Succession.KEEP_PROJECT:
			_follow_containers(_containers.ask_keep_project())
		Succession.GIVE_UP:
			_follow_containers(_containers.ask_give_up())
		Succession.LOSE_SLOT:
			_events.append({"event": "slots", "slots": _containers.lose_slot()["slots"]})
		Succession.END_LINE:
			_succession = {}
			_end(NO_SLOT_TO_LOSE)
		Succession.OVER:
			_finish_succession(task["price"])


func _finish_succession(price: String) -> void:
	var goes_on: bool = _succession["goes_on"]
	_margin_ignored += _margin() - _succession["margin_at_death"]
	_succession = {}
	_events.append({
		"event": "succession_over", "price": price, "steps_left": goes_on and _has_steps_left(),
	})
	if not goes_on:
		_finish_visit()
		return
	# The questions were those of the step "die", and so of every step that holds it.
	for list: Dictionary in _lists:
		list["asked"] = true
	var innermost: Dictionary = _lists.back()
	_report(innermost["steps"][innermost["at"] - 1], "done", true)


## Whether a step or a pick is still to come, possible or not.
func _has_steps_left() -> bool:
	return _lists.any(func(list: Dictionary) -> bool:
		return list["at"] < list["steps"].size() or list["picks_left"] > 0)


## How many more Relationships than Experiments there are; below 0 if there are fewer.
func _margin() -> int:
	var counts := _containers.counts()
	return counts["relationships"] - counts["experiments"]


# --- Steps ---


func _begin(step: Dictionary) -> void:
	match step["kind"]:
		"choice":
			_open_list(step, [], step["pick"])
		"optional":
			if _status(step) == "ready":
				_open_list(step, [])
				_ask("accept_optional", step["kind"], ["yes", "no"],
						{"step_kinds": _kinds(step["steps"])})
			else:
				_report(step, "skipped", false)
		"condition":
			if _is_true(step["when"]):
				_open_list(step, step["steps"])
			else:
				_report(step, "skipped", false)
		_:
			_step = step
			_asked = false
			if step["kind"] == "die":
				_die(PROMPT_DEATH)
			elif Traits.STEP_KINDS.has(step["kind"]):
				_begin_trait_step()
			else:
				_follow_containers(_containers.start(step, _is_succession()))


func _open_list(holder: Dictionary, steps: Array, picks: int = 0) -> void:
	_lists.append({
		"step": holder, "steps": steps, "at": 0, "picks_left": picks, "asked": false,
	})


## Leaves the innermost list and reports the step that holds it.
func _close_list(result: String) -> void:
	var list: Dictionary = _lists.pop_back()
	_report(list["step"], result, list["asked"])


## Reports a finished step. The steps of a succession are not those of the prompt entry,
## so they are not reported.
func _report(step: Dictionary, result: String, asked: bool) -> void:
	if _is_succession():
		return
	if result == "done" and step["kind"] == "create_entry":
		_entry_created = true
	_add_step_event(step, result, asked, _lists.size() > 1)


## Only an answer of "no" or "none" can skip a step that has asked something.
func _add_step_event(step: Dictionary, result: String, asked: bool, inner: bool) -> void:
	_events.append({
		"event": "step",
		"step": _position,
		"step_kind": CLOSING_ENTRY if _closing else step["kind"],
		"result": result,
		"inner": inner,
		"declined": result == "skipped" and asked,
		"asked": asked,
		"written": {} if _closing else step.duplicate(true),
	})


## "ready", "skipped" or "death": what the step would come to now. A step that
## holds others is judged by its first step (sections 8.2 to 8.4).
func _status(step: Dictionary) -> String:
	match step["kind"]:
		"choice":
			var found: Array = step["options"].map(
					func(option: Array) -> String: return _status(option[0]))
			for status: String in ["ready", "death"]:
				if found.has(status):
					return status
			return "skipped"
		"optional":
			return "ready" if _status(step["steps"][0]) == "ready" else "skipped"
		"condition":
			return _status(step["steps"][0]) if _is_true(step["when"]) else "skipped"
		"die":
			return "ready"
	if Traits.STEP_KINDS.has(step["kind"]):
		return _traits.status(step)
	return _containers.status(step)


func _is_true(condition: String) -> bool:
	match condition:
		"project_completed":
			return _project_completed
		"magical_character_killed":
			return _magical_character_killed
		"more_relationships_than_experiments":
			return _margin() - _margin_ignored > 0
	assert(false, "no such condition: " + condition)
	return false


func _kinds(steps: Array) -> Array:
	return steps.map(func(step: Dictionary) -> String: return step["kind"])


# --- Requests ---


func _ask(kind: String, step_kind: String, options: Array, more: Dictionary = {}) -> void:
	_open_request({"kind": kind, "step_kind": step_kind, "options": options}.merged(more))


func _open_request(asked: Dictionary) -> void:
	_request = asked
	_request["step"] = _position
	if _closing:
		_request["step_kind"] = CLOSING_ENTRY
	_asked = true
	if _is_succession():
		_request.merge(Succession.request_fields(_succession, _succession_data), true)
		return
	for list: Dictionary in _lists:
		list["asked"] = true


## "bad_value" if the answer is not text, "not_legal" if it is an option word that
## is not listed, or "". Whether an id is legal is left to the class that owns it.
func _word_error(value: Variant, listed: Array = []) -> String:
	if _is_new_container(value):
		return "not_legal"
	if not value is String:
		return "bad_value"
	if Containers.OPTION_WORDS.has(value) and not listed.has(value):
		return "not_legal"
	return ""


func _is_new_container(value: Variant) -> bool:
	return value is Dictionary and value.get("option") is String \
			and value["option"] == Containers.NEW


# --- Choices and optional steps ---


func _ask_pick(list: Dictionary) -> void:
	var step: Dictionary = list["step"]
	var options := _pickable(step)
	if not options.is_empty():
		_ask("choose_option", step["kind"], options, {"picks_left": list["picks_left"]})
	elif _status(step) == "death":
		_die(UNPAID_COST, {
			"reason": UNPAID_COST, "step_kind": step["kind"], "filters": {},
			"costs": _written_costs(step),
		})
	else:
		# It has asked something only if a pick was carried out.
		_close_list("done" if list["asked"] else "skipped")


func _pickable(step: Dictionary) -> Array:
	var options := []
	for i: int in step["options"].size():
		var steps: Array = step["options"][i]
		if _status(steps[0]) == "ready":
			options.append({"number": i + 1, "step_kinds": _kinds(steps)})
	return options


## The costs that decide what the step comes to, as written in the pack.
func _written_costs(step: Dictionary) -> Array:
	var costs := []
	if Traits.COSTS.has(step["kind"]):
		costs.append(step.duplicate(true))
	elif step["kind"] == "choice":
		for option: Array in step["options"]:
			costs.append_array(_written_costs(option[0]))
	elif step["kind"] == "condition" and _is_true(step["when"]):
		costs = _written_costs(step["steps"][0])
	return costs


func _answer_option(value: Variant) -> String:
	if not value is int:
		return "bad_value"
	var list: Dictionary = _lists.back()
	if not _pickable(list["step"]).any(
			func(option: Dictionary) -> bool: return option["number"] == value):
		return "not_legal"
	_request = {}
	list["picks_left"] -= 1
	list["steps"] = list["step"]["options"][value - 1]
	list["at"] = 0
	return ""


func _answer_optional(value: Variant) -> String:
	var error := _word_error(value, _request["options"])
	if error != "":
		return error
	if not _request["options"].has(value):
		return "unknown_id"
	_request = {}
	if value == "yes":
		_lists.back()["steps"] = _lists.back()["step"]["steps"]
	else:
		_close_list("skipped")
	return ""


# --- Trait steps ---


func _begin_trait_step() -> void:
	var kind: String = _step["kind"]
	var makes_one := _traits.needs_new_trait(_step)
	if _traits.status(_step) != "ready" or (kind == "create_character" and not makes_one):
		_follow_traits(_traits.carry_out(_step))
	elif _GAINS.has(kind):
		var type: String = "magical" if kind == "gain_tradition" else _step.get("type", "")
		_ask("create_trait", kind, [], {"trait_kind": _GAINS[kind], "type": type})
	elif makes_one:
		var to_be_killed := kind == "kill_character"
		var type: String = _step.get("type", "")
		_ask("create_character", kind, [], {
			"type": type,
			"disposition": _step.get("disposition", ""),
			"to_be_killed": to_be_killed,
			"may_be_heir": not to_be_killed and type != "mundane",
		})
	elif Traits.COSTS.has(kind):
		_ask("pay_cost", kind, _traits.offer(_step))
	else:
		_ask("choose_trait", kind, _traits.offer(_step).map(
				func(option: Dictionary) -> Dictionary:
					return {"id": option["id"], "action": option["action"]}))


func _answer_trait(value: Variant) -> String:
	var error := _word_error(value)
	if error != "":
		return error
	return _follow_traits(_traits.carry_out(_step, {"id": value}))


func _answer_new_trait(value: Variant) -> String:
	if not value is Dictionary:
		return "bad_value"
	var fields := {}
	for field: String in _TRAIT_FIELDS:
		if value.has(field):
			if typeof(value[field]) != _TRAIT_FIELDS[field]:
				return "bad_value"
			fields[field] = value[field]
	return _follow_traits(_traits.carry_out(_step, fields))


## Acts on a result from Traits. Returns the error in it, or "".
func _follow_traits(result: Dictionary) -> String:
	if result["result"] == "error":
		return result["error"]
	var created_to_be_killed: bool = _request.get("to_be_killed", false)
	_request = {}
	match result["result"]:
		"death":
			_die(UNPAID_COST, result["cause"])
		"skipped":
			_report(_step, "skipped", _asked)
		"done":
			if created_to_be_killed:
				_add_trait_event(result["id"], "create")
			if result["id"] != "":
				_add_trait_event(result["id"], result["action"])
			if result["action"] == "kill" and result["type"] == "magical":
				_magical_character_killed = true
			_report(_step, "done", _asked)
	return ""


func _add_trait_event(id: String, action: String) -> void:
	_events.append({"event": "trait", "id": id, "action": action})


# --- Container steps ---


func _answer_containers(value: Variant) -> String:
	var asked := _request
	if value is Dictionary and not _is_new_container(value):
		return "bad_value"
	var before := _containers.record()
	var result := _containers.answer(value, _is_succession())
	if result["result"] == "error":
		return result["error"]
	_request = {}
	if asked["kind"] == "write_entry":
		_add_history_line()
	elif asked["kind"] == "place_entry":
		_add_entry_event(asked["entry_id"], _PLACED_AS[_step["kind"]])
	_add_losses(before, _containers.record(),
			"lost" if asked["kind"] == "keep_project" else "given_up")

	if result["just_completed"].is_empty():
		_follow_containers(result)
		return ""
	if _is_succession():
		_succession["project_completed"] = true
	else:
		_project_completed = true
	# One answer places one entry, so it completes at most one Project.
	_completed_id = result["just_completed"][0]
	_add_container_event(_completed_id, "completed")
	_unchecks_left = _limits["COMPLETION_UNCHECKS"]
	_after_uncheck = result
	_ask_uncheck()
	return ""


## Acts on a result from Containers, once any completed Project is settled.
func _follow_containers(result: Dictionary) -> void:
	match result["result"]:
		"question":
			_open_request(result["question"])
		"game_over":
			_end(result["reason"])
		_:
			_report(_step, result["result"], _asked)


## Asks for the next trait to uncheck, or goes on if there is none.
func _ask_uncheck() -> void:
	var ids := _traits.offer(_COMPLETION_UNCHECK).map(
			func(option: Dictionary) -> String: return option["id"])
	if _unchecks_left > 0 and not ids.is_empty():
		_ask("uncheck_after_completion", _step["kind"], ids + [Containers.NONE],
				{"project_id": _completed_id})
	else:
		_follow_containers(_after_uncheck)


func _answer_uncheck(value: Variant) -> String:
	var error := _word_error(value, [Containers.NONE])
	if error != "":
		return error
	if value == Containers.NONE:
		_unchecks_left = 0
	else:
		var result := _traits.carry_out(_COMPLETION_UNCHECK, {"id": value})
		if result["result"] == "error":
			return result["error"]
		_add_trait_event(result["id"], result["action"])
		_unchecks_left -= 1
	_request = {}
	_ask_uncheck()
	return ""


func _add_history_line() -> void:
	var written: Dictionary = _containers.record()["entries"].back()
	_history.append({
		"turn": _count + 1,
		"prompt": marker(),
		"entry": _entry,
		"id": written["id"],
		"kind": written["kind"],
		"text": written["text"],
		"wizard": _line.size(),
	})


## Reports what was taken off the record at once: the containers, with how they went,
## then the entry dropped from the Archive, the one saved, and those lost.
func _add_losses(before: Dictionary, after: Dictionary, how: String) -> void:
	for i: int in before["containers"].size():
		var now: Dictionary = after["containers"][i]
		if now["state"] == Containers.LOST and before["containers"][i]["state"] != Containers.LOST:
			_add_container_event(now["id"], how)
	_add_entries_that_went(before, after, Containers.ARCHIVED, Containers.LOST, "lost")
	_add_entries_that_went(before, after, Containers.ACTIVE, Containers.ARCHIVED, "saved")
	_add_entries_that_went(before, after, Containers.ACTIVE, Containers.LOST, "lost")


func _add_entries_that_went(before: Dictionary, after: Dictionary, from: String, to: String,
		change: String) -> void:
	for i: int in before["entries"].size():
		var now: Dictionary = after["entries"][i]
		if before["entries"][i]["state"] == from and now["state"] == to:
			_add_entry_event(now["id"], change)


func _add_entry_event(id: String, change: String) -> void:
	_events.append({"event": "entry", "id": id, "change": change})


func _add_container_event(id: String, change: String) -> void:
	_events.append({"event": "container", "id": id, "change": change})


## Of the wizard playing, by their number in the line.
func _add_wizard_event(change: String) -> void:
	_events.append({"event": "wizard", "number": _line.size(), "change": change})
