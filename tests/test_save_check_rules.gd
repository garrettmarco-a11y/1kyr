extends RefCounted
## Data that does not fit: every field of hub/specs/save-and-resume.md, 2.2 to 2.8,
## and of hub/specs/succession.md, 9.1, that a game has outside a succession, taken
## out, given another type or joined by an unknown one, and every other rule of 8.2,
## each on its own. That real data fits is in test_save_check.gd; a succession in
## progress is in test_save_check_succession.gd.

const Real := preload("res://tests/test_save_check.gd")
const Shared := preload("res://tests/test_game.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const GameScript := preload("res://scripts/sim/game.gd")

## One value of each type that a save can hold, by the name used in FIELDS.
const VALUES := {
	"text": ["", "x"], "number": [1], "bool": [true, false], "object": [{}, {"x": 1}],
	"list": [[], ["x"], [1]], "null": [null],
}

## Written from the tables of the spec, apart from those in the code: object to
## field to its types.
const FIELDS := {
	"save": {
		"phase": "text", "pack": "object", "limits": "object", "random": "object",
		"draft": "null", "wizard": "object", "game": "object", "screen": "object",
	},
	"pack": {
		"name": "text", "wraps": "bool", "prompt_limit": "number null", "prompts": "list",
		"wizard": "object", "creation": "object null", "succession": "object null",
	},
	"limits": {
		"TRAIT_NAME_MIN_LENGTH": "number", "TRAIT_NAME_MAX_LENGTH": "number",
		"MAX_ACTIVE_CONTAINERS": "number", "MAX_ENTRIES_PER_CONTAINER": "number",
		"MAX_ARCHIVE_ENTRIES": "number", "COMPLETION_UNCHECKS": "number",
		"CONTAINER_NAME_MIN_LENGTH": "number", "CONTAINER_NAME_MAX_LENGTH": "number",
		"ENTRY_TEXT_MIN_LENGTH": "number", "ENTRY_TEXT_MAX_LENGTH": "number",
		"CONCEPT_MIN_LENGTH": "number", "CONCEPT_MAX_LENGTH": "number",
		"FORWARD_DIE_SIDES": "number", "BACK_DIE_SIDES": "number",
		"MIN_LINE_SLOTS": "number",
	},
	"random": {"seed": "text", "state": "text"},
	"game": {
		"state": "text", "request": "object", "count": "number", "history": "list",
		"ending": "object", "visit": "object", "lists": "list", "step": "object",
		"asked": "bool", "completion": "object", "movement": "object", "traits": "object",
		"containers": "object", "line": "list", "succession": "object",
	},
	"visit": {
		"entry": "number", "position": "number", "closing": "bool", "entry_created": "bool",
		"project_completed": "bool", "magical_character_killed": "bool",
		"margin_ignored": "number",
	},
	"history line": {
		"turn": "number", "prompt": "number", "entry": "number", "id": "text", "kind": "text",
		"text": "text", "wizard": "number",
	},
	"wizard of the line": {"name": "text", "character_id": "text", "death": "object"},
	"death": {
		"reason": "text", "cause": "object", "prompt": "number", "entry": "number",
		"turn": "number",
	},
	"ending": {
		"reason": "text", "cause": "object", "prompt": "number", "entry": "number",
		"count": "number",
	},
	"step list": {
		"step": "object", "steps": "list", "at": "number", "picks_left": "number",
		"asked": "bool",
	},
	"completion": {"project_id": "text", "unchecks_left": "number", "then": "object"},
	"movement": {"marker": "number", "used": "list"},
	"traits": {"list": "list", "last_numbers": "object", "over": "bool"},
	"last_numbers": {
		"skill": "number", "resource": "number", "tradition": "number", "character": "number",
	},
	"skill": {
		"id": "text", "name": "text", "kind": "text", "type": "text", "checked": "bool",
		"lost": "bool",
	},
	"resource": {
		"id": "text", "name": "text", "kind": "text", "type": "text", "lost": "bool",
		"stationary": "bool",
	},
	"tradition": {
		"id": "text", "name": "text", "kind": "text", "type": "text", "checked": "bool",
		"lost": "bool", "linked_id": "text",
	},
	"character": {
		"id": "text", "name": "text", "kind": "text", "type": "text", "disposition": "text",
		"alive": "bool", "death_cause": "text", "is_heir": "bool",
		"became_wizard": "bool",
	},
	"containers": {
		"containers": "list", "entries": "list", "archive": "list", "over_reason": "text",
		"asking": "text", "step": "object", "entry_kind": "text", "entry_id": "text",
		"giving_up": "text", "saving": "text", "moved": "list", "changed_entries": "list",
		"changed_containers": "list", "completed": "list", "just_completed": "list",
		"slots": "number",
	},
	"container": {
		"id": "text", "name": "text", "kind": "text", "entries": "list", "state": "text",
	},
	"entry": {
		"id": "text", "text": "text", "kind": "text", "state": "text", "container_id": "text",
	},
	"game screen": {"roll": "object", "visit_events": "list", "last_events": "list"},
	"roll": {
		"error": "text", "forward_die": "number", "back_die": "number", "move": "number",
		"from": "number", "prompt": "number", "entry": "number", "passed": "list",
		"stopped_at_first": "bool", "went_past_last": "bool", "no_entries_left": "bool",
	},
	"creation save": {
		"phase": "text", "pack": "object", "limits": "object", "random": "object",
		"draft": "object", "wizard": "null", "game": "null", "screen": "object",
	},
	"creation screen": {"reread_entries": "bool"},
}
## Every text that must be one word of a list, as the path to it in a game.
const WORDS := [
	"phase", "game/state", "game/request/kind", "game/request/step_kind", "game/history/0/kind",
	"game/lists/0/steps/0/kind", "game/step/kind", "game/traits/list/0/kind",
	"game/traits/list/0/type", "game/containers/containers/0/kind",
	"game/containers/containers/0/state", "game/containers/entries/0/kind",
	"game/containers/entries/0/state", "game/containers/over_reason", "game/containers/asking",
	"game/containers/step/kind", "game/containers/entry_kind", "screen/roll/error",
	"screen/visit_events/0/event", "screen/last_events/0/event",
]

var _script_errors := Shared.ScriptErrors.new()

# Made once: the tests change them in place and put everything back. All data here
# has been through the bytes of a save, so that its lists are untyped, as in a file.
var _playing: Dictionary = Real.through_bytes(Real.playing().data())
var _making: Dictionary = Real.through_bytes(Real.creation_data(CreationData.full_draft()))
var _ended: Dictionary = Real.through_bytes(Real.ended_games()["unpaid_cost"].data())


# --- Fields ---


## The objects that FIELDS describes, by the same names.
func _objects() -> Dictionary:
	var game: Dictionary = _playing["game"]
	var objects := {
		"save": [_playing, _playing], "pack": [_playing, _playing["pack"]],
		"limits": [_playing, _playing["limits"]], "random": [_playing, _playing["random"]],
		"game": [_playing, game], "visit": [_playing, game["visit"]],
		"history line": [_playing, game["history"][0]],
		"ending": [_ended, _ended["game"]["ending"]],
		"wizard of the line": [_playing, game["line"][0]],
		"death": [_ended, _ended["game"]["line"][0]["death"]],
		"step list": [_playing, game["lists"][0]],
		"completion": [_playing, game["completion"]],
		"movement": [_playing, game["movement"]], "traits": [_playing, game["traits"]],
		"last_numbers": [_playing, game["traits"]["last_numbers"]],
		"containers": [_playing, game["containers"]],
		"container": [_playing, game["containers"]["containers"][0]],
		"entry": [_playing, game["containers"]["entries"][0]],
		"game screen": [_playing, _playing["screen"]],
		"roll": [_playing, _playing["screen"]["roll"]],
		"creation save": [_making, _making], "creation screen": [_making, _making["screen"]],
	}
	for item: Dictionary in game["traits"]["list"]:
		objects[item["kind"]] = [_playing, item]
	return objects


func test_every_field_of_the_tables() -> String:
	var problems := ""
	var objects := _objects()
	for what: String in FIELDS:
		var whole: Dictionary = objects[what][0]
		var object: Dictionary = objects[what][1]
		var fields: Dictionary = FIELDS[what]
		if not SaveCheck.fits(whole):
			return "%s: the data did not fit from the start" % what
		if object.size() != fields.size() or not object.has_all(fields.keys()):
			problems += "%s has the fields %s; " % [what, object.keys()]
			continue
		var before := whole.duplicate(true)
		for field: String in fields:
			var value: Variant = object[field]
			object.erase(field)
			if SaveCheck.fits(whole):
				problems += "%s without %s fits; " % [what, field]
			for type: String in VALUES:
				if fields[field].split(" ").has(type):
					continue
				for other: Variant in VALUES[type]:
					object[field] = other
					if SaveCheck.fits(whole):
						problems += "%s with %s %s fits; " % [what, field, other]
			object[field] = value
		object["unknown"] = null
		if SaveCheck.fits(whole):
			problems += "%s with an unknown field fits; " % what
		object.erase("unknown")
		if whole != before or not SaveCheck.fits(whole):
			problems += "%s: the test did not put everything back; " % what
	return problems


func test_null_where_a_table_allows_it() -> String:
	return _judge(_playing, {
		"no prompt limit": func(d: Dictionary) -> void: d["pack"]["prompt_limit"] = null,
		"no creation data": func(d: Dictionary) -> void: d["pack"]["creation"] = null,
		"an odd prompt text": func(d: Dictionary) -> void:
			d["pack"]["prompts"][0]["entries"][0] = "not looked at",
	}, true)


func test_every_fixed_word() -> String:
	var changes := {}
	for path: String in WORDS:
		changes[path] = func(d: Dictionary) -> void:
			var holder: Variant = d
			var parts := path.split("/")
			for part: String in parts.slice(0, -1):
				holder = holder[part.to_int() if holder is Array else part]
			holder[parts[-1]] = "asleep"
	return _judge(_playing, changes, false) + _judge(_ended, {
		"reason": func(d: Dictionary) -> void: d["game"]["ending"]["reason"] = "asleep",
	}, false)


# --- The other rules ---


func test_nothing_like_a_save() -> String:
	var problems := ""
	for value: Variant in [null, [], {}, "x", 1, true, {"phase": "game"}, {"phase": []}, {"x": {}}]:
		if SaveCheck.fits(value):
			problems += "%s fits; " % [value]
	return problems


func test_null_in_the_wrong_phase() -> String:
	return _judge(_playing, {
		"no wizard": func(d: Dictionary) -> void: d["wizard"] = null,
		"no game": func(d: Dictionary) -> void: d["game"] = null,
		"a draft": func(d: Dictionary) -> void: d["draft"] = _making["draft"],
		"the other phase": func(d: Dictionary) -> void: d["phase"] = "creation",
		"the other screen": func(d: Dictionary) -> void: d["screen"] = _making["screen"],
	}, false) + _judge(_making, {
		"no draft": func(d: Dictionary) -> void: d["draft"] = null,
		"a wizard": func(d: Dictionary) -> void: d["wizard"] = _playing["wizard"],
		"a game": func(d: Dictionary) -> void: d["game"] = _playing["game"],
		"the other phase": func(d: Dictionary) -> void: d["phase"] = "game",
		"the other screen": func(d: Dictionary) -> void: d["screen"] = _playing["screen"],
	}, false)


func test_the_marker_and_the_used_entries() -> String:
	var used := func(d: Dictionary) -> Array: return d["game"]["movement"]["used"]
	var fitting := _judge(_playing, {
		"every entry used": func(d: Dictionary) -> void:
			used.call(d).assign(d["pack"]["prompts"].map(
					func(prompt: Dictionary) -> int: return prompt["entries"].size())),
	}, true)
	return fitting + _judge(_playing, {
		"too few": func(d: Dictionary) -> void: used.call(d).pop_back(),
		"too many": func(d: Dictionary) -> void: used.call(d).append(0),
		"negative": func(d: Dictionary) -> void: used.call(d)[0] = -1,
		"one above": func(d: Dictionary) -> void:
			used.call(d)[1] = d["pack"]["prompts"][1]["entries"].size() + 1,
		"a text": func(d: Dictionary) -> void: used.call(d)[0] = "0",
		"marker 0": func(d: Dictionary) -> void: d["game"]["movement"]["marker"] = 0,
		"marker -1": func(d: Dictionary) -> void: d["game"]["movement"]["marker"] = -1,
		"marker 9": func(d: Dictionary) -> void: d["game"]["movement"]["marker"] = 9,
		"entry 0": func(d: Dictionary) -> void: d["game"]["visit"]["entry"] = 0,
		"entry 4": func(d: Dictionary) -> void: d["game"]["visit"]["entry"] = 4,
		"entry -1": func(d: Dictionary) -> void: d["game"]["visit"]["entry"] = -1,
		"no prompts": func(d: Dictionary) -> void: d["pack"]["prompts"] = [],
		"no prompts and none used": func(d: Dictionary) -> void:
			d["pack"]["prompts"] = []
			used.call(d).clear(),
		"a prompt that is a text": func(d: Dictionary) -> void: d["pack"]["prompts"][7] = "x",
		"a prompt without entries": func(d: Dictionary) -> void:
			d["pack"]["prompts"][7].erase("entries"),
		"a roll to no prompt": func(d: Dictionary) -> void: d["screen"]["roll"]["prompt"] = 9,
		"a roll to no entry": func(d: Dictionary) -> void: d["screen"]["roll"]["entry"] = 4,
	}, false) + _judge(_making, {
		"no prompts in creation": func(d: Dictionary) -> void: d["pack"]["prompts"] = [],
	}, false)


func test_ids() -> String:
	var parts := func(d: Dictionary) -> Dictionary: return d["game"]["containers"]
	var changes := {
		"two traits": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][1]["id"] = d["game"]["traits"]["list"][0]["id"],
		"traits of two kinds": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-1]["id"] = d["game"]["traits"]["list"][0]["id"],
		"two containers": func(d: Dictionary) -> void:
			parts.call(d)["containers"].append(parts.call(d)["containers"][0]),
		"two entries": func(d: Dictionary) -> void:
			parts.call(d)["entries"].append(parts.call(d)["entries"][0]),
		"a container and an entry": func(d: Dictionary) -> void:
			var again: Dictionary = parts.call(d)["containers"][0].duplicate()
			again["id"] = parts.call(d)["entries"][0]["id"]
			again["entries"] = []
			parts.call(d)["containers"].append(again),
		"an entry in two places": func(d: Dictionary) -> void:
			parts.call(d)["archive"].append(parts.call(d)["containers"][0]["entries"][0]),
		"an entry twice in one place": func(d: Dictionary) -> void:
			var held: Array = parts.call(d)["containers"][0]["entries"]
			held.append(held[0]),
		"unknown in entries": func(d: Dictionary) -> void:
			parts.call(d)["containers"][0]["entries"].append("nobody"),
		"unknown container_id": func(d: Dictionary) -> void:
			parts.call(d)["entries"][0]["container_id"] = "nobody",
		"a placed entry without a container": func(d: Dictionary) -> void:
			parts.call(d)["entries"][0]["container_id"] = "",
		"unknown project_id": func(d: Dictionary) -> void:
			d["game"]["completion"]["project_id"] = "nobody",
	}
	for field: String in ["entry_id", "giving_up", "saving"]:
		changes["unknown " + field] = func(d: Dictionary) -> void: parts.call(d)[field] = "nobody"
	var lists := ["archive", "moved", "changed_entries", "changed_containers", "completed",
			"just_completed"]
	for field: String in lists:
		for id: Variant in ["nobody", "", 1, null]:
			changes["%s in %s" % [id, field]] = func(d: Dictionary) -> void:
				parts.call(d)[field].append(id)
	# An id of the other kind of thing is unknown too.
	changes["a container in moved"] = func(d: Dictionary) -> void: parts.call(d)["moved"] = ["family"]
	changes["an entry given up"] = func(d: Dictionary) -> void:
		parts.call(d)["giving_up"] = parts.call(d)["entries"][0]["id"]
	return _judge(_playing, changes, false) + _judge(_playing, {
		"known ids": func(d: Dictionary) -> void:
			var entry: String = parts.call(d)["entries"][0]["id"]
			parts.call(d).merge({"entry_id": entry, "saving": entry, "giving_up": "family",
					"moved": [entry], "changed_entries": [entry], "changed_containers": ["family"],
					"completed": ["family"], "just_completed": ["family"]}, true),
		"no ids": func(d: Dictionary) -> void:
			parts.call(d).merge({"entry_id": "", "saving": "", "giving_up": ""}, true),
	}, true)


