extends RefCounted
## The turn engine, on small made-up packs. Case numbers are those of section 13
## of hub/specs/prompts-and-movement.md, unless a test's name begins with
## "traits" (traits-and-costs.md, section 10) or "containers"
## (projects-relationships-archive.md, section 14).

const GameScript := preload("res://scripts/sim/game.gd")
const RITUAL := "res://assets/packs/ritual"

const WRITE := {"kind": "create_entry"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const LOSE_EXPERIMENT := {"kind": "lose_entry", "entry_kind": "experiment"}
const REGAIN := {"kind": "regain_entry", "entry_kind": "experiment"}
const MOVE_TWO := {
	"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2,
}
const MOVE := {"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"]}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}
const LOSE_ANY_CONTAINER := {"kind": "lose_container"}
const CHECK := {"kind": "check_skill"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const LOSE_SKILL := {"kind": "lose_skill"}
const LOSE_TRADITION := {"kind": "lose_tradition"}
const UNCHECK_SKILL := {"kind": "uncheck", "traits": ["skill"]}
const GAIN_SKILL := {"kind": "gain_skill"}
const GAIN_RESOURCE := {"kind": "gain_resource"}
const GAIN_TRADITION := {"kind": "gain_tradition"}
const KILL := {"kind": "kill_character"}

const DANA := {"id": "dana", "name": "Dana", "type": "mundane", "disposition": "friendly"}
const MARCUS := {"id": "marcus", "name": "Marcus", "type": "mundane", "disposition": "neutral"}
const WREN := {
	"id": "wren", "name": "Wren", "type": "magical", "disposition": "friendly", "is_heir": true,
}

const REASONS: Array[String] = [
	"unpaid_cost", "last_relationship_lost", "prompt_limit", "no_entries_left",
]

var _script_errors := ScriptErrors.new()


## Godot ends a function at a script error and the runner takes the "" it then gets
## for a pass. So each file of game tests makes one of these, and its last test
## returns finish().
class ScriptErrors extends Logger:
	var _found: Array[String] = []

	func _init() -> void:
		OS.add_logger(self)

	func _log_error(_function: String, file: String, line: int, code: String,
			rationale: String, _editor_notify: bool, error_type: int,
			_backtraces: Array[ScriptBacktrace]) -> void:
		if error_type == ERROR_TYPE_SCRIPT:
			_found.append("%s:%d: %s" % [file, line, rationale if rationale != "" else code])

	func finish() -> String:
		OS.remove_logger(self)
		return "" if _found.is_empty() else "tests stopped at script errors:\n    " \
				+ "\n    ".join(_found)


## One game under test. It collects what went wrong; finish() ends every test.
class Play:
	var g
	var rng := RandomNumberGenerator.new()
	var problems: Array[String] = []
	var last := {}  # the result of the last accepted action

	func _init(pack: Dictionary, with_seed: int = 1) -> void:
		rng.seed = with_seed
		g = GameScript.new(pack, rng)

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	func finish() -> String:
		return "\n    ".join(problems)

	# Arranging a start.

	func set_trait(id: String, fields: Dictionary) -> void:
		var found: Dictionary = g._traits._find(id)
		eq("the test's trait %s exists" % id, found.is_empty(), false)
		found.merge(fields, true)

	func checked(ids: Array) -> void:
		for id: String in ids:
			set_trait(id, {"checked": true})

	## Changes the containers directly, outside any visit.
	func arrange(step: Dictionary, answers: Array) -> void:
		var result: Dictionary = g._containers.start(step)
		for value: Variant in answers:
			result = g._containers.answer(value)
		eq("arranging %s" % step, result["result"], "done")

	func at(marker: int, used: Dictionary, count: int = 0) -> void:
		g._movement._marker = marker
		for prompt: int in used:
			g._movement._used_counts[prompt - 1] = used[prompt]
		g._count = count

	# Playing.

	## A copy of its own, so that it still shows a change made through something that
	## should have been a copy.
	func everything() -> Dictionary:
		var all := {
			"record": g.record(), "history": g.history(), "marker": g.marker(),
			"used": g._movement.used_counts(), "count": g.count(), "state": g.state(),
			"request": g.request(), "summary": g.summary(), "die_of_age": g.can_die_of_age(),
			"generator": rng.state,
		}
		return all.duplicate(true)

	func roll(forward_die: int = 1, back_die: int = 1) -> Dictionary:
		return _accept("roll %d, %d" % [forward_die, back_die], g.roll_known(forward_die, back_die))

	func roll_dice() -> Dictionary:
		return _accept("roll", g.roll())

	func say(value: Variant) -> Dictionary:
		return _accept("answer %s to %s" % [value, g.request()], g.answer(value))

	func say_all(values: Array) -> void:
		for value: Variant in values:
			say(value)

	func _accept(what: String, result: Dictionary) -> Dictionary:
		eq("error of " + what, result.get("error"), "")
		# After an error the test goes on, to end at its finish().
		last = result if result.get("error") == "" else {"events": [], "roll": {}}
		# Case 40: a request is open exactly while the state is "answering".
		eq("a request is open after " + what, not g.request().is_empty(), g.state() == "answering")
		eq("a summary exists after " + what, not g.summary().is_empty(), g.state() == "game_over")
		return last

	## Runs an action that must fail and must change nothing.
	func refused(what: String, action: Callable, error: String) -> void:
		var before := everything()
		eq("result of " + what, action.call(), {"error": error})
		eq("everything after " + what, everything(), before)

	func refuses(value: Variant, error: String) -> void:
		refused("answer %s" % str(value).left(50), g.answer.bind(value), error)

	## Gives the first legal answer until no request is open.
	func play_on() -> void:
		var turns := 0
		while g.state() == "answering" and turns < 200 and problems.is_empty():
			say(legal_answer(g.request(), func(_size: int) -> int: return 0))
			turns += 1
		eq("a request is still open", g.state() == "answering", false)

	# Looking.

	func asks(kind: String, options: Array, fields: Dictionary = {}) -> void:
		var asked: Dictionary = g.request()
		eq("request", asked.get("kind", ""), kind)
		eq("options of " + kind, option_ids(asked), options)
		for field: String in fields:
			eq("%s of %s" % [field, kind], asked.get(field), fields[field])

	## The options of the open request in full.
	func options() -> Array:
		return g.request().get("options", [])

	## These fields of the summary, or of the cause in it; null for any not there.
	func summed_up(fields: Array) -> Array:
		return fields.map(func(field: String) -> Variant: return g.summary().get(field))

	func cause(fields: Array) -> Array:
		return fields.map(func(field: String) -> Variant:
			return g.summary().get("cause", {}).get(field))

	func ended(reason: String) -> void:
		eq("state", g.state(), "game_over")
		eq("reason", g.summary().get("reason"), reason)

	func ready(count: int) -> void:
		eq("state", g.state(), "ready_to_roll")
		eq("count", g.count(), count)

	## The step events of the last action, as [step, step_kind, result].
	func steps() -> Array:
		var found := []
		for event: Dictionary in last["events"]:
			if event["event"] == "step":
				found.append([event["step"], event["step_kind"], event["result"]])
		return found

	func item(id: String) -> Dictionary:
		var all: Dictionary = g.record()
		for list: String in ["traits", "containers", "entries"]:
			for found: Dictionary in all[list]:
				if found["id"] == id:
					return found
		problems.append("there is no %s on the record" % id)
		return {}

	# Answering.

	## The options as plain ids, words or numbers.
	static func option_ids(asked: Dictionary) -> Array:
		return asked.get("options", []).map(func(option: Variant) -> Variant:
			return option.get("id", option.get("number")) if option is Dictionary else option)

	## A legal answer. pick is given a size and returns an index below it.
	static func legal_answer(asked: Dictionary, pick: Callable) -> Variant:
		match asked["kind"]:
			"write_entry":
				return "I write it down; the lamp goes out."
			"create_trait", "create_character":
				var made := {"name": "Somebody or something"}
				made["type"] = asked["type"] if asked["type"] != "" else ["magical", "mundane"][pick.call(2)]
				if asked["kind"] == "create_trait":
					if asked["trait_kind"] == "resource":
						made["stationary"] = pick.call(2) == 1
					return made
				made["disposition"] = asked["disposition"] if asked["disposition"] != "" \
						else ["friendly", "neutral", "hostile"][pick.call(3)]
				if asked["may_be_heir"] and made["type"] == "magical":
					made["is_heir"] = pick.call(2) == 1
				return made
		var ids := option_ids(asked)
		var picked: Variant = ids[pick.call(ids.size())]
		if picked is String and picked == "new":
			return {"option": "new", "name": "Somewhere new"}
		return picked

	func has(id: String, field: String, value: Variant) -> void:
		eq("%s of %s" % [field, id], item(id).get(field), value)


# --- Made-up packs ---


## Traits are named by letters: "s" Skill, "r" Resource, "t" Tradition, then "m"
## Mundane or "g" Magical. Containers begin with "r" or "p" and map to a number
## of entries: "pa": 2 holds "pa1" and "pa2".
func _wizard(traits: Array, containers: Dictionary, characters: Array = []) -> Dictionary:
	var made := {
		"concept": "a test", "characters": characters, "skills": [], "resources": [],
		"traditions": [], "relationships": [], "projects": [],
	}
	for id: String in traits:
		var list: String = {"s": "skills", "r": "resources", "t": "traditions"}[id[0]]
		var type := "mundane" if id.substr(1, 1) == "m" else "magical"
		made[list].append({"id": id, "name": "Name of " + id, "type": type})
	for id: String in containers:
		made["relationships" if id[0] == "r" else "projects"].append({
			"id": id, "name": "Name of " + id,
			"entries": range(1, containers[id] + 1).map(func(n: int) -> Dictionary:
				return {"id": "%s%d" % [id, n], "text": "Text %d of %s" % [n, id]}),
		})
	return made


## A pack of the Stage 1 shape with no steps, but for those given by prompt number:
## {1: [first entry's steps, second entry's steps]}.
func _pack(steps: Dictionary, wizard: Dictionary, limit: Variant = 12) -> Dictionary:
	var prompts := []
	for number: int in range(1, 9):
		var entries := []
		for i: int in 1 if number == 2 else 3:
			var given: Array = steps.get(number, [])
			entries.append({"text": "Text.", "steps": given[i] if i < given.size() else []})
		prompts.append({"number": number, "entries": entries})
	return {
		"name": "Test", "wraps": true, "prompt_limit": limit, "prompts": prompts,
		"wizard": wizard,
	}


## A game in which prompt 1's first entry has these steps. roll() reaches it.
func _play(steps: Array, traits: Array, containers: Dictionary = {"ra": 1},
		characters: Array = []) -> Play:
	return Play.new(_pack({1: [steps]}, _wizard(traits, containers, characters)))


func _choice(picks: int, options: Array) -> Dictionary:
	return {
		"kind": "choice", "pick": picks,
		"options": options.map(func(step: Dictionary) -> Array: return [step]),
	}


func _optional(steps: Array) -> Dictionary:
	return {"kind": "optional", "steps": steps}


func _if(when: String, steps: Array) -> Dictionary:
	return {"kind": "condition", "when": when, "steps": steps}


func _trait_event(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


func _entry_event(id: String, change: String) -> Dictionary:
	return {"event": "entry", "id": id, "change": change}


func _container_event(id: String, change: String) -> Dictionary:
	return {"event": "container", "id": id, "change": change}


func _step_event(position: int, written: Dictionary, result: String, asked: bool,
		inner: bool = false, declined: bool = false) -> Dictionary:
	return {
		"event": "step", "step": position,
		"step_kind": written.get("kind", "closing_entry"), "result": result, "inner": inner,
		"declined": declined, "asked": asked, "written": written,
	}


## The ready-made wizard in the Stage 1 shape, with nothing but closing entries.
func _blank_ritual() -> Dictionary:
	var pack: Dictionary = PackLoader.new().load_pack(RITUAL)["pack"]
	for prompt: Dictionary in pack["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			entry["steps"] = []
	return pack


# --- Movement and dice ---


func test_case_17_no_entries_left() -> String:
	var p := Play.new(_pack({}, _wizard([], {"ra": 1}), null))
	p.at(3, {1: 3, 2: 1, 3: 3, 4: 3, 5: 3, 6: 3, 7: 3, 8: 3}, 22)
	var result := p.roll(4, 2)
	p.ended("no_entries_left")
	p.eq("marker", p.g.marker(), 3)
	p.eq("events", result["events"], [])
	p.eq("roll says so", result["roll"].get("no_entries_left"), true)
	p.eq("summary", p.g.summary(), {
		"reason": "no_entries_left", "cause": {}, "prompt": 0, "entry": 0, "count": 22,
		"history": [], "record": p.g.record(),
		"line": [{"name": "", "character_id": "", "death": {}}],
	})
	return p.finish()


func test_case_19_no_entries_left_without_wrapping() -> String:
	var pack := _pack({}, _wizard([], {"ra": 1}))
	pack["wraps"] = false
	var p := Play.new(pack)
	p.at(7, {7: 1, 8: 3})
	p.roll(10, 1)
	p.ended("no_entries_left")
	p.eq("marker", p.g.marker(), 7)
	return p.finish()


func test_case_24_steps_draw_nothing() -> String:
	var steps := [CHECK, _choice(1, [CHECK, LOSE_RESOURCE]), GAIN_SKILL, WRITE]
	var all := {}
	for number: int in range(1, 9):
		all[number] = [steps, steps, steps]
	var p := Play.new(_pack(all, _wizard(["sm1", "sm2", "rm"], {"ra": 1})), 99)
	p.roll_dice()
	var after_roll := p.rng.state
	p.play_on()
	p.ready(1)
	p.eq("generator", p.rng.state, after_roll)
	return p.finish()


func test_case_25_and_69_a_whole_game_from_a_seed() -> String:
	# d10, d6, from, prompt, entry, passed
	var expected := [
		[8, 1, 1, 8, 1, []], [10, 5, 8, 5, 1, []], [10, 6, 5, 1, 1, []], [6, 6, 1, 1, 2, []],
		[2, 6, 1, 1, 3, []], [6, 5, 1, 2, 1, []], [9, 4, 2, 7, 1, []], [4, 4, 7, 7, 2, []],
		[9, 1, 7, 7, 3, []], [9, 4, 7, 4, 1, []], [8, 3, 4, 3, 1, [1, 2]], [10, 2, 3, 3, 2, []],
	]
	var p := Play.new(_blank_ritual(), 1)
	for i: int in expected.size():
		p.ready(i)
		var rolled: Dictionary = p.roll_dice()["roll"]
		p.eq("turn %d" % (i + 1), [rolled.get("forward_die"), rolled.get("back_die"), rolled.get("from"),
				rolled.get("prompt"), rolled.get("entry"), rolled.get("passed")], expected[i])
		p.play_on()
	p.ended("prompt_limit")
	if p.finish() != "":
		return p.finish()
	# Case 69: the summary.
	var summary: Dictionary = p.g.summary()
	p.eq("fields", p.summed_up(["count", "prompt", "entry", "cause"]), [12, 0, 0, {}])
	p.eq("history", summary["history"].map(func(line: Dictionary) -> Array:
			return [line["turn"], line["prompt"], line["entry"], line["kind"]]),
			range(12).map(func(i: int) -> Array:
				return [i + 1, expected[i][3], expected[i][4], "experiment"]))
	var written: Array = summary["history"].map(func(line: Dictionary) -> String: return line["id"])
	var entries: Array = summary["record"]["entries"]
	p.eq("entries on the record", entries.size(), 16)
	for entry: Dictionary in entries.slice(0, 4):
		p.eq("a starting entry is in the history", written.has(entry["id"]), false)
	return p.finish()


# --- Count and limit ---


func test_case_26_and_27_the_last_prompt_is_answered_in_full() -> String:
	var p := _play([], [])
	p.at(4, {4: 1}, 11)
	var rolled: Dictionary = p.roll(3, 2)["roll"]
	p.eq("shown", [rolled.get("prompt"), rolled.get("entry")], [5, 1])
	p.eq("count", p.g.count(), 11)
	p.eq("state", p.g.state(), "answering")
	p.play_on()
	p.eq("count", p.g.count(), 12)
	p.ended("prompt_limit")
	p.refused("rolling", p.g.roll, "game_over")
	return p.finish()


func test_case_28_the_game_goes_on_before_the_limit() -> String:
	var p := _play([], [])
	p.at(1, {}, 10)
	p.roll()
	p.play_on()
	p.ready(11)
	return p.finish()


func test_case_29_the_limit_comes_from_the_pack() -> String:
	var p := Play.new(_pack({}, _wizard([], {"ra": 1}), 2))
	p.roll()
	p.play_on()
	p.ready(1)
	p.roll()
	p.play_on()
	p.ended("prompt_limit")
	p.eq("count", p.g.count(), 2)
	return p.finish()


func test_case_30_a_passed_prompt_is_not_counted() -> String:
	var p := _play([], [])
	p.at(1, {1: 1, 2: 1})
	var rolled: Dictionary = p.roll(2, 1)["roll"]
	p.eq("prompt and passed", [rolled.get("prompt"), rolled.get("passed")], [3, [2]])
	p.play_on()
	p.ready(1)
	return p.finish()


func test_case_31_death_in_the_twelfth_prompt() -> String:
	var p := _play([CHECK], [])
	p.at(1, {}, 11)
	p.roll()
	p.ended("unpaid_cost")
	p.eq("count", p.g.count(), 11)
	return p.finish()


func test_case_32_the_limit_wins_over_no_entries_left() -> String:
	var pack := _pack({}, _wizard([], {"ra": 1}), 1)
	pack["prompts"] = [{"number": 1, "entries": [{"text": "Text.", "steps": []}]}]
	var p := Play.new(pack)
	p.roll()
	p.play_on()
	p.ended("prompt_limit")
	return p.finish()


# --- States and answers ---


func test_case_33_answering_when_nothing_is_asked() -> String:
	var p := _play([], ["sm"])
	for value: Variant in ["sm", "none", 1, {}, null]:
		p.refuses(value, "wrong_state")
	return p.finish()


func test_case_34_rolling_while_a_request_is_open() -> String:
	var p := _play([CHECK], ["sm"], {"ra": 1}, [MARCUS])
	p.roll()
	p.refused("roll", p.g.roll, "wrong_state")
	p.refused("known roll", p.g.roll_known.bind(5, 5), "wrong_state")
	p.refused("bad known roll", p.g.roll_known.bind(0, 5), "wrong_state")
	p.refused("dead of age", p.g.declare_dead_of_age.bind("marcus"), "wrong_state")
	p.eq("who can die of age now", p.g.can_die_of_age(), [])
	return p.finish()


func test_case_35_dead_of_age() -> String:
	var steps := [_if("magical_character_killed", [GAIN_SKILL])]
	var p := _play(steps, [], {"ra": 1}, [DANA, MARCUS, WREN])
	p.eq("who can", p.g.can_die_of_age(), ["dana", "marcus"])
	p.eq("result", p.g.declare_dead_of_age("marcus"),
			{"error": "", "events": [_trait_event("marcus", "age")]})
	p.has("marcus", "death_cause", "age")
	p.eq("who still can", p.g.can_die_of_age(), ["dana"])
	p.refused("again", p.g.declare_dead_of_age.bind("marcus"), "not_legal")
	p.refused("a Magical one", p.g.declare_dead_of_age.bind("wren"), "not_legal")
	p.refused("nobody", p.g.declare_dead_of_age.bind("nope"), "unknown_id")
	p.refused("a number", p.g.declare_dead_of_age.bind(3), "bad_value")
	p.roll()
	p.eq("steps", p.steps(), [[1, "condition", "skipped"]])
	p.eq("count", p.g.count(), 0)
	return p.finish()


func test_case_36_paying_with_the_wrong_thing() -> String:
	var p := _play([CHECK], ["sm1", "sm2"])
	p.checked(["sm1"])
	p.roll()
	p.asks("pay_cost", ["sm2"])
	p.refuses("sm1", "not_legal")
	p.refuses("nope", "unknown_id")
	p.say("sm2")
	p.has("sm2", "checked", true)
	return p.finish()


func test_case_37_empty_text() -> String:
	var p := _play([WRITE_ENCOUNTER], [])
	p.roll()
	p.refuses("   ", "empty_text")
	p.refuses("x".repeat(501), "text_too_long")
	p.refuses(5, "bad_value")
	p.eq("history", p.g.history(), [])
	p.say("  It is quiet. ")
	p.eq("history", p.g.history(), [{
		"turn": 1, "prompt": 1, "entry": 1, "id": "encounter_1", "kind": "encounter",
		"text": "It is quiet.", "wizard": 1,
	}])
	return p.finish()


func test_case_38_none_where_it_is_not_listed() -> String:
	var p := _play([KILL], [], {"ra": 1}, [DANA])
	p.roll()
	p.asks("choose_trait", ["dana"])
	p.refuses("none", "not_legal")
	return p.finish()


func test_case_39_a_trait_with_no_type() -> String:
	var p := _play([GAIN_SKILL], [])
	p.roll()
	p.refuses({"name": "Hum"}, "bad_value")
	p.refuses({"name": "Hum", "type": 5}, "bad_value")
	p.refuses({"name": "", "type": "mundane"}, "empty_name")
	p.refuses({"name": ""}, "empty_name")
	p.refuses({"name": "x".repeat(81), "type": "mundane"}, "name_too_long")
	p.refuses("Hum", "bad_value")
	p.say({"name": "Hum", "type": "mundane"})
	p.has("skill_1", "name", "Hum")
	return p.finish()


## Case 40 is checked in Play._accept() after every action of every test. This is
## the other half: every kind of request refuses what it should.
func test_case_40_every_request_refuses_wrong_answers() -> String:
	var p := _play([
		_choice(1, [CHECK, LOSE_TRADITION]), _optional([GAIN_SKILL]), KILL, WRITE,
		LOSE_ANY_CONTAINER, LOSE_EXPERIMENT,
	], ["sm", "sg"], {"ra": 3, "rb": 3, "pa": 2, "pb": 1, "pc": 1})
	p.checked(["sg"])
	p.roll()
	p.asks("choose_option", [1])
	p.refuses("1", "bad_value")
	p.refuses(true, "bad_value")
	p.refuses(2, "not_legal")
	p.refuses(0, "not_legal")
	p.say(1)
	p.refuses("yes", "not_legal")
	p.refuses(1, "bad_value")
	p.refuses({"option": "new", "name": "x"}, "not_legal")
	p.refuses("ra", "unknown_id")
	p.say("sm")
	p.asks("accept_optional", ["yes", "no"])
	p.refuses("none", "not_legal")
	p.refuses("maybe", "unknown_id")
	p.refuses(true, "bad_value")
	p.say("no")
	p.asks("create_character", [])
	p.refuses({"name": "Ash", "type": "magical", "disposition": "angry"}, "bad_value")
	p.refuses({"name": "Ash", "type": "magical", "disposition": "hostile", "is_heir": true},
			"bad_value")
	p.refuses({"name": "Ash", "type": "magical", "disposition": "hostile", "is_heir": 1},
			"bad_value")
	p.refuses("Ash", "bad_value")
	p.say({"name": "Ash", "type": "magical", "disposition": "hostile"})
	p.asks("choose_entry_kind", ["experiment", "encounter"])
	p.refuses("new", "not_legal")
	p.refuses("ash", "unknown_id")
	p.say("encounter")
	p.refuses({"text": "x"}, "bad_value")
	p.say("One.")
	p.asks("give_up_container", ["ra", "rb", "pa", "pb", "pc"], {"no_room": true})
	p.refuses("none", "not_legal")
	p.refuses({"option": "new", "name": "x"}, "not_legal")
	p.refuses({"option": "pa"}, "bad_value")
	p.refuses("pa1", "not_legal")
	p.say("pc")
	p.asks("save_entry", ["pc1", "none"])
	p.refuses("new", "not_legal")
	p.say("pc1")
	p.asks("place_entry", ["new"])
	p.refuses("new", "empty_name")
	p.refuses({"option": "new"}, "empty_name")
	p.refuses({"option": "new", "name": 4}, "bad_value")
	p.refuses({"option": "new", "name": "x".repeat(81)}, "name_too_long")
	p.refuses("ra", "not_legal")
	p.refuses("nope", "unknown_id")
	p.say({"option": "new", "name": " Club "})
	p.has("relationship_1", "name", "Club")
	p.asks("give_up_container", ["ra", "rb", "pa", "pb", "relationship_1"], {"no_room": false})
	p.say("pb")
	p.say("none")
	p.asks("choose_entry", ["pa1", "pa2", "pc1"])
	p.refuses("none", "not_legal")
	p.refuses("pb1", "not_legal")
	p.say("pa1")
	p.ready(1)
	return p.finish()


func test_bad_rolls_change_nothing() -> String:
	var p := _play([CHECK], ["sm"])
	for dice: Array in [[0, 3], [11, 3], [5, 0], [5, 7]]:
		p.refused("roll %s" % [dice], p.g.roll_known.bindv(dice), "bad_roll")
	return p.finish()


func test_everything_is_refused_after_the_end() -> String:
	var p := _play([CHECK], [], {"ra": 1}, [DANA])
	p.roll()
	p.ended("unpaid_cost")
	p.refused("roll", p.g.roll, "game_over")
	p.refused("bad known roll", p.g.roll_known.bind(0, 0), "game_over")
	p.refused("dead of age", p.g.declare_dead_of_age.bind("dana"), "game_over")
	p.refuses("anything", "game_over")
	return p.finish()


# --- Steps ---


func test_case_41_a_step_is_judged_when_it_is_reached() -> String:
	var p := _play([CHECK, CHECK], ["sm", "rm"])
	p.roll()
	p.asks("pay_cost", ["sm"], {"step": 1})
	p.say("sm")
	p.asks("pay_cost", ["rm"], {"step": 2})
	p.eq("option", p.options(), [{"id": "rm", "action": "lose", "substitute": true}])
	return p.finish()


func test_case_42_the_same_option_twice() -> String:
	var p := _play([_choice(2, [CHECK, LOSE_RESOURCE])], ["sm1", "sm2", "rm"])
	p.roll()
	p.asks("choose_option", [1, 2], {"picks_left": 2})
	p.say(1)
	p.asks("pay_cost", ["sm1", "sm2"], {"step": 1, "step_kind": "check_skill"})
	p.say("sm1")
	p.asks("choose_option", [1, 2], {"picks_left": 1})
	p.say(1)
	p.say("sm2")
	p.has("sm1", "checked", true)
	p.has("sm2", "checked", true)
	p.has("rm", "lost", false)
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step": 0})
	return p.finish()


func test_case_43_death_at_the_second_pick() -> String:
	var p := _play([_choice(2, [CHECK, LOSE_RESOURCE])], ["sm"])
	p.roll()
	p.say(1)
	p.say("sm")
	p.ended("unpaid_cost")
	p.has("sm", "checked", true)
	p.eq("cause", p.g.summary().get("cause"), {
		"reason": "unpaid_cost", "step_kind": "choice", "filters": {},
		"costs": [CHECK, LOSE_RESOURCE],
	})
	p.eq("where", p.summed_up(["prompt", "entry"]), [1, 1])
	p.eq("steps", p.steps(), [[1, "check_skill", "done"]])
	return p.finish()


func test_case_44_an_impossible_optional() -> String:
	var optional := _optional([REGAIN])
	var p := _play([optional], [], {"ra": 1, "pa": 1})
	p.eq("events", p.roll()["events"], [_step_event(1, optional, "skipped", false)])
	p.asks("choose_entry_kind", ["experiment", "encounter"])
	return p.finish()


func test_case_45_declining() -> String:
	var optional := _optional([CHECK])
	var p := _play([optional], ["sm"])
	p.roll()
	p.eq("request", p.g.request(), {
		"kind": "accept_optional", "step_kind": "optional", "step": 1,
		"options": ["yes", "no"], "step_kinds": ["check_skill"],
	})
	p.eq("events", p.say("no")["events"],
			[_step_event(1, optional, "skipped", true, false, true)])
	p.has("sm", "checked", false)
	return p.finish()


func test_case_46_accepting() -> String:
	var optional := _optional([CHECK])
	var p := _play([optional], ["sm"])
	p.roll()
	p.say("yes")
	p.asks("pay_cost", ["sm"])
	p.refuses("no", "not_legal")
	p.eq("events", p.say("sm")["events"], [
		_trait_event("sm", "check"), _step_event(1, CHECK, "done", true, true),
		_step_event(1, optional, "done", true),
	])
	return p.finish()


func test_case_47_no_tradition_to_lose() -> String:
	var p := _play([LOSE_TRADITION], [])
	p.eq("events", p.roll()["events"], [_step_event(1, LOSE_TRADITION, "skipped", false)])
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	return p.finish()


func test_case_48_a_character_if_none_fits() -> String:
	var create := {
		"kind": "create_character", "type": "mundane", "disposition": "friendly",
		"if_none_fits": true,
	}
	var p := _play([create, WRITE_ENCOUNTER], [], {"ra": 1}, [MARCUS, WREN])
	p.roll()
	p.eq("request", p.g.request(), {
		"kind": "create_character", "step_kind": "create_character", "step": 1, "options": [],
		"type": "mundane", "disposition": "friendly", "to_be_killed": false,
		"may_be_heir": false,
	})
	p.say({"name": "Ada"})
	p.eq("events", p.last["events"],
			[_trait_event("character_1", "create"), _step_event(1, create, "done", true)])
	p.asks("write_entry", [])

	var q := _play([create, WRITE_ENCOUNTER], [], {"ra": 1}, [DANA])
	q.eq("events", q.roll()["events"], [_step_event(1, create, "done", false)])
	q.asks("write_entry", [])
	return p.finish() + q.finish()


## Five Relationships and four archived Experiments, pw1 to pz1.
func _full(steps: Array) -> Play:
	var p := _play(steps, [], {"ra": 1, "pw": 1, "px": 1, "py": 1, "pz": 1})
	for id: String in ["pw", "px", "py", "pz"]:
		p.arrange(LOSE_ANY_CONTAINER, [id, id + "1"])
	for i: int in 4:
		p.arrange(WRITE_ENCOUNTER, ["One.", {"option": "new", "name": "Friends"}])
	return p


func test_case_49_no_room_and_a_full_archive() -> String:
	var p := _full([WRITE_EXPERIMENT])
	p.roll()
	p.asks("write_entry", [], {"entry_kind": "experiment"})
	p.say("The jar hums.")
	p.eq("request", p.g.request(), {
		"kind": "give_up_container", "step_kind": "create_entry", "step": 1, "no_room": true,
		"entry_id": "experiment_1",
		"options": ["ra", "relationship_1", "relationship_2", "relationship_3", "relationship_4"]
				.map(func(id: String) -> Dictionary: return {"id": id, "ends_game": false}),
	})
	p.say("ra")
	p.eq("request", p.g.request(), {
		"kind": "save_entry", "step_kind": "create_entry", "step": 1, "container_id": "ra",
		"options": ["ra1", "none"],
	})
	p.say("ra1")
	p.eq("request", p.g.request(), {
		"kind": "drop_archived", "step_kind": "create_entry", "step": 1, "entry_id": "ra1",
		"options": ["pw1", "px1", "py1", "pz1", "none"],
	})
	p.refuses("yes", "not_legal")
	p.refuses("ra1", "not_legal")
	p.eq("events", p.say("px1")["events"], [
		_container_event("ra", "given_up"), _entry_event("px1", "lost"),
		_entry_event("ra1", "saved"),
	])
	p.eq("request", p.g.request(), {
		"kind": "place_entry", "step_kind": "create_entry", "step": 1,
		"entry_id": "experiment_1", "options": ["new"],
	})
	p.eq("events", p.say({"option": "new", "name": "Jars"})["events"], [
		_entry_event("experiment_1", "placed"), _step_event(1, WRITE_EXPERIMENT, "done", true),
	])
	p.eq("archive", p.g.record()["archive"], ["pw1", "py1", "pz1", "ra1"])
	p.ready(1)
	return p.finish()


func test_a_choice_with_nothing_possible_is_skipped() -> String:
	var choice := _choice(2, [LOSE_TRADITION, UNCHECK_SKILL])
	var p := _play([choice], ["sm"])
	p.eq("events", p.roll()["events"], [_step_event(1, choice, "skipped", false)])
	# The picks that are left are skipped, and the choice is still done.
	var q := _play([choice], ["sm", "t"])
	q.roll()
	q.say(1)
	q.say("t")
	q.eq("steps", q.steps(), [[1, "lose_tradition", "done"], [1, "choice", "done"]])
	return p.finish() + q.finish()


func test_steps_inside_steps() -> String:
	# A true condition holding an optional, which holds a choice of two options, the
	# first of which has two steps.
	var choice := {"kind": "choice", "pick": 1, "options": [[CHECK, LOSE_TRADITION], [GAIN_SKILL]]}
	var optional := _optional([choice, LOSE_RESOURCE])
	var condition := _if("more_relationships_than_experiments", [optional])
	var p := _play([GAIN_TRADITION, condition], ["sm", "rm"])
	p.roll()
	p.say({"name": "Smoke"})
	p.asks("accept_optional", ["yes", "no"], {"step": 2, "step_kinds": ["choice", "lose_resource"]})
	p.say("yes")
	p.eq("options", p.options(), [
		{"number": 1, "step_kinds": ["check_skill", "lose_tradition"]},
		{"number": 2, "step_kinds": ["gain_skill"]},
	])
	p.say(1)
	p.say("sm")
	p.asks("choose_trait", ["tradition_1"])
	p.eq("option", p.options(), [{"id": "tradition_1", "action": "lose"}])
	p.eq("events", p.say("tradition_1")["events"], [
		_trait_event("tradition_1", "lose"), _step_event(2, LOSE_TRADITION, "done", true, true),
		_step_event(2, choice, "done", true, true),
	])
	p.eq("events", p.say("rm")["events"], [
		_trait_event("rm", "lose"), _step_event(2, LOSE_RESOURCE, "done", true, true),
		_step_event(2, optional, "done", true, true), _step_event(2, condition, "done", true),
	])
	return p.finish()


func test_death_in_a_choice_judged_through_other_steps() -> String:
	# A cost inside an optional never kills; one inside a true condition does.
	var harmless := {"kind": "choice", "pick": 1,
			"options": [[_optional([CHECK])], [LOSE_TRADITION]]}
	var p := _play([harmless], [])
	p.roll()
	p.eq("steps", p.steps(), [[1, "choice", "skipped"]])
	var magical := {"kind": "check_skill", "type": "magical"}
	var deadly := {"kind": "choice", "pick": 1, "options": [
		[_if("more_relationships_than_experiments", [magical])],
		[_choice(1, [LOSE_TRADITION, LOSE_SKILL])],
	]}
	var q := _play([deadly], [])
	q.roll()
	q.ended("unpaid_cost")
	q.eq("costs", q.cause(["costs"]), [[magical, LOSE_SKILL]])
	return p.finish() + q.finish()


# --- Conditions ---


func test_case_50_and_51_a_project_was_completed() -> String:
	var condition := _if("project_completed", [GAIN_RESOURCE])
	var p := _play([WRITE_EXPERIMENT, condition], [], {"ra": 1, "pa": 2, "pb": 0})
	p.roll()
	p.say("One.")
	p.eq("events", p.say("pa")["events"], [
		_entry_event("experiment_1", "placed"), _container_event("pa", "completed"),
		_step_event(1, WRITE_EXPERIMENT, "done", true),
	])
	p.asks("create_trait", [], {"trait_kind": "resource", "step": 2})
	p.say({"name": "Coin", "type": "magical"})
	p.eq("steps", p.steps(), [[2, "gain_resource", "done"], [2, "condition", "done"]])
	p.ready(1)

	var q := _play([WRITE_EXPERIMENT, condition], [], {"ra": 1, "pa": 2, "pb": 0})
	q.roll()
	q.say("One.")
	q.eq("events", q.say("pb")["events"], [
		_entry_event("experiment_1", "placed"), _step_event(1, WRITE_EXPERIMENT, "done", true),
		_step_event(2, condition, "skipped", false),
	])
	q.ready(1)
	return p.finish() + q.finish()


func test_case_52_an_earlier_visit_does_not_count() -> String:
	var steps := [WRITE_EXPERIMENT, _if("project_completed", [GAIN_RESOURCE])]
	var p := Play.new(_pack({1: [steps, steps]}, _wizard([], {"ra": 1, "pa": 2})))
	p.roll()
	p.say_all(["One.", "pa", {"name": "Coin", "type": "mundane"}])
	p.ready(1)
	p.roll()
	p.say_all(["Two.", {"option": "new", "name": "Again"}])
	p.eq("steps", p.steps(), [[1, "create_entry", "done"], [2, "condition", "skipped"]])
	p.ready(2)
	return p.finish()


func test_case_53_two_projects_make_it_true_once() -> String:
	var p := _play([MOVE_TWO, _if("project_completed", [GAIN_RESOURCE])], [],
			{"ra": 1, "pa": 2, "pb": 2, "px": 1, "py": 1})
	p.arrange(LOSE_ANY_CONTAINER, ["px", "px1"])
	p.arrange(LOSE_ANY_CONTAINER, ["py", "py1"])
	p.roll()
	p.asks("choose_entry", ["pa1", "pa2", "pb1", "pb2", "px1", "py1", "none"], {"moves_left": 2})
	p.say("px1")
	p.asks("place_entry", ["pa", "pb"], {"entry_id": "px1", "step_kind": "move_entry"})
	p.eq("events", p.say("pa")["events"],
			[_entry_event("px1", "moved"), _container_event("pa", "completed")])
	p.asks("choose_entry", ["py1", "none"], {"moves_left": 1})
	p.say_all(["py1", "pb"])
	p.asks("create_trait", [], {"trait_kind": "resource"})
	p.say({"name": "Coin", "type": "magical"})
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step": 0})
	return p.finish()


func test_case_54_55_and_56_a_magical_character_was_killed() -> String:
	var steps := [KILL, _if("magical_character_killed", [GAIN_RESOURCE])]
	var p := _play(steps, [], {"ra": 1}, [MARCUS, WREN])
	p.roll()
	p.eq("options", p.options(),
			[{"id": "marcus", "action": "kill"}, {"id": "wren", "action": "kill"}])
	p.say("wren")
	p.asks("create_trait", [], {"step": 2})

	var q := _play(steps, [], {"ra": 1}, [MARCUS, WREN])
	q.roll()
	q.say("marcus")
	q.eq("steps", q.steps(), [[1, "kill_character", "done"], [2, "condition", "skipped"]])

	var r := _play(steps, [])
	r.roll()
	r.eq("request", r.g.request(), {
		"kind": "create_character", "step_kind": "kill_character", "step": 1, "options": [],
		"type": "", "disposition": "", "to_be_killed": true, "may_be_heir": false,
	})
	r.eq("events", r.say({"name": "Ash", "type": "magical", "disposition": "neutral"})["events"], [
		_trait_event("character_1", "create"), _trait_event("character_1", "kill"),
		_step_event(1, KILL, "done", true),
	])
	r.has("character_1", "alive", false)
	r.asks("create_trait", [], {"step": 2})
	return p.finish() + q.finish() + r.finish()


func test_a_kill_in_an_earlier_visit_does_not_count() -> String:
	var condition := _if("magical_character_killed", [GAIN_RESOURCE])
	var p := Play.new(_pack({1: [[KILL], [condition]]}, _wizard([], {"ra": 1}, [WREN])))
	p.roll()
	p.play_on()
	p.has("wren", "alive", false)
	p.roll()
	p.eq("steps", p.steps(), [[1, "condition", "skipped"]])
	return p.finish()


func test_case_57_58_and_59_more_relationships_than_experiments() -> String:
	var condition := _if("more_relationships_than_experiments", [LOSE_RELATIONSHIP])
	var p := _play([condition], [], {"ra": 1, "rb": 1, "pa": 1})
	p.roll()
	p.asks("give_up_container", ["ra", "rb"], {"no_room": false, "step": 1})

	var q := _play([condition], [], {"ra": 1, "rb": 1, "pa": 2})
	q.roll()
	q.eq("steps", q.steps(), [[1, "condition", "skipped"]])

	var r := _play([REGAIN, condition], [], {"ra": 1, "rb": 1, "pa": 2})
	r.arrange(LOSE_EXPERIMENT, ["pa2"])
	r.roll()
	r.asks("choose_entry", ["pa2"])
	r.say("pa2")
	r.asks("place_entry", ["pa", "new"])
	r.eq("events", r.say("pa")["events"], [
		_entry_event("pa2", "regained"), _step_event(1, REGAIN, "done", true),
		_step_event(2, condition, "skipped", false),
	])
	return p.finish() + q.finish() + r.finish()


# --- The entry every prompt produces ---


func test_case_60_a_closing_entry() -> String:
	var p := _play([GAIN_RESOURCE], [])
	p.roll()
	p.eq("request", p.g.request(), {
		"kind": "create_trait", "step_kind": "gain_resource", "step": 1, "options": [],
		"trait_kind": "resource", "type": "",
	})
	p.say({"name": "Shed", "type": "mundane", "stationary": true})
	p.has("resource_1", "stationary", true)
	p.eq("request", p.g.request(), {
		"kind": "choose_entry_kind", "step_kind": "closing_entry", "step": 0,
		"options": ["experiment", "encounter"],
	})
	p.say("encounter")
	p.eq("request", p.g.request(), {
		"kind": "write_entry", "step_kind": "closing_entry", "step": 0, "options": [],
		"entry_kind": "encounter",
	})
	p.say("One.")
	p.eq("request", p.g.request(), {
		"kind": "place_entry", "step_kind": "closing_entry", "step": 0,
		"options": ["ra", "new"], "entry_id": "encounter_1",
	})
	p.eq("events", p.say("ra")["events"],
			[_entry_event("encounter_1", "placed"), _step_event(0, {}, "done", true)])
	p.eq("history lines", p.g.history().size(), 1)
	p.ready(1)
	return p.finish()


func test_case_61_no_closing_entry() -> String:
	var p := _play([WRITE_ENCOUNTER, GAIN_RESOURCE], [])
	p.roll()
	p.say_all(["One.", "ra", {"name": "Coin", "type": "mundane"}])
	p.ready(1)
	return p.finish()


func test_case_62_and_63_it_depends_on_what_happened() -> String:
	var steps := [_choice(1, [WRITE_EXPERIMENT, UNCHECK_SKILL])]
	var p := _play(steps, ["sm"])
	p.checked(["sm"])
	p.roll()
	p.say(2)
	p.eq("option", p.options(), [{"id": "sm", "action": "uncheck"}])
	p.say("sm")
	p.has("sm", "checked", false)
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})

	var q := _play(steps, ["sm"])
	q.checked(["sm"])
	q.roll()
	q.say_all([1, "One.", {"option": "new", "name": "Jars"}])
	q.ready(1)
	return p.finish() + q.finish()


func test_case_64_a_create_entry_that_was_not_reached() -> String:
	var p := _play([_if("project_completed", [WRITE])], [])
	p.roll()
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	return p.finish()


func test_case_65_moving_is_not_creating() -> String:
	var p := _play([MOVE], [], {"ra": 1, "pa": 1, "pb": 0})
	p.roll()
	p.asks("choose_entry", ["pa1"])
	p.say_all(["pa1", "pb"])
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	return p.finish()


func test_case_66_a_closing_entry_completes_a_project() -> String:
	var p := _play([], ["sm", "sg", "t"], {"ra": 1, "pa": 2})
	p.checked(["sm", "sg", "t"])
	p.roll()
	p.say_all(["experiment", "One."])
	p.eq("events", p.say("pa")["events"],
			[_entry_event("experiment_1", "placed"), _container_event("pa", "completed")])
	p.eq("request", p.g.request(), {
		"kind": "uncheck_after_completion", "step_kind": "closing_entry", "step": 0,
		"options": ["sg", "t", "none"], "project_id": "pa",
	})
	p.eq("count", p.g.count(), 0)
	p.refuses("sm", "not_legal")
	p.refuses("no", "not_legal")
	p.refuses("nope", "unknown_id")
	p.refuses(1, "bad_value")
	p.eq("events", p.say("sg")["events"],
			[_trait_event("sg", "uncheck"), _step_event(0, {}, "done", true)])
	p.has("sg", "checked", false)
	p.ready(1)
	return p.finish()


# --- The end ---


func _case_67() -> Play:
	var p := _play([WRITE, CHECK, LOSE_RESOURCE, GAIN_SKILL], ["sm"])
	p.at(1, {}, 3)
	p.roll()
	p.say_all(["encounter", "One.", "ra", "sm"])
	return p


func test_case_67_death_part_way() -> String:
	var p := _case_67()
	p.ended("unpaid_cost")
	p.eq("events", p.last["events"],
			[_trait_event("sm", "check"), _step_event(2, CHECK, "done", true)])
	p.has("sm", "checked", true)
	p.has("encounter_1", "state", "active")
	p.eq("summary", p.g.summary(), {
		"reason": "unpaid_cost",
		"cause": {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}},
		"prompt": 1, "entry": 1, "count": 3,
		"history": [{
			"turn": 4, "prompt": 1, "entry": 1, "id": "encounter_1", "kind": "encounter",
			"text": "One.", "wizard": 1,
		}],
		"record": p.g.record(),
		"line": [{"name": "", "character_id": "", "death": {
			"reason": "unpaid_cost",
			"cause": {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}},
			"prompt": 1, "entry": 1, "turn": 4,
		}}],
	})
	return p.finish()


