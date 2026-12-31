extends RefCounted
## The two deaths and what follows them, played through the game: cases 1 to 17 and 107 to
## 110 of hub/specs/succession.md, section 13. The words "Bare", "usual answers" and
## "Spread" are those of that section, and P(2), R(1) are written {"pa": 2, "ra": 1}.
##
## The other files named test_game_succession_... use the class Line and the static
## functions here. After every action a Line checks what must hold in every case: the last
## point before the case tables, case 14 at every death, case 67, that the data fits a save,
## and that a game made from it shows the same request.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const States := preload("res://tests/succession_states.gd")
const GameScript := preload("res://scripts/sim/game.gd")

const DIE := {"kind": "die"}
const CHECK := State.CHECK
const LOSE_RESOURCE := State.LOSE_RESOURCE
const GAIN_SKILL := State.GAIN_SKILL
const GAIN_RESOURCE := State.GAIN_RESOURCE
const GAIN_TRADITION := State.GAIN_TRADITION
const WRITE_EXPERIMENT := State.WRITE_EXPERIMENT
const WRITE_ENCOUNTER := State.WRITE_ENCOUNTER
const LOSE_RELATIONSHIP := State.LOSE_RELATIONSHIP
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const MORE_RELATIONSHIPS := {
	"kind": "condition", "when": "more_relationships_than_experiments",
	"steps": [LOSE_RELATIONSHIP],
}
const COMPLETED := {"kind": "condition", "when": "project_completed", "steps": [GAIN_RESOURCE]}
const ORLA := {"name": "Orla", "type": "magical", "disposition": "neutral"}
const NEW := {"option": "new", "name": "Somewhere new"}
const TEXT := "I write it down; the lamp goes out."

var _script_errors := Shared.ScriptErrors.new()


## A game of a line of wizards.
class Line extends "res://tests/test_saved_game_reload.gd".Filed:
	## Which answers succeed() gives.
	var spread := false
	var into_kept := false  # the Experiment goes in the kept Project
	## How many deaths there were.
	var deaths := 0
	## What the prompt entry's own data was at the first question of a succession.
	var _at_death := []
	var _untouched := {}

	func _init(with_pack: Dictionary, with_wizard: Dictionary = {}, lines: Array = [],
			with_limits: Dictionary = {}) -> void:
		super(with_pack, 1, with_wizard, lines, with_limits)
		_untouched = _never_changed()

	func _never_changed() -> Dictionary:
		return {"generator": rng.state, "limits": g.limits(), "prompts": g._prompts.duplicate(true),
				"pack": g._succession_data.duplicate(true) if g.has_succession_data() else {}}

	func everything() -> Dictionary:
		return super().merged({"data": g.to_data(), "line": g.line(), "slots": slots()})

	func _accept(what: String, result: Dictionary) -> Dictionary:
		var accepted := super(what, result)
		_check(what)
		return accepted

	func _check(what: String) -> void:
		eq("generator, limits and pack after " + what, _never_changed(), _untouched)
		var now: Dictionary = g.to_data()
		var asked: Dictionary = g.request()
		var is_on: bool = not g.succession().is_empty()
		eq("a request of a succession after " + what, asked.get("step_kind", "") == "succession", is_on)
		if not is_on and active().size() > slots():
			problems.append("%d containers in %d slots after %s" % [active().size(), slots(), what])
		for event: Dictionary in last["events"]:
			if event["event"] == "wizard" and event["change"] == "died":
				deaths += 1
				_check_case_14(now)
		if is_on:
			_check_question(now, asked)
		_at_death = [now["lists"], now["visit"], g.line().size()] if is_on else []

		var saved := data()
		eq("what is not plain after " + what, not_plain(saved), "")
		saved = through_json(saved)
		eq("the data fits a save after " + what, SaveCheck.fits(saved), true)
		var again = GameScript.from_data(saved["pack"], rng, saved["wizard"], saved["limits"], saved["game"])
		eq("request of a game made from it after " + what, again.request(), asked)
		eq("its state after " + what, again.to_data(), now)

	func _check_case_14(data: Dictionary) -> void:
		eq("containers.asking at a death", data["containers"]["asking"], "")
		for entry: Dictionary in g.record()["entries"]:
			eq("%s is pending at a death" % entry["id"], entry["state"] == "pending", false)

	func _check_question(data: Dictionary, asked: Dictionary) -> void:
		eq("step", asked["step"], data["visit"]["position"])
		eq("an entry was created", data["visit"]["entry_created"], true)
		eq("nobody is the Heir", g._traits.living_heir(), {})
		# The lists and the visit stay as they were at the death.
		if not _at_death.is_empty() and _at_death[2] == g.line().size():
			eq("lists and visit in a succession", [data["lists"], data["visit"]], _at_death.slice(0, 2))
		if not asked["kind"] in ["create_trait", "write_entry", "place_entry"]:
			eq("number and total", [asked["number"], asked["total"]], [1, 1])
		if asked["kind"] == "give_up_container":
			eq("too_many", asked["too_many"], active().size() - slots())
			eq("no_room", asked["no_room"], false)
			for option: Dictionary in asked["options"]:
				eq("ends_game", option["ends_game"], false)

	# Playing.

	func usual_answer() -> Variant:
		var asked: Dictionary = g.request()
		match asked["kind"]:
			"create_trait":
				return {"name": "Skill %d of wizard %d" % [asked["number"], g.line().size()],
						"type": "mundane" if asked["type"] == "" else asked["type"]}
			"write_entry":
				return TEXT
			"place_entry":
				var joins := into_kept
				if asked["succession_step"] == 3:
					joins = asked["number"] > 1 and not spread
				return asked["options"][0] if joins else NEW
		return option_ids(asked)[0]

	## Gives the usual answers until this kind of question is open, or to the end of this
	## succession. Returns the kinds of the questions answered.
	func succeed(until: String = "", number: int = 1) -> Array:
		var wizard_now: int = g.line().size()
		var kinds := []
		eq("a succession is on", g.succession().is_empty(), false)
		while not g.succession().is_empty() and g.line().size() == wizard_now and problems.is_empty():
			var asked: Dictionary = g.request()
			if asked["kind"] == until and asked["number"] == number:
				return kinds
			kinds.append(asked["kind"])
			say(usual_answer())
		if until != "":
			problems.append("%s %d was not asked" % [until, number])
		return kinds

	# Looking.

	func slots() -> int:
		return g.record()["slots"]

	func active(kind: String = "") -> Array:
		return ids_of("containers", func(box: Dictionary) -> bool:
			return box["state"] == "active" and kind in ["", box["kind"]])

	func ids_of(list: String, which: Callable) -> Array:
		return g.record()[list].filter(which).map(
				func(item: Dictionary) -> String: return item["id"])

	func held(kind: String) -> Array:
		return ids_of("traits", func(item: Dictionary) -> bool:
			return item["kind"] == kind and not item["lost"])

	func names() -> Array:
		return g.line().map(func(wizard_of_it: Dictionary) -> String: return wizard_of_it["name"])

	## The question is one of the succession, in this step.
	func asks_in(step: int, kind: String, options: Array, fields: Dictionary = {}) -> void:
		asks(kind, options, {"step_kind": "succession", "succession_step": step}.merged(fields))

	func over_event() -> Dictionary:
		for event: Dictionary in last["events"]:
			if event["event"] == "succession_over":
				return event
		return {}