func test_what_is_open_and_what_is_over() -> String:
	var ready: Dictionary = Real.through_bytes(Real.Checked.new(Real.ritual()).data())
	var clear := func(field: String) -> Callable:
		return func(d: Dictionary) -> void: d["game"][field].clear()
	var fill := func(field: String, from: Dictionary) -> Callable:
		return func(d: Dictionary) -> void: d["game"][field] = from["game"][field].duplicate(true)
	var state := func(word: String) -> Callable:
		return func(d: Dictionary) -> void: d["game"]["state"] = word
	return _judge(_playing, {
		"answering, no request": clear.call("request"), "answering, no lists": clear.call("lists"),
		"answering, an ending": fill.call("ending", _ended),
		"answering, called ready": state.call("ready_to_roll"),
		"answering, called over": state.call("game_over"),
	}, false) + _judge(ready, {
		"ready, a request": fill.call("request", _playing),
		"ready, lists": fill.call("lists", _playing), "ready, an ending": fill.call("ending", _ended),
		"ready, called answering": state.call("answering"),
		"ready, called over": state.call("game_over"),
	}, false) + _judge(_ended, {
		"over, a request": fill.call("request", _playing), "over, lists": fill.call("lists", _playing),
		"over, no ending": clear.call("ending"), "over, called ready": state.call("ready_to_roll"),
	}, false)


