extends RefCounted
## Saves in the middle of a succession: the forms and fixed words of section 9.1 of
## hub/specs/succession.md, every item of 9.3, and case 95 of section 13. No game can
## make such data yet, so it is written by hand here. What a game outside a succession
## has is in test_save_check_rules.gd, which this file borrows from.

const Files := preload("res://tests/test_save_files.gd")
const Real := preload("res://tests/test_save_check.gd")
const Rules := preload("res://tests/test_save_check_rules.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Shared := preload("res://tests/test_game.gd")
const GameScript := preload("res://scripts/sim/game.gd")

## The Ritual numbers of section 4.2, with made-up texts.
const ASKED_FOR := {
	"text": "Somebody takes over.",
	"skills": {"text": "", "ask": [{"count": 2}, {"count": 1, "type": "magical"}]},
	"encounters": [{"text": "About the one before."}, {"text": "About somebody else."}],
	"experiment": {"text": ""},
}

## A whole save, written from section 9.1 and from sections 2.2 to 2.8 of
## save-and-resume.md. The first wizard could not check a Skill in the second entry of
## prompt 1. Wren has named three Skills, and placed one of two Encounters. The second
## is written and waits for its place.
const WHOLE := {
	"phase": "game",
	"pack": {
		"name": "By Hand", "wraps": true, "prompt_limit": null,
		"prompts": [{"number": 1, "entries": [
			{"text": "One.", "steps": []},
			{"text": "Two.", "steps": [{"kind": "check_skill"}, {"kind": "gain_resource"}]},
		]}],
		"wizard": {
			"concept": "a clockmaker",
			"characters": [
				{"id": "bo", "name": "Bo", "description": "", "type": "mundane", "disposition": "friendly", "is_heir": false},
				{"id": "wren", "name": "Wren", "description": "", "type": "magical", "disposition": "friendly", "is_heir": true},
			],
			"skills": [{"id": "wind", "name": "Wind a Clock", "type": "mundane"}],
			"resources": [], "traditions": [],
			"relationships": [{"id": "shop", "name": "The Shop", "entries": [{"id": "shop_1", "text": "Bo sweeps up."}]}],
			"projects": [{"id": "hour", "name": "A Thirteenth Hour", "entries": [{"id": "hour_1", "text": "It ticks."}]}],
		},
		"creation": null,
		"succession": ASKED_FOR,
	},
	"limits": {
		"TRAIT_NAME_MIN_LENGTH": 1, "TRAIT_NAME_MAX_LENGTH": 80, "MAX_ACTIVE_CONTAINERS": 5,
		"MIN_LINE_SLOTS": 2, "MAX_ENTRIES_PER_CONTAINER": 3, "MAX_ARCHIVE_ENTRIES": 4,
		"COMPLETION_UNCHECKS": 1, "CONTAINER_NAME_MIN_LENGTH": 1, "CONTAINER_NAME_MAX_LENGTH": 80,
		"ENTRY_TEXT_MIN_LENGTH": 1, "ENTRY_TEXT_MAX_LENGTH": 500, "CONCEPT_MIN_LENGTH": 1,
		"CONCEPT_MAX_LENGTH": 1500, "FORWARD_DIE_SIDES": 10, "BACK_DIE_SIDES": 6,
	},
	"random": {"seed": "1", "state": "-5114255963836862429"},
	"draft": null,
	"wizard": {
		"concept": "a clockmaker",
		"characters": [
			{"id": "bo", "name": "Bo", "description": "", "type": "mundane", "disposition": "friendly", "is_heir": false},
			{"id": "wren", "name": "Wren", "description": "", "type": "magical", "disposition": "friendly", "is_heir": true},
		],
		"skills": [{"id": "wind", "name": "Wind a Clock", "type": "mundane"}],
		"resources": [], "traditions": [],
		"relationships": [{"id": "shop", "name": "The Shop", "entries": [{"id": "shop_1", "text": "Bo sweeps up."}]}],
		"projects": [{"id": "hour", "name": "A Thirteenth Hour", "entries": [{"id": "hour_1", "text": "It ticks."}]}],
	},
	"game": {
		"state": "answering",
		"request": {
			"kind": "place_entry", "step_kind": "succession", "step": 1, "succession_step": 3,
			"number": 2, "total": 2, "options": ["relationship_1", "new"], "entry_id": "encounter_2",
		},
		"count": 1,
		"history": [
			{"turn": 1, "prompt": 1, "entry": 1, "id": "experiment_1", "kind": "experiment", "text": "I add a cog.", "wizard": 1},
			{"turn": 2, "prompt": 1, "entry": 2, "id": "encounter_1", "kind": "encounter", "text": "I keep her keys.", "wizard": 2},
			{"turn": 2, "prompt": 1, "entry": 2, "id": "encounter_2", "kind": "encounter", "text": "Bo asks the time.", "wizard": 2},
		],
		"line": [
			{"name": "", "character_id": "", "death": {
				"reason": "unpaid_cost",
				"cause": {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {}},
				"prompt": 1, "entry": 2, "turn": 2,
			}},
			{"name": "Wren", "character_id": "wren", "death": {}},
		],
		"succession": {
			"stage": "encounters", "number": 2, "traditions_held": 0, "margin_at_death": -1,
			"goes_on": false, "project_completed": false,
		},
		"ending": {},
		"visit": {
			"entry": 2, "position": 1, "closing": false, "entry_created": true,
			"project_completed": false, "magical_character_killed": false, "margin_ignored": 0,
		},
		"lists": [{
			"step": {}, "steps": [{"kind": "check_skill"}, {"kind": "gain_resource"}], "at": 1,
			"picks_left": 0, "asked": true,
		}],
		"step": {"kind": "check_skill"},
		"asked": true,
		"completion": {"project_id": "", "unchecks_left": 0, "then": {}},
		"movement": {"marker": 1, "used": [2]},
		"traits": {
			"list": [
				{"id": "wind", "name": "Wind a Clock", "kind": "skill", "type": "mundane", "checked": true, "lost": true},
				{"id": "skill_1", "name": "Hum", "kind": "skill", "type": "mundane", "checked": false, "lost": false},
				{"id": "skill_2", "name": "Haggle", "kind": "skill", "type": "mundane", "checked": false, "lost": false},
				{"id": "skill_3", "name": "Stop a Clock", "kind": "skill", "type": "magical", "checked": false, "lost": false},
				{"id": "bo", "name": "Bo", "kind": "character", "type": "mundane", "disposition": "friendly", "alive": true, "death_cause": "", "is_heir": false, "became_wizard": false},
				{"id": "wren", "name": "Wren", "kind": "character", "type": "magical", "disposition": "friendly", "alive": true, "death_cause": "", "is_heir": false, "became_wizard": true},
			],
			"last_numbers": {"skill": 3, "resource": 0, "tradition": 0, "character": 0},
			"over": false,
		},
		"containers": {
			"containers": [
				{"id": "shop", "name": "The Shop", "kind": "relationship", "entries": [], "state": "lost"},
				{"id": "hour", "name": "A Thirteenth Hour", "kind": "project", "entries": ["hour_1", "experiment_1"], "state": "active"},
				{"id": "relationship_1", "name": "The Keys", "kind": "relationship", "entries": ["encounter_1"], "state": "active"},
			],
			"entries": [
				{"id": "shop_1", "text": "Bo sweeps up.", "kind": "encounter", "state": "lost", "container_id": "shop"},
				{"id": "hour_1", "text": "It ticks.", "kind": "experiment", "state": "active", "container_id": "hour"},
				{"id": "experiment_1", "text": "I add a cog.", "kind": "experiment", "state": "active", "container_id": "hour"},
				{"id": "encounter_1", "text": "I keep her keys.", "kind": "encounter", "state": "active", "container_id": "relationship_1"},
				{"id": "encounter_2", "text": "Bo asks the time.", "kind": "encounter", "state": "pending", "container_id": ""},
			],
			"archive": [], "slots": 5, "over_reason": "", "asking": "place_entry",
			"step": {"kind": "create_entry", "entry_kind": "encounter"}, "entry_kind": "encounter",
			"entry_id": "encounter_2", "giving_up": "", "saving": "", "moved": [],
			"changed_entries": ["encounter_2"], "changed_containers": [], "completed": [],
			"just_completed": [],
		},
	},
	"screen": {
		"roll": {
			"error": "", "forward_die": 1, "back_die": 1, "move": 0, "from": 1, "prompt": 1,
			"entry": 2, "passed": [], "stopped_at_first": false, "went_past_last": false,
			"no_entries_left": false,
		},
		"visit_events": [
			{"event": "wizard", "number": 1, "change": "died"},
			{"event": "step", "step": 1, "step_kind": "check_skill", "result": "died", "inner": false,
				"declined": false, "asked": false, "written": {"kind": "check_skill"}},
			{"event": "wizard", "number": 2, "change": "took_over"},
			{"event": "container", "id": "shop", "change": "lost"},
			{"event": "entry", "id": "shop_1", "change": "lost"},
		],
		"last_events": [],
	},
}

## Each stage of 9.1: the step it is, and the requests that may be open in it.
const STAGES := {
	"skills": [2, ["create_trait"]],
	"encounters": [3, ["write_entry", "place_entry"]],
	"keep_project": [4, ["keep_project"]],
	"experiment": [4, ["write_entry", "place_entry", "uncheck_after_completion"]],
	"fit_before_price": [4, ["give_up_container", "save_entry", "drop_archived"]],
	"price": [5, ["choose_trait"]],
	"fit_after_price": [5, ["give_up_container", "save_entry", "drop_archived"]],
}
## What each request of a succession carries besides the fields that all have (5.1).
const REQUESTS := {
	"create_trait": {"options": [], "trait_kind": "skill", "type": ""},
	"write_entry": {"options": [], "entry_kind": "encounter"},
	"place_entry": {"options": ["relationship_1", "new"], "entry_id": "encounter_2"},
	"keep_project": {"options": ["hour"]},
	"uncheck_after_completion": {"options": ["skill_3", "none"], "project_id": "hour"},
	"give_up_container": {
		"options": [{"id": "hour", "ends_game": false}], "no_room": false, "too_many": 1,
	},
	"save_entry": {"options": ["hour_1", "experiment_1", "none"], "container_id": "hour"},
	"drop_archived": {"options": ["shop_1", "none"], "entry_id": "hour_1"},
	"choose_trait": {"options": [{"id": "skill_3", "action": "lose"}]},
}

var _script_errors := Shared.ScriptErrors.new()
var _playing: Dictionary = Real.playing().data()


func _whole() -> Dictionary:
	return WHOLE.duplicate(true)


## The same save at another question. number is that of the Skill or Encounter.
func _at(stage: String, kind: String, number: int = 1) -> Dictionary:
	var data := _whole()
	var totals := {"skills": 3, "encounters": 2}
	data["game"]["succession"].merge({"stage": stage, "number": number}, true)
	data["game"]["request"] = {
		"kind": kind, "step_kind": "succession", "step": 1, "succession_step": STAGES[stage][0],
		"number": number, "total": totals.get(stage, 1),
	}.merged(REQUESTS[kind].duplicate(true))
	return data


func _result(data: Dictionary) -> String:
	return SaveFilesFormat.check_bytes(Files.with_header(JSON.stringify(data)), SaveCheck.fits)["result"]


## Makes each change on its own to a copy, and reads it from a right header.
func _judge(c: Files.Check, good: Dictionary, changes: Dictionary, result: String) -> void:
	c.same("unchanged", _result(good), "ready")
	for what: String in changes:
		var data := good.duplicate(true)
		changes[what].call(data)
		c.same(what + " changes something", data != good, true)
		c.same(what, _result(data), result)


# --- What fits ---


func test_a_whole_save_in_the_middle_of_a_succession_fits() -> String:
	var c := Files.Check.new()
	c.same("read", SaveFilesFormat.check_bytes(Files.with_header(JSON.stringify(WHOLE)), SaveCheck.fits),
			{"result": "ready", "data": WHOLE})
	var disk := Reload.Disk.new()
	var back := disk.reload(_whole())
	c.same("reloaded", back["problem"], "")
	c.same("the state of the game", back["game"].to_data(), WHOLE["game"])
	c.same("the line", back["game"].line(), WHOLE["game"]["line"])
	c.same("the request", back["game"].request(), WHOLE["game"]["request"])
	c.same("who can die of age", back["game"]._traits.can_die_of_age(), ["bo"])
	c.same("saved again", disk.same_bytes(SavedGame.of_game(
			back["pack"], back["game"], back["generator"], back["screen"])), true)
	return c.text()


func test_every_stage_with_each_of_its_requests_fits() -> String:
	var c := Files.Check.new()
	var tried := {}
	for stage: String in STAGES:
		for kind: String in STAGES[stage][1]:
			tried[kind] = true
			var numbers: Array = {"skills": [1, 2, 3], "encounters": [1, 2]}.get(stage, [1])
			for number: int in numbers:
				c.same("%s, %s %d" % [stage, kind, number], _result(_at(stage, kind, number)), "ready")
	c.same("kinds", tried.size(), REQUESTS.size())
	return c.text()


func test_other_successions_that_fit() -> String:
	var c := Files.Check.new()
	_judge(c, _whole(), {
		"you die": func(d: Dictionary) -> void:
			var game: Dictionary = d["game"]
			var steps: Array = [{"kind": "die"}, {"kind": "gain_resource"}]
			d["pack"]["prompts"][0]["entries"][1]["steps"] = steps
			game["lists"][0]["steps"] = steps
			game["step"] = {"kind": "die"}
			game["succession"]["goes_on"] = true
			game["line"][0]["death"].merge({"reason": "prompt_death", "cause": {}}, true)
			d["screen"]["visit_events"].remove_at(1),
		"die inside a choice": func(d: Dictionary) -> void:
			d["game"]["lists"][0]["steps"] = [
				{"kind": "choice", "pick": 1, "options": [[{"kind": "die"}], [{"kind": "gain_skill"}]]},
				{"kind": "optional", "steps": [{"kind": "die"}]}],
		"more ignored, and below 0": func(d: Dictionary) -> void:
			d["game"]["visit"]["margin_ignored"] = -4,
		"a slot was lost": func(d: Dictionary) -> void:
			d["game"]["containers"]["slots"] = 4
			d["screen"]["last_events"] = [{"event": "slots", "slots": 4}],
		"the question in the containers": func(d: Dictionary) -> void:
			d["game"]["containers"]["asking"] = "keep_project",
		"three wizards": func(d: Dictionary) -> void:
			var again: Dictionary = d["game"]["traits"]["list"][-1].duplicate()
			again.merge({"id": "character_1", "name": "Orla"}, true)
			d["game"]["traits"]["list"].append(again)
			d["game"]["line"][1]["death"] = {
				"reason": "prompt_death", "cause": {}, "prompt": 1, "entry": 2, "turn": 2,
			}
			d["game"]["line"].append({"name": "Orla", "character_id": "character_1", "death": {}})
			d["game"]["history"][2]["wizard"] = 3,
	}, "ready")
	# Outside a succession: between two prompts, after one.
	_judge(c, _after(), {
		"no longer in the pack": func(d: Dictionary) -> void: d["pack"]["succession"] = null,
	}, "ready")
	return c.text()


## The save once the succession is over.
func _after() -> Dictionary:
	var data := _whole()
	data["game"].merge({"state": "ready_to_roll", "request": {}, "lists": [], "succession": {},
			"count": 2}, true)
	data["game"]["containers"]["asking"] = ""
	return data


func test_the_new_endings_fit() -> String:
	var c := Files.Check.new()
	var over := _after()
	over["game"].merge({"state": "game_over", "count": 1}, true)
	over["game"]["ending"] = {
		"reason": "no_slot_to_lose", "cause": {}, "prompt": 1, "entry": 2, "count": 1,
	}
	_judge(c, over, {
		"prompt_death": func(d: Dictionary) -> void:
			d["game"]["ending"]["reason"] = "prompt_death"
			d["game"]["line"][1]["death"] = {
				"reason": "prompt_death", "cause": {}, "prompt": 1, "entry": 2, "turn": 2},
	}, "ready")
	_judge(c, over, {
		"another reason": func(d: Dictionary) -> void: d["game"]["ending"]["reason"] = "asleep",
		"a succession": func(d: Dictionary) -> void:
			d["game"]["succession"] = WHOLE["game"]["succession"].duplicate(),
	}, "damaged")
	return c.text()


# --- Case 95 ---


func test_case_95_outside_a_succession() -> String:
	var c := Files.Check.new()
	var filled := func(d: Dictionary) -> void:
		d["game"]["succession"] = WHOLE["game"]["succession"].duplicate()
	# A game that was really played, in the middle of a prompt.
	_judge(c, _playing, {
		"line []": func(d: Dictionary) -> void: d["game"]["line"] = [],
		"wizard 2 of 1": func(d: Dictionary) -> void: d["game"]["history"][0]["wizard"] = 2,
		"wizard 0": func(d: Dictionary) -> void: d["game"]["history"][0]["wizard"] = 0,
		"a succession without its request": filled,
		"a request of a succession": func(d: Dictionary) -> void:
			d["game"]["request"]["step_kind"] = "succession",
		"slots left out": func(d: Dictionary) -> void: d["game"]["containers"].erase("slots"),
		"no slots": func(d: Dictionary) -> void: d["game"]["containers"]["slots"] = 0,
		"a Character who became the wizard and is not in the line": func(d: Dictionary) -> void:
			for item: Dictionary in d["game"]["traits"]["list"]:
				if item["id"] == "wren":
					item["became_wizard"] = true,
		"the first wizard was a Character": func(d: Dictionary) -> void:
			d["game"]["line"][0]["character_id"] = "wren",
		"a second wizard who was none": func(d: Dictionary) -> void:
			d["game"]["line"][0]["death"] = WHOLE["game"]["line"][0]["death"].duplicate(true)
			d["game"]["line"].append({"name": "Wren", "character_id": "wren", "death": {}}),
		"a field that only a succession has": func(d: Dictionary) -> void:
			d["game"]["request"]["number"] = 1,
	}, "damaged")
	var ready: Dictionary = Real.Checked.new(Real.ritual()).data()
	_judge(c, ready, {"filled in ready_to_roll": filled}, "damaged")
	_judge(c, _after(), {"filled in ready_to_roll after a succession": filled}, "damaged")
	return c.text()


func test_case_95_in_a_succession() -> String:
	var c := Files.Check.new()
	_judge(c, _whole(), {
		"line []": func(d: Dictionary) -> void: d["game"]["line"] = [],
		"wizard 3 of 2": func(d: Dictionary) -> void: d["game"]["history"][2]["wizard"] = 3,
		"the first wizard's death {}": func(d: Dictionary) -> void: d["game"]["line"][0]["death"] = {},
		"succession {}": func(d: Dictionary) -> void: d["game"]["succession"] = {},
		"asleep": func(d: Dictionary) -> void: d["game"]["succession"]["stage"] = "asleep",
		"slots left out": func(d: Dictionary) -> void: d["game"]["containers"].erase("slots"),
		"Wren's became_wizard false": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-1]["became_wizard"] = false,
	}, "damaged")
	_judge(c, _at("skills", "create_trait", 3), {
		"number 4 of 3": func(d: Dictionary) -> void:
			d["game"]["succession"]["number"] = 4
			d["game"]["request"]["number"] = 4,
	}, "damaged")
	return c.text()


