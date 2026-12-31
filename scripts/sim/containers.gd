class_name Containers
extends RefCounted
## Projects, Relationships, their entries and the Archive, as in
## hub/specs/projects-relationships-archive.md.
##
## A step runs one question at a time: start(step), then answer(value) until the
## result is no longer "question". Every result is a dictionary with "result":
##
##   "question"   "question" holds the open question, the same as question()
##   "done"       the step was carried out
##   "skipped"    the step was impossible, or an "up to" step was declined
##   "game_over"  "reason" says why
##   "error"      "error" says why; nothing changed and the same question stands
##
## All but "error" also hold what the step has done so far: "entries" and
## "containers" (ids changed), "completed_projects" (ids), and "just_completed",
## the Projects completed by this very answer. A caller that wants to act on a
## completion does so when "just_completed" is not empty, before it passes on the
## next question.
##
## A question has the form in prompts-and-movement.md 10.1 and 10.2, except for
## "step", which only the caller knows. Answers are the option's text; the text
## itself for write_entry; {"option": "new", "name": ...} for a new container.
##
## to_data() hands out the whole state as plain data, the open question and a
## container half given up included, and Containers.from_data() makes a Containers
## from it that goes on the same. The fields are in save-and-resume.md, 2.7.
##
## How many containers may be active is the number of slots. It is part of the state,
## begins as the limit MAX_ACTIVE_CONTAINERS and can fall below it, while the limits
## never change (hub/specs/succession.md, section 6).
##
## A succession (hub/specs/succession.md, 5.4 to 5.6 and section 6) has actions of its
## own. They return results like those above, and "error" with "wrong_state" while a
## question is open. The caller does this, in this order:
##   1. lose_relationships(), then start() with a create_entry step for each Encounter.
##   2. ask_keep_project(): "skipped" if there is no active Project. Then start() with
##      a create_entry step for the Experiment.
##   3. ask_give_up(), again and again until it is "skipped": the containers fit then.
##      Each time one container goes. too_many() says how many must still go.
##   4. If the price is a slot: lose_slot(), then ask_give_up() as in 3. Whether the
##      line can pay it or ends is for the caller to judge; lose_slot() only refuses,
##      with "not_legal", to go below the limit MIN_LINE_SLOTS.
## Nothing here remembers that a succession is on, and it is not in the saved data. The
## caller says so with every call: from 1 until the succession is over, also after
## from_data(), it gives true as the last argument, in_succession, of status(), start(),
## question() and answer(). "new" is then always a legal place and there is always room.
## "containers" and "entries" in a result are what that action or question changed;
## the record says what became of them. lose_slot() adds "slots", how many are left.
##
## The questions of 2 to 4 belong to no step: "step" in the saved data is {} while one
## is open, and the question has no "step_kind". The caller puts in "step_kind", which is
## "succession" in every question of a succession (those of create_entry have their
## own until then), and "succession_step", "number" and "total". "too_many" in
## give_up_container comes from here.

const PROJECT := "project"
const RELATIONSHIP := "relationship"
const EXPERIMENT := "experiment"
const ENCOUNTER := "encounter"

const PENDING := "pending"
const ACTIVE := "active"
const ARCHIVED := "archived"
const COMPLETED := "completed"
const LOST := "lost"

const NEW := "new"
const NONE := "none"
const LAST_RELATIONSHIP_LOST := "last_relationship_lost"

const STEP_KINDS: Array[String] = [
	"create_entry", "lose_entry", "move_entry", "regain_entry", "lose_container",
]
## Words that are options of their own and never ids.
const OPTION_WORDS: Array[String] = [NONE, NEW, "yes", "no", EXPERIMENT, ENCOUNTER]

var _limits: Dictionary
## Id to record, in the order made. Nothing is ever removed.
var _containers: Dictionary = {}
var _entries: Dictionary = {}
## Entry ids, oldest first.
var _archive: Array[String] = []
var _over_reason := ""
## How many slots the line of wizards has now.
var _slots: int

# The step being carried out. _asking is the kind of the open question, or "". While
# it is a question of a succession that belongs to no step, _step is {}.
var _asking := ""
var _step: Dictionary = {}
var _entry_kind := ""
var _entry_id := ""
var _giving_up := ""
var _saving := ""
var _moved: Array[String] = []
var _changed_entries: Array[String] = []
var _changed_containers: Array[String] = []
var _completed: Array[String] = []
var _just_completed: Array[String] = []


