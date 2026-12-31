extends RefCounted
## What Traits does for a succession, called directly. Case numbers are those of
## hub/specs/succession.md, section 13. Where a case also needs the containers or the
## game, only the part that concerns the traits is here.

const TraitsScript := preload("res://scripts/sim/traits.gd")
const Format := preload("res://tests/test_game_state.gd").Saved
const ErrorLog := preload("res://tests/test_game.gd").ScriptErrors
const LIMITS := {"TRAIT_NAME_MIN_LENGTH": 1, "TRAIT_NAME_MAX_LENGTH": 80}

const CHECK := {"kind": "check_skill"}
const LOSE_TRADITION := {"kind": "lose_tradition"}
const KILL := {"kind": "kill_character"}
const GAIN_SKILL := {"kind": "gain_skill"}
const HUM := {"name": "Hum", "type": "mundane"}

var _script_errors := ErrorLog.new()


## Dana and Marcus are Mundane. "character_1" is Magical and the Heir, with an id that
## the rules would give out themselves.
func _wizard(skills: int = 3, traditions: int = 1) -> Dictionary:
	var made := {
		"characters": [
			{"id": "dana", "name": "Dana", "type": "mundane", "disposition": "friendly"},
			{"id": "marcus", "name": "Marcus", "type": "mundane", "disposition": "neutral"},
			{"id": "character_1", "name": "Wren", "type": "magical", "disposition": "friendly",
				"is_heir": true},
		],
		"skills": [], "resources": [], "traditions": [],
	}
	for n: int in range(1, skills + 1):
		made["skills"].append({"id": "s%d" % n, "name": "Old Skill", "type": "magical"})
	for n: int in range(1, traditions + 1):
		made["traditions"].append({"id": "t%d" % n, "name": "Tradition", "linked_id": "character_1"})
	return made


func _check(problems: Array, what: String, got: Variant, want: Variant) -> void:
	if typeof(got) != typeof(want) or got != want:
		problems.append("%s: expected %s, got %s" % [what, want, got])


## A wizard who has died of a cost that nothing could pay. Wren is living and the Heir.
func _dead() -> Traits:
	var t: Traits = TraitsScript.new(LIMITS, _wizard(0, 1))
	t.carry_out(CHECK, {"id": "t1"})
	assert(t.carry_out(CHECK)["result"] == "death")
	return t


func _refuses_everything(problems: Array, what: String, t: Traits) -> void:
	var before := t.to_data()
	var refused := {"result": "error", "error": "game_over"}
	_check(problems, what + ", gain", t.carry_out(GAIN_SKILL, HUM), refused)
	_check(problems, what + ", age", t.declare_dead_of_age("dana"), refused)
	_check(problems, what + ", lose all Skills", t.lose_all_skills(), refused)
	_check(problems, what + ", nothing changed", t.to_data(), before)


func test_case_23_the_heir_becomes_the_wizard() -> String:
	var problems := []
	var t: Traits = TraitsScript.new(LIMITS, _wizard(3, 1))
	t.carry_out(CHECK, {"id": "s2"})
	var expected := t.to_data()
	_check(problems, "the Heir", t.living_heir(), t.get_trait("character_1"))
	t.living_heir()["name"] = "Changed"
	_check(problems, "handed out as a copy", t.to_data(), expected)
	_check(problems, "result", t.make_heir_the_wizard(),
			{"result": "done", "id": "character_1", "name": "Wren"})
	for item: Dictionary in expected["list"]:
		if item["id"] == "character_1":
			item["became_wizard"] = true
			item["is_heir"] = false
	_check(problems, "nothing else changed", t.to_data(), expected)
	_check(problems, "Skills lost", t.lose_all_skills(), {"result": "done", "ids": ["s1", "s2", "s3"]})
	for item: Dictionary in expected["list"]:
		if item["kind"] == "skill":
			item["lost"] = true
	_check(problems, "only the Skills changed", t.to_data(), expected)
	_check(problems, "s2 is still checked", t.get_trait("s2")["checked"], true)
	_check(problems, "no more to lose", t.lose_all_skills(), {"result": "done", "ids": []})
	return "; ".join(problems)