# --- Starts, for the other files too ---


## The ready-made wizard with exactly these containers and this many Traditions. "ra": 2
## is a Relationship with the entries ra1 and ra2, and "pa" a Project.
static func wizard(containers: Dictionary, traditions: int = 1) -> Dictionary:
	var made := States.Shared.ritual_wizard()
	made["relationships"] = []
	made["projects"] = []
	for id: String in containers:
		made["relationships" if id[0] == "r" else "projects"].append({
			"id": id, "name": "Name of " + id,
			"entries": range(1, containers[id] + 1).map(func(n: int) -> Dictionary:
				return {"id": "%s%d" % [id, n], "text": "Text %d of %s" % [n, id]}),
		})
	made["traditions"] = made["traditions"].slice(0, traditions)
	for n: int in range(2, traditions + 1):
		made["traditions"].append({"id": "t%d" % n, "name": "Tradition %d" % n, "linked_id": "read_the_room"})
	return made


static func bare(skills: int = 0) -> Dictionary:
	var made := States.bare(true)
	made["skills"] = States.Shared.ritual_wizard()["skills"].slice(0, skills)
	return made


## The pack S whose entries have these steps, with two more that have none.
static func pack(entries: Array, with_wizard: Dictionary = {}) -> Dictionary:
	var made := States.pack(entries[0], with_wizard)
	for i: int in range(1, entries.size()):
		made["prompts"][0]["entries"].insert(i, {"text": "A bell rings.", "steps": entries[i]})
	return made


## A game of the pack S, after the roll that opens its first entry.
static func rolled(steps: Array, with_wizard: Dictionary = {}, slots: int = 5) -> Line:
	var p := new_game([steps], with_wizard, slots)
	p.roll()
	return p