func test_case_68_the_last_relationship() -> String:
	var p := _play([WRITE_ENCOUNTER, GAIN_SKILL], [],
			{"ra": 3, "pa": 1, "pb": 1, "pc": 1, "pd": 1})
	p.roll()
	p.say("One.")
	p.eq("first option", p.options().slice(0, 1), [{"id": "ra", "ends_game": true}])
	p.say("ra")
	p.eq("events", p.say("none")["events"], [
		_container_event("ra", "given_up"), _entry_event("ra1", "lost"),
		_entry_event("ra2", "lost"), _entry_event("ra3", "lost"),
	])
	p.ended("last_relationship_lost")
	p.eq("summary", p.summed_up(["cause", "prompt", "entry", "count"]), [{}, 1, 1, 0])
	p.eq("history", p.g.summary().get("history", []).map(
			func(line: Dictionary) -> String: return line["id"]), ["encounter_1"])
	p.has("encounter_1", "state", "pending")
	return p.finish()


## Empties everything inside value, then value itself.
func _spoil(value: Variant) -> void:
	if value is Dictionary or value is Array:
		for inside: Variant in value.values() if value is Dictionary else value:
			_spoil(inside)
		value.clear()


func _spoil_all_that_is_handed_out(p: Play) -> void:
	var before := p.everything()
	var pack_before: Array = p.g._prompts.duplicate(true)
	for reading: Callable in [p.g.record, p.g.history, p.g.request, p.g.summary,
			p.g.can_die_of_age]:
		_spoil(reading.call())
		p.eq("everything after spoiling %s()" % reading.get_method(), p.everything(), before)
	_spoil(p.last)
	p.eq("everything after spoiling a result", p.everything(), before)
	p.eq("the pack after spoiling a result", p.g._prompts, pack_before)


