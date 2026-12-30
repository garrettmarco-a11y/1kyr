class_name Creation
extends RefCounted
## Wizard creation, from the first question to "Begin", as in
## hub/specs/wizard-creation.md.
##
## There are two ways to make one, and they are kept apart so that a refused
## draft cannot be overlooked:
##
##   Creation.new(data, limits)                a new creation. It cannot fail.
##   Creation.from_draft(data, limits, draft)  goes on from a draft. It returns
##       {"error": "", "creation": <Creation>}, or
##       {"error": "bad_draft", "creation": null} if the draft does not fit.
##       There is no creation to go on with then, not even an empty one.
##
## data is the loaded creation.json, already checked by the loader. limits is
## keyed by the constant names in section 2 of the spec; other keys are ignored.
##
## Actions: answer(value), open_question(id) and begin(). Each returns a
## dictionary whose "error" is "" or a word. An error also holds "field", and
## leaves everything as it was.
##
## Readings: draft(), current_question(), questions() and wizard().
##
## Everything passed in is copied, and everything handed out is a copy. Nothing
## here is random.

const REVIEW := "review"

const EXPERIMENT := "experiment"
const ENCOUNTER := "encounter"
const MAGICAL := "magical"

const TYPES := ["mundane", MAGICAL]
const DISPOSITIONS := ["friendly", "neutral", "hostile"]
const ENTRY_KINDS := [EXPERIMENT, ENCOUNTER]
const TRAIT_KINDS := ["character", "skill", "resource", "tradition", "linked"]

## The kind of question asked by each step that asks for things in groups.
const GROUP_KINDS := {
	"characters": "character",
	"skills": "skill",
	"resources": "resource",
	"entries": "entry",
}

## The fields of an answer, in the order of section 4.2. A linked trait has
## those of the kind chosen for it as well.
const FIELDS := {
	"name": ["name"],
	"concept": ["text"],
	"character": ["name", "type", "disposition"],
	"skill": ["name", "type"],
	"resource": ["name", "type", "stationary"],
	"tradition": ["name"],
	"linked": ["kind"],
	"entry": ["kind", "text", "container_name"],
}
## The order in which the values of the fields are judged: rows 4 to 8 of 4.3.
const CHECK_ORDER := ["kind", "text", "name", "container_name", "type", "disposition"]

var _limits: Dictionary
## In the order asked, without the review. Each holds "id", "kind", "number",
## "total", "text", "fixed", "is_heir" and "kinds", and never changes.
var _questions: Array[Dictionary] = []
## Question id to accepted answer. The questions answered are always the first
## ones in the list, with no gap.
var _answers: Dictionary = {}
var _open := ""
var _begun := false


func _init(data: Dictionary, limits: Dictionary) -> void:
	_limits = limits.duplicate()
	for step: Dictionary in data["steps"]:
		_add_step(step)
	_open = _first_unanswered()


## Creation made again from a draft; see the top of this file for the result.
static func from_draft(data: Dictionary, limits: Dictionary, saved: Variant) -> Dictionary:
	var creation := new(data, limits)
	if not creation._take_draft(saved):
		return {"error": "bad_draft", "creation": null}
	return {"error": "", "creation": creation}


# Actions


## Answers the open question. If the answer is accepted, the result holds "open",
## "replaced" and "reread_entries" (section 4.4).
func answer(value: Variant) -> Dictionary:
	if _begun or _open == REVIEW:
		return _error("wrong_state")
	var question := _questions[_index(_open)]
	var checked := _check(question, value)
	if checked["error"] != "":
		return checked
	var accepted: Dictionary = checked["accepted"]
	var replaced: bool = _answers.has(_open) and _answers[_open] != accepted
	_answers[_open] = accepted
	_open = _first_unanswered()
	return {
		"error": "",
		"open": _open,
		"replaced": replaced,
		"reread_entries": replaced and question["kind"] in TRAIT_KINDS and _has_entry(),
	}


## Opens a question that can be reached, or "review" once all are answered.
func open_question(id: Variant) -> Dictionary:
	if _begun:
		return _error("wrong_state")
	if not id is String:
		return _error("bad_value")
	if id != REVIEW and _index(id) == -1:
		return _error("unknown_id")
	if not _can_open(id):
		return _error("not_legal")
	_open = id
	return {"error": "", "open": id}


## Finishes creation. The result holds "wizard", the created wizard, and
## "history", its starting lines. If answers are missing, the error holds their
## ids in "missing".
func begin() -> Dictionary:
	if _begun:
		return _error("wrong_state")
	var missing := []
	for question in _questions:
		if not _answers.has(question["id"]):
			missing.append(question["id"])
	if not missing.is_empty():
		var error := _error("incomplete")
		error["missing"] = missing
		return error
	var wizard_made := wizard()
	if wizard_made["relationships"].is_empty():
		return _error("no_relationship")
	_begun = true
	return {"error": "", "wizard": wizard_made, "history": _starting_lines()}