## Cases 24 and 63, after an unpaid cost and without one.
func test_the_new_wizard_is_no_longer_a_character() -> String:
	var problems := []
	var after_a_cost := _dead()
	_refuses_everything(problems, "dead", after_a_cost)
	var kinds := {"unpaid": after_a_cost, "you die": TraitsScript.new(LIMITS, _wizard(0, 1))}
	for how: String in kinds:
		var t: Traits = kinds[how]
		t.make_heir_the_wizard()
		_check(problems, how + ", over", t.is_over(), false)
		_check(problems, how + ", no Heir", t.living_heir(), {})
		_check(problems, how + ", who can be killed", t.offer(KILL).map(
				func(option: Dictionary) -> String: return option["id"]), ["dana", "marcus"])
		_check(problems, how + ", kill", t.carry_out(KILL, {"id": "character_1"}),
				{"result": "error", "error": "not_legal"})
		_check(problems, how + ", who can die of age", t.can_die_of_age(), ["dana", "marcus"])
		_check(problems, how + ", age", t.declare_dead_of_age("character_1"),
				{"result": "error", "error": "not_legal"})
		_check(problems, how + ", found", t.needs_new_trait(
				{"kind": "create_character", "type": "magical", "if_none_fits": true}), true)
		_check(problems, how + ", link", t.get_trait("t1")["linked_id"], "character_1")
		var orla := t.carry_out({"kind": "create_character"}, {
			"name": "Orla", "type": "magical", "disposition": "neutral", "is_heir": true})
		_check(problems, how + ", a new id", orla.get("id"), "character_2")
		_check(problems, how + ", the next Heir", t.living_heir().get("id"), "character_2")
		_check(problems, how + ", still the wizard", t.get_trait("character_1")["became_wizard"], true)
		_check(problems, how + ", the next one", t.make_heir_the_wizard().get("id"), "character_2")
		_check(problems, how + ", nobody again", t.living_heir(), {})
	return "; ".join(problems)


## A wizard of the line who is a Mundane Character by the data cannot die of age either.
func test_a_mundane_wizard_cannot_die_of_age() -> String:
	var problems := []
	var wizard := _wizard()
	wizard["characters"][2]["type"] = "mundane"
	var t: Traits = TraitsScript.new(LIMITS, wizard)
	t.make_heir_the_wizard()
	_check(problems, "who can", t.can_die_of_age(), ["dana", "marcus"])
	_check(problems, "age", t.declare_dead_of_age("character_1"),
			{"result": "error", "error": "not_legal"})
	return "; ".join(problems)


func test_no_living_heir() -> String:
	var problems := []
	var nobody := _wizard(0, 0)
	nobody["characters"][2]["is_heir"] = false
	var killed: Traits = TraitsScript.new(LIMITS, _wizard(0, 0))
	killed.carry_out(KILL, {"id": "character_1"})
	var succeeded: Traits = TraitsScript.new(LIMITS, _wizard(0, 0))
	succeeded.make_heir_the_wizard()
	var cases := {
		"a dead Heir": killed, "no Heir": TraitsScript.new(LIMITS, nobody),
		"one who became the wizard": succeeded,
	}
	for what: String in cases:
		var t: Traits = cases[what]
		_check(problems, what, t.living_heir(), {})
		# The death by cost that follows is not succeeded, so it refuses everything.
		_check(problems, what + ", death", t.carry_out(CHECK)["result"], "death")
		var before := t.to_data()
		_check(problems, what + ", taking over", t.make_heir_the_wizard(),
				{"result": "error", "error": "not_legal"})
		_check(problems, what + ", nothing changed", t.to_data(), before)
		_refuses_everything(problems, what, t)
	return "; ".join(problems)


