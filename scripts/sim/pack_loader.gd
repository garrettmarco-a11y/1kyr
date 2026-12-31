class_name PackLoader
extends RefCounted
## Reads a prompt pack folder and checks all of it.
## The format is in hub/specs/prompt-pack-format.md, that of creation.json in
## hub/specs/wizard-creation.md, section 3, and that of succession.json in
## hub/specs/succession.md, section 4.
##
## load_pack() returns {"pack": ..., "errors": [...]}: either a pack and no
## errors, or null and every error found. A pack is plain data:
##   {name, wraps, prompt_limit, prompts: [...], wizard: {...}, creation: {steps: [...]},
##    succession: {text, skills: {text, ask}, encounters: [{text}, ...], experiment: {text}}}
## creation is null if the folder has no creation.json, and succession is null if it has
## no succession.json.
## An error is {file, place, code, message}; describe_error() makes it one line.
## The rules read the pack and never change it: copy the wizard for a new game.

const SETTINGS_FILE := "pack.json"
const PROMPTS_FILE := "prompts.json"
const WIZARD_FILE := "wizard.json"
const CREATION_FILE := "creation.json"
const SUCCESSION_FILE := "succession.json"

const TYPES: Array[String] = ["mundane", "magical"]
const DISPOSITIONS: Array[String] = ["friendly", "neutral", "hostile"]
const ENTRY_KINDS: Array[String] = ["experiment", "encounter"]
const CONTAINER_KINDS: Array[String] = ["project", "relationship"]
const UNCHECK_TRAITS: Array[String] = ["skill", "tradition"]
const MOVE_SOURCES: Array[String] = ["active", "archived"]
const CONDITIONS: Array[String] = [
	"project_completed",
	"magical_character_killed",
	"more_relationships_than_experiments",
]

## Requests use these as answers, so no id may be one of them.
const FORBIDDEN_IDS: Array[String] = ["none", "new", "yes", "no", "experiment", "encounter"]

## For each step kind: its required fields, then its optional ones.
const STEP_FIELDS := {
	"check_skill": [[], ["type"]],
	"uncheck": [["traits"], ["type"]],
	"gain_skill": [[], ["type"]],
	"lose_skill": [[], ["type"]],
	"gain_resource": [[], ["type"]],
	"lose_resource": [[], ["type", "stationary"]],
	"gain_tradition": [[], []],
	"lose_tradition": [[], []],
	"create_character": [[], ["type", "disposition", "if_none_fits"]],
	"kill_character": [[], ["type", "disposition"]],
	"create_entry": [[], ["entry_kind"]],
	"lose_entry": [[], ["entry_kind"]],
	"move_entry": [["entry_kind", "from"], ["up_to"]],
	"regain_entry": [["entry_kind"], []],
	"lose_container": [[], ["container_kind"]],
	"choice": [["pick", "options"], []],
	"optional": [["steps"], []],
	"condition": [["when", "steps"], []],
	"die": [[], []],
}

## The same for each kind of creation step.
const CREATION_STEP_FIELDS := {
	"name": [[], ["text"]],
	"concept": [[], ["text"]],
	"characters": [["ask"], ["text"]],
	"skills": [["ask"], ["text"]],
	"resources": [["ask"], ["text"]],
	"tradition": [["linked_kinds"], ["text", "linked_text"]],
	"entries": [["ask"], ["text"]],
}
const NEEDED_CREATION_STEPS: Array[String] = ["name", "concept", "entries"]
const LINKED_KINDS: Array[String] = ["character", "skill", "resource"]

## For each creation step with an `ask`: what its groups may hold besides `count`.
## The Skills of a succession are asked for in the same way as those of creation.
const GROUP_FIELDS := {
	"characters": ["type", "is_heir"],
	"skills": ["type"],
	"resources": ["type"],
	"entries": ["entry_kind"],
}

var _file := ""
var _errors: Array[Dictionary] = []
var _id_places := {}
var _linkable_ids := {}
var _can_check_links := true
var _has_heir := false
var _container_count := 0


