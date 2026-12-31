extends RefCounted
## The step `die` where it ends the game, and what the screens read about a succession.
## Case numbers are those of hub/specs/succession.md, section 13.
##
## Most tests here are of games in which `die` ends the game for good: there is no
## succession data, or no living Heir. A test that has both says so. What follows when the
## Heir takes over is in the files named test_game_succession_...

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const Real := preload("res://tests/test_save_check.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const PackData := preload("res://tests/test_pack_succession.gd")
const Middle := preload("res://tests/test_save_check_succession.gd")
const Version1 := preload("res://tests/version_1_saves.gd")
const Checked := Real.Checked
const Filed := Reload.Filed

const DIE := {"kind": "die"}
const CHECK := State.CHECK
const GAIN_SKILL := State.GAIN_SKILL
const GAIN_RESOURCE := State.GAIN_RESOURCE
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const ORLA := {"name": "Orla", "type": "magical", "disposition": "neutral"}

var _script_errors := Shared.ScriptErrors.new()


# --- Packs ---


## One prompt whose first entry has these steps, and two more with none. The wizard is
## the ready-made one, and Wren is living and the Heir. No succession data.
func _without_data(steps: Array) -> Dictionary:
	return Real.one_prompt([steps, [], []])


func _with_data(steps: Array) -> Dictionary:
	return _without_data(steps).merged({"succession": PackData.loaded()}, true)


## With succession data, but Wren is not the Heir, and nobody else is.
func _without_heir(steps: Array) -> Dictionary:
	var pack := _with_data(steps)
	for character: Dictionary in pack["wizard"]["characters"]:
		character["is_heir"] = false
	return pack


## Both kinds of pack in which `die` ends the game for good.
func _for_good(steps: Array) -> Array:
	return [_without_data(steps), _without_heir(steps)]


## "Bare" of section 12: no Skill, Resource or Tradition.
func _bare(pack: Dictionary) -> Dictionary:
	for list: String in ["skills", "resources", "traditions"]:
		pack["wizard"][list] = []
	return pack


# --- Looking ---


func _death(entry: int = 1, turn: int = 1) -> Dictionary:
	return {"reason": "prompt_death", "cause": {}, "prompt": 1, "entry": entry, "turn": turn}


## The game has ended with `die`, and nothing else came of it.
func _died(p: State.Saved, entry: int = 1, count: int = 0) -> void:
	p.ended("prompt_death")
	p.eq("cause, prompt, entry and count", p.summed_up(["cause", "prompt", "entry", "count"]),
			[{}, 1, entry, count])
	p.eq("count", p.g.count(), count)
	p.eq("request", p.g.request(), {})
	p.eq("line", p.g.line(), [{"name": "", "character_id": "", "death": _death(entry, count + 1)}])
	p.eq("line in the summary", p.g.summary().get("line"), p.g.line())
	p.eq("succession", p.g.succession(), {})
	for event: Dictionary in p.last["events"]:
		p.eq("die is not reported", event.get("step_kind") == "die", false)
	for entry_now: Dictionary in p.g.record()["entries"]:
		p.eq("%s is pending" % entry_now["id"], entry_now["state"] == "pending", false)
	p.refused("rolling", p.g.roll, "game_over")
	p.refused("answering", p.g.answer.bind("yes"), "game_over")
	p.refused("age", p.g.declare_dead_of_age.bind("marcus"), "game_over")


func _alive(p: State.Saved) -> void:
	p.eq("the wizard's death", p.g.line()[0]["death"], {})


# --- Where the step may stand (2.2) ---


func test_die_as_a_step_of_its_own() -> String:
	var problems := ""
	for pack: Dictionary in _for_good([DIE, GAIN_RESOURCE]):
		var p := Checked.new(pack)
		var before: Dictionary = p.g.record()
		p.roll()
		_died(p)
		# A game with succession data says that a wizard died, also without an Heir (8.1).
		p.eq("events", p.last["events"], [{"event": "wizard", "number": 1, "change": "died"}]
				if p.g.has_succession_data() else [])
		p.eq("record", p.g.record(), before)
		p.eq("history", p.g.history(), [])
		problems += p.finish()
	return problems


func test_die_as_the_last_step() -> String:
	var problems := ""
	for pack: Dictionary in _for_good([State.WRITE_ENCOUNTER, DIE]):
		var p := Checked.new(pack)
		p.roll()
		p.say(State.TEXT)
		_alive(p)
		p.say("family")
		_died(p)
		p.eq("steps", p.steps(), [[1, "create_entry", "done"]])
		p.eq("what was written stays", p.g.history().size(), 1)
		p.has("encounter_1", "state", "active")
		problems += p.finish()
	return problems


func test_die_in_an_option_of_a_choice() -> String:
	var choice := {"kind": "choice", "pick": 2, "options": [[DIE, GAIN_RESOURCE], [GAIN_SKILL]]}
	var problems := ""
	for pack: Dictionary in _for_good([choice, GAIN_RESOURCE]):
		var p := Checked.new(pack)
		p.roll()
		p.asks("choose_option", [1, 2], {"picks_left": 2})
		p.eq("step kinds", p.options()[0]["step_kinds"], ["die", "gain_resource"])
		_alive(p)
		p.say_all([2, State.HUM])
		p.asks("choose_option", [1, 2], {"picks_left": 1})
		p.say(1)
		_died(p)
		p.eq("steps", p.steps(), [])
		problems += p.finish()
	return problems


func test_die_in_an_optional() -> String:
	var steps := [{"kind": "optional", "steps": [DIE, GAIN_SKILL]}]
	var problems := ""
	for pack: Dictionary in _for_good(steps):
		var yes := Checked.new(pack)
		yes.roll()
		yes.asks("accept_optional", ["yes", "no"], {"step_kinds": ["die", "gain_skill"]})
		_alive(yes)
		yes.say("yes")
		_died(yes)

		var no := Checked.new(pack)
		no.roll()
		no.say("no")
		no.eq("steps", no.steps(), [[1, "optional", "skipped"]])
		no.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
		no.play_on()
		no.ready(1)
		_alive(no)
		problems += yes.finish() + no.finish()
	return problems


func test_die_in_a_condition() -> String:
	var steps := [{"kind": "kill_character"},
			{"kind": "condition", "when": "magical_character_killed", "steps": [DIE, GAIN_SKILL]}]
	var problems := ""
	for pack: Dictionary in _for_good(steps):
		var is_true := Checked.new(pack)
		is_true.roll()
		is_true.say("wren")
		_died(is_true)
		is_true.eq("steps", is_true.steps(), [[1, "kill_character", "done"]])

		var is_false := Checked.new(pack)
		is_false.roll()
		is_false.say("marcus")
		is_false.eq("steps", is_false.steps(),
				[[1, "kill_character", "done"], [2, "condition", "skipped"]])
		is_false.play_on()
		is_false.ready(1)
		_alive(is_false)
		problems += is_true.finish() + is_false.finish()
	return problems


## The outer steps are judged by a first step that is `die`.
func test_die_as_the_first_step_of_steps_in_steps() -> String:
	var maybe := {"kind": "optional", "steps": [DIE]}
	var never := {"kind": "condition", "when": "project_completed", "steps": [DIE]}
	var choice := {"kind": "choice", "pick": 1, "options": [[maybe], [never], [DIE]]}
	var problems := ""
	for pack: Dictionary in _for_good([choice, {"kind": "optional", "steps": [never]}]):
		var p := Checked.new(pack)
		p.roll()
		p.asks("choose_option", [1, 3])
		p.refuses(2, "not_legal")
		p.say(1)
		p.asks("accept_optional", ["yes", "no"])
		p.say("no")
		p.eq("steps", p.steps(), [[1, "optional", "skipped"], [1, "choice", "done"],
				[2, "optional", "skipped"]])
		_alive(p)
		var q := Checked.new(pack)
		q.roll()
		q.say_all([1, "yes"])
		_died(q)
		problems += p.finish() + q.finish()
	return problems


## The start of case 13 is enough here: what comes after the pick is for a succession.
func test_case_13_a_choice_with_die_never_kills_by_itself() -> String:
	var problems := ""
	for pack: Dictionary in _for_good([{"kind": "choice", "pick": 1, "options": [[CHECK], [DIE]]}]) \
			+ [_with_data([{"kind": "choice", "pick": 1, "options": [[CHECK], [DIE]]}])]:
		var p := Checked.new(_bare(pack))
		p.roll()
		p.asks("choose_option", [2])
		p.refuses(1, "not_legal")
		_alive(p)
		p.eq("no summary", p.g.summary(), {})
		problems += p.finish()
	return problems


func test_die_in_a_later_prompt_and_at_the_limit() -> String:
	var problems := ""
	for pack: Dictionary in _for_good([]):
		pack["prompts"][0]["entries"][1]["steps"] = [DIE]
		pack["prompt_limit"] = 2
		var p := Checked.new(pack)
		p.roll()
		p.play_on()
		p.roll()
		_died(p, 2, 1)
		problems += p.finish()
	return problems


# --- No succession: cases 18 and 21 ---


func test_case_18_nobody_steps_in() -> String:
	var steps := [MAKE_MAGICAL, {"kind": "kill_character"}]
	var p := Checked.new(_with_data(steps + [DIE]))
	# The same without the death, to see the record as it was before.
	var spared := Checked.new(_with_data(steps))
	for game: Checked in [p, spared]:
		game.roll()
		game.say_all([ORLA, "wren"])
	_died(p)
	p.eq("record", p.g.record(), spared.g.record())
	p.has("character_1", "alive", true)
	p.has("character_1", "became_wizard", false)
	p.has("wren", "alive", false)
	return p.finish() + spared.finish()


func test_case_21_a_pack_without_succession_data() -> String:
	var problems := ""
	for reason: String in ["unpaid_cost", "prompt_death"]:
		var p := Checked.new(_bare(_without_data([CHECK if reason == "unpaid_cost" else DIE])))
		p.roll()
		p.ended(reason)
		p.eq("reason in the line", p.g.line()[0]["death"].get("reason"), reason)
		p.eq("wizards", p.g.line().size(), 1)
		for field: Array in [["alive", true], ["is_heir", true], ["became_wizard", false]]:
			p.has("wren", field[0], field[1])
		problems += p.finish()
	return problems


## Wren is living and the Heir, and there is succession data: after both deaths Wren takes
## over, and neither game ends.
func test_with_data_and_a_living_heir_neither_death_ends_the_game() -> String:
	var p := Checked.new(_with_data([DIE, GAIN_RESOURCE]))
	p.roll()
	p.eq("reason", p.g.line()[0]["death"], _death())
	var q := Checked.new(_bare(_with_data([CHECK])))
	q.roll()
	q.eq("cause", q.g.line()[0]["death"]["cause"].get("step_kind"), "check_skill")
	for game: Checked in [p, q]:
		game.eq("state", game.g.state(), "answering")
		game.eq("summary", game.g.summary(), {})
		game.asks("create_trait", [], {"step_kind": "succession"})
		game.has("wren", "is_heir", false)
		game.has("wren", "became_wizard", true)
	return p.finish() + q.finish()


# --- Saving ---


func test_a_game_ended_by_die_is_saved_and_opened() -> String:
	var problems := ""
	for pack: Dictionary in _for_good([State.WRITE_ENCOUNTER, {"kind": "optional", "steps": [DIE]}]):
		var p := Filed.new(pack)
		p.roll()
		p.say_all([State.TEXT, "family"])
		p.reload()
		p.say("yes")
		_died(p)
		var before := [p.g.summary(), p.g.record(), p.g.line()]
		p.reload()
		p.eq("summary, record and line", [p.g.summary(), p.g.record(), p.g.line()], before)
		p.eq("checked", SaveFilesFormat.check_bytes(p.disk.folder.files()["game.sav"], SaveCheck.fits),
				{"result": "ready", "data": p.data()})
		_died(p)
		problems += p.finish()
	return problems


# --- The two readings ---


## Reads both, changes what was handed out, and reads them again.
func _reads(p: State.Saved, what: String, has_data: bool, succession: Dictionary = {}) -> void:
	p.eq(what + ", has succession data", p.g.has_succession_data(), has_data)
	p.eq(what + ", succession", p.g.succession(), succession)
	p.g.succession()["stage"] = "changed"
	p.eq(what + ", succession again", p.g.succession(), succession)


## In each of the three states, and after a reload in each.
func _reads_all_through(pack: Dictionary, has_data: bool) -> String:
	var p := Filed.new(pack)
	for state: String in ["ready_to_roll", "answering", "game_over"]:
		if state == "answering":
			p.roll()
		elif state == "game_over":
			p.say("yes")
		p.eq("state", p.g.state(), state)
		_reads(p, state, has_data)
		p.reload()
		_reads(p, state + " after a reload", has_data)
	return p.finish()


func test_the_readings_with_and_without_succession_data() -> String:
	var steps := [{"kind": "optional", "steps": [DIE]}]
	var without_the_field := _without_data(steps)
	without_the_field.erase("succession")
	var p := Shared.Play.new(without_the_field)
	p.eq("without the field", [p.g.has_succession_data(), p.g.succession()], [false, {}])
	return _reads_all_through(_without_heir(steps), true) \
			+ _reads_all_through(_without_data(steps), false) + p.finish()


func test_the_readings_in_a_game_from_a_version_1_save() -> String:
	var problems := ""
	for name: String in ["before_the_first_roll", "request_pay_cost", "ended_unpaid_cost"]:
		var read := SaveFilesFormat.check_bytes(Version1.bytes_of(name), SaveCheck.fits)
		if read["result"] != "ready":
			return "%s: %s" % [name, read["result"]]
		var game = SavedGame.go_on(read["data"], RandomNumberGenerator.new())["game"]
		var found := [game.has_succession_data(), game.succession()]
		if found != [false, {}]:
			problems += "%s: %s; " % [name, found]
	return problems


## No game can come to this yet, so the save is the one written by hand.
func test_the_readings_in_the_middle_of_a_succession() -> String:
	var data: Dictionary = Middle.WHOLE.duplicate(true)
	var p := Shared.Play.new(data["pack"])
	p.g = SavedGame.go_on(data, p.rng)["game"]
	var expected: Dictionary = Middle.WHOLE["game"]["succession"]
	p.eq("both", [p.g.has_succession_data(), p.g.succession()], [true, expected])
	p.g.succession()["stage"] = "changed"
	p.eq("handed out as a copy", p.g.succession(), expected)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