static func new_game(entries: Array, with_wizard: Dictionary = {}, slots: int = 5) -> Line:
	return Line.new(pack(entries, with_wizard), {}, [], {"MAX_ACTIVE_CONTAINERS": slots})


static func heir(name: String) -> Dictionary:
	return ORLA.merged({"name": name, "is_heir": true}, true)


static func choice(picks: int, options: Array) -> Dictionary:
	return {"kind": "choice", "pick": picks, "options": options}


static func death(reason: String, cause: Dictionary = {}, entry: int = 1, turn: int = 1) -> Dictionary:
	return {"reason": reason, "cause": cause, "prompt": 1, "entry": entry, "turn": turn}


static func unpaid(step_kind: String) -> Dictionary:
	return {"reason": "unpaid_cost", "step_kind": step_kind, "filters": {}}


# --- An unpaid cost ---


func test_cases_1_and_2_an_unpaid_cost() -> String:
	var p := rolled([WRITE_EXPERIMENT, CHECK, GAIN_RESOURCE], bare())
	p.say_all([TEXT, NEW])
	p.eq("request", p.g.request(), {
		"kind": "create_trait", "step_kind": "succession", "step": 2, "succession_step": 2,
		"number": 1, "total": 3, "options": [], "trait_kind": "skill", "type": "",
	})
	p.eq("line", p.g.line(), [
		{"name": "", "character_id": "", "death": death("unpaid_cost", unpaid("check_skill"))},
		{"name": "Wren", "character_id": "wren", "death": {}},
	])
	p.eq("count", p.g.count(), 0)
	p.eq("succession", p.g.succession(), {
		"stage": "skills", "number": 1, "traditions_held": 0, "margin_at_death": -1,
		"goes_on": false, "project_completed": false,
	})
	# Case 2.
	p.eq("asked", p.succeed(), ["create_trait", "create_trait", "create_trait", "write_entry",
			"place_entry", "write_entry", "place_entry", "keep_project", "write_entry", "place_entry"])
	p.ready(1)
	p.eq("deaths", p.deaths, 1)
	p.eq("Resources", p.held("resource"), [])
	p.eq("shown", p.roll()["roll"]["entry"], 2)
	return p.finish()


func test_case_3_a_choice_with_nothing_that_can_pay() -> String:
	var p := rolled([choice(1, [[CHECK], [LOSE_RESOURCE]])], bare())
	p.asks_in(2, "create_trait", [], {"step": 1})
	p.eq("death", p.g.line()[0]["death"], death("unpaid_cost",
			unpaid("choice").merged({"costs": [CHECK, LOSE_RESOURCE]})))
	p.succeed()
	p.ready(1)
	p.eq("deaths", p.deaths, 1)
	return p.finish()


func test_case_4_the_second_pick_kills() -> String:
	var p := rolled([choice(2, [[CHECK], [LOSE_RESOURCE]]), GAIN_SKILL], bare(1))
	p.say_all([1, "read_the_room"])
	p.asks_in(2, "create_trait", [], {"step": 1})
	p.succeed()
	p.ready(1)
	p.has("read_the_room", "lost", true)
	p.has("read_the_room", "checked", true)
	p.eq("Skills", p.held("skill"), ["skill_1", "skill_2", "skill_3"])
	p.eq("deaths", p.deaths, 1)
	return p.finish()


func test_case_5_every_level_is_skipped() -> String:
	var steps := [choice(1, [[WRITE_EXPERIMENT, LOSE_RESOURCE, GAIN_SKILL], [GAIN_SKILL]]), GAIN_TRADITION]
	var p := rolled(steps, bare())
	p.say_all([1, TEXT, NEW])
	p.succeed()
	p.ready(1)
	p.eq("Skills", p.held("skill").size(), 3)
	p.eq("Traditions", p.held("tradition"), [])

	# The same in an optional inside a true condition, with picks left outside.
	var cost := {"kind": "optional", "steps": [GAIN_RESOURCE, LOSE_RESOURCE, CHECK, GAIN_SKILL]}
	var condition := {"kind": "condition", "when": "more_relationships_than_experiments", "steps": [cost, GAIN_SKILL]}
	var q := rolled([choice(2, [[condition, GAIN_SKILL], [GAIN_SKILL]]), GAIN_TRADITION],
			bare().merged({"projects": []}, true))
	q.say_all([1, "yes", {"name": "Coin", "type": "mundane"}, "resource_1"])
	q.eq("cause", q.g.line()[0]["death"]["cause"], unpaid("check_skill"))
	q.succeed()
	q.ready(1)
	q.eq("Skills", q.held("skill").size(), 3)
	q.eq("deaths", [p.deaths, q.deaths], [1, 1])
	return p.finish() + q.finish()