func test_case_70_what_is_handed_out_is_a_copy() -> String:
	# Every kind of value is handed out on the way, and spoiled each time.
	var steps := [
		_optional([CHECK]), WRITE, LOSE_ANY_CONTAINER, _choice(2, [CHECK, LOSE_RESOURCE]),
	]
	var p := _play(steps, ["sm"], {"ra": 1, "rb": 1}, [DANA])
	_spoil_all_that_is_handed_out(p)
	p.roll()
	_spoil_all_that_is_handed_out(p)
	for value: Variant in ["no", "encounter", "One.", "ra", "rb", "rb1", 1, "sm"]:
		p.say(value)
		_spoil_all_that_is_handed_out(p)
	p.ended("unpaid_cost")
	p.eq("costs", p.cause(["costs"]), [[CHECK, LOSE_RESOURCE]])
	p.eq("history lines", p.g.history().size(), 1)
	p.eq("archive", p.g.record()["archive"], ["rb1"])
	return p.finish()


func test_case_71_a_sentence_stays_in_the_history() -> String:
	var p := Play.new(_pack({1: [[WRITE_EXPERIMENT], [LOSE_EXPERIMENT, WRITE_ENCOUNTER]]},
			_wizard([], {"ra": 1, "pa": 0}), 2))
	p.roll()
	p.say_all(["One.", "pa"])
	p.roll()
	p.eq("events", p.say("experiment_1")["events"],
			[_entry_event("experiment_1", "lost"), _step_event(1, LOSE_EXPERIMENT, "done", true)])
	p.say_all(["Two.", "ra"])
	p.ended("prompt_limit")
	p.has("experiment_1", "state", "lost")
	p.eq("history", p.g.summary().get("history", []).map(func(line: Dictionary) -> Array:
			return [line["turn"], line["entry"], line["id"], line["text"]]),
			[[1, 1, "experiment_1", "One."], [2, 2, "encounter_1", "Two."]])
	return p.finish()