func load_pack(folder: String) -> Dictionary:
	_errors = []
	var pack := _load_file(folder, SETTINGS_FILE, _settings)
	pack.merge(_load_file(folder, PROMPTS_FILE, _prompts))
	pack["wizard"] = _load_file(folder, WIZARD_FILE, _wizard)
	pack["creation"] = _load_file(folder, CREATION_FILE, _creation) \
			if _is_there(folder.path_join(CREATION_FILE)) else null
	pack["succession"] = _load_file(folder, SUCCESSION_FILE, _succession) \
			if _is_there(folder.path_join(SUCCESSION_FILE)) else null
	return {"pack": pack if _errors.is_empty() else null, "errors": _errors}


static func describe_error(error: Dictionary) -> String:
	if error["place"] == "":
		return "%s: %s" % [error["file"], error["message"]]
	return "%s: %s: %s" % [error["file"], error["place"], error["message"]]


# --- Files ---

## A folder of that name counts too: it cannot be read, which is worth an error.
func _is_there(path: String) -> bool:
	return FileAccess.file_exists(path) or DirAccess.dir_exists_absolute(path)


func _load_file(folder: String, file_name: String, check: Callable) -> Dictionary:
	_file = file_name
	var path := folder.path_join(file_name)
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error("", "missing_file", "%s is missing or cannot be read." % path)
		return {}
	var bytes := file.get_buffer(file.get_length())
	var text := bytes.get_string_from_utf8()
	if not _is_utf8(bytes, text):
		_error("line %d" % _first_changed_line(bytes, text), "bad_json",
				"this is not valid JSON: the file must be saved as UTF-8.")
		return {}
	var json := JSON.new()
	if json.parse(text) != OK:
		# Godot counts lines from 0.
		_error("line %d" % (json.get_error_line() + 1), "bad_json",
				"this is not valid JSON: %s." % json.get_error_message().trim_suffix("."))
		return {}
	if not json.data is Dictionary:
		_error("", "bad_type", "the file must hold one object.")
		return {}
	return check.call(json.data)


## Godot replaces bytes that are not UTF-8 and carries on, which would change the
## text without a word, so the decoded text is compared with the file. A byte
## order mark at the start is dropped by Godot and does no harm.
func _is_utf8(bytes: PackedByteArray, text: String) -> bool:
	return _without_mark(bytes) == text.to_utf8_buffer()


func _first_changed_line(bytes: PackedByteArray, text: String) -> int:
	var original := _without_mark(bytes)
	var decoded := text.to_utf8_buffer()
	var line := 1
	for i in mini(original.size(), decoded.size()):
		if original[i] != decoded[i]:
			break
		if original[i] == 0x0A:
			line += 1
	return line


func _without_mark(bytes: PackedByteArray) -> PackedByteArray:
	var has_mark := bytes.slice(0, 3) == PackedByteArray([0xEF, 0xBB, 0xBF])
	return bytes.slice(3) if has_mark else bytes


func _settings(data: Dictionary) -> Dictionary:
	_check_fields(data, "", ["name", "wraps", "prompt_limit"])
	var settings := {}
	if data.has("name"):
		settings["name"] = _text(data["name"], "name")
	if data.has("wraps"):
		settings["wraps"] = _flag(data["wraps"], "wraps")
	if data.has("prompt_limit"):
		var limit: Variant = data["prompt_limit"]
		settings["prompt_limit"] = null if limit == null \
				else _whole_number(limit, "prompt_limit", "a whole number or null")
	return settings


# --- Prompts ---

func _prompts(data: Dictionary) -> Dictionary:
	_check_fields(data, "", ["prompts"])
	var prompts := []
	if data.has("prompts"):
		var items := _list(data["prompts"], "prompts", "at least one prompt")
		var number_places := {}
		for i in items.size():
			prompts.append(_prompt(items[i], i + 1, number_places))
	return {"prompts": prompts}


func _prompt(value: Variant, position: int, number_places: Dictionary) -> Dictionary:
	var place := "prompt %d" % position
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["number", "entries"])
	var prompt := {}
	if data.has("number"):
		var number_place := _at(place, "number")
		var number := _whole_number(data["number"], number_place)
		prompt["number"] = number
		if number_places.has(number):
			_error(number_place, "duplicate_id", "%d is already used at %s; use %d."
					% [number, number_places[number], position])
		elif number > 0:
			number_places[number] = number_place
			if number != position:
				_error(number_place, "bad_value",
						"%d is not allowed; prompts are numbered in order, so use %d."
						% [number, position])
	if data.has("entries"):
		var entries := []
		var items := _list(data["entries"], _at(place, "entries"), "at least one entry")
		for i in items.size():
			entries.append(_prompt_entry(items[i], _at(place, "entry %d" % (i + 1))))
		prompt["entries"] = entries
	return prompt


