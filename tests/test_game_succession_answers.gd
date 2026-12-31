extends RefCounted
## Refused answers in a succession: cases 68 to 76 of hub/specs/succession.md, section 13.
## refuses() compares everything the game hands out and its whole state before and after.
## The class Line is in test_game_succession.gd.

const Lines := preload("res://tests/test_game_succession.gd")
const Steps := preload("res://tests/test_game_succession_steps.gd")
const Shared := preload("res://tests/test_game.gd")
const Line := Lines.Line

const DIE := Lines.DIE
const TEXT := Lines.TEXT

var _script_errors := Shared.ScriptErrors.new()


## A game at this question, with a completed Project "pz" on the record.
func _at(kind: String, number: int, containers: Dictionary, traditions: int = 1,
		slots: int = 5) -> Line:
	var p := Lines.new_game([[DIE]], Lines.wizard(containers.merged({"pz": 2}), traditions), slots)
	p.arrange(Lines.WRITE_EXPERIMENT, [TEXT, "pz"])
	p.spread = true
	p.roll()
	p.succeed(kind, number)
	return p


## Gives each answer of [answer, error]. Then the usual one is still accepted.
func _refuses(p: Line, answers: Array) -> void:
	var asked: Dictionary = p.g.request()
	for pair: Array in answers:
		p.refuses(pair[0], pair[1])
		p.eq("the request", p.g.request(), asked)
	p.say(p.usual_answer())


func test_case_68_create_trait() -> String:
	var problems := ""
	for number: int in [1, 3]:
		var p := _at("create_trait", number, {"ra": 1, "pa": 1})
		_refuses(p, [
			["Hum", "bad_value"], [{"name": "   ", "type": "mundane"}, "empty_name"],
			[{"name": "   "}, "empty_name"], [{"name": "x".repeat(81), "type": "mundane"}, "name_too_long"],
			[{"name": "Hum"}, "bad_value"], [{"name": "Hum", "type": "Magical"}, "bad_value"],
			[{"name": 5, "type": "mundane"}, "bad_value"], [null, "bad_value"], ["none", "bad_value"],
		])
		problems += p.finish()
	# A type that the pack fixes.
	var pack := Lines.pack([[DIE]])
	pack["succession"]["skills"]["ask"] = [{"count": 1, "type": "magical"}]
	var q := Line.new(pack)
	q.roll()
	_refuses(q, [[{"name": "Hum", "type": "mundane"}, "bad_value"]])
	return problems + q.finish()


func test_case_69_write_entry() -> String:
	var problems := ""
	for number: int in [1, 2, 3]:
		var p := _at("write_entry", mini(number, 2), {"ra": 1, "pa": 1})
		if number == 3:
			p.succeed("keep_project")
			p.say("pa")
			p.asks_in(4, "write_entry", [])
		_refuses(p, [[5, "bad_value"], ["   ", "empty_text"], ["x".repeat(501), "text_too_long"],
				[{"text": TEXT}, "bad_value"]])
		problems += p.finish()
	return problems


func test_case_70_place_entry() -> String:
	var p := _at("place_entry", 2, {"ra": 1, "pa": 1})
	_refuses(p, [
		[5, "bad_value"], ["nope", "unknown_id"], ["ra", "not_legal"], ["pa", "not_legal"],
		["none", "not_legal"], ["new", "empty_name"], [{"option": "new"}, "empty_name"],
		[{"option": "new", "name": "  "}, "empty_name"],
		[{"option": "new", "name": "x".repeat(81)}, "name_too_long"],
	])
	return p.finish()


func test_case_71_keep_project() -> String:
	var p := _at("keep_project", 1, {"ra": 1, "pa": 1, "pb": 0})
	_refuses(p, [
		[5, "bad_value"], ["nope", "unknown_id"], ["relationship_1", "not_legal"], ["pz", "not_legal"],
		["none", "not_legal"], ["new", "not_legal"], [{"option": "pa"}, "bad_value"],
	])
	return p.finish()


func test_case_72_uncheck_after_completion() -> String:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 2}))
	p.into_kept = true
	p.checked(["patient_book_magic"])
	p.roll()
	p.succeed("uncheck_after_completion")
	_refuses(p, [[5, "bad_value"], ["nope", "unknown_id"], ["skill_1", "not_legal"], ["new", "not_legal"]])
	return p.finish()


func test_case_73_give_up_container() -> String:
	var p := _at("give_up_container", 1, {"ra": 1, "pa": 1}, 1, 3)
	p.say_all(["relationship_1", "none"])
	p.asks_in(5, "give_up_container", ["pa", "project_1"])
	_refuses(p, [
		[5, "bad_value"], ["nope", "unknown_id"], ["relationship_2", "not_legal"], ["none", "not_legal"],
	])
	return p.finish()


func test_case_74_save_entry_and_drop_archived() -> String:
	var p := _at("give_up_container", 1, {"ra": 1, "pa": 1}, 1, 4)
	p.say("relationship_1")
	p.asks_in(5, "save_entry", ["encounter_1", "none"])
	_refuses(p, [[5, "bad_value"], ["nope", "unknown_id"], ["encounter_2", "not_legal"], ["new", "not_legal"]])
	var q := Steps.full_archive()
	q.asks_in(5, "drop_archived", ["experiment_1", "experiment_2", "experiment_3", "experiment_4", "none"])
	_refuses(q, [[5, "bad_value"], ["nope", "unknown_id"], ["encounter_1", "not_legal"], ["pa1", "not_legal"]])
	return p.finish() + q.finish()


func test_case_75_choose_trait() -> String:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 1}, 3))
	p.set_trait("t3", {"lost": true})
	p.roll()
	p.succeed("choose_trait")
	p.asks_in(5, "choose_trait", ["patient_book_magic", "t2"])
	_refuses(p, [
		[5, "bad_value"], ["nope", "unknown_id"], ["t3", "not_legal"], ["skill_1", "not_legal"],
		["none", "not_legal"],
	])
	return p.finish()


## At every question: the three games come to every kind between them.
func test_case_76_the_other_actions() -> String:
	var three_slots := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 1}, 2), 3)
	three_slots.spread = true
	var completes := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 2}))
	completes.into_kept = true
	completes.checked(["patient_book_magic"])
	for p: Line in [three_slots, completes]:
		p.roll()
	var kinds := {}
	for p: Line in [three_slots, completes, Steps.full_archive()]:
		while not p.g.succession().is_empty() and p.problems.is_empty():
			kinds[p.g.request()["kind"]] = true
			p.refused("roll", p.g.roll, "wrong_state")
			p.refused("known roll", p.g.roll_known.bind(1, 1), "wrong_state")
			p.refused("dead of age", p.g.declare_dead_of_age.bind("marcus"), "wrong_state")
			p.eq("who can die of age", p.g.can_die_of_age(), [])
			p.say(p.usual_answer())
		p.ready(1)
		if p.finish() != "":
			return p.finish()
	var all := kinds.keys()
	all.sort()
	return "" if all == ["choose_trait", "create_trait", "drop_archived", "give_up_container",
			"keep_project", "place_entry", "save_entry", "uncheck_after_completion", "write_entry"] \
			else "only these were asked: %s" % [all]


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