# --- Starting over ---


func test_case_72_and_73_starting_over() -> String:
	var pack := _pack({1: [[WRITE, CHECK, LOSE_RESOURCE]]}, _wizard(["sm"], {"ra": 1}))
	var untouched := pack.duplicate(true)
	var p := Play.new(pack)
	p.roll()
	p.say_all(["encounter", "One.", "ra", "sm"])
	p.ended("unpaid_cost")
	p.eq("the pack", pack, untouched)
	var again := Play.new(pack)
	p.eq("a new game", again.everything(), Play.new(untouched).everything())
	p.eq("its start", [again.g.marker(), again.g.count(), again.g._movement.used_counts(),
			again.g.history(), again.g.request(), again.g.state(), again.g.summary()],
			[1, 0, [0, 0, 0, 0, 0, 0, 0, 0], [], {}, "ready_to_roll", {}])
	# Case 73.
	var rolled: Dictionary = again.roll(5, 5)["roll"]
	p.eq("shown", [rolled.get("prompt"), rolled.get("entry")], [1, 1])
	again.say_all(["encounter", "One."])
	p.eq("numbering starts again", again.g.history().map(
			func(line: Dictionary) -> String: return line["id"]), ["encounter_1"])
	return p.finish() + again.finish()


func test_case_74_the_same_game_twice() -> String:
	var ends := []
	var p: Play
	for i: int in 2:
		p = Play.new(_blank_ritual(), 7)
		var rolls := []
		while p.g.state() == "ready_to_roll" and p.problems.is_empty():
			rolls.append(p.roll_dice()["roll"])
			p.play_on()
		ends.append([rolls, p.g.summary()])
	p.eq("the second game", ends[1], ends[0])
	return p.finish()


