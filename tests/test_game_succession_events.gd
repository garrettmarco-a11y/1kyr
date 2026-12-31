extends RefCounted
## The events of a succession, whole and in order: hub/specs/succession.md, 8.1, and
## `succession_over` as in hub/specs/play-screen.md, section 21, "For Stage 3". The class
## Line and the starts are in test_game_succession.gd.

const Lines := preload("res://tests/test_game_succession.gd")
const Shared := preload("res://tests/test_game.gd")
const Line := Lines.Line

const DIE := Lines.DIE
const CHECK := Lines.CHECK
const GAIN_SKILL := Lines.GAIN_SKILL
const WRITE_EXPERIMENT := Lines.WRITE_EXPERIMENT
const LOSE_TRADITION := {"kind": "lose_tradition"}
const TEXT := Lines.TEXT
const NEW := Lines.NEW
const OLD_SKILLS := ["read_the_room", "work_through_the_night", "draw_a_warding_circle"]

var _script_errors := Shared.ScriptErrors.new()


func _wizard(number: int, change: String) -> Dictionary:
	return {"event": "wizard", "number": number, "change": change}


func _trait(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


func _entry(id: String, change: String) -> Dictionary:
	return {"event": "entry", "id": id, "change": change}


func _container(id: String, change: String) -> Dictionary:
	return {"event": "container", "id": id, "change": change}


func _slots(left: int) -> Dictionary:
	return {"event": "slots", "slots": left}


func _over(price: String, steps_left: bool) -> Dictionary:
	return {"event": "succession_over", "price": price, "steps_left": steps_left}


func _step(position: int, written: Dictionary, result: String, asked: bool, inner: bool = false) -> Dictionary:
	return {
		"event": "step", "step": position, "step_kind": written["kind"], "result": result,
		"inner": inner, "declined": false, "asked": asked, "written": written,
	}


func _lost_skills() -> Array:
	return OLD_SKILLS.map(func(id: String) -> Dictionary: return _trait(id, "lose"))


## A succession after "you die", up to the place of the new Experiment.
func _to_the_place(steps: Array, wizard: Dictionary = {}, slots: int = 5) -> Line:
	var p := Lines.rolled(steps, wizard if not wizard.is_empty() else Lines.wizard({"ra": 1, "pa": 1}), slots)
	p.succeed("write_entry", 2)
	p.succeed("keep_project")
	p.say_all(["pa", TEXT])
	p.eq("nothing happens at a sentence", p.last["events"], [])
	return p


# --- The deaths ---


func test_an_unpaid_cost_with_steps_before_and_after_it() -> String:
	var p := Lines.new_game([[WRITE_EXPERIMENT, CHECK, Lines.GAIN_RESOURCE]], Lines.bare(2))
	p.checked(["read_the_room", "work_through_the_night"])
	p.roll()
	p.say(TEXT)
	p.eq("events", p.say(NEW)["events"], [
		_entry("experiment_1", "placed"), _step(1, WRITE_EXPERIMENT, "done", true),
		_wizard(1, "died"), _step(2, CHECK, "died", false), _wizard(2, "took_over"),
		_trait("read_the_room", "lose"), _trait("work_through_the_night", "lose"),
	])
	p.succeed("place_entry", 2)
	p.succeed("keep_project")
	p.succeed("place_entry")
	p.eq("last events", p.say(NEW)["events"],
			[_entry("experiment_2", "placed"), _slots(4), _over("slot", false)])
	p.ready(1)
	return p.finish()


## Only the step of the prompt entry's own list says `died`.
func test_an_unpaid_cost_inside_other_steps() -> String:
	var choice := Lines.choice(2, [[CHECK], [Lines.LOSE_RESOURCE]])
	var p := Lines.rolled([choice], Lines.bare(1))
	p.say(1)
	p.eq("at the second pick", p.say("read_the_room")["events"], [
		_trait("read_the_room", "check"), _step(1, CHECK, "done", true, true),
		_wizard(1, "died"), _step(1, choice, "died", true), _wizard(2, "took_over"),
		_trait("read_the_room", "lose"),
	])
	var condition := {"kind": "condition", "when": "more_relationships_than_experiments",
			"steps": [choice, GAIN_SKILL]}
	var q := Lines.new_game([[condition, GAIN_SKILL]], Lines.bare().merged({"projects": []}, true))
	q.eq("nothing was asked", q.roll()["events"],
			[_wizard(1, "died"), _step(1, condition, "died", false), _wizard(2, "took_over")])
	return p.finish() + q.finish()


func test_die_with_steps_after_it_and_as_the_last_step() -> String:
	var problems := ""
	for steps: Array in [[DIE, GAIN_SKILL], [DIE]]:
		var p := _to_the_place(steps)
		var q := Lines.new_game([steps])
		q.eq("the roll", q.roll()["events"],
				[_wizard(1, "died"), _wizard(2, "took_over")] + _lost_skills())
		p.eq("the end", p.say(NEW)["events"], [
			_entry("experiment_1", "placed"), _slots(4), _over("slot", steps.size() > 1),
			_step(1, DIE, "done", true),
		])
		if steps.size() == 1:
			p.ready(1)
		problems += p.finish() + q.finish()
	return problems


# --- Between ---


func test_the_last_skill_and_the_kept_project() -> String:
	var p := Lines.rolled([DIE], Lines.wizard({"ra": 2, "rb": 0, "pa": 1, "pb": 0, "pc": 2}))
	p.eq("the first Skill", p.say(p.usual_answer())["events"], [_trait("skill_1", "gain")])
	p.say(p.usual_answer())
	p.eq("the last Skill", p.say(p.usual_answer())["events"], [
		_trait("skill_3", "gain"), _container("ra", "lost"), _container("rb", "lost"),
		_entry("ra1", "lost"), _entry("ra2", "lost"),
	])
	p.succeed("place_entry")
	p.eq("an Encounter", p.say(NEW)["events"], [_entry("encounter_1", "placed")])
	p.succeed("keep_project")
	p.eq("the kept Project", p.say("pb")["events"], [
		_container("pa", "lost"), _container("pc", "lost"), _entry("pa1", "lost"),
		_entry("pc1", "lost"), _entry("pc2", "lost"),
	])
	return p.finish()


# --- The price ---


func test_a_lost_slot_and_what_must_go_for_it() -> String:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 1}), 4)
	p.spread = true
	p.roll()
	p.succeed("keep_project")
	p.say_all(["pa", TEXT])
	p.eq("the slot", p.say(NEW)["events"], [_entry("experiment_1", "placed"), _slots(3)])
	p.eq("what goes", p.say("pa")["events"], [])
	p.eq("the end", p.say("pa1")["events"], [
		_container("pa", "given_up"), _entry("pa1", "saved"), _over("slot", false),
		_step(1, DIE, "done", true),
	])
	return p.finish()