## limits is keyed by the constant names in section 2 of the spec. The two lists
## are those of wizard.json; they are copied, and Relationships count as made first.
func _init(limits: Dictionary, relationships: Array = [], projects: Array = []) -> void:
	_limits = limits.duplicate()
	_slots = _limits["MAX_ACTIVE_CONTAINERS"]
	_add_starting(RELATIONSHIP, relationships)
	_add_starting(PROJECT, projects)


## Makes a Containers again from what to_data() gave. Asks nothing anew.
static func from_data(limits: Dictionary, data: Dictionary) -> Containers:
	var made := Containers.new(limits)
	for container: Dictionary in data["containers"]:
		made._containers[container["id"]] = container.duplicate(true)
	for entry: Dictionary in data["entries"]:
		made._entries[entry["id"]] = entry.duplicate(true)
	made._slots = data["slots"]
	made._over_reason = data["over_reason"]
	made._asking = data["asking"]
	made._step = data["step"].duplicate(true)
	made._entry_kind = data["entry_kind"]
	made._entry_id = data["entry_id"]
	made._giving_up = data["giving_up"]
	made._saving = data["saving"]
	# Lists that come from a file are untyped, and assign() takes them all the same.
	made._archive.assign(data["archive"])
	made._moved.assign(data["moved"])
	made._changed_entries.assign(data["changed_entries"])
	made._changed_containers.assign(data["changed_containers"])
	made._completed.assign(data["completed"])
	made._just_completed.assign(data["just_completed"])
	return made


## The whole state as plain data, as a copy. What is left over from a finished
## step is in it as it stands.
func to_data() -> Dictionary:
	var data := record()
	data.merge({
		"over_reason": _over_reason,
		"asking": _asking,
		"step": _step.duplicate(true),
		"entry_kind": _entry_kind,
		"entry_id": _entry_id,
		"giving_up": _giving_up,
		"saving": _saving,
		"moved": _moved.duplicate(),
		"changed_entries": _changed_entries.duplicate(),
		"changed_containers": _changed_containers.duplicate(),
		"completed": _completed.duplicate(),
		"just_completed": _just_completed.duplicate(),
	})
	return data


## Everything on the record in every state, in the order made, as a copy:
## "containers", "entries", "archive" (entry ids, oldest first) and "slots" (how many
## there are, used or not).
func record() -> Dictionary:
	return {
		"containers": _containers.values().duplicate(true),
		"entries": _entries.values().duplicate(true),
		"archive": _archive.duplicate(),
		"slots": _slots,
	}


## The counts used by conditions (section 4).
func counts() -> Dictionary:
	return {
		"relationships": _active_containers(RELATIONSHIP).size(),
		"projects": _active_containers(PROJECT).size(),
		"experiments": _entries_in([ACTIVE, ARCHIVED], EXPERIMENT).size(),
		"encounters": _entries_in([ACTIVE, ARCHIVED], ENCOUNTER).size(),
	}


func slots_used() -> int:
	return _active_containers().size()


## Why the game ended, or "" while it goes on.
func game_over_reason() -> String:
	return _over_reason


## "ready" or "skipped", judged from the record as it is now. Changes nothing.
func status(step: Dictionary, in_succession := false) -> String:
	var entry_kind: String = step.get("entry_kind", "")
	var ready := false
	match step.get("kind", ""):
		"create_entry":
			ready = true
		"lose_entry":
			ready = not _entries_in([ACTIVE, ARCHIVED], entry_kind).is_empty()
		"move_entry":
			ready = not _movable(step, []).is_empty()
		"regain_entry":
			ready = _has_room(entry_kind, in_succession) \
					and not _entries_in([LOST], entry_kind).is_empty()
		"lose_container":
			ready = not _active_containers(step.get("container_kind", "")).is_empty()
	return "ready" if ready else "skipped"


## Begins a step and returns its first question, or "skipped".
func start(step: Dictionary, in_succession := false) -> Dictionary:
	if _over_reason != "":
		return _error("game_over")
	if _asking != "":
		return _error("wrong_state")
	if not step.get("kind", "") in STEP_KINDS:
		return _error("bad_value")
	_begin(step)
	if status(step, in_succession) == "skipped":
		return _finish("skipped")
	match _step["kind"]:
		"create_entry":
			return _ask("choose_entry_kind" if _entry_kind == "" else "write_entry")
		"lose_container":
			return _ask("give_up_container")
	return _ask("choose_entry")


func _begin(step: Dictionary) -> void:
	_step = step.duplicate(true)
	_entry_kind = step.get("entry_kind", "")
	_entry_id = ""
	_giving_up = ""
	_saving = ""
	_moved.clear()
	_changed_entries.clear()
	_changed_containers.clear()
	_completed.clear()
	_just_completed.clear()