# --- The items of 9.3, one after the other ---


func test_9_3_the_line() -> String:
	var c := Files.Check.new()
	_judge(c, _whole(), {
		"the first was a Character": func(d: Dictionary) -> void:
			d["game"]["line"][0]["character_id"] = "bo",
		"a later one has no character_id": func(d: Dictionary) -> void:
			d["game"]["line"][1]["character_id"] = "",
		"a later one is unknown": func(d: Dictionary) -> void:
			d["game"]["line"][1]["character_id"] = "nobody",
		"a later one is a Character who did not become the wizard": func(d: Dictionary) -> void:
			d["game"]["line"][1]["character_id"] = "bo",
		"a later one is a Skill": func(d: Dictionary) -> void:
			d["game"]["line"][1]["character_id"] = "skill_1",
		"one is there twice": func(d: Dictionary) -> void:
			d["game"]["line"][1]["death"] = d["game"]["line"][0]["death"].duplicate(true)
			d["game"]["line"].append({"name": "Wren", "character_id": "wren", "death": {}}),
		"one is there twice, and there are enough Characters": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-2]["became_wizard"] = true
			d["game"]["line"][1]["death"] = d["game"]["line"][0]["death"].duplicate(true)
			d["game"]["line"].append({"name": "Wren", "character_id": "wren", "death": {}}),
		"more such Characters than wizards": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-2]["became_wizard"] = true,
		"the one in the middle did not die": func(d: Dictionary) -> void:
			d["game"]["traits"]["list"][-2]["became_wizard"] = true
			d["game"]["line"].append({"name": "Bo", "character_id": "bo", "death": {}}),
	}, "damaged")
	return c.text()