func _prompt_entry(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["text", "steps"])
	var entry := {}
	if data.has("text"):
		entry["text"] = _text(data["text"], _at(place, "text"))
	if data.has("steps"):
		entry["steps"] = _steps(_list(data["steps"], _at(place, "steps")), place)
	return entry


func _steps(items: Array, place: String) -> Array:
	var steps := []
	for i in items.size():
		steps.append(_step(items[i], _at(place, "step %d" % (i + 1))))
	return steps


func _step(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	var kind := _step_kind(data, place, STEP_FIELDS.keys())
	if kind == "":
		return {}
	var required: Array = STEP_FIELDS[kind][0]
	var optional: Array = STEP_FIELDS[kind][1]
	_check_fields(data, place, ["kind"] + required, optional)
	var step := {"kind": kind}
	for field: String in required + optional:
		if data.has(field):
			step[field] = _step_value(field, data[field], place)
	if kind == "create_character" and not step.has("if_none_fits"):
		step["if_none_fits"] = false
	return step


## Returns "" if the kind is missing or not one of these.
func _step_kind(data: Dictionary, place: String, known: Array) -> String:
	if not data.has("kind"):
		_missing_field(place, "kind")
		return ""
	var kind_place := _at(place, "kind")
	if not data["kind"] is String:
		_bad_type(kind_place, "text")
		return ""
	if not known.has(data["kind"]):
		_error(kind_place, "unknown_step_kind", "%s is not a step kind; use %s."
				% [_show(data["kind"]), _any_of(known)])
		return ""
	return data["kind"]


## A field has the same meaning in every step kind that takes it.
func _step_value(field: String, value: Variant, step_place: String) -> Variant:
	var place := _at(step_place, field)
	match field:
		"type":
			return _one_of(value, place, TYPES)
		"disposition":
			return _one_of(value, place, DISPOSITIONS)
		"entry_kind":
			return _one_of(value, place, ENTRY_KINDS)
		"container_kind":
			return _one_of(value, place, CONTAINER_KINDS)
		"when":
			return _one_of(value, place, CONDITIONS)
		"traits":
			return _several_of(value, place, UNCHECK_TRAITS)
		"from":
			return _several_of(value, place, MOVE_SOURCES)
		"pick", "up_to":
			return _whole_number(value, place)
		"if_none_fits":
			return _flag(value, place)
		"stationary":
			var stationary := _flag(value, place)
			if value is bool and not stationary:
				_error(place, "bad_value",
						"false is not allowed; use true, or leave the field out.")
			return stationary
		"options":
			return _options(value, place, step_place)
		"steps":
			return _steps(_list(value, place, "at least one step"), step_place)
	assert(false, "no check for the step field " + field)
	return null


func _options(value: Variant, place: String, step_place: String) -> Array:
	var items := _list(value, place, "two or more options")
	if items.size() == 1:
		_error(place, "bad_value", "1 option is not allowed; use two or more.")
	var options := []
	for i in items.size():
		var option_place := _at(step_place, "option %d" % (i + 1))
		options.append(_steps(_list(items[i], option_place, "at least one step"), option_place))
	return options


# --- The wizard ---

func _wizard(data: Dictionary) -> Dictionary:
	_id_places = {}
	_linkable_ids = {}
	_can_check_links = true
	_has_heir = false
	_container_count = 0
	_check_fields(data, "", ["concept", "characters", "skills", "resources", "traditions",
			"relationships", "projects"])
	var wizard := {}
	if data.has("concept"):
		wizard["concept"] = _text(data["concept"], "concept")
	wizard["characters"] = _wizard_list(data, "characters", "character", _character)
	wizard["skills"] = _wizard_list(data, "skills", "skill", _skill)
	wizard["resources"] = _wizard_list(data, "resources", "resource", _resource)
	for field: String in ["characters", "skills", "resources"]:
		for trait_data: Dictionary in wizard[field]:
			if trait_data.get("id", "") == "":
				_can_check_links = false
			else:
				_linkable_ids[trait_data["id"]] = true
		if not data.get(field) is Array:
			_can_check_links = false
	wizard["traditions"] = _wizard_list(data, "traditions", "tradition", _tradition)
	wizard["relationships"] = _wizard_list(data, "relationships", "relationship",
			_container.bind(Balance.MAX_ENTRIES_PER_CONTAINER))
	# A full Project would already be complete.
	wizard["projects"] = _wizard_list(data, "projects", "project",
			_container.bind(Balance.MAX_ENTRIES_PER_CONTAINER - 1))
	if _can_check_links:
		_check_links(wizard["traditions"])
	return wizard


## Checks each item of a list with `check`, which takes the item and its place.
func _wizard_list(data: Dictionary, field: String, part: String, check: Callable) -> Array:
	var result := []
	if data.has(field):
		var items := _list(data[field], field)
		for i in items.size():
			result.append(check.call(items[i], "%s %d" % [part, i + 1]))
	return result


## The fields that every trait has. Empty if the value is not an object.
func _trait(value: Variant, place: String, required: Array, optional: Array) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["id", "name"] + required, optional)
	var result := {}
	if data.has("id"):
		result["id"] = _id(data["id"], _at(place, "id"))
	if data.has("name"):
		result["name"] = _text(data["name"], _at(place, "name"),
				Balance.TRAIT_NAME_MIN_LENGTH, Balance.TRAIT_NAME_MAX_LENGTH)
	if data.has("type") and required.has("type"):
		result["type"] = _one_of(data["type"], _at(place, "type"), TYPES)
	return result