func test_changing_the_pack_later_does_not_reach_a_game() -> String:
	var pack := _pack({1: [[CHECK]]}, _wizard(["sm"], {"ra": 1}))
	var p := Play.new(pack)
	var before := p.everything()
	pack["prompts"][0]["entries"][0]["steps"].clear()
	pack["wizard"]["skills"][0]["name"] = "Changed"
	pack["wizard"]["relationships"][0]["entries"].clear()
	p.eq("everything", p.everything(), before)
	p.roll()
	p.asks("pay_cost", ["sm"])
	return p.finish()


# --- Cases left by traits-and-costs.md ---


func test_traits_case_28_and_29_costs_in_a_choice() -> String:
	var steps := [_choice(1, [LOSE_RESOURCE, LOSE_SKILL])]
	var p := _play(steps, ["sm", "rm", "t"])
	p.roll()
	p.say(1)
	p.asks("pay_cost", ["rm", "t"])
	p.say("t")
	p.eq("traits", [p.item("t").get("checked"), p.item("sm").get("lost"), p.item("rm").get("lost")],
			[true, false, false])
	var q := _play(steps, ["sm", "rm", "t"])
	q.roll()
	q.say(2)
	q.asks("pay_cost", ["sm"])
	return p.finish() + q.finish()


func test_traits_case_30_and_31_death_in_a_choice() -> String:
	var p := _play([_choice(1, [CHECK, LOSE_RESOURCE])], ["sm", "t"])
	p.checked(["sm", "t"])
	p.roll()
	p.ended("unpaid_cost")
	p.eq("cause", p.cause(["step_kind", "costs"]), ["choice", [CHECK, LOSE_RESOURCE]])
	p.eq("no request was made", p.last["events"], [])
	var q := _play([_choice(1, [LOSE_EXPERIMENT, LOSE_RESOURCE])], ["sm"])
	q.checked(["sm"])
	q.roll()
	q.ended("unpaid_cost")
	q.eq("costs", q.cause(["costs"]), [[LOSE_RESOURCE]])
	return p.finish() + q.finish()