func test_9_3_when_there_is_a_succession() -> String:
	var c := Files.Check.new()
	_judge(c, _whole(), {
		"no succession data": func(d: Dictionary) -> void: d["pack"]["succession"] = null,
		"only one wizard": func(d: Dictionary) -> void:
			d["game"]["line"].remove_at(0)
			d["game"]["line"][0]["character_id"] = ""
			d["game"]["traits"]["list"][-1]["became_wizard"] = false
			for line: Dictionary in d["game"]["history"]:
				line["wizard"] = 1,
		"no request": func(d: Dictionary) -> void: d["game"]["request"] = {},
		"the request of a prompt": func(d: Dictionary) -> void:
			for field: String in ["succession_step", "number", "total"]:
				d["game"]["request"].erase(field)
			d["game"]["request"]["step_kind"] = "create_entry",
	}, "damaged")
	return c.text()


func test_9_3_the_stage_and_the_request() -> String:
	var c := Files.Check.new()
	for stage: String in STAGES:
		for kind: String in REQUESTS:
			if not STAGES[stage][1].has(kind):
				c.same("%s in %s" % [kind, stage], _result(_at(stage, kind)), "damaged")
		for kind: String in STAGES[stage][1]:
			var changes := {
				"another step": func(d: Dictionary) -> void:
					d["game"]["request"]["succession_step"] = 7 - STAGES[stage][0],
				"a number above the total": func(d: Dictionary) -> void:
					d["game"]["succession"]["number"] = 4
					d["game"]["request"]["number"] = 4,
				"another number in the request": func(d: Dictionary) -> void:
					d["game"]["request"]["number"] = 2,
				"another total": func(d: Dictionary) -> void: d["game"]["request"]["total"] = 9,
				"number 0": func(d: Dictionary) -> void: d["game"]["succession"]["number"] = 0,
			}
			for field: String in ["succession_step", "number", "total"]:
				changes["without " + field] = func(d: Dictionary) -> void:
					d["game"]["request"].erase(field)
			if kind == "give_up_container":
				changes["without too_many"] = func(d: Dictionary) -> void:
					d["game"]["request"].erase("too_many")
			else:
				changes["with too_many"] = func(d: Dictionary) -> void:
					d["game"]["request"]["too_many"] = 1
			_judge(c, _at(stage, kind), changes, "damaged")
	# A request that no succession has.
	_judge(c, _whole(), {
		"pay_cost": func(d: Dictionary) -> void:
			d["game"]["request"] = {"kind": "pay_cost", "step_kind": "succession", "step": 1,
					"options": []},
	}, "damaged")
	return c.text()