func test_the_generator() -> String:
	var problems := ""
	for field: String in ["seed", "state"]:
		var set_to := func(texts: Array) -> Dictionary:
			var changes := {}
			for text: String in texts:
				changes["%s '%s'" % [field, text.c_escape()]] = func(d: Dictionary) -> void:
					d["random"][field] = text
			return changes
		problems += _judge(_playing, set_to.call(["", "1.5", "x", "9223372036854775808",
				"-9223372036854775809", "10000000000000000000", "99999999999999999999999", "-", "-0",
				"+1", "01", " 1", "1 ", "1\n", "0x1", "1e3"]), false)
		problems += _judge(_playing, set_to.call(["9223372036854775807", "-9223372036854775808",
				"0", "-1", "9007199254740993", "999999999999999999"]), true)
	return problems


func test_drafts_and_what_they_are_checked_with() -> String:
	var steps := func(d: Dictionary) -> Array: return d["pack"]["creation"]["steps"]
	return _judge(_making, {
		"an empty draft": func(d: Dictionary) -> void: d["draft"] = {},
		"an unknown question": func(d: Dictionary) -> void: d["draft"]["open"] = "nope",
		"an answer that is a text": func(d: Dictionary) -> void: d["draft"]["answers"]["name"] = "Ines",
		"a gap": func(d: Dictionary) -> void: d["draft"]["answers"].erase("skill_2"),
		"a name over the saved limit": func(d: Dictionary) -> void:
			d["limits"]["TRAIT_NAME_MAX_LENGTH"] = 5,
		"another number of Skills": func(d: Dictionary) -> void: steps.call(d)[3]["ask"][0]["count"] = 4,
		"no creation data": func(d: Dictionary) -> void: d["pack"]["creation"] = null,
		"a missing limit": func(d: Dictionary) -> void: d["limits"].erase("CONCEPT_MAX_LENGTH"),
		"creation data without steps": func(d: Dictionary) -> void: d["pack"]["creation"] = {},
		"a step that is a text": func(d: Dictionary) -> void: steps.call(d)[0] = "name",
		"an unknown step": func(d: Dictionary) -> void: steps.call(d)[0]["kind"] = "asleep",
		"a step without a text": func(d: Dictionary) -> void: steps.call(d)[0].erase("text"),
		"a step without groups": func(d: Dictionary) -> void: steps.call(d)[2].erase("ask"),
		"an unknown linked kind": func(d: Dictionary) -> void:
			steps.call(d)[5]["linked_kinds"] = ["asleep"]
			d["draft"]["answers"]["linked"]["kind"] = "asleep",
		"a huge count": func(d: Dictionary) -> void:
			steps.call(d)[3]["ask"][0]["count"] = 9007199254740991,
	}, false) + _judge(_making, {
		"a longer saved limit": func(d: Dictionary) -> void:
			d["limits"]["TRAIT_NAME_MAX_LENGTH"] = 200
			d["draft"]["answers"]["name"]["name"] = "a".repeat(200),
		"a field with no meaning": func(d: Dictionary) -> void: steps.call(d)[0]["ask"] = "nothing",
	}, true)


