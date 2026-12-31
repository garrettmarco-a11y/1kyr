extends RefCounted
## The practice pack played through with the rules only: cases 7 to 17 of
## hub/specs/practice-pack.md, section 10. Those of its files are in test_practice_pack.gd,
## and those with a scene in test_practice_option.gd and test_practice_folders.gd.

const Whole := preload("res://tests/test_whole_lines_play.gd")

const PACK := "res://assets/packs/practice"
## The rolls of case 7 by seed: d10 and d6.
const ROLLS := {
	1: [[8, 1], [10, 5], [10, 6], [6, 6], [2, 6]],
	2: [[1, 4], [9, 3], [6, 5], [7, 5], [1, 1]],
	3: [[5, 1], [2, 4], [4, 4], [5, 1], [10, 5]],
}
const SKILLS := ["trim_a_wick", "fill_in_forms", "call_a_fog"]
const RESOURCES := ["lamp_room", "good_oil", "patient_lens"]
const TRADITIONS := ["lamp_lore", "fog_speech"]
const RANDOM_GAMES := 20

var _script_errors := Whole.Shared.ScriptErrors.new()


## A practice game that is given the usual answers of section 10. As everywhere, instead and
## into_kept change some of them.
class Practice extends "res://tests/test_whole_lines_play.gd".Player:
	var ona_is_heir := true
	var _sentences := 0

	func _init(with_seed: int = 1) -> void:
		var loaded := PackLoader.new().load_pack(PACK)
		super(loaded["pack"], with_seed)
		eq("mistakes in the pack", loaded["errors"], [])

	func next_answer() -> Variant:
		var asked: Dictionary = g.request()
		var in_succession: bool = asked["step_kind"] == "succession"
		match asked["kind"]:
			"write_entry":
				_sentences += 1
				return "Sentence %d" % _sentences
			"create_trait":
				if in_succession:
					return {"name": "Skill " + "ABC"[asked["number"] - 1], "type": "mundane"}
				return {"name": "A Spare Wick", "type": "mundane", "stationary": false}
			"create_character":
				return {"name": "Ona", "type": "magical", "disposition": "friendly", "is_heir": ona_is_heir}
			"choose_entry_kind":
				return "encounter"
			"place_entry":
				if in_succession and asked["succession_step"] == 3 and asked["number"] == 1:
					return {"option": "new", "name": "New Ties"}
				if in_succession and asked["succession_step"] == 4 and not into_kept:
					return {"option": "new", "name": "New Work"}
		# The first option anywhere else.
		return super() if instead.has(asked["kind"]) else option_ids(asked)[0]

	## Rolls, and checks which entry of prompt 1 is shown.
	func turn(entry: int) -> void:
		var rolled: Dictionary = roll_dice().get("roll", {})
		eq("shown", [rolled.get("prompt"), rolled.get("entry")], [1, entry])

	## Turns up to and including this one, each played to its end.
	func turns(last_one: int) -> void:
		for entry: int in range(g.count() + 1, last_one + 1):
			turn(entry)
			to_the_end_of_the_prompt()

	func kinds_since(start: int) -> Array:
		return asked_kinds.slice(start)

	func ends_well() -> void:
		ended("prompt_limit")
		eq("count", g.count(), 5)
		eq("wizards", names(), ["", "Bram", "Ona"])
		eq("deaths", g.line().map(func(one: Dictionary) -> Array:
			return [one["death"].get("reason"), one["death"].get("entry")]),
			[["prompt_death", 2], ["prompt_death", 4], [null, null]])


# --- The order of events ---


func test_case_7_three_seeds() -> String:
	var problems := ""
	for with_seed: int in ROLLS:
		var p := Practice.new(with_seed)
		var rolls := []
		var deaths := []
		for entry: int in range(1, 6):
			p.turn(entry)
			rolls.append([p.last["roll"].get("forward_die"), p.last["roll"].get("back_die")])
			deaths.append(p.deaths)
			p.to_the_end_of_the_prompt()
		p.eq("rolls of seed %d" % with_seed, rolls, ROLLS[with_seed])
		p.eq("deaths after each roll", deaths, [0, 1, 1, 2, 2])
		p.ends_well()
		p.eq("prices", p.prices, ["tradition", "slot"])
		p.eq("slots", p.slots(), 4)
		problems += p.finish()
	return problems