# --- "You die" ---


func test_case_6_the_new_wizard_carries_out_the_rest() -> String:
	var p := rolled([DIE, GAIN_RESOURCE])
	p.eq("line", p.g.line(), [
		{"name": "", "character_id": "", "death": death("prompt_death")},
		{"name": "Wren", "character_id": "wren", "death": {}},
	])
	p.eq("goes on", p.g.succession()["goes_on"], true)
	p.succeed()
	p.asks("create_trait", [], {"step": 2, "step_kind": "gain_resource", "trait_kind": "resource"})
	p.eq("a field of a succession is there", p.g.request().has("succession_step"), false)
	p.eq("count", p.g.count(), 0)
	p.say({"name": "Coin", "type": "mundane"})
	p.ready(1)
	p.eq("deaths", p.deaths, 1)
	return p.finish()


func test_case_7_die_as_the_last_step() -> String:
	var p := rolled([WRITE_ENCOUNTER, DIE])
	p.say_all([TEXT, "family"])
	p.succeed()
	p.ready(1)
	var q := rolled([DIE])
	q.succeed()
	q.ready(1)
	q.eq("deaths", [p.deaths, q.deaths], [1, 1])
	return p.finish() + q.finish()


func test_case_8_die_in_a_choice() -> String:
	var p := rolled([choice(2, [[DIE], [GAIN_SKILL]])])
	p.say(1)
	p.succeed()
	p.asks("choose_option", [1, 2], {"picks_left": 1, "step": 1, "step_kind": "choice"})
	p.eq("count", p.g.count(), 0)
	p.say(1)
	p.ended("prompt_death")
	p.eq("events", p.last["events"], [{"event": "wizard", "number": 2, "change": "died"}])
	p.eq("deaths", p.deaths, 2)

	# The rest of the option comes first, then the options are worked out again for Wren.
	var q := rolled([choice(2, [[DIE, GAIN_RESOURCE], [{"kind": "lose_skill"}], [State.LOSE_ENCOUNTER]])],
			bare(1))
	q.asks("choose_option", [1, 2, 3])
	q.say(1)
	q.succeed()
	q.asks("create_trait", [], {"step_kind": "gain_resource"})
	q.say({"name": "Coin", "type": "mundane"})
	q.asks("choose_option", [1, 2, 3], {"picks_left": 1})
	q.say(2)
	q.asks("pay_cost", ["skill_1", "skill_2", "skill_3"])
	q.say("skill_1")
	q.ready(1)
	return p.finish() + q.finish()


func test_case_9_die_in_an_optional() -> String:
	var steps := [{"kind": "optional", "steps": [DIE, GAIN_SKILL]}]
	var p := rolled(steps)
	p.say("yes")
	p.succeed()
	p.asks("create_trait", [], {"step_kind": "gain_skill", "step": 1})
	p.say({"name": "Hum", "type": "magical"})
	p.ready(1)
	p.eq("Skills", p.held("skill").size(), 4)
	p.eq("deaths", p.deaths, 1)
	var q := rolled(steps)
	q.say("no")
	q.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
	q.eq("wizards", q.names(), [""])
	q.eq("deaths", q.deaths, 0)
	return p.finish() + q.finish()


func test_case_10_die_in_a_condition() -> String:
	var p := rolled([WRITE_EXPERIMENT, {"kind": "condition", "when": "project_completed",
			"steps": [DIE, GAIN_TRADITION]}], wizard({"pa": 2, "ra": 1}))
	p.say_all([TEXT, "pa"])
	p.asks_in(2, "create_trait", [], {"step": 2})
	p.succeed()
	p.asks("create_trait", [], {"step_kind": "gain_tradition", "step": 2})
	p.say({"name": "Smoke"})
	p.ready(1)
	p.eq("deaths", p.deaths, 1)
	return p.finish()


func test_case_11_die_twice_with_one_heir() -> String:
	var p := rolled([DIE, DIE])
	p.succeed()
	p.ended("prompt_death")
	p.eq("count", p.g.count(), 0)
	p.eq("deaths in the line", p.g.line().map(func(one: Dictionary) -> Dictionary: return one["death"]),
			[death("prompt_death"), death("prompt_death")])
	p.eq("summary", p.summed_up(["cause", "prompt", "entry", "count", "line"]), [{}, 1, 1, 0, p.g.line()])
	p.eq("deaths", p.deaths, 2)
	return p.finish()