func test_traits_case_32_33_and_34_what_is_offered() -> String:
	var p := _play([_choice(1, [LOSE_EXPERIMENT, LOSE_RESOURCE])], ["sm"], {"ra": 1, "pa": 1})
	p.checked(["sm"])
	p.roll()
	p.asks("choose_option", [1])

	var q := _play([_optional([CHECK])], ["sm", "t"])
	q.checked(["sm", "t"])
	q.roll()
	q.eq("steps", q.steps(), [[1, "optional", "skipped"]])
	q.eq("state", q.g.state(), "answering")

	var r := _play([_choice(1, [LOSE_EXPERIMENT, LOSE_TRADITION])], ["t"])
	r.checked(["t"])
	r.roll()
	r.asks("choose_option", [2])
	r.say_all([2, "t"])
	r.has("t", "lost", true)
	return p.finish() + q.finish() + r.finish()


# --- Cases left by projects-relationships-archive.md ---


func test_containers_case_22_23_and_24_the_uncheck() -> String:
	for answer: String in ["sg", "none"]:
		var p := _play([WRITE_EXPERIMENT], ["sm", "sg", "t"], {"ra": 1, "pa": 2})
		p.checked(["sm", "sg", "t"])
		p.roll()
		p.say_all(["One.", "pa"])
		p.has("pa", "state", "completed")
		p.asks("uncheck_after_completion", ["sg", "t", "none"],
				{"project_id": "pa", "step_kind": "create_entry", "step": 1})
		p.say(answer)
		# Declining the uncheck does not decline the step.
		p.eq("last event", p.last["events"].slice(-1),
				[_step_event(1, WRITE_EXPERIMENT, "done", true)])
		p.eq("still checked", [p.item("sg").get("checked"), p.item("t").get("checked")],
				[answer == "none", true])
		p.ready(1)
		if p.finish() != "":
			return p.finish()
	var q := _play([WRITE_EXPERIMENT], ["sm", "sg", "t"], {"ra": 1, "pa": 2})
	q.checked(["sm"])
	q.roll()
	q.say_all(["One.", "pa"])
	q.has("pa", "state", "completed")
	q.ready(1)
	return q.finish()