func test_case_8_the_history() -> String:
	var p := Practice.new()
	p.turns(5)
	var column := func(field: String) -> Array:
		return p.g.history().map(func(line: Dictionary) -> Variant: return line[field])
	var turns := [1, 2, 2, 2, 3, 4, 4, 4, 5]
	p.eq("prompt", column.call("prompt"), [1, 1, 1, 1, 1, 1, 1, 1, 1])
	p.eq("wizard", column.call("wizard"), [1, 2, 2, 2, 2, 3, 3, 3, 3])
	p.eq("turn", column.call("turn"), turns)
	p.eq("entry", column.call("entry"), turns)
	p.eq("text", column.call("text"), range(1, 10).map(func(n: int) -> String: return "Sentence %d" % n))
	return p.finish()


func test_cases_9_and_10_the_first_succession() -> String:
	var p := Practice.new()
	p.turns(1)
	p.has("trim_a_wick", "checked", true)
	p.has("the_village", "entries", ["tam_brings_bread", "encounter_1"])
	p.turn(2)
	p.asks_in(2, "create_trait", [], {"step": 1, "number": 1, "total": 3})
	p.to("keep_project", 4)
	p.asks_in(4, "keep_project", ["guide_a_ship_inland", "teach_the_fog_manners"])
	p.to("choose_trait", 5)
	p.asks_in(5, "choose_trait", TRADITIONS)
	p.say(p.next_answer())
	p.has("lamp_lore", "lost", true)
	p.has("fog_speech", "lost", false)
	p.eq("slots", p.slots(), 5)

	# Case 10: the rest is asked of Bram.
	p.eq("wizards", p.names(), ["", "Bram"])
	p.asks("create_trait", [], {"step": 2, "step_kind": "gain_resource", "trait_kind": "resource"})
	p.eq("count", p.g.count(), 1)
	p.say(p.next_answer())
	p.has("resource_1", "name", "A Spare Wick")
	# His own Skills, and Fog Speech, the Tradition that is left.
	p.asks("pay_cost", ["skill_1", "skill_2", "skill_3", "fog_speech"], {"step": 3, "step_kind": "check_skill"})
	p.say(p.next_answer())
	p.ready(2)
	p.eq("closing entries", p.steps(), [[3, "check_skill", "done"]])
	p.eq("Heirs", p.ids_of("traits", func(item: Dictionary) -> bool: return item.get("is_heir", false)), [])
	return p.finish()


func test_cases_11_and_12_the_second_succession() -> String:
	var p := Practice.new()
	p.turns(3)
	p.eq("slots before", p.slots(), 5)
	p.turn(4)
	var before := p.asked_kinds.size()
	p.to("keep_project", 4, 1, 3)
	p.asks_in(4, "keep_project", ["guide_a_ship_inland", "project_1"])
	p.has("project_1", "name", "New Work")
	p.to_the_end_of_the_prompt()
	p.eq("a Tradition was asked for", p.kinds_since(before).has("choose_trait"), false)
	p.eq("slots", p.slots(), 4)
	p.has("fog_speech", "lost", false)

	# Case 12: the succession was all of this prompt.
	p.ready(4)
	p.eq("closing entries", p.kinds_since(before).has("choose_entry_kind"), false)
	p.turn(5)
	p.asks("choose_entry_kind", ["experiment", "encounter"], {"step": 1, "step_kind": "create_entry"})
	p.to_the_end_of_the_prompt()
	p.ends_well()
	return p.finish()


## Both Experiments go in the kept Project. What was paid with in 1a may be a Tradition.
func _case_13(paid_with: String) -> Practice:
	var p := Practice.new()
	p.into_kept = true
	p.instead = {"pay_cost": paid_with}
	p.turns(1)
	p.has(paid_with, "checked", true)
	p.instead = {}
	p.turns(2)
	p.eq("the first price", [p.prices, p.slots()], [["tradition"], 5])
	p.has("lamp_lore", "lost", true)
	p.turns(3)
	p.turn(4)
	p.to("keep_project", 4, 1, 3)
	p.asks_in(4, "keep_project", ["guide_a_ship_inland"])
	p.eq("Experiments in it", p.item("guide_a_ship_inland")["entries"].size(), 2)
	return p