# --- A succession ---


## Loses every active Relationship with its entries. Nothing can be saved, and the
## game goes on.
func lose_relationships() -> Dictionary:
	var error := _idle_error()
	if error != "":
		return _error(error)
	_begin({})
	for id: String in _active_containers(RELATIONSHIP):
		_lose(id)
	return _finish("done")


## Asks which active Project is kept, or is "skipped" if there is none. The answer
## loses the others with their entries.
func ask_keep_project() -> Dictionary:
	var error := _idle_error()
	if error != "":
		return _error(error)
	_begin({})
	if _active_containers(PROJECT).is_empty():
		return _finish("skipped")
	return _ask("keep_project")


## Takes one slot from the line, for good.
func lose_slot() -> Dictionary:
	var error := _idle_error()
	if error != "":
		return _error(error)
	if _slots <= _limits.get("MIN_LINE_SLOTS", Balance.MIN_LINE_SLOTS):
		return _error("not_legal")
	_begin({})
	_slots -= 1
	var result := _finish("done")
	result["slots"] = _slots
	return result


## How many containers must still be given up until the rest fit in the slots.
func too_many() -> int:
	return maxi(slots_used() - _slots, 0)


## Asks for one container to give up, or is "skipped" if they all fit.
func ask_give_up() -> Dictionary:
	var error := _idle_error()
	if error != "":
		return _error(error)
	_begin({})
	return _finish("skipped") if too_many() == 0 else _ask("give_up_container")


func _idle_error() -> String:
	if _over_reason != "":
		return "game_over"
	return "" if _asking == "" else "wrong_state"


# --- Questions and answers ---


## The open question with its options worked out afresh, or {} if none is open.
func question(in_succession := false) -> Dictionary:
	if _asking == "":
		return {}
	var asked := {"kind": _asking}
	if not _step.is_empty():
		asked["step_kind"] = _step["kind"]
	asked["options"] = _options(in_succession)
	match _asking:
		"write_entry":
			asked["entry_kind"] = _entry_kind
		"give_up_container":
			var last := _active_containers(RELATIONSHIP).size() == 1
			asked["options"] = _options().map(func(id: String) -> Dictionary:
				return {"id": id, "ends_game": last and _containers[id]["kind"] == RELATIONSHIP})
			asked["no_room"] = _step.get("kind", "") == "create_entry"
			if asked["no_room"]:
				asked["entry_id"] = _entry_id
			if _step.is_empty():
				asked["too_many"] = too_many()
		"save_entry":
			asked["container_id"] = _giving_up
		"drop_archived":
			asked["entry_id"] = _saving
		"choose_entry":
			if _step.has("up_to"):
				asked["moves_left"] = _moves_left()
		"place_entry":
			asked["entry_id"] = _entry_id
	return asked


## Answers the open question.
func answer(value: Variant, in_succession := false) -> Dictionary:
	if _over_reason != "":
		return _error("game_over")
	if _asking == "":
		return _error("wrong_state")
	if _asking == "write_entry":
		return _answer_text(value, in_succession)

	var option: Variant = value
	var new_name: Variant = ""
	# The questions that belong to no step never offer a new container.
	if value is Dictionary and not _step.is_empty():
		option = value.get("option")
		new_name = value.get("name", "")
	if not (option is String and new_name is String):
		return _error("bad_value")
	if not option in _options(in_succession):
		var known: bool = option in OPTION_WORDS or _containers.has(option) or _entries.has(option)
		return _error("not_legal" if known else "unknown_id")

	if _asking == "place_entry" and option == NEW:
		new_name = new_name.strip_edges()
		if new_name.length() < _limits["CONTAINER_NAME_MIN_LENGTH"]:
			return _error("empty_name")
		if new_name.length() > _limits["CONTAINER_NAME_MAX_LENGTH"]:
			return _error("name_too_long")

	_just_completed.clear()
	match _asking:
		"choose_entry_kind":
			_entry_kind = option
			return _ask("write_entry")
		"keep_project":
			for id: String in _active_containers(PROJECT):
				if id != option:
					_lose(id)
			return _finish("done")
		"give_up_container":
			_giving_up = option
			if _containers[option]["entries"].is_empty():
				return _give_up("", "")
			return _ask("save_entry")
		"save_entry":
			if option == NONE:
				return _give_up("", "")
			if _archive.size() < _limits["MAX_ARCHIVE_ENTRIES"]:
				return _give_up(option, "")
			_saving = option
			return _ask("drop_archived")
		"drop_archived":
			return _give_up("", "") if option == NONE else _give_up(_saving, option)
		"choose_entry":
			return _answer_entry(option, in_succession)
	return _answer_place(option, new_name)