func test_9_3_the_succession_data_of_the_pack() -> String:
	var c := Files.Check.new()
	var changes := {}
	for value: Variant in [{}, [], "x", 1, true]:
		changes["succession %s" % [value]] = func(d: Dictionary) -> void:
			d["pack"]["succession"] = value
	for field: String in ASKED_FOR:
		changes["without " + field] = func(d: Dictionary) -> void: d["pack"]["succession"].erase(field)
		changes["null for " + field] = func(d: Dictionary) -> void: d["pack"]["succession"][field] = null
	var data := func(d: Dictionary) -> Dictionary: return d["pack"]["succession"]
	changes.merge({
		"an unknown field": func(d: Dictionary) -> void: data.call(d)["more"] = 1,
		"Skills without a text": func(d: Dictionary) -> void: data.call(d)["skills"].erase("text"),
		"Skills without groups": func(d: Dictionary) -> void: data.call(d)["skills"].erase("ask"),
		"no groups": func(d: Dictionary) -> void: data.call(d)["skills"]["ask"] = [],
		"a group without a count": func(d: Dictionary) -> void:
			data.call(d)["skills"]["ask"][0].erase("count"),
		"a count of 0": func(d: Dictionary) -> void: data.call(d)["skills"]["ask"][0]["count"] = 0,
		"an unknown type": func(d: Dictionary) -> void:
			data.call(d)["skills"]["ask"][1]["type"] = "asleep",
		"a group with an Heir": func(d: Dictionary) -> void:
			data.call(d)["skills"]["ask"][1]["is_heir"] = true,
		"no Encounters": func(d: Dictionary) -> void: data.call(d)["encounters"] = [],
		"an Encounter without a text": func(d: Dictionary) -> void:
			data.call(d)["encounters"][0].erase("text"),
		"an Encounter with an empty text": func(d: Dictionary) -> void:
			data.call(d)["encounters"][0]["text"] = " \n",
		"an Experiment without a text": func(d: Dictionary) -> void:
			data.call(d)["experiment"].erase("text"),
	})
	_judge(c, _whole(), changes, "damaged")
	# In creation too, and in a game in which nobody has died.
	var making := Real.creation_data(Real.CreationData.full_draft())
	for good: Dictionary in [making, _playing]:
		_judge(c, good, {
			"succession data": func(d: Dictionary) -> void:
				d["pack"]["succession"] = ASKED_FOR.duplicate(true)}, "ready")
		_judge(c, good, {
			"wrong succession data": func(d: Dictionary) -> void: d["pack"]["succession"] = {}}, "damaged")
	return c.text()