func test_containers_case_25_26_and_27_other_ways_to_complete() -> String:
	var p := _play([MOVE], ["t"], {"ra": 1, "pa": 2, "pc": 1})
	p.checked(["t"])
	p.roll()
	p.say_all(["pc1", "pa"])
	p.asks("uncheck_after_completion", ["t", "none"], {"step_kind": "move_entry"})
	p.say("t")
	p.eq("pc", [p.item("pc").get("state"), p.item("pc").get("entries")], ["active", []])

	var q := _play([MOVE], ["t"], {"ra": 1, "pa": 2, "px": 1})
	q.checked(["t"])
	q.arrange(LOSE_ANY_CONTAINER, ["px", "px1"])
	q.roll()
	q.asks("choose_entry", ["px1"])
	q.say_all(["px1", "pa"])
	q.has("pa", "state", "completed")
	q.eq("archive", q.g.record()["archive"], [])
	q.asks("uncheck_after_completion", ["t", "none"])

	var r := _play([REGAIN], ["t"], {"ra": 1, "pa": 2, "px": 1})
	r.checked(["t"])
	r.arrange(LOSE_EXPERIMENT, ["px1"])
	r.roll()
	r.say_all(["px1", "pa"])
	r.has("pa", "state", "completed")
	r.asks("uncheck_after_completion", ["t", "none"], {"step_kind": "regain_entry"})
	return p.finish() + q.finish() + r.finish()


func test_containers_case_28_an_uncheck_after_each_move() -> String:
	var p := _play([MOVE_TWO, _if("project_completed", [GAIN_RESOURCE])], ["sg", "t"],
			{"ra": 1, "pa": 2, "pc": 2, "px": 1, "py": 1})
	p.checked(["sg", "t"])
	p.arrange(LOSE_ANY_CONTAINER, ["px", "px1"])
	p.arrange(LOSE_ANY_CONTAINER, ["py", "py1"])
	p.roll()
	p.say_all(["px1", "pa"])
	p.asks("uncheck_after_completion", ["sg", "t", "none"], {"project_id": "pa"})
	p.say("sg")
	p.asks("choose_entry", ["py1", "none"])
	p.say_all(["py1", "pc"])
	p.asks("uncheck_after_completion", ["t", "none"], {"project_id": "pc"})
	p.say("t")
	p.asks("create_trait", [], {"trait_kind": "resource"})
	p.say({"name": "Coin", "type": "mundane"})
	p.asks("choose_entry_kind", ["experiment", "encounter"])
	return p.finish()