func _answer_text(value: Variant, in_succession: bool) -> Dictionary:
	if not value is String:
		return _error("bad_value")
	var text: String = value.strip_edges()
	if text.length() < _limits["ENTRY_TEXT_MIN_LENGTH"]:
		return _error("empty_text")
	if text.length() > _limits["ENTRY_TEXT_MAX_LENGTH"]:
		return _error("text_too_long")
	_just_completed.clear()
	_entry_id = _new_id(_entry_kind)
	_add_entry(_entry_id, text, _entry_kind, PENDING, "")
	_mark(_changed_entries, _entry_id)
	if _has_room(_entry_kind, in_succession):
		return _ask("place_entry", in_succession)
	return _ask("give_up_container")


func _answer_entry(option: String, in_succession: bool) -> Dictionary:
	if option == NONE:
		return _finish("skipped" if _moved.is_empty() else "done")
	if _step["kind"] == "lose_entry":
		_take_out(option)
		_entries[option]["state"] = LOST
		_mark(_changed_entries, option)
		return _finish("done")
	_entry_id = option
	return _ask("place_entry", in_succession)


func _answer_place(option: String, new_name: String) -> Dictionary:
	var container_id := option
	if option == NEW:
		var kind := _container_kind_for(_entries[_entry_id]["kind"])
		container_id = _new_id(kind)
		_add_container(container_id, new_name, kind)
	_take_out(_entry_id)
	var container: Dictionary = _containers[container_id]
	container["entries"].append(_entry_id)
	_entries[_entry_id]["state"] = ACTIVE
	_entries[_entry_id]["container_id"] = container_id
	_mark(_changed_entries, _entry_id)
	_mark(_changed_containers, container_id)
	if container["kind"] == PROJECT and not _has_space(container):
		_complete(container)

	if _step["kind"] == "move_entry":
		_moved.append(_entry_id)
		if _moves_left() > 0 and not _movable(_step, _moved).is_empty():
			return _ask("choose_entry")
	return _finish("done")


func _complete(project: Dictionary) -> void:
	project["state"] = COMPLETED
	for id: String in project["entries"]:
		_entries[id]["state"] = COMPLETED
		_mark(_changed_entries, id)
	_completed.append(project["id"])
	_just_completed.append(project["id"])


## Carries out the whole of section 6 once its last question is answered.
func _give_up(saved: String, dropped: String) -> Dictionary:
	var container: Dictionary = _containers[_giving_up]
	if dropped != "":
		_archive.erase(dropped)
		_entries[dropped]["state"] = LOST
		_mark(_changed_entries, dropped)
	_lose(_giving_up, saved)
	if saved != "":
		_archive.append(saved)

	if container["kind"] == RELATIONSHIP and _active_containers(RELATIONSHIP).is_empty():
		_over_reason = LAST_RELATIONSHIP_LOST
		return _finish("game_over")
	if _step.get("kind", "") == "create_entry":
		return _ask("place_entry")
	return _finish("done")


## Loses a container with its entries, but for the one that is saved.
func _lose(container_id: String, saved: String = "") -> void:
	var container: Dictionary = _containers[container_id]
	for id: String in container["entries"]:
		_entries[id]["state"] = ARCHIVED if id == saved else LOST
		_mark(_changed_entries, id)
	container["entries"].clear()
	container["state"] = LOST
	_mark(_changed_containers, container_id)


## Removes an entry from its active container or the Archive, if it is in one.
func _take_out(entry_id: String) -> void:
	var entry: Dictionary = _entries[entry_id]
	if entry["state"] == ACTIVE:
		_containers[entry["container_id"]]["entries"].erase(entry_id)
		_mark(_changed_containers, entry["container_id"])
	elif entry["state"] == ARCHIVED:
		_archive.erase(entry_id)