func test_a_lost_tradition() -> String:
	var p := _to_the_place([DIE, GAIN_SKILL], Lines.wizard({"ra": 1, "pa": 1}, 2))
	p.eq("the Experiment", p.say(NEW)["events"], [_entry("experiment_1", "placed")])
	p.eq("the end", p.say("t2")["events"],
			[_trait("t2", "lose"), _over("tradition", true), _step(1, DIE, "done", true)])
	return p.finish()


func test_a_completed_project_with_uncheck_nothing() -> String:
	var problems := ""
	for by_cost: bool in [true, false]:
		var wizard := Lines.wizard({"ra": 1, "pa": 2})
		if by_cost:
			wizard["skills"] = []
			wizard["resources"] = []
		var p := Lines.new_game([[CHECK if by_cost else DIE]], wizard)
		p.checked(["patient_book_magic"])
		p.into_kept = true
		p.roll()
		p.succeed("keep_project")
		p.say_all(["pa", TEXT])
		p.eq("the Experiment", p.say("pa")["events"],
				[_entry("experiment_1", "placed"), _container("pa", "completed")])
		p.eq("uncheck nothing", p.say("none")["events"],
				[_over("none", false)] + ([] if by_cost else [_step(1, DIE, "done", true)]))
		p.ready(1)
		problems += p.finish()
	return problems


# --- steps_left ---


## The events after the slot is lost.
func _ends(steps: Array, first_answers: Array = [], bare: bool = false) -> Array:
	var p := Lines.rolled(steps, Lines.bare() if bare else {})
	p.say_all(first_answers)
	p.succeed()
	if p.finish() != "":
		return [p.finish()]
	return p.last["events"].slice(2)


func test_steps_left() -> String:
	var skipped := _step(2, LOSE_TRADITION, "skipped", false)
	var pick := Lines.choice(2, [[DIE], [GAIN_SKILL]])
	var in_option := Lines.choice(1, [[DIE, GAIN_SKILL], [GAIN_SKILL]])
	var optional := {"kind": "optional", "steps": [DIE]}
	var condition := {"kind": "condition", "when": "more_relationships_than_experiments", "steps": [DIE]}
	var problems := ""
	for row: Array in [
		# Only a step that will be skipped is left.
		["skipped", _ends([DIE, LOSE_TRADITION], [], true),
				[_over("slot", true), _step(1, DIE, "done", true), skipped]],
		# Only a pick of a choice.
		["a pick", _ends([pick], [1]), [_over("slot", true), _step(1, DIE, "done", true, true)]],
		["the rest of an option", _ends([in_option], [1]),
				[_over("slot", true), _step(1, DIE, "done", true, true)]],
		["nothing in an optional", _ends([optional], ["yes"]), [_over("slot", false),
				_step(1, DIE, "done", true, true), _step(1, optional, "done", true)]],
		# What holds `die` has asked what the succession asked.
		["a step after a condition", _ends([Lines.State.LOSE_PROJECT, Lines.State.LOSE_PROJECT, condition, LOSE_TRADITION],
				["learn_to_read_the_grimoire", "none", "prove_it_was_real", "none"], true),
				[_over("slot", true), _step(3, DIE, "done", true, true), _step(3, condition, "done", true),
				skipped.merged({"step": 4}, true)]],
		["an unpaid cost", _ends([CHECK, GAIN_SKILL], [], true), [_over("slot", false)]],
		["an unpaid cost with picks left", _ends([Lines.choice(2, [[CHECK], [CHECK]]), GAIN_SKILL], [], true),
				[_over("slot", false)]],
	]:
		if row[1] != row[2]:
			problems += "%s: expected %s, got %s; " % [row[0], row[2], row[1]]
	return problems


func test_nothing_is_over_when_the_line_ends() -> String:
	var p := _to_the_place([DIE, GAIN_SKILL], {}, 2)
	p.say("pa")
	p.ended("no_slot_to_lose")
	p.eq("events", p.last["events"], [_entry("experiment_1", "placed")])
	return p.finish()


## The end by the prompt limit comes after a succession that is over.
func test_the_prompt_limit_after_a_succession() -> String:
	var pack := Lines.pack([[DIE]])
	pack["prompt_limit"] = 1
	var p := Line.new(pack)
	p.roll()
	p.succeed()
	p.ended("prompt_limit")
	p.eq("events", p.last["events"],
			[_entry("experiment_1", "placed"), _slots(4), _over("slot", false), _step(1, DIE, "done", true)])
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