func test_containers_case_29_the_uncheck_pays_the_next_cost() -> String:
	var p := _play([WRITE_EXPERIMENT, CHECK], ["sg"], {"ra": 1, "pa": 2})
	p.checked(["sg"])
	p.roll()
	p.say_all(["One.", "pa", "sg"])
	p.asks("pay_cost", ["sg"])
	p.say("sg")
	p.ready(1)
	return p.finish()


func test_containers_case_47_and_48_the_count_in_a_condition() -> String:
	var condition := _if("more_relationships_than_experiments", [LOSE_RELATIONSHIP])
	# Two Relationships; an active and an archived Experiment; a completed Project,
	# a lost Experiment and an archived Encounter that must not matter.
	var p := _play([condition], [], {"ra": 1, "rb": 0, "rx": 1, "pa": 2, "pc": 2, "px": 1})
	p.arrange(LOSE_ANY_CONTAINER, ["rx", "rx1"])
	p.arrange(LOSE_ANY_CONTAINER, ["px", "px1"])
	p.arrange(LOSE_EXPERIMENT, ["pa2"])
	p.arrange(WRITE_EXPERIMENT, ["One.", "pc"])
	p.roll()
	p.eq("steps", p.steps(), [[1, "condition", "skipped"]])

	var q := _play([condition], [], {"ra": 1, "rb": 1, "pc": 2})
	q.arrange(WRITE_EXPERIMENT, ["One.", "pc"])
	q.roll()
	q.asks("give_up_container", ["ra", "rb"])
	q.eq("events", _said(q, ["ra", "none"]), [
		_container_event("ra", "given_up"), _entry_event("ra1", "lost"),
		_step_event(1, LOSE_RELATIONSHIP, "done", true, true),
		_step_event(1, condition, "done", true),
	])
	q.eq("state", q.g.state(), "answering")
	return p.finish() + q.finish()


func _said(p: Play, values: Array) -> Array:
	p.say_all(values)
	return p.last["events"]


# --- Data forms ---


## One turn with a skipped inner step, a declined optional, a completed Project and
## a container given up. The other forms are compared whole in cases 45 to 68.
func test_every_event_of_a_turn() -> String:
	var choice := {"kind": "choice", "pick": 1, "options": [[CHECK, LOSE_TRADITION], [GAIN_SKILL]]}
	var optional := _optional([GAIN_RESOURCE])
	var p := _play([choice, optional, WRITE_EXPERIMENT, LOSE_ANY_CONTAINER, MOVE_TWO],
			["sm", "sg"], {"ra": 1, "pa": 2, "pb": 2, "pc": 0})
	p.checked(["sg"])
	var events: Array = p.roll()["events"]
	p.eq("request", p.g.request(), {
		"kind": "choose_option", "step_kind": "choice", "step": 1, "picks_left": 1,
		"options": [
			{"number": 1, "step_kinds": ["check_skill", "lose_tradition"]},
			{"number": 2, "step_kinds": ["gain_skill"]},
		],
	})
	for value: Variant in [1, "sm", "no", "The jar sings.", "pa", "sg", "pb", "pb2", "none"]:
		events.append_array(p.say(value)["events"])
	p.eq("events", events, [
		_trait_event("sm", "check"),
		_step_event(1, CHECK, "done", true, true),
		_step_event(1, LOSE_TRADITION, "skipped", false, true),
		_step_event(1, choice, "done", true),
		_step_event(2, optional, "skipped", true, false, true),
		_entry_event("experiment_1", "placed"),
		_container_event("pa", "completed"),
		_trait_event("sg", "uncheck"),
		_step_event(3, WRITE_EXPERIMENT, "done", true),
		_container_event("pb", "given_up"),
		_entry_event("pb2", "saved"),
		_entry_event("pb1", "lost"),
		_step_event(4, LOSE_ANY_CONTAINER, "done", true),
		_step_event(5, MOVE_TWO, "skipped", true, false, true),
	])
	return p.finish()


func test_forms_of_results_and_the_record() -> String:
	var p := _play([CHECK, GAIN_TRADITION], ["sm", "rm"])
	p.eq("keys of the record", p.g.record().keys(),
			["traits", "containers", "entries", "archive", "slots"])
	p.eq("traits", p.g.record()["traits"], p.g._traits.all_traits())
	var result: Dictionary = p.g.roll_known(5, 5)
	p.eq("keys after a roll", result.keys(), ["error", "events", "roll"])
	p.eq("roll", result["roll"], {
		"error": "", "forward_die": 5, "back_die": 5, "move": 0, "from": 1, "prompt": 1,
		"entry": 1, "passed": [], "stopped_at_first": false, "went_past_last": false,
		"no_entries_left": false,
	})
	p.eq("request", p.g.request(), {
		"kind": "pay_cost", "step_kind": "check_skill", "step": 1,
		"options": [{"id": "sm", "action": "check", "substitute": false}],
	})
	p.eq("result of an answer", p.g.answer("sm"), {"error": "", "events": [
		_trait_event("sm", "check"), _step_event(1, CHECK, "done", true),
	]})
	p.eq("request", p.g.request(), {
		"kind": "create_trait", "step_kind": "gain_tradition", "step": 2, "options": [],
		"trait_kind": "tradition", "type": "magical",
	})
	p.say({"name": "Smoke"})
	p.eq("events", p.last["events"],
			[_trait_event("tradition_1", "gain"), _step_event(2, GAIN_TRADITION, "done", true)])
	return p.finish()


func test_a_new_heir() -> String:
	var p := _play([{"kind": "create_character", "if_none_fits": false}], [], {"ra": 1}, [WREN])
	p.roll()
	p.asks("create_character", [], {"type": "", "disposition": "", "may_be_heir": true})
	p.refuses({"name": "Ivo", "type": "mundane", "disposition": "neutral", "is_heir": true},
			"bad_value")
	p.say({"name": "Ivo", "type": "magical", "disposition": "neutral", "is_heir": true})
	p.has("character_1", "is_heir", true)
	p.has("wren", "is_heir", false)
	return p.finish()


# --- Starting with a wizard, lines and limits ---


func test_a_wizard_lines_and_limits_can_be_given() -> String:
	var pack := _pack({1: [[WRITE_ENCOUNTER]]}, _wizard(["sm"], {"ra": 1}))
	var line := {"turn": 0, "prompt": 0, "entry": 0, "id": "rb1", "kind": "encounter", "text": "Old."}
	var p := Play.new(pack)
	p.g = GameScript.new(pack, p.rng, _wizard(["tg"], {"rb": 1}), [line], {"ENTRY_TEXT_MAX_LENGTH": 3})
	p.eq("traits", p.g.record()["traits"].map(func(item: Dictionary) -> String: return item["id"]), ["tg"])
	p.roll()
	p.refuses("Four", "text_too_long")
	p.say("New")
	p.eq("lines", p.g.history().map(func(written: Dictionary) -> Array:
			return [written["turn"], written["text"]]), [[0, "Old."], [1, "New"]])
	# A limit that is not given is that of balance.gd.
	p.eq("slots", p.g.limits()["MAX_ACTIVE_CONTAINERS"], Balance.MAX_ACTIVE_CONTAINERS)
	return p.finish()


# --- The script itself ---


## The numbers of balance.gd and of any prompt all have a digit above 1, but for
## limits of 1, which cannot be told from ordinary code.
func test_the_script_holds_no_limits_and_no_scene() -> String:
	var code := ""
	for line: String in FileAccess.get_file_as_string("res://scripts/sim/game.gd").split("\n"):
		code += line.get_slice("#", 0) + "\n"
	var number := RegEx.create_from_string("\\b(?:[2-9]|\\d{2,})\\b").search(code)
	if number != null:
		return "game.gd holds the number " + number.get_string()
	for word: String in ["Node", ".tscn", "randi", "randf", "randomize", "RandomNumberGenerator.new"]:
		if code.contains(word):
			return "game.gd uses " + word
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