## The legal options of the open question, as plain texts.
func _options(in_succession := false) -> Array[String]:
	var options: Array[String] = []
	match _asking:
		"choose_entry_kind":
			options = [EXPERIMENT, ENCOUNTER]
		"keep_project":
			options = _active_containers(PROJECT)
		"give_up_container":
			options = _active_containers(_step.get("container_kind", ""))
			var relationships := _active_containers(RELATIONSHIP)
			if _step.is_empty() and relationships.size() == 1:
				options.erase(relationships[0])
		"save_entry":
			for id: String in _entries:
				if id in _containers[_giving_up]["entries"]:
					options.append(id)
			options.append(NONE)
		"drop_archived":
			options = _entries_in([ARCHIVED])
			options.append(NONE)
		"choose_entry":
			match _step["kind"]:
				"lose_entry":
					options = _entries_in([ACTIVE, ARCHIVED], _entry_kind)
				"move_entry":
					options = _movable(_step, _moved)
				"regain_entry":
					options = _entries_in([LOST], _entry_kind)
			if _step.has("up_to"):
				options.append(NONE)
		"place_entry":
			if _step["kind"] == "move_entry":
				options = _move_targets(_entry_id)
			else:
				options = _with_space(_entries[_entry_id]["kind"])
				if _slot_is_free(in_succession):
					options.append(NEW)
	return options


func _movable(step: Dictionary, already_moved: Array) -> Array[String]:
	return _entries_in(step["from"], step["entry_kind"]).filter(func(id: String) -> bool:
		return not id in already_moved and not _move_targets(id).is_empty())


func _move_targets(entry_id: String) -> Array[String]:
	var targets := _with_space(_entries[entry_id]["kind"])
	targets.erase(_entries[entry_id]["container_id"])
	return targets


func _moves_left() -> int:
	return int(_step.get("up_to", 1)) - _moved.size()


func _has_room(entry_kind: String, in_succession: bool) -> bool:
	return _slot_is_free(in_succession) or not _with_space(entry_kind).is_empty()


## In a succession the slots are not looked at when an entry is placed.
func _slot_is_free(in_succession: bool) -> bool:
	return in_succession or slots_used() < _slots


func _has_space(container: Dictionary) -> bool:
	return container["entries"].size() < _limits["MAX_ENTRIES_PER_CONTAINER"]


## Active containers that can take an entry of this kind, in the order made.
func _with_space(entry_kind: String) -> Array[String]:
	return _active_containers(_container_kind_for(entry_kind)).filter(func(id: String) -> bool:
		return _has_space(_containers[id]))


## Ids of the active containers of one kind, or of either if kind is "".
func _active_containers(kind: String = "") -> Array[String]:
	var ids: Array[String] = []
	for id: String in _containers:
		if _containers[id]["state"] == ACTIVE and kind in ["", _containers[id]["kind"]]:
			ids.append(id)
	return ids


## Ids of the entries in these states of one kind, or of either if kind is "".
func _entries_in(states: Array, kind: String = "") -> Array[String]:
	var ids: Array[String] = []
	for id: String in _entries:
		if _entries[id]["state"] in states and kind in ["", _entries[id]["kind"]]:
			ids.append(id)
	return ids


func _container_kind_for(entry_kind: String) -> String:
	return PROJECT if entry_kind == EXPERIMENT else RELATIONSHIP


## Nothing leaves the record, so the first free number is always the next one.
func _new_id(kind: String) -> String:
	var n := 1
	while _containers.has("%s_%d" % [kind, n]) or _entries.has("%s_%d" % [kind, n]):
		n += 1
	return "%s_%d" % [kind, n]


func _add_starting(kind: String, list: Array) -> void:
	for given: Dictionary in list:
		_add_container(given["id"], given["name"], kind)
		for entry: Dictionary in given["entries"]:
			_containers[given["id"]]["entries"].append(entry["id"])
			var entry_kind := EXPERIMENT if kind == PROJECT else ENCOUNTER
			_add_entry(entry["id"], entry["text"], entry_kind, ACTIVE, given["id"])


func _add_container(id: String, display_name: String, kind: String) -> void:
	_containers[id] = {
		"id": id, "name": display_name, "kind": kind, "entries": [], "state": ACTIVE,
	}


func _add_entry(id: String, text: String, kind: String, state: String, container_id: String) -> void:
	_entries[id] = {
		"id": id, "text": text, "kind": kind, "state": state, "container_id": container_id,
	}


func _mark(list: Array[String], id: String) -> void:
	if not id in list:
		list.append(id)


func _ask(kind: String, in_succession := false) -> Dictionary:
	_asking = kind
	var result := _result("question")
	result["question"] = question(in_succession)
	return result


func _finish(how: String) -> Dictionary:
	_asking = ""
	var result := _result(how)
	if how == "game_over":
		result["reason"] = _over_reason
	return result


func _result(how: String) -> Dictionary:
	return {
		"result": how,
		"entries": _changed_entries.duplicate(),
		"containers": _changed_containers.duplicate(),
		"completed_projects": _completed.duplicate(),
		"just_completed": _just_completed.duplicate(),
	}


func _error(why: String) -> Dictionary:
	return {"result": "error", "error": why}