func test_case_12_two_successions_in_one_prompt_entry() -> String:
	var p := rolled([DIE, MAKE_MAGICAL, DIE])
	p.succeed()
	p.asks("create_character", [], {"may_be_heir": true})
	p.say(heir("Orla"))
	p.asks_in(2, "create_trait", [], {"step": 3})
	p.succeed()
	p.ready(1)
	p.eq("wizards", p.names(), ["", "Wren", "Orla"])
	p.eq("ids", p.g.line()[2]["character_id"], "character_1")
	p.eq("deaths", p.deaths, 2)
	p.eq("who wrote", p.g.history().map(func(line: Dictionary) -> int: return line["wizard"]),
			[2, 2, 2, 3, 3, 3])
	return p.finish()


func test_case_13_a_choice_with_die_does_not_kill() -> String:
	var p := rolled([choice(1, [[CHECK], [DIE]])], bare())
	p.asks("choose_option", [2], {"step_kind": "choice"})
	p.eq("line", p.g.line(), [{"name": "", "character_id": "", "death": {}}])
	p.say(2)
	p.succeed()
	p.ready(1)
	return p.finish()


# --- Conditions leave the succession out ---


func test_case_15_a_project_completed_in_the_succession() -> String:
	var problems := ""
	for complete: bool in [false, true]:
		var p := rolled([DIE, COMPLETED], wizard({"pa": 2 if complete else 1, "ra": 1}))
		p.into_kept = complete
		p.succeed()
		p.has("pa", "state", "completed" if complete else "active")
		p.eq("steps", p.steps(), [[1, "die", "done"], [2, "condition", "skipped"]])
		p.ready(1)
		problems += p.finish()
	return problems


func test_case_16_a_project_completed_before_the_death() -> String:
	var p := rolled([WRITE_EXPERIMENT, DIE, COMPLETED], wizard({"pa": 2, "ra": 1}))
	p.say_all([TEXT, "pa"])
	p.succeed()
	p.asks("create_trait", [], {"step_kind": "gain_resource", "step": 3})
	return p.finish()


func _case_17(entries: Array) -> Line:
	var p := new_game(entries, wizard({"ra": 1, "pa": 2}))
	p.spread = true
	p.into_kept = true
	p.roll()
	p.eq("margin at the death", p.g.succession()["margin_at_death"], -1)
	p.succeed()
	p.eq("ignored", p.g.to_data()["visit"]["margin_ignored"], 3)
	p.eq("the record", p.g._containers.counts(), {"relationships": 2, "projects": 0, "experiments": 0, "encounters": 2})
	p.ready(1)
	return p


func test_case_17_the_margin_is_that_of_the_death() -> String:
	var p := _case_17([[DIE, MORE_RELATIONSHIPS]])
	p.eq("steps", p.steps(), [[1, "die", "done"], [2, "condition", "skipped"]])
	return p.finish()


func test_case_109_a_new_visit_looks_at_the_record() -> String:
	var p := _case_17([[DIE], [MORE_RELATIONSHIPS]])
	p.roll()
	p.eq("ignored", p.g.to_data()["visit"]["margin_ignored"], 0)
	p.asks("give_up_container", ["relationship_1", "relationship_2"], {"step": 1})
	return p.finish()


func _spread_107(steps: Array) -> Line:
	var p := rolled(steps, wizard({"ra": 1, "rb": 1, "pa": 1}))
	p.spread = true
	p.eq("margin at the death", p.g.succession()["margin_at_death"], 1)
	p.succeed()
	return p


func test_case_107_it_stays_true() -> String:
	var p := _spread_107([DIE, MORE_RELATIONSHIPS])
	p.eq("request", p.g.request(), {
		"kind": "give_up_container", "step_kind": "lose_container", "step": 2, "no_room": false,
		"options": [{"id": "relationship_1", "ends_game": false}, {"id": "relationship_2", "ends_game": false}],
	})
	# Also where an outer step is judged by it.
	var q := _spread_107([DIE, {"kind": "optional", "steps": [MORE_RELATIONSHIPS]}])
	q.asks("accept_optional", ["yes", "no"])
	return p.finish() + q.finish()


func test_case_108_what_comes_after_counts() -> String:
	var p := _spread_107([DIE, WRITE_EXPERIMENT, MORE_RELATIONSHIPS])
	p.say_all([TEXT, "pa"])
	p.eq("steps", p.steps(), [[2, "create_entry", "done"], [3, "condition", "skipped"]])
	p.ready(1)
	return p.finish()


func test_case_110_both_successions_are_ignored() -> String:
	var p := _spread_107([DIE, MAKE_MAGICAL, DIE, MORE_RELATIONSHIPS])
	p.say(heir("Orla"))
	p.succeed()
	p.asks("give_up_container", ["relationship_3", "relationship_4"], {"step": 4})
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