func test_wizards_that_no_game_can_start_from() -> String:
	return _judge(_playing, {
		"empty": func(d: Dictionary) -> void: d["wizard"] = {},
		"no Projects": func(d: Dictionary) -> void: d["wizard"].erase("projects"),
		"a Skill without a type": func(d: Dictionary) -> void: d["wizard"]["skills"][0].erase("type"),
		"an entry that is a text": func(d: Dictionary) -> void:
			d["wizard"]["projects"][0]["entries"][0] = "x",
	}, false)


func test_step_lists() -> String:
	var nested: Dictionary = Real.through_bytes(Real.games_at_requests()[2].data())
	return _judge(nested, {
		"more begun than there are": func(d: Dictionary) -> void: d["game"]["lists"][0]["at"] = 9,
		"the outermost is held": func(d: Dictionary) -> void:
			d["game"]["lists"][0]["step"] = d["game"]["lists"][1]["step"],
		"an inner one is not": func(d: Dictionary) -> void: d["game"]["lists"][1]["step"] = {},
		"held by a step that holds none": func(d: Dictionary) -> void:
			d["game"]["lists"][1]["step"] = {"kind": "check_skill"},
		"an option without steps": func(d: Dictionary) -> void:
			d["game"]["lists"][2]["step"]["options"] = [[], []],
	}, false)