func test_case_26_three_new_skills() -> String:
	var problems := []
	var t: Traits = TraitsScript.new(LIMITS, _wizard())
	t.make_heir_the_wizard()
	t.lose_all_skills()
	for n: int in [1, 2, 3]:
		_check(problems, "gained", t.carry_out(GAIN_SKILL, HUM).get("id"), "skill_%d" % n)
		_check(problems, "skill %d" % n, t.get_trait("skill_%d" % n), {
			"id": "skill_%d" % n, "name": "Hum", "kind": "skill", "type": "mundane",
			"checked": false, "lost": false})
	return "; ".join(problems)


## Cases 37 and 38: a completion may uncheck a Tradition, and none of the new Skills.
func test_cases_37_and_38_what_can_be_unchecked() -> String:
	var problems := []
	var uncheck := {"kind": "uncheck", "traits": ["skill", "tradition"], "type": "magical"}
	for checked: bool in [true, false]:
		var t: Traits = TraitsScript.new(LIMITS, _wizard())
		t.carry_out(CHECK, {"id": "s1"})
		if checked:
			t.carry_out(CHECK, {"id": "t1"})
		t.make_heir_the_wizard()
		t.lose_all_skills()
		t.carry_out(GAIN_SKILL, {"name": "Hum", "type": "magical"})
		_check(problems, "offer", t.offer(uncheck).map(
				func(option: Dictionary) -> String: return option["id"]), ["t1"] if checked else [])
	return "; ".join(problems)


func test_cases_41_to_43_traditions() -> String:
	var problems := []
	for count: int in [2, 3]:
		var t: Traits = TraitsScript.new(LIMITS, _wizard(3, count))
		t.carry_out(CHECK, {"id": "t2"})
		_check(problems, "held, one checked", t.traditions_held(), count)
		t.make_heir_the_wizard()
		_check(problems, "offered", t.offer(LOSE_TRADITION).map(
				func(option: Dictionary) -> String: return option["id"] + " " + option["action"]),
				["t1 lose", "t2 lose", "t3 lose"].slice(0, count))
		var others := t.all_traits().filter(
				func(item: Dictionary) -> bool: return item["id"] != "t1")
		t.carry_out(LOSE_TRADITION, {"id": "t1"})
		_check(problems, "exactly one is lost", t.traditions_held(), count - 1)
		_check(problems, "the others", t.all_traits().filter(
				func(item: Dictionary) -> bool: return item["id"] != "t1"), others)
	# Case 43: one was lost before the death, so only one is held at it.
	var p: Traits = TraitsScript.new(LIMITS, _wizard(3, 2))
	p.carry_out(LOSE_TRADITION, {"id": "t2"})
	_check(problems, "one lost before", p.traditions_held(), 1)
	_check(problems, "none", (TraitsScript.new(LIMITS, _wizard(3, 0)) as Traits).traditions_held(), 0)
	return "; ".join(problems)


## The traits part of a save at every question: the state goes on the same.
func test_saved_after_every_change() -> String:
	var problems := []
	var plain := _dead()
	var saved := _dead()
	var actions := [
		func(t: Traits) -> Dictionary: return t.make_heir_the_wizard(),
		func(t: Traits) -> Dictionary: return t.lose_all_skills(),
		func(t: Traits) -> Dictionary: return t.carry_out(GAIN_SKILL, HUM),
		func(t: Traits) -> Dictionary: return t.carry_out(LOSE_TRADITION, {"id": "t1"}),
		func(t: Traits) -> Dictionary: return t.declare_dead_of_age("dana"),
	]
	for i: int in actions.size():
		_check(problems, "result %d" % i, actions[i].call(saved), actions[i].call(plain))
		var data := saved.to_data()
		_check(problems, "fits a save %d" % i, SaveCheckForms.fits(data, "traits"), true)
		saved = TraitsScript.from_data(LIMITS, Format.through_json(data))
		_check(problems, "state %d" % i, saved.to_data(), plain.to_data())
		_check(problems, "over %d" % i, saved.is_over(), false)
	return "; ".join(problems)


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