# Readings


## Every accepted answer and which question is open (section 7), or {} after
## "Begin".
func draft() -> Dictionary:
	if _begun:
		return {}
	return {"open": _open, "answers": _answers.duplicate(true)}


## The open question with all the fields of section 11, or {} after "Begin".
func current_question() -> Dictionary:
	if _begun:
		return {}
	if _open == REVIEW:
		var review := _question(REVIEW, REVIEW, 0, 0, "")
		review.merge({"position": 0, "positions": 0, "answer": {}})
		return review
	var index := _index(_open)
	var question := _questions[index].duplicate(true)
	question["position"] = index + 1
	question["positions"] = _questions.size()
	question["answer"] = _answers.get(_open, {}).duplicate(true)
	return question


## Every question in order, without the review, or [] after "Begin".
func questions() -> Array:
	var list := []
	if _begun:
		return list
	for question in _questions:
		list.append({
			"id": question["id"],
			"kind": question["kind"],
			"number": question["number"],
			"answered": _answers.has(question["id"]),
			"can_open": _can_open(question["id"]),
		})
	return list


## The wizard so far, in the shape of section 9.1, or the created wizard after
## "Begin". Until then the ids can still change with the answers: keep none.
func wizard() -> Dictionary:
	var made := {
		"name": _answers.get("name", {}).get("name", ""),
		"concept": _answers.get("concept", {}).get("text", ""),
		"characters": [],
		"skills": [],
		"resources": [],
		"traditions": [],
		"relationships": [],
		"projects": [],
	}
	for question in _questions:
		if not _answers.has(question["id"]):
			continue
		var given: Dictionary = _answers[question["id"]]
		match question["kind"]:
			"character", "skill", "resource":
				_add_trait(made, question["kind"], given, question["is_heir"])
			"entry":
				_add_container(made, given)
	# The linked trait comes last of its kind, wherever the pack asks for it.
	var linked_id := ""
	if _answers.has("linked"):
		linked_id = _add_trait(made, _answers["linked"]["kind"], _answers["linked"], false)
	if _answers.has("tradition"):
		made["traditions"].append({
			"id": "tradition_1",
			"name": _answers["tradition"]["name"],
			"linked_id": linked_id,
		})
	return made


# Making the questions


func _add_step(step: Dictionary) -> void:
	var kind: String = step["kind"]
	if GROUP_KINDS.has(kind):
		_add_groups(GROUP_KINDS[kind], step)
		return
	_questions.append(_question(kind, kind, 1, 1, step["text"]))
	if kind == "tradition":
		var linked := _question("linked", "linked", 1, 1, step["linked_text"])
		linked["fixed"] = {"type": MAGICAL}
		linked["kinds"] = step["linked_kinds"].duplicate()
		_questions.append(linked)


func _add_groups(kind: String, step: Dictionary) -> void:
	var total := 0
	for group: Dictionary in step["ask"]:
		total += group["count"]
	var number := 0
	for group: Dictionary in step["ask"]:
		for i: int in group["count"]:
			number += 1
			var question := _question("%s_%d" % [kind, number], kind, number, total, step["text"])
			question["is_heir"] = group.get("is_heir", false)
			if group.has("type"):
				question["fixed"]["type"] = group["type"]
			if group.has("entry_kind"):
				question["fixed"]["kind"] = group["entry_kind"]
			elif kind == "entry":
				question["kinds"] = ENTRY_KINDS.duplicate()
			_questions.append(question)


func _question(id: String, kind: String, number: int, total: int, text: String) -> Dictionary:
	return {
		"id": id,
		"kind": kind,
		"number": number,
		"total": total,
		"text": text,
		"fixed": {},
		"is_heir": false,
		"kinds": [],
	}


# Finding the way


## The position in the list, from 0, or -1 if no question has that id.
func _index(id: String) -> int:
	for i in _questions.size():
		if _questions[i]["id"] == id:
			return i
	return -1


func _first_unanswered() -> String:
	for question in _questions:
		if not _answers.has(question["id"]):
			return question["id"]
	return REVIEW


func _can_open(id: String) -> bool:
	return _answers.has(id) or id == _first_unanswered()


func _has_entry() -> bool:
	for question in _questions:
		if question["kind"] == "entry" and _answers.has(question["id"]):
			return true
	return false


# Checking