# --- No crash ---


## Takes out and changes every value at any depth of the state and the screen.
## Whatever still fits must give a game that holds exactly that state. A script error
## on the way is found by the last test.
func test_whatever_fits_can_be_restored() -> String:
	var games: Array = Real.games_at_requests()
	var problems := ""
	var tried := [0, 0]  # in all, and how many of them fit
	# A completed Project, nested lists, and an ending with a cause.
	for data: Dictionary in [Real.through_bytes(games[5].data()),
			Real.through_bytes(games[2].data()), _ended]:
		var before := data.duplicate(true)
		for part: String in ["limits", "random", "wizard", "game", "screen"]:
			problems += _change_all(data, data[part], part, tried)
		if data != before:
			problems += "the test did not put everything back; "
	if tried[1] < 100 or tried[0] - tried[1] < 1000:
		problems += "tried %d, of which %d fit; " % tried
	# The same for a creation: whatever fits can be gone on with.
	for part: Array in [["draft", _making["draft"]], ["creation", _making["pack"]["creation"]]]:
		problems += _change_all(_making, part[1], part[0], tried)
	return problems


func _change_all(whole: Dictionary, holder: Variant, place: String, tried: Array) -> String:
	var problems := ""
	for key: Variant in (holder.keys() if holder is Dictionary else range(holder.size())):
		var value: Variant = holder[key]
		var here := "%s/%s" % [place, key]
		if value is Dictionary or value is Array:
			problems += _change_all(whole, value, here, tried)
		for other: Variant in ["", "x", -1, 0, 99, true, {}, [], null]:
			holder[key] = other
			problems += _try_out(whole, "%s = %s" % [here, other], tried)
		if holder is Dictionary:
			holder.erase(key)
			problems += _try_out(whole, here + " taken out", tried)
		holder[key] = value
	return problems