# --- Forms and fixed words of 9.1 ---


func test_every_new_field_and_word() -> String:
	var c := Files.Check.new()
	var changes := {}
	# By path: every field of the new objects, and values that it cannot have.
	var wrong := {
		"game/succession": {
			"stage": ["", "asleep", 1], "number": ["1", -1], "traditions_held": [-1, "0", null],
			"margin_at_death": ["0", null, true], "goes_on": [0, null], "project_completed": [0, "x"],
		},
		"game/line/0": {"name": [null, 1], "character_id": [null, 1], "death": [null, [], "x"]},
		"game/line/0/death": {
			"reason": ["asleep", "prompt_limit", 1], "cause": [{}, null, {"reason": "asleep"}],
			"prompt": ["1", -1], "entry": [null, -1], "turn": ["2", -1],
		},
		"game/history/0": {"wizard": ["1", 0, null]},
		"game/visit": {"margin_ignored": ["0", null, true]},
		"game/containers": {"slots": ["5", 0, -1, null]},
		"game/traits/list/5": {"became_wizard": [1, "true", null]},
		"limits": {"MIN_LINE_SLOTS": ["2", null]},
		"screen/visit_events/0": {"number": [0, "1"], "change": ["asleep", "given_up", null]},
		"screen/visit_events/1": {"result": ["asleep"], "step_kind": ["succession"]},
		"screen/visit_events/3": {"change": ["took_over"]},
	}
	for path: String in wrong:
		var holder := func(d: Dictionary) -> Dictionary:
			var found: Variant = d
			for part: String in path.split("/"):
				found = found[part.to_int() if found is Array else part]
			return found
		for field: String in wrong[path]:
			changes["%s/%s left out" % [path, field]] = func(d: Dictionary) -> void:
				holder.call(d).erase(field)
			for value: Variant in wrong[path][field]:
				changes["%s/%s = %s" % [path, field, value]] = func(d: Dictionary) -> void:
					holder.call(d)[field] = value
		if path != "limits":
			changes[path + " with an unknown field"] = func(d: Dictionary) -> void:
				holder.call(d)["unknown"] = 1
	changes.merge({
		"die with a field": func(d: Dictionary) -> void:
			d["game"]["step"] = {"kind": "die", "type": "magical"},
		"a cause for a prompt_death": func(d: Dictionary) -> void:
			d["game"]["line"][0]["death"]["reason"] = "prompt_death",
		"slots without a number": func(d: Dictionary) -> void:
			d["screen"]["last_events"] = [{"event": "slots"}],
		"0 slots": func(d: Dictionary) -> void:
			d["screen"]["last_events"] = [{"event": "slots", "slots": 0}],
	})
	_judge(c, _whole(), changes, "damaged")
	return c.text()