func _case_13_ends(p: Practice) -> String:
	p.has("guide_a_ship_inland", "state", "completed")
	p.eq("the second price", [p.prices, p.slots()], [["tradition", "none"], 5])
	p.has("fog_speech", "lost", false)
	p.ready(4)
	p.turns(5)
	p.ends_well()
	return p.finish()


func test_case_13_the_second_succession_costs_nothing() -> String:
	var p := _case_13("trim_a_wick")
	var before := p.asked_kinds.size()
	p.to_the_end_of_the_prompt()
	p.eq("asked", p.kinds_since(before), ["keep_project", "write_entry", "place_entry"])
	return _case_13_ends(p)


func test_case_14_fog_speech_may_be_unchecked() -> String:
	var problems := ""
	for unchecked: String in ["fog_speech", "none"]:
		var p := _case_13("fog_speech")
		p.to("uncheck_after_completion", 4, 1, 3)
		p.asks_in(4, "uncheck_after_completion", ["fog_speech", "none"], {"project_id": "guide_a_ship_inland"})
		p.say(unchecked)
		p.has("fog_speech", "checked", unchecked == "none")
		problems += _case_13_ends(p)
	return problems


func test_case_15_any_answers() -> String:
	var answers := RandomNumberGenerator.new()
	var problems := ""
	var second_prices := {}
	for with_seed: int in range(1, RANDOM_GAMES + 1):
		answers.seed = 2000 + with_seed
		var p := Practice.new(with_seed)
		for entry: int in range(1, 6):
			p.turn(entry)
			while p.g.state() == "answering" and p.problems.is_empty():
				p.say(Whole.Player.picked_answer(p.g.request(), answers))
		p.ended("prompt_limit")
		p.eq("count, deaths and wizards", [p.g.count(), p.deaths, p.g.line().size()], [5, 2, 3])
		p.eq("give_up_container was asked", p.asked_kinds.has("give_up_container"), false)
		p.eq("the first price", p.prices.front(), "tradition")
		# Player has checked that "none" means that a Project was completed.
		p.eq("the second is a slot or nothing", p.prices.back() in ["slot", "none"], true)
		second_prices[p.prices.back()] = true
		if p.finish() != "":
			problems += "\n    seed %d: %s" % [with_seed, p.finish()]
	return problems if second_prices.size() == 2 else problems + "\n    only %s" % [second_prices]


func test_case_16_every_way_to_pay_in_1a() -> String:
	var payments := []
	for option: int in [1, 2]:
		for id: String in (SKILLS if option == 1 else RESOURCES) + TRADITIONS:
			payments.append([option, id])
	var problems := ""
	for payment: Array in payments:
		var p := Practice.new()
		p.instead = {"choose_option": payment[0], "pay_cost": payment[1]}
		p.turn(1)
		p.to("pay_cost", 0, 1, 1)
		p.asks("pay_cost", (SKILLS if payment[0] == 1 else RESOURCES) + TRADITIONS)
		p.to_the_end_of_the_prompt()
		p.has(payment[1], "lost" if payment[1] in RESOURCES else "checked", true)
		p.ready(1)
		p.eq("deaths", p.deaths, 0)
		p.turn(2)
		p.asks_in(2, "create_trait", [], {"number": 1})
		p.eq("wizards", p.names(), ["", "Bram"])
		if p.finish() != "":
			problems += "\n    %s: %s" % [payment, p.finish()]
	return problems if payments.size() == 10 else problems + "\n    %d payments" % payments.size()


# --- Nobody is the Heir ---


func test_case_17_nobody_is_the_heir() -> String:
	var p := Practice.new()
	p.ona_is_heir = false
	p.turns(3)
	p.ready(3)
	var asked := p.asked_kinds.size()
	p.turn(4)
	p.ended("prompt_death")
	p.eq("questions asked", p.asked_kinds.size(), asked)
	p.eq("count", p.g.count(), 3)
	p.eq("wizards", p.names(), ["", "Bram"])
	p.eq("deaths", p.g.line().map(func(one: Dictionary) -> String: return one["death"].get("reason", "")),
			["prompt_death", "prompt_death"])
	p.eq("history", p.g.history().size(), 5)
	p.eq("entries used", p.g.to_data()["movement"]["used"], [4])
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