func _character(value: Variant, place: String) -> Dictionary:
	var character := _trait(value, place, ["type", "disposition"], ["description", "is_heir"])
	if not value is Dictionary:
		return character
	var data: Dictionary = value
	if data.has("disposition"):
		character["disposition"] = _one_of(data["disposition"], _at(place, "disposition"),
				DISPOSITIONS)
	character["description"] = ""
	if data.has("description"):
		character["description"] = _text(data["description"], _at(place, "description"), 0)
	character["is_heir"] = false
	if data.has("is_heir"):
		var heir_place := _at(place, "is_heir")
		character["is_heir"] = _flag(data["is_heir"], heir_place)
		if character["is_heir"]:
			if character.get("type") == "mundane":
				_error(heir_place, "bad_value",
						"true is not allowed for a Mundane Character; the Heir must be Magical.")
			elif _has_heir:
				_error(heir_place, "bad_value",
						"true is not allowed again; only one Character may be the Heir.")
			else:
				_has_heir = true
	return character


func _skill(value: Variant, place: String) -> Dictionary:
	return _trait(value, place, ["type"], [])


func _resource(value: Variant, place: String) -> Dictionary:
	var resource := _trait(value, place, ["type"], ["stationary"])
	if not value is Dictionary:
		return resource
	var data: Dictionary = value
	resource["stationary"] = false
	if data.has("stationary"):
		resource["stationary"] = _flag(data["stationary"], _at(place, "stationary"))
	return resource


## Keeps `linked_id` as written: _check_links() looks at it last.
func _tradition(value: Variant, place: String) -> Dictionary:
	var tradition := _trait(value, place, [], ["linked_id"])
	if value is Dictionary:
		tradition["linked_id"] = value.get("linked_id", "")
	return tradition


func _check_links(traditions: Array) -> void:
	for i in traditions.size():
		var linked_id: Variant = traditions[i].get("linked_id", "")
		var place := "tradition %d > linked_id" % (i + 1)
		if not linked_id is String:
			_bad_type(place, "text")
		elif linked_id != "" and not _linkable_ids.has(linked_id):
			_error(place, "bad_value", ("%s is not allowed; use the id of a Character, "
					+ "Skill or Resource in this file, or \"\".") % _show(linked_id))