## The event of play-screen.md, section 21.
func test_the_event_succession_over() -> String:
	var c := Files.Check.new()
	var over := {"event": "succession_over", "price": "slot", "steps_left": false}
	for list: String in ["visit_events", "last_events"]:
		var with := func(event: Dictionary) -> Callable:
			return func(d: Dictionary) -> void: d["screen"][list].append(event)
		var good := {}
		for price: String in ["tradition", "slot", "none"]:
			for left: bool in [true, false]:
				good["%s, %s, %s" % [list, price, left]] = with.call(
						over.merged({"price": price, "steps_left": left}, true))
		_judge(c, _after(), good, "ready")
		var bad := {}
		for wrong: Array in [["price", "asleep"], ["price", ""], ["price", null], ["price", 1],
				["steps_left", 0], ["steps_left", "true"], ["steps_left", null], ["slots", 4]]:
			bad["%s, %s" % [list, wrong]] = with.call(over.merged({wrong[0]: wrong[1]}, true))
		for field: String in over:
			var less := over.duplicate()
			less.erase(field)
			bad["%s without %s" % [list, field]] = with.call(less)
		_judge(c, _after(), bad, "damaged")
	return c.text()


## The same as in test_save_check_rules.gd: whatever still fits, after any one value was
## changed, gives a game that holds exactly that state, and nothing stops at an error.
func test_whatever_fits_can_be_restored() -> String:
	var rules := Rules.new()
	var data: Dictionary = Real.through_bytes(_whole())
	var tried := [0, 0]
	var problems := rules._change_all(data, data["game"], "game", tried) \
			+ rules._change_all(data, data["pack"]["succession"], "succession", tried)
	if data != WHOLE:
		problems += "the test did not put everything back; "
	if tried[1] < 50 or tried[0] - tried[1] < 500:
		problems += "tried %d, of which %d fit; " % tried
	return problems + rules._script_errors.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