## Section 4.3 without its first row. The result holds "accepted", the answer as
## it is to be kept, or it is an error.
func _check(question: Dictionary, value: Variant) -> Dictionary:
	if not value is Dictionary:
		return _error("bad_value")
	var fields: Array = FIELDS[question["kind"]]
	if question["kind"] == "linked":
		# The kind decides which other fields there are, so it is judged first.
		var kind: Variant = value.get("kind")
		if not (kind is String and kind in question["kinds"]):
			return _error("bad_value", "kind")
		fields = fields + FIELDS[kind]
	for field: String in fields:
		var sort := TYPE_BOOL if field == "stationary" else TYPE_STRING
		if value.has(field) and typeof(value[field]) != sort:
			return _error("bad_value", field)

	var accepted := {}
	for field: String in fields:
		var left_out: Variant = false if field == "stationary" else question["fixed"].get(field)
		accepted[field] = value.get(field, left_out)
	for field: String in CHECK_ORDER:
		if not accepted.has(field):
			continue
		var error := ""
		if field in ["text", "name", "container_name"]:
			var typed: Variant = accepted[field]
			accepted[field] = "" if typed == null else typed.strip_edges()
			error = _text_error(question["kind"], field, accepted[field])
		elif not accepted[field] in _choices(question, field):
			error = "bad_value"
		if error != "":
			return _error(error, field)
	return {"error": "", "accepted": accepted}


func _choices(question: Dictionary, field: String) -> Array:
	if question["fixed"].has(field):
		return [question["fixed"][field]]
	match field:
		"kind":
			return question["kinds"]
		"type":
			return TYPES
	return DISPOSITIONS


func _text_error(question_kind: String, field: String, text: String) -> String:
	var limit := "TRAIT_NAME"
	if field == "container_name":
		limit = "CONTAINER_NAME"
	elif field == "text":
		limit = "CONCEPT" if question_kind == "concept" else "ENTRY_TEXT"
	if text.length() < _limits[limit + "_MIN_LENGTH"]:
		return "empty_text" if field == "text" else "empty_name"
	if text.length() > _limits[limit + "_MAX_LENGTH"]:
		return "text_too_long" if field == "text" else "name_too_long"
	return ""


## Takes over a draft, or returns false if it does not fit (section 7). Only for
## a creation that is thrown away if this fails.
func _take_draft(saved: Variant) -> bool:
	if not (saved is Dictionary and saved.size() == 2 and saved.has_all(["open", "answers"])):
		return false
	if not (saved["open"] is String and saved["answers"] is Dictionary):
		return false
	var given: Dictionary = saved["answers"]
	for question in _questions:
		if not given.has(question["id"]):
			break
		var checked := _check(question, given[question["id"]])
		if checked["error"] != "" or checked["accepted"] != given[question["id"]]:
			return false
		_answers[question["id"]] = checked["accepted"]
	# Anything left over comes after a gap or is no question at all.
	if _answers.size() != given.size() or not _can_open(saved["open"]):
		return false
	_open = saved["open"]
	return true


# Making the wizard


## Adds a trait to the wizard's list for its kind and returns its id.
func _add_trait(made: Dictionary, kind: String, given: Dictionary, is_heir: bool) -> String:
	var list: Array = made[kind + "s"]
	var added := {
		"id": "%s_%d" % [kind, list.size() + 1],
		"name": given["name"],
		"type": given["type"],
	}
	match kind:
		"character":
			added["description"] = ""
			added["disposition"] = given["disposition"]
			added["is_heir"] = is_heir
		"resource":
			added["stationary"] = given["stationary"]
	list.append(added)
	return added["id"]


func _add_container(made: Dictionary, given: Dictionary) -> void:
	var kind := "relationship" if given["kind"] == ENCOUNTER else "project"
	var list: Array = made[kind + "s"]
	var number := list.size() + 1
	list.append({
		"id": "%s_%d" % [kind, number],
		"name": given["container_name"],
		"entries": [{"id": "%s_%d" % [given["kind"], number], "text": given["text"]}],
	})


## One line for each starting entry, in the order of the questions. The ids are
## those of _add_container: the n-th of its kind is in the n-th container.
func _starting_lines() -> Array:
	var lines := []
	var numbers := {EXPERIMENT: 0, ENCOUNTER: 0}
	for question in _questions:
		if question["kind"] != "entry":
			continue
		var given: Dictionary = _answers[question["id"]]
		var kind: String = given["kind"]
		numbers[kind] += 1
		lines.append({
			"turn": 0,
			"prompt": 0,
			"entry": 0,
			"id": "%s_%d" % [kind, numbers[kind]],
			"kind": kind,
			"text": given["text"],
		})
	return lines


func _error(error: String, field: String = "") -> Dictionary:
	return {"error": error, "field": field}