func _container(value: Variant, place: String, max_entries: int) -> Dictionary:
	_container_count += 1
	if _container_count == Balance.MAX_ACTIVE_CONTAINERS + 1:
		_error(place, "bad_value",
				"%d Relationships and Projects are not allowed; use at most %d together."
				% [_container_count, Balance.MAX_ACTIVE_CONTAINERS])
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["id", "name", "entries"])
	var container := {}
	if data.has("id"):
		container["id"] = _id(data["id"], _at(place, "id"))
	if data.has("name"):
		container["name"] = _text(data["name"], _at(place, "name"),
				Balance.CONTAINER_NAME_MIN_LENGTH, Balance.CONTAINER_NAME_MAX_LENGTH)
	if data.has("entries"):
		var entries := []
		var items := _list(data["entries"], _at(place, "entries"))
		for i in items.size():
			var entry_place := _at(place, "entry %d" % (i + 1))
			if i == max_entries:
				_error(entry_place, "bad_value", "%d entries are not allowed; use at most %d here."
						% [items.size(), max_entries])
			entries.append(_container_entry(items[i], entry_place))
		container["entries"] = entries
	return container


func _container_entry(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["id", "text"])
	var entry := {}
	if data.has("id"):
		entry["id"] = _id(data["id"], _at(place, "id"))
	if data.has("text"):
		entry["text"] = _text(data["text"], _at(place, "text"),
				Balance.ENTRY_TEXT_MIN_LENGTH, Balance.ENTRY_TEXT_MAX_LENGTH)
	return entry


## Returns the id if it is well formed, even if it is a repeat, or "".
func _id(value: Variant, place: String) -> String:
	if not value is String:
		_bad_type(place, "text")
		return ""
	var id: String = value
	if FORBIDDEN_IDS.has(id):
		_error(place, "bad_value", "%s is not allowed; an id may be anything but %s."
				% [_show(id), _any_of(FORBIDDEN_IDS)])
		return ""
	if RegEx.create_from_string("\\A[a-z][a-z0-9_]*\\z").search(id) == null:
		_error(place, "bad_value", ("%s is not allowed; use lower-case letters, digits and _, "
				+ "starting with a letter.") % _show(id))
		return ""
	if _id_places.has(id):
		_error(place, "duplicate_id", "%s is already used at %s; use each id once."
				% [_show(id), _id_places[id]])
	else:
		_id_places[id] = place
	return id


# --- Wizard creation ---

func _creation(data: Dictionary) -> Dictionary:
	_check_fields(data, "", ["steps"])
	var steps := []
	if data.has("steps"):
		var items := _list(data["steps"], "steps", "at least one step")
		for i in items.size():
			steps.append(_creation_step(items[i], "step %d" % (i + 1)))
		_check_creation_kinds(steps)
	return {"steps": steps}