func _try_out(data: Dictionary, what: String, tried: Array) -> String:
	tried[0] += 1
	if not SaveCheck.fits(data):
		return ""
	tried[1] += 1
	if data["phase"] == "creation":
		var made: Dictionary = Creation.from_draft(data["pack"]["creation"], data["limits"], data["draft"])
		if made["error"] != "" or made["creation"].draft() != data["draft"]:
			return "%s is not restored; " % what
		made["creation"].current_question()
		made["creation"].begin()
		return ""
	var restored = GameScript.from_data(data["pack"], RandomNumberGenerator.new(), data["wizard"],
			data["limits"], data["game"])
	restored.summary()
	restored.can_die_of_age()
	return "" if restored.to_data() == data["game"] else "%s is not restored; " % what


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()


# --- Helpers ---


## Makes each change on its own to a copy, and says which was judged wrongly or
## changed by the check.
func _judge(good: Dictionary, changes: Dictionary, fitting: bool) -> String:
	var problems := "" if SaveCheck.fits(good) else "the data did not fit from the start; "
	for what: String in changes:
		var data := good.duplicate(true)
		changes[what].call(data)
		var before := data.duplicate(true)
		if data == good:
			problems += "%s changes nothing; " % what
		if SaveCheck.fits(data) != fitting:
			problems += "%s: %s; " % [what, "does not fit" if fitting else "fits"]
		if data != before:
			problems += "%s: the check changed the data; " % what
	return problems
