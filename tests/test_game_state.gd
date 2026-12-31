extends RefCounted
## Handing out the whole state of a game and going on from it. Case numbers are
## those of hub/specs/save-and-resume.md, section 12.
##
## No file is written here. To "reload" is to take the state, turn it into JSON
## text and back with every number made an int again, drop the game, and make it
## again with a new generator that is given the old seed and then the old state.

const Shared := preload("res://tests/test_game.gd")
const GameScript := preload("res://scripts/sim/game.gd")
const RITUAL := "res://assets/packs/ritual"
const SPEC := "res://hub/specs/save-and-resume.md"
const SUCCESSION_SPEC := "res://hub/specs/succession.md"

const WRITE := {"kind": "create_entry"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const LOSE_EXPERIMENT := {"kind": "lose_entry", "entry_kind": "experiment"}
const LOSE_ENCOUNTER := {"kind": "lose_entry", "entry_kind": "encounter"}
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}
const MOVE_ARCHIVED := {"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}
const MOVE_TWO := {
	"kind": "move_entry", "entry_kind": "experiment", "from": ["active"], "up_to": 2,
}
const REGAIN := {"kind": "regain_entry", "entry_kind": "experiment"}
const CHECK := {"kind": "check_skill"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const GAIN_SKILL := {"kind": "gain_skill"}
const GAIN_RESOURCE := {"kind": "gain_resource"}
const GAIN_TRADITION := {"kind": "gain_tradition"}
const KILL := {"kind": "kill_character"}
const KILL_HOSTILE := {"kind": "kill_character", "disposition": "hostile"}

const TEXT := "Ellis waits by my tram stop; the flower is \"already\" wet."
const HUM := {"name": "Hum", "type": "magical"}
## The first word of a type in the tables of the spec.
const TYPE_WORDS := {
	"text": TYPE_STRING, "whole": TYPE_INT, "true": TYPE_BOOL, "object": TYPE_DICTIONARY,
	"list": TYPE_ARRAY, "lists": TYPE_ARRAY,
}

var _script_errors := Shared.ScriptErrors.new()


## A Play whose game can be dropped and made again. It keeps what a save keeps
## beside the state: the pack, the wizard and the limits.
class Saved extends "res://tests/test_game.gd".Play:
	var pack: Dictionary
	var wizard: Dictionary
	var limits: Dictionary

	func _init(with_pack: Dictionary, with_seed: int = 1, with_wizard: Dictionary = {},
			lines: Array = [], with_limits: Dictionary = {}) -> void:
		super(with_pack, with_seed)
		g = GameScript.new(with_pack, rng, with_wizard, lines, with_limits)
		pack = through_json(with_pack)
		wizard = through_json(g.wizard())
		limits = through_json(g.limits())

	## All that must be equal before and after a reload.
	func look() -> Dictionary:
		var all := everything()
		all["seed"] = rng.seed
		all["data"] = g.to_data()
		return all

	## Drops the game, makes it again and checks that all is equal.
	func reload() -> void:
		var before := look()
		var data: Dictionary = g.to_data()
		eq("what is not plain in the state", not_plain(data), "")
		data = through_json(data)
		var old_seed := rng.seed
		var old_state := rng.state
		g = null
		rng = RandomNumberGenerator.new()
		rng.seed = 987654321
		rng.randi()
		var untouched := rng.state
		g = GameScript.from_data(pack, rng, wizard, limits, data)
		eq("generator while restoring", rng.state, untouched)
		rng.seed = old_seed
		rng.state = old_state
		var after := look()
		eq("what is not plain after a reload", not_plain(after), "")
		for part: String in before:
			eq("%s after a reload" % part, after[part], before[part])

	static func through_json(data: Dictionary) -> Dictionary:
		return whole_numbers(JSON.parse_string(JSON.stringify(data)))

	static func whole_numbers(value: Variant) -> Variant:
		if value is float:
			return int(value)
		if value is Array:
			return value.map(whole_numbers)
		if value is Dictionary:
			var made := {}
			for key: Variant in value:
				made[key] = whole_numbers(value[key])
			return made
		return value

	## Walks through a value at any depth. "" if it holds only dictionaries with
	## text as keys, lists, text, ints, true, false and null.
	static func not_plain(value: Variant, place: String = "") -> String:
		match typeof(value):
			TYPE_NIL, TYPE_BOOL, TYPE_INT, TYPE_STRING:
				return ""
			TYPE_ARRAY:
				for i: int in value.size():
					var found := not_plain(value[i], "%s[%d]" % [place, i])
					if found != "":
						return found
				return ""
			TYPE_DICTIONARY:
				for key: Variant in value:
					if typeof(key) != TYPE_STRING:
						return "%s has the key %s" % [place, key]
					var found := not_plain(value[key], "%s.%s" % [place, key])
					if found != "":
						return found
				return ""
		return "%s is a %s" % [place, type_string(typeof(value))]


# --- Made-up packs ---


func _ritual() -> Dictionary:
	return PackLoader.new().load_pack(RITUAL)["pack"]


## "One prompt": the real pack and wizard, with one prompt that has these entries. Without
## succession data, so that a death ends the game although Wren is the Heir.
func _one_prompt(entries: Array) -> Dictionary:
	var pack := _ritual()
	pack["prompts"] = [{"number": 1, "entries": entries.map(
			func(steps: Array) -> Dictionary: return {"text": "Text.", "steps": steps})}]
	pack["succession"] = null
	return pack


## "Prove It Was Real" starts with two Experiments, so a third completes it.
func _nearly_complete(steps: Array) -> Dictionary:
	var pack := _one_prompt([steps])
	pack["wizard"]["projects"][1]["entries"].append({"id": "second", "text": "It knocks twice."})
	return pack


func _containers(kind: String, sizes: Array) -> Array:
	var made := []
	for i: int in sizes.size():
		var id := "%s_of_old_%d" % [kind, i + 1]
		made.append({"id": id, "name": id, "entries": range(sizes[i]).map(
				func(n: int) -> Dictionary: return {"id": "%s_%d" % [id, n], "text": "Old."})})
	return made


func _choice(picks: int, options: Array) -> Dictionary:
	return {
		"kind": "choice", "pick": picks,
		"options": options.map(func(step: Dictionary) -> Array: return [step]),
	}


func _optional(step: Dictionary) -> Dictionary:
	return {"kind": "optional", "steps": [step]}


func _if(when: String, step: Dictionary) -> Dictionary:
	return {"kind": "condition", "when": when, "steps": [step]}


# --- Every request: cases 1 to 14 ---


## Brings two games to the same request, reloads one, and gives both the same
## answer. Then both are played to the end of the visit, one reloading each time.
func _at_request(pack: Dictionary, reach: Array, kind: String, fields: Dictionary, answer: Variant,
		more_checks: Callable = Callable()) -> String:
	var p := Saved.new(pack)
	var open := Saved.new(pack)
	for game: Saved in [p, open]:
		game.roll()
		game.say_all(reach)
	p.eq("request", p.g.request().get("kind"), kind)
	for field: String in fields:
		p.eq("%s of the request" % field, p.g.request().get(field), fields[field])
	if more_checks.is_valid():
		more_checks.call(p)
	p.reload()
	if p.finish() + open.finish() != "":
		return p.finish() + open.finish()
	p.eq("result of the answer", p.say(answer), open.say(answer))
	p.eq("everything after the answer", p.look(), open.look())
	while open.g.state() == "answering" and p.finish() + open.finish() == "":
		var next: Variant = Shared.Play.legal_answer(open.g.request(), func(_size: int) -> int: return 0)
		p.reload()
		p.eq("result of %s" % [next], p.say(next), open.say(next))
		p.eq("everything after %s" % [next], p.look(), open.look())
	return p.finish() + open.finish()


func test_case_01_choose_option() -> String:
	return _at_request(_one_prompt([[_choice(2, [CHECK, LOSE_RESOURCE])]]), [1, "read_the_room"],
			"choose_option", {"picks_left": 1}, 2)


func test_case_02_accept_optional() -> String:
	return _at_request(_one_prompt([[_optional(CHECK)]]), [], "accept_optional", {}, "yes")


func test_case_03_pay_cost() -> String:
	return _at_request(_one_prompt([[CHECK]]), [], "pay_cost", {}, "patient_book_magic")


func test_case_04_choose_trait() -> String:
	return _at_request(_one_prompt([[KILL]]), [], "choose_trait", {}, "dana")


func test_case_05_uncheck_after_completion() -> String:
	return _at_request(_nearly_complete([CHECK, WRITE_EXPERIMENT]),
			["draw_a_warding_circle", TEXT, "prove_it_was_real"], "uncheck_after_completion",
			{"project_id": "prove_it_was_real", "options": ["draw_a_warding_circle", "none"]},
			"draw_a_warding_circle")


func test_case_06_create_trait() -> String:
	return _at_request(_one_prompt([[GAIN_RESOURCE]]), [], "create_trait",
			{"trait_kind": "resource"}, {"name": "A Bell", "type": "mundane", "stationary": true})


func test_case_07_create_character() -> String:
	return _at_request(_one_prompt([[KILL_HOSTILE]]), [], "create_character",
			{"to_be_killed": true}, {"name": "Ash", "type": "magical", "disposition": "hostile"})


func test_case_08_choose_entry_kind() -> String:
	return _at_request(_one_prompt([[]]), [], "choose_entry_kind",
			{"step_kind": "closing_entry"}, "encounter")


func test_case_09_write_entry() -> String:
	return _at_request(_one_prompt([[WRITE_ENCOUNTER]]), [], "write_entry", {}, TEXT)


func test_case_10_give_up_container() -> String:
	var pack := _one_prompt([[WRITE_EXPERIMENT]])
	pack["wizard"]["relationships"] = _containers("relationship", [1, 1, 1, 1, 1])
	pack["wizard"]["projects"] = []
	return _at_request(pack, [TEXT], "give_up_container",
			{"no_room": true, "entry_id": "experiment_1"}, "relationship_of_old_2",
			func(p: Saved) -> void: p.has("experiment_1", "state", "pending"))


func test_case_11_save_entry() -> String:
	return _at_request(_one_prompt([[LOSE_RELATIONSHIP]]), ["family"], "save_entry",
			{"container_id": "family", "options": ["chalk_on_the_floorboards", "none"]},
			"chalk_on_the_floorboards", func(p: Saved) -> void:
				p.has("family", "state", "active")
				p.has("family", "entries", ["chalk_on_the_floorboards"]))


func test_case_12_drop_archived() -> String:
	var steps := [LOSE_PROJECT]
	var reach := func(p: Saved) -> void:
		for turn: int in range(1, 6):
			p.roll()
			var given_up: String = p.options()[0]["id"]
			p.say(given_up)
			p.say(p.options()[0])
			if turn < 5:
				p.say_all(["experiment", TEXT, {"option": "new", "name": "Project %d" % turn}])
				p.ready(turn)
	var p := Saved.new(_one_prompt([steps, steps, steps, steps, steps]))
	var open := Saved.new(_one_prompt([steps, steps, steps, steps, steps]))
	reach.call(p)
	reach.call(open)
	p.eq("request", p.g.request().get("kind"), "drop_archived")
	p.eq("Archive", p.g.record()["archive"].size(), 4)
	p.reload()
	var dropped: String = p.options()[0]
	p.eq("result", p.say(dropped), open.say(dropped))
	p.eq("everything", p.look(), open.look())
	p.has(dropped, "state", "lost")
	return p.finish() + open.finish()


func test_case_13_choose_entry() -> String:
	return _at_request(_one_prompt([[MOVE_TWO]]), ["until_the_ink_moves", "prove_it_was_real"],
			"choose_entry", {"moves_left": 1, "options": ["warding_an_empty_room", "none"]},
			"warding_an_empty_room")


func test_case_14_place_entry() -> String:
	return _at_request(_one_prompt([[WRITE_ENCOUNTER]]), [TEXT], "place_entry",
			{"options": ["family", "the_office", "new"]},
			{"option": "new", "name": "The Tram Stop"},
			func(p: Saved) -> void: p.has("encounter_1", "state", "pending"))


# --- Between two actions: cases 15 to 25 ---


func test_case_15_before_the_first_roll() -> String:
	var p := Saved.new(_ritual())
	p.reload()
	p.ready(0)
	p.eq("marker", p.g.marker(), 1)
	p.eq("entry", p.g.to_data()["visit"]["entry"], 0)
	return p.finish()


func _after_one_prompt() -> Saved:
	var p := Saved.new(_ritual(), 1)
	p.roll_dice()
	p.play_on()
	p.ready(1)
	return p


func test_case_16_the_next_roll_is_the_same() -> String:
	var p := _after_one_prompt()
	p.reload()
	var rolled: Dictionary = p.roll_dice()["roll"]
	p.eq("dice", [rolled.get("forward_die"), rolled.get("back_die")], [10, 5])
	return p.finish()


func test_case_17_dead_of_age() -> String:
	var p := _after_one_prompt()
	var expected := p.look()
	p._accept("age", p.g.declare_dead_of_age("marcus"))
	p.reload()
	p.has("marcus", "alive", false)
	p.has("marcus", "death_cause", "age")
	for list: Array in [expected["record"]["traits"], expected["data"]["traits"]["list"]]:
		for item: Dictionary in list:
			if item["id"] == "marcus":
				item.merge({"alive": false, "death_cause": "age"}, true)
	expected["die_of_age"].erase("marcus")
	p.eq("everything else", p.look(), expected)
	return p.finish()


func _nested() -> Saved:
	var p := Saved.new(_one_prompt([[LOSE_EXPERIMENT, _optional(_choice(1, [MOVE_ARCHIVED, REGAIN]))]]))
	p.roll()
	p.say_all(["until_the_ink_moves", "yes", 2, "until_the_ink_moves"])
	p.eq("request", p.g.request().get("kind"), "place_entry")
	p.eq("nested lists", p.g.to_data()["lists"].size(), 3)
	return p


func test_case_18_nested_lists() -> String:
	var p := _nested()
	p.reload()
	p.say("learn_to_read_the_grimoire")
	p.eq("steps", p.steps(),
			[[2, "regain_entry", "done"], [2, "choice", "done"], [2, "optional", "done"]])
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	return p.finish()


func test_case_19_a_project_was_completed() -> String:
	var p := Saved.new(_nearly_complete(
			[WRITE_EXPERIMENT, GAIN_SKILL, _if("project_completed", GAIN_TRADITION)]))
	p.roll()
	p.say_all([TEXT, "prove_it_was_real"])
	p.asks("create_trait", [], {"trait_kind": "skill"})
	p.reload()
	p.say(HUM)
	p.asks("create_trait", [], {"trait_kind": "tradition"})
	return p.finish()


func test_case_20_and_21_a_magical_character_was_killed() -> String:
	var problems := ""
	for killed: String in ["wren", "marcus"]:
		var p := Saved.new(_one_prompt(
				[[KILL, WRITE, _if("magical_character_killed", GAIN_RESOURCE)]]))
		p.roll()
		p.say_all([killed, "encounter"])
		p.asks("write_entry", [])
		p.reload()
		p.say_all([TEXT, "family"])
		if killed == "wren":
			p.asks("create_trait", [], {"trait_kind": "resource"})
		else:
			p.eq("steps", p.steps(), [[2, "create_entry", "done"], [3, "condition", "skipped"]])
			p.ready(1)
		problems += p.finish()
	return problems


func test_case_22_no_closing_entry() -> String:
	var p := Saved.new(_one_prompt([[WRITE_ENCOUNTER, GAIN_SKILL]]))
	p.roll()
	p.say_all([TEXT, "family"])
	p.asks("create_trait", [])
	p.reload()
	p.say(HUM)
	p.ready(1)
	return p.finish()


func test_case_23_trait_numbers_go_on() -> String:
	var p := Saved.new(_one_prompt([[GAIN_SKILL, GAIN_SKILL]]))
	p.roll()
	p.say(HUM)
	p.reload()
	p.say({"name": "Whistle", "type": "mundane"})
	p.has("skill_1", "name", "Hum")
	p.has("skill_2", "name", "Whistle")
	return p.finish()


func test_case_24_entry_numbers_go_on() -> String:
	var p := Saved.new(_one_prompt([[WRITE_ENCOUNTER], [LOSE_ENCOUNTER, WRITE_ENCOUNTER]]))
	p.roll()
	p.say_all([TEXT, "family"])
	p.roll()
	p.say("encounter_1")
	p.has("encounter_1", "state", "lost")
	p.reload()
	p.say_all(["Another.", "family"])
	p.has("encounter_2", "text", "Another.")
	return p.finish()


func test_case_25_used_entries_stay_used() -> String:
	var p := Saved.new(_one_prompt([[WRITE_ENCOUNTER], [WRITE_ENCOUNTER]]))
	p.roll()
	p.play_on()
	p.reload()
	var rolled: Dictionary = p.roll()["roll"]
	p.eq("shown", [rolled.get("prompt"), rolled.get("entry")], [1, 2])
	return p.finish()


# --- Whole games: cases 27 and 28 ---


## Plays two games with the same answers, and reloads one after every action.
func _both(pack: Dictionary, with_seed: int, pick: Callable) -> Saved:
	var p := Saved.new(pack, with_seed)
	var open := Saved.new(pack, with_seed)
	p.reload()
	var actions := 0
	while open.g.state() != "game_over" and p.problems.is_empty() and open.problems.is_empty():
		var what := "action %d with seed %d" % [actions, with_seed]
		if open.g.state() == "ready_to_roll":
			p.eq(what, p.roll_dice(), open.roll_dice())
		else:
			var value: Variant = Shared.Play.legal_answer(open.g.request(), pick)
			p.eq(what, p.say(value), open.say(value))
		p.reload()
		p.eq("everything after " + what, p.look(), open.look())
		actions += 1
		if actions > 1000:
			p.problems.append("the game does not end")
	p.problems.append_array(open.problems)
	return p


func test_case_27_a_reload_after_every_action() -> String:
	var problems := ""
	var pack := _ritual()
	for with_seed: int in range(1, 11):
		var answers := RandomNumberGenerator.new()
		answers.seed = 1000 + with_seed
		var p := _both(pack, with_seed, func(size: int) -> int: return answers.randi_range(0, size - 1))
		p.eq("the game is over", p.g.state(), "game_over")
		problems += p.finish()
	return problems


func test_case_28_the_rolls_of_a_whole_game() -> String:
	# d10, d6, prompt, entry
	var expected := [
		[8, 1, 8, 1], [10, 5, 5, 1], [10, 6, 1, 1], [6, 6, 1, 2], [2, 6, 1, 3], [6, 5, 2, 1],
		[9, 4, 7, 1], [4, 4, 7, 2], [9, 1, 7, 3], [9, 4, 4, 1], [8, 3, 3, 1], [10, 2, 3, 2],
	]
	var pack := _ritual()
	for prompt: Dictionary in pack["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			entry["steps"] = []
	var p := _both(pack, 1, func(_size: int) -> int: return 0)
	p.ended("prompt_limit")
	p.eq("history", p.g.history().map(func(line: Dictionary) -> Array:
			return [line["prompt"], line["entry"]]),
			expected.map(func(row: Array) -> Array: return row.slice(2)))
	# The dice themselves, with a reload before every roll.
	var q := Saved.new(pack, 1)
	for row: Array in expected:
		q.reload()
		var rolled: Dictionary = q.roll_dice()["roll"]
		q.eq("roll", [rolled.get("forward_die"), rolled.get("back_die"), rolled.get("prompt"),
				rolled.get("entry")], row)
		q.play_on()
	return p.finish() + q.finish()


# --- The end: case 71 ---


## A game that has ended for each reason, the choice included.
func _ended_games() -> Dictionary:
	var games := {}
	var poor := _one_prompt([[GAIN_SKILL, CHECK, CHECK]])
	for list: String in ["skills", "resources", "traditions"]:
		poor["wizard"][list] = []
	games["unpaid_cost"] = Saved.new(poor)
	games["unpaid_cost"].roll()
	games["unpaid_cost"].say_all([HUM, "skill_1"])

	var in_choice := poor.duplicate(true)
	in_choice["prompts"][0]["entries"][0]["steps"] = [_choice(1, [CHECK, LOSE_RESOURCE])]
	games["unpaid_cost in a choice"] = Saved.new(in_choice)
	games["unpaid_cost in a choice"].roll()

	var alone := _one_prompt([[WRITE_ENCOUNTER]])
	alone["wizard"]["relationships"] = _containers("relationship", [3])
	alone["wizard"]["projects"] = _containers("project", [1, 1, 1, 1])
	games["last_relationship_lost"] = Saved.new(alone)
	games["last_relationship_lost"].roll()
	games["last_relationship_lost"].say_all([TEXT, "relationship_of_old_1", "none"])
	games["last_relationship_lost"].has("encounter_1", "state", "pending")

	var short := _one_prompt([[WRITE_ENCOUNTER], []])
	short["prompt_limit"] = 1
	games["prompt_limit"] = Saved.new(short)
	games["prompt_limit"].roll()
	games["prompt_limit"].play_on()

	games["no_entries_left"] = Saved.new(_one_prompt([[WRITE_ENCOUNTER]]))
	games["no_entries_left"].roll()
	games["no_entries_left"].play_on()
	games["no_entries_left"].roll()
	return games


func test_case_71_a_game_that_is_over() -> String:
	var problems := ""
	var games := _ended_games()
	for reason: String in games:
		var p: Saved = games[reason]
		p.ended(reason.get_slice(" ", 0))
		var summary: Dictionary = p.g.summary()
		p.reload()
		p.eq("summary", p.g.summary(), summary)
		p.eq("the summary has every field", p.g.summary().has_all(
				["reason", "cause", "prompt", "entry", "count", "history", "record"]), true)
		p.refused("rolling", p.g.roll, "game_over")
		p.refused("a known roll", p.g.roll_known.bind(1, 1), "game_over")
		p.refused("answering", p.g.answer.bind("none"), "game_over")
		p.refused("age", p.g.declare_dead_of_age.bind("marcus"), "game_over")
		problems += p.finish()
	return problems


# --- Limits: case 78 ---


func test_case_78_limits_of_its_own() -> String:
	var entries := []
	entries.resize(30)
	entries.fill([WRITE_ENCOUNTER])
	var pack := _one_prompt(entries)
	pack["prompt_limit"] = null
	pack["wizard"]["projects"] = _containers("project", [1, 1, 1])
	var limits := {
		"MAX_ACTIVE_CONTAINERS": 6, "ENTRY_TEXT_MAX_LENGTH": 600, "FORWARD_DIE_SIDES": 4,
		"CONCEPT_MAX_LENGTH": 2000,
	}
	var given := limits.duplicate()
	var p := Saved.new(pack, 1, {}, [], limits)
	var dice := RandomNumberGenerator.new()
	dice.seed = 1
	for turn: int in entries.size():
		p.reload()
		var rolled: Dictionary = p.roll_dice()["roll"]
		p.eq("dice", [rolled.get("forward_die"), rolled.get("back_die")],
				[dice.randi_range(1, 4), dice.randi_range(1, 6)])
		p.reload()
		if turn > 0:
			p.play_on()
			continue
		p.refuses("a".repeat(601), "text_too_long")
		p.say("a".repeat(600))
		p.reload()
		p.asks("place_entry", ["family", "the_office", "new"])
		p.say({"option": "new", "name": "A sixth"})
		p.eq("slots", p.g._containers.slots_used(), 6)
	p.eq("limits passed in", limits, given)
	p.eq("limits in force", p.g.limits().merged(given, true), p.g.limits())
	var known := Saved.new(pack, 1, {}, [], limits)
	known.reload()
	known.refused("a d10 of 5", known.g.roll_known.bind(5, 1), "bad_roll")
	return p.finish() + known.finish()


func test_case_78_unchecks_for_a_completed_project() -> String:
	var problems := ""
	for unchecks: int in [0, 1, 2]:
		var p := Saved.new(_nearly_complete([CHECK, CHECK, WRITE_EXPERIMENT]), 1, {}, [],
				{"COMPLETION_UNCHECKS": unchecks})
		p.roll()
		p.say_all(["draw_a_warding_circle", "patient_book_magic", TEXT])
		p.reload()
		p.say("prove_it_was_real")
		for id: String in ["draw_a_warding_circle", "patient_book_magic"].slice(0, unchecks):
			p.reload()
			p.eq("request", p.g.request().get("kind"), "uncheck_after_completion")
			p.say(id)
			p.has(id, "checked", false)
		p.ready(1)
		problems += p.finish()
	return problems


# --- The state itself ---


func _completing() -> Saved:
	var p := Saved.new(_nearly_complete([CHECK, WRITE_EXPERIMENT]))
	p.roll()
	p.say_all(["draw_a_warding_circle", TEXT, "prove_it_was_real"])
	return p


## Games in very different places, so that each part of the state is filled once.
func _many_games() -> Array:
	return [Saved.new(_ritual()), _nested(), _completing()] + _ended_games().values()


func test_the_state_is_plain_data() -> String:
	var problems := ""
	for p: Saved in _many_games():
		p.eq("not plain", Saved.not_plain(p.g.to_data()), "")
		problems += p.finish()
	# The walk itself finds what is not plain.
	for wrong: Variant in [1.0, &"a", Vector2i(), PackedStringArray(), {1: 1}, RefCounted.new()]:
		if Saved.not_plain({"a": [{"b": wrong}]}) == "":
			problems += "the walk passes over %s" % wrong
	return problems


## Changes everything in a value at any depth.
func _spoil(value: Variant) -> void:
	if value is Dictionary:
		for key: Variant in value.keys():
			_spoil(value[key])
			value[key] = "spoilt"
		value["more"] = 1
	elif value is Array:
		for item: Variant in value:
			_spoil(item)
		value.clear()


func test_changing_the_state_changes_no_game() -> String:
	var problems := ""
	for p: Saved in _many_games():
		var before := p.look()
		var data: Dictionary = p.g.to_data()
		var other_rng := RandomNumberGenerator.new()
		other_rng.seed = p.rng.seed
		other_rng.state = p.rng.state
		var other = GameScript.from_data(p.pack, other_rng, p.wizard, p.limits, data)
		_spoil(data)
		_spoil(p.g.to_data())
		_spoil(other.to_data())
		p.eq("the first game", p.look(), before)
		p.eq("the restored game", other.to_data(), before["data"])
		p.eq("its summary", other.summary(), before["summary"])
		# Playing on with one does not reach the other, or a state taken before.
		data = p.g.to_data()
		p.play_on()
		p.eq("a state taken before", data, before["data"])
		p.eq("the restored game after playing", other.to_data(), before["data"])
		problems += p.finish()
	return problems


func test_what_a_game_is_restored_from_is_copied() -> String:
	var p := _nested()
	var open := _nested()
	var given := [p.pack.duplicate(true), p.wizard.duplicate(true), p.limits.duplicate(true),
			p.g.to_data()]
	var as_given := given.duplicate(true)
	p.g = GameScript.from_data(given[0], p.rng, given[1], given[2], given[3])
	p.play_on()
	p.eq("what was given", given, as_given)
	_spoil(given)
	open.play_on()
	p.eq("everything", p.look(), open.look())
	return p.finish() + open.finish()


# --- The names of the fields ---


## The fields in one section of the spec, as {name: the first word of its type}.
## A row may name several. nth is for a section that has more than one table.
func _table(section: String, nth: int = 0) -> Dictionary:
	var text := FileAccess.get_file_as_string(SPEC).replace("\r", "") \
			.get_slice("\n### %s " % section, 1).get_slice("\n### ", 0)
	var fields := {}
	for line: String in text.get_slice("\n| Field |", nth + 1).split("\n").slice(1):
		if not line.begins_with("|"):
			break
		if not line.begins_with("| `"):
			continue
		var cells := line.split("|")
		for field: String in cells[1].split(","):
			fields[field.strip_edges().trim_prefix("`").trim_suffix("`")] = \
					cells[2].strip_edges().get_slice(" ", 0).rstrip(":,")
	return fields


## The fields that version 2 adds to one part of the save, in the form of _table():
## the rows of the first table of succession.md, 9.1, whose first cell is this.
func _added(part: String) -> Dictionary:
	var text := FileAccess.get_file_as_string(SUCCESSION_SPEC).replace("\r", "") \
			.get_slice("\n### 9.1 ", 1).get_slice("\n`game.succession`:", 0)
	var fields := {}
	for line: String in text.split("\n"):
		var cells := line.split("|")
		if cells.size() > 3 and cells[1].strip_edges() == part:
			fields[cells[2].strip_edges().trim_prefix("`").trim_suffix("`")] = \
					cells[3].strip_edges().get_slice(" ", 0).rstrip(":,")
	return fields


## Compares one object with the fields of a table that begin with this prefix.
func _fits(what: String, data: Dictionary, table: Dictionary, prefix: String = "") -> String:
	var expected := []
	var problems := ""
	for field: String in table:
		if not field.begins_with(prefix) or field.trim_prefix(prefix).contains("."):
			continue
		var name := field.trim_prefix(prefix)
		expected.append(name)
		if data.has(name) and typeof(data[name]) != TYPE_WORDS.get(table[field]):
			problems += "%s.%s is not %s\n    " % [what, name, table[field]]
	var found := data.keys()
	found.sort()
	expected.sort()
	if expected.is_empty() or found != expected:
		problems += "%s: expected %s, got %s\n    " % [what, expected, found]
	return problems


func test_the_fields_are_those_of_the_spec() -> String:
	var problems := ""
	for p: Saved in _many_games():
		var data: Dictionary = p.g.to_data()
		var game := _table("2.4").merged(_added("`game`"))
		for field: String in _added("`game.visit`"):
			game["visit." + field] = _added("`game.visit`")[field]
		if not game.has_all(["line", "succession", "visit.margin_ignored"]):
			problems += "the fields of version 2 were not found: %s\n    " % [game.keys()]
		problems += _fits("game", data, game)
		problems += _fits("visit", data["visit"], game, "visit.")
		problems += _fits("completion", data["completion"], game, "completion.")
		for list: Dictionary in data["lists"]:
			problems += _fits("lists", list, _table("2.4", 1))
		problems += _fits("movement", data["movement"], _table("2.5"))
		problems += _fits("traits", data["traits"], _table("2.6"))
		problems += _fits("containers", data["containers"],
				_table("2.7").merged(_added("`game.containers`")))
		var ending: Array = data["ending"].keys()
		ending.sort()
		if not ending in [[], ["cause", "count", "entry", "prompt", "reason"]]:
			problems += "ending: %s" % [ending]
		problems += p.finish()
	return problems


## A new variable must be added to the state and to the spec, or be one that is
## known without it. Then it is added here.
func test_every_variable_is_saved_or_known_without() -> String:
	var known := {
		"game": ["_rng", "_prompts", "_wraps", "_prompt_limit", "_wizard", "_limits",
			"_succession_data", "_events",  # up to here, not in the state
			"_traits", "_containers", "_movement", "_state", "_request", "_count", "_history",
			"_ending", "_entry", "_position", "_closing", "_entry_created", "_project_completed",
			"_magical_character_killed", "_lists", "_step", "_asked", "_completed_id",
			"_unchecks_left", "_after_uncheck", "_line", "_succession", "_margin_ignored"],
		"movement": ["_entry_counts", "_wraps", "_rng", "_forward_sides", "_back_sides",  # not in it
			"_marker", "_used_counts"],
		"traits": ["_limits",  # not in it
			"_by_kind", "_last_number", "_over"],
		"containers": ["_limits",  # not in it
			"_containers", "_entries", "_archive", "_over_reason", "_asking", "_step",
			"_entry_kind", "_entry_id", "_giving_up", "_saving", "_moved", "_changed_entries",
			"_changed_containers", "_completed", "_just_completed", "_slots"],
	}
	var problems := ""
	for file: String in known:
		var found := []
		for property: Dictionary in load("res://scripts/sim/%s.gd" % file).get_script_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				found.append(property["name"])
		found.sort()
		known[file].sort()
		if found != known[file]:
			problems += "%s.gd: expected %s, got %s\n    " % [file, known[file], found]
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