## Empty if the kind of the step is not known.
func _creation_step(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	var kind := _step_kind(data, place, CREATION_STEP_FIELDS.keys())
	if kind == "":
		return {}
	var required: Array = CREATION_STEP_FIELDS[kind][0]
	var optional: Array = CREATION_STEP_FIELDS[kind][1]
	_check_fields(data, place, ["kind"] + required, optional)
	var step := {"kind": kind}
	if data.has("ask") and required.has("ask"):
		step["ask"] = _ask(data["ask"], place, kind)
	if data.has("linked_kinds") and required.has("linked_kinds"):
		step["linked_kinds"] = _several_of(data["linked_kinds"], _at(place, "linked_kinds"),
				LINKED_KINDS)
	for field: String in optional:
		step[field] = _text(data[field], _at(place, field), 0) if data.has(field) else ""
	return step


func _ask(value: Variant, step_place: String, step_kind: String) -> Array:
	var place := _at(step_place, "ask")
	var errors_before := _errors.size()
	_has_heir = false
	var groups := []
	var items := _list(value, place, "at least one group")
	for i in items.size():
		groups.append(_group(items[i], _at(step_place, "ask %d" % (i + 1)), step_kind))
	if step_kind == "entries" and _errors.size() == errors_before:
		_check_starting_entries(groups, step_place)
	return groups


func _group(value: Variant, place: String, step_kind: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	var optional: Array = GROUP_FIELDS[step_kind]
	_check_fields(data, place, ["count"], optional)
	var group := {}
	if data.has("count"):
		group["count"] = _whole_number(data["count"], _at(place, "count"))
	if data.has("type") and optional.has("type"):
		group["type"] = _one_of(data["type"], _at(place, "type"), TYPES)
	if data.has("is_heir") and optional.has("is_heir"):
		group["is_heir"] = _flag(data["is_heir"], _at(place, "is_heir"))
		if data["is_heir"] is bool:
			_check_heir_group(group, _at(place, "is_heir"))
	if data.has("entry_kind") and optional.has("entry_kind"):
		group["entry_kind"] = _one_of(data["entry_kind"], _at(place, "entry_kind"), ENTRY_KINDS)
	return group


## A count or type that already has an error of its own is not held against the Heir.
func _check_heir_group(group: Dictionary, place: String) -> void:
	if not group["is_heir"]:
		_error(place, "bad_value", "false is not allowed; use true, or leave the field out.")
	elif group.get("type", "mundane") == "mundane" or group.get("count", 1) > 1:
		_error(place, "bad_value", "true is not allowed here; "
				+ "the Heir needs a group with the type \"magical\" and a count of 1.")
	elif _has_heir:
		_error(place, "bad_value", "true is not allowed again; only one group may be the Heir.")
	else:
		_has_heir = true


## Each starting entry fills a slot, and one of them must be able to be an Encounter.
func _check_starting_entries(groups: Array, step_place: String) -> void:
	var total := 0
	for i in groups.size():
		total += groups[i]["count"]
		if total > Balance.MAX_ACTIVE_CONTAINERS:
			_error(_at(step_place, "ask %d > count" % (i + 1)), "bad_value",
					"%d starting entries are not allowed; use at most %d together."
					% [total, Balance.MAX_ACTIVE_CONTAINERS])
			break
	if groups.all(func(group: Dictionary) -> bool: return group.get("entry_kind") == "experiment"):
		_error(_at(step_place, "ask"), "bad_value", "\"experiment\" is not allowed for every group; "
				+ "one must be \"encounter\" or leave entry_kind out, so that there can be a Relationship.")


## Which steps there are, and in what order. Waits until every kind is known.
func _check_creation_kinds(steps: Array) -> void:
	var kinds := steps.map(func(step: Dictionary) -> String: return step.get("kind", ""))
	if kinds.is_empty() or kinds.has(""):
		return
	for kind in NEEDED_CREATION_STEPS:
		if not kinds.has(kind):
			_error("steps", "bad_value", "there is no %s step; add one." % _show(kind))
	var has_repeat := false
	for i in kinds.size():
		var first := kinds.find(kinds[i])
		if first < i:
			has_repeat = true
			_error("step %d > kind" % (i + 1), "bad_value",
					"%s is already used at step %d; use each kind of step once."
					% [_show(kinds[i]), first + 1])
	var entries_at := kinds.find("entries")
	if not has_repeat and entries_at != -1 and entries_at != kinds.size() - 1:
		_error("step %d > kind" % (entries_at + 1), "bad_value",
				"\"entries\" is not allowed here; it must be the last step.")


# --- What an Heir is asked ---

func _succession(data: Dictionary) -> Dictionary:
	_check_fields(data, "", ["skills", "encounters", "experiment"], ["text"])
	var succession := {"text": _guidance(data, "")}
	if data.has("skills"):
		succession["skills"] = _succession_skills(data["skills"], "skills")
	if data.has("encounters"):
		var encounters := []
		var items := _list(data["encounters"], "encounters", "at least one Encounter")
		for i in items.size():
			encounters.append(_succession_encounter(items[i], "encounter %d" % (i + 1)))
		succession["encounters"] = encounters
	if data.has("experiment"):
		succession["experiment"] = _succession_experiment(data["experiment"], "experiment")
	return succession


func _succession_skills(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["ask"], ["text"])
	var skills := {}
	if data.has("ask"):
		skills["ask"] = _ask(data["ask"], place, "skills")
	skills["text"] = _guidance(data, place)
	return skills


## The text says what the Encounter is to be about, so it may not be empty.
func _succession_encounter(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, ["text"])
	return {"text": _text(data["text"], _at(place, "text"))} if data.has("text") else {}


func _succession_experiment(value: Variant, place: String) -> Dictionary:
	if not _is_object(value, place):
		return {}
	var data: Dictionary = value
	_check_fields(data, place, [], ["text"])
	return {"text": _guidance(data, place)}


## The optional `text` of an object, "" if it is left out.
func _guidance(data: Dictionary, place: String) -> String:
	return _text(data["text"], _at(place, "text"), 0) if data.has("text") else ""


# --- Values ---
# Each check reports what is wrong and returns the value as the pack holds it.
# After an error the returned value is only a stand-in: no pack is given back.

func _check_fields(data: Dictionary, place: String, required: Array,
		optional: Array = []) -> void:
	for field: String in required:
		if not data.has(field):
			_missing_field(place, field)
	var allowed := required + optional
	for field: String in data:
		if not allowed.has(field):
			_error(_at(place, field), "unknown_field",
					"%s is not a field here; the fields allowed are %s."
					% [_show(field), ", ".join(allowed)])


func _is_object(value: Variant, place: String) -> bool:
	if value is Dictionary:
		return true
	_bad_type(place, "an object")
	return false


## `needed` says what an empty list lacks. Left out, the list may be empty.
func _list(value: Variant, place: String, needed: String = "") -> Array:
	if not value is Array:
		_bad_type(place, "a list")
		return []
	if value.is_empty() and needed != "":
		_error(place, "empty_list", "this list is empty; it needs %s." % needed)
	return value


func _flag(value: Variant, place: String) -> bool:
	if value is bool:
		return value
	_bad_type(place, "true or false")
	return false


## A `max_length` of 0 is no limit.
func _text(value: Variant, place: String, min_length: int = 1, max_length: int = 0) -> String:
	if not value is String:
		_bad_type(place, "text")
		return ""
	var text: String = value.strip_edges()
	if text.length() < min_length:
		_error(place, "bad_value", "%s is not allowed; use at least %d character(s) besides spaces."
				% [_show(value), min_length])
	elif max_length > 0 and text.length() > max_length:
		_error(place, "bad_value", "%s has %d characters; use at most %d."
				% [_show(text), text.length(), max_length])
	return text


## Returns 0 if the value is not a whole number a pack may hold.
func _whole_number(value: Variant, place: String, wanted: String = "a whole number") -> int:
	if not (value is int or value is float):
		_bad_type(place, wanted)
		return 0
	if value != floor(value) or value < 1 or value > Balance.PACK_NUMBER_MAX:
		_error(place, "bad_value", "%s is not allowed; use a whole number from 1 to %d."
				% [_show(value), Balance.PACK_NUMBER_MAX])
		return 0
	return int(value)


func _one_of(value: Variant, place: String, allowed: Array[String]) -> String:
	if not value is String:
		_bad_type(place, "text")
		return ""
	if not allowed.has(value):
		_error(place, "bad_value", "%s is not allowed; use %s." % [_show(value), _any_of(allowed)])
	return value


## A list of fixed values, each at most once. Its items have no place of their own.
func _several_of(value: Variant, place: String, allowed: Array[String]) -> Array:
	var result := []
	for item: Variant in _list(value, place, "one or more of " + ", ".join(allowed)):
		if result.has(item):
			_error(place, "bad_value", "%s is given twice; use each value once." % _show(item))
		elif _one_of(item, place, allowed) in allowed:
			result.append(item)
	return result


# --- Errors ---

func _error(place: String, code: String, message: String) -> void:
	_errors.append({"file": _file, "place": place, "code": code, "message": message})


func _missing_field(place: String, field: String) -> void:
	_error(_at(place, field), "missing_field", "the required field \"%s\" is missing." % field)


func _bad_type(place: String, wanted: String) -> void:
	_error(place, "bad_type", "this must be %s." % wanted)


func _at(place: String, part: String) -> String:
	return part if place == "" else place + " > " + part


## A value as it is written in the file, cut short if it is long.
func _show(value: Variant) -> String:
	if value is float and value == floor(value) and absf(value) < 1e15:
		return str(int(value))
	if value is String and value.length() > 60:
		return JSON.stringify(value.left(60) + "...")
	return JSON.stringify(value)


func _any_of(values: Array) -> String:
	var shown := values.map(func(value: String) -> String: return JSON.stringify(value))
	var last: String = shown.pop_back()
	return "%s or %s" % [", ".join(shown), last]
