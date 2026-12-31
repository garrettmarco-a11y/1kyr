extends RefCounted
## The state that succession needs, in games where nobody is succeeded yet: the line of
## wizards, the slots and `became_wizard`. Case numbers are those of
## hub/specs/succession.md, section 13. What a save says about them is in
## test_save_version_1.gd and test_save_check_succession.gd.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Filed := Reload.Filed

const TEXT := State.TEXT

## Makes the packs. It also notices script errors while it exists.
var _make := State.new()


# --- The line ---


func test_case_64_the_line_of_the_ready_made_wizard() -> String:
	var p := Filed.new(Reload.ritual())
	p.eq("line", p.g.line(), [{"name": "", "character_id": "", "death": {}}])
	p.g.line()[0]["name"] = "Changed"
	p.g.line().clear()
	p.eq("handed out as a copy", p.g.line(), [{"name": "", "character_id": "", "death": {}}])
	p.eq("no summary yet", p.g.summary(), {})
	return p.finish()


func test_case_64_the_line_of_a_created_wizard() -> String:
	var p := Filed.new(Reload.ritual(), 1, CreationData.WIZARD, CreationData.STARTING_LINES)
	p.eq("line", p.g.line(), [{"name": "Ines Marlow", "character_id": "", "death": {}}])
	var given := CreationData.STARTING_LINES.duplicate(true)
	p.eq("starting lines", p.g.history(), CreationData.lines_in_play())
	p.eq("what was given is not changed", CreationData.STARTING_LINES, given)
	p.roll()
	p.play_on()
	p.eq("the wizard of every line", p.g.history().map(
			func(line: Dictionary) -> int: return line["wizard"]), [1, 1, 1, 1, 1])
	return p.finish()


func _death(kind: String, more: Dictionary = {}, turn: int = 1) -> Dictionary:
	var cause := {"reason": "unpaid_cost", "step_kind": kind, "filters": {}}
	return {"reason": "unpaid_cost", "cause": cause.merged(more, true), "prompt": 1, "entry": 1,
			"turn": turn}


## Every way a game can end now. Wren is living and the Heir in each, and changes nothing.
func test_the_death_of_the_wizard() -> String:
	var problems := ""
	var deaths := {
		"unpaid_cost": _death("check_skill"),
		"unpaid_cost in a choice": _death("choice", {"costs": [State.CHECK, State.LOSE_RESOURCE]}),
	}
	var games: Dictionary = _make._ended_games()
	for reason: String in games:
		var p := Filed.from(games[reason])
		p.has("wren", "is_heir", true)
		var line := [{"name": "", "character_id": "", "death": deaths.get(reason, {})}]
		p.eq("line, " + reason, p.g.line(), line)
		p.eq("line in the summary, " + reason, p.g.summary()["line"], line)
		p.g.summary()["line"].clear()
		p.g.line()[0]["death"]["cause"] = "changed"
		p.eq("handed out as a copy, " + reason, p.g.line(), line)
		p.reload()
		problems += p.finish()
	return problems if games.size() == 5 else "only %d games" % games.size()


func test_the_death_says_where_and_when() -> String:
	var pack: Dictionary = _make._one_prompt([[], [{"kind": "lose_resource", "type": "magical"}]])
	for list: String in ["skills", "resources", "traditions"]:
		pack["wizard"][list] = []
	var p := Filed.new(pack)
	p.roll()
	p.play_on()
	p.roll()
	p.eq("death", p.g.line()[0]["death"],
			_death("lose_resource", {"filters": {"type": "magical"}}, 2).merged({"entry": 2}, true))
	return p.finish()


## A game without succession data.
func test_nothing_of_a_succession_is_in_the_state() -> String:
	var without_data := Reload.ritual()
	without_data["succession"] = null
	var p := Filed.new(without_data, 3)
	p.eq("the pack", p.pack.get("succession", "missing"), null)
	var turns := 0
	while p.g.state() != "game_over" and turns < 50:
		p.roll_dice()
		p.eq("margin after a roll", p.g.to_data()["visit"]["margin_ignored"], 0)
		p.play_on()
		p.eq("succession", p.g.to_data()["succession"], {})
		p.eq("wizards", p.g.line().size(), 1)
		turns += 1
	# What an earlier visit left does not reach the next one.
	var q := Filed.new(_make._one_prompt([[], []]))
	q.roll()
	q.play_on()
	q.g._margin_ignored = -3
	q.reload()
	q.eq("kept in the state", q.g.to_data()["visit"]["margin_ignored"], -3)
	q.roll()
	q.eq("after the next roll", q.g.to_data()["visit"]["margin_ignored"], 0)
	return p.finish() + q.finish()


# --- Slots ---


## A game whose line has fewer slots than its limit, as its saved data says.
func _with_slots(pack: Dictionary, slots: int, relationships: Array, projects: Array) -> Filed:
	pack["wizard"]["relationships"] = _make._containers("relationship", relationships)
	pack["wizard"]["projects"] = _make._containers("project", projects)
	var p := Filed.new(pack)
	p.eq("slots of a new game", p.g.record()["slots"], Balance.MAX_ACTIVE_CONTAINERS)
	var data: Dictionary = p.g.to_data()
	data["containers"]["slots"] = slots
	p.g = Reload.GameScript.from_data(p.pack, p.rng, p.wizard, p.limits, data)
	p.eq("slots", p.g.record()["slots"], slots)
	p.reload()
	return p


## Whatever was done, the limit is what it was and the slots are kept.
func _still(p: Filed, slots: int) -> String:
	p.reload()
	p.eq("slots in the end", p.g.record()["slots"], slots)
	p.eq("the limit", p.g.limits()["MAX_ACTIVE_CONTAINERS"], Balance.MAX_ACTIVE_CONTAINERS)
	p.eq("the limit in the save", p.data()["limits"]["MAX_ACTIVE_CONTAINERS"],
			Balance.MAX_ACTIVE_CONTAINERS)
	return p.finish()


func test_legal_places_follow_the_slots() -> String:
	var problems := ""
	for slots: int in [3, 4]:
		var p := _with_slots(_make._one_prompt([[State.WRITE_ENCOUNTER]]), slots, [1, 3], [1])
		p.roll()
		p.say(TEXT)
		p.asks("place_entry", ["relationship_of_old_1"] + (["new"] if slots == 4 else []))
		if slots == 3:
			p.refuses({"option": "new", "name": "No slot"}, "not_legal")
		problems += _still(p, slots)
	return problems


func test_no_room_follows_the_slots() -> String:
	var problems := ""
	for slots: int in [3, 4]:
		var p := _with_slots(_make._one_prompt([[State.WRITE_ENCOUNTER]]), slots, [3, 3], [1])
		p.roll()
		p.say(TEXT)
		if slots == 4:
			p.asks("place_entry", ["new"])
		else:
			p.asks("give_up_container",
					["relationship_of_old_1", "relationship_of_old_2", "project_of_old_1"],
					{"no_room": true})
			p.say_all(["project_of_old_1", "none"])
			p.asks("place_entry", ["new"])
			p.say({"option": "new", "name": "In its place"})
			p.ready(1)
		problems += _still(p, slots)
	return problems


func test_regaining_follows_the_slots() -> String:
	var problems := ""
	# The Project is lost with its Experiment, and a new Relationship takes its slot.
	for slots: int in [3, 4]:
		var p := _with_slots(_make._one_prompt([
			[State.LOSE_PROJECT, State.WRITE_ENCOUNTER], [State.REGAIN]]), slots, [3, 3], [1])
		p.roll()
		p.say_all(["project_of_old_1", "none", TEXT, {"option": "new", "name": "The third"}])
		p.ready(1)
		p.roll()
		if slots == 4:
			p.asks("choose_entry", ["project_of_old_1_0"], {"step_kind": "regain_entry"})
			p.say("project_of_old_1_0")
			p.asks("place_entry", ["new"])
		else:
			p.asks("choose_entry_kind", ["experiment", "encounter"], {"step_kind": "closing_entry"})
			p.eq("regaining", p.steps(), [[1, "regain_entry", "skipped"]])
		problems += _still(p, slots)
	return problems


func test_the_slots_begin_as_the_limit_of_the_game() -> String:
	var p := Filed.new(_make._one_prompt([[]]), 1, {}, [], {"MAX_ACTIVE_CONTAINERS": 7})
	p.eq("slots", p.g.record()["slots"], 7)
	p.eq("the fewest a line can go on with", [Balance.MIN_LINE_SLOTS,
			SavedGame.new_limits()["MIN_LINE_SLOTS"],
			Reload.GameScript.new(p.pack, p.rng).limits()["MIN_LINE_SLOTS"]], [2, 2, 2])
	return p.finish()


# --- A Character who became the wizard ---


## A game in which these Characters became wizards.
func _became(steps: Array, ids: Array) -> Filed:
	var p := Filed.new(_make._one_prompt([steps]))
	for id: String in ids:
		p.set_trait(id, {"became_wizard": true})
	return p


## They are as they were, `alive` too.
func _untouched(p: Filed, ids: Array) -> String:
	for id: String in ids:
		for field: Array in [["alive", true], ["death_cause", ""], ["became_wizard", true]]:
			p.has(id, field[0], field[1])
	return p.finish()


func test_new_characters_did_not_become_the_wizard() -> String:
	var p := Filed.new(_make._one_prompt([[{"kind": "create_character"}]]))
	p.roll()
	p.say({"name": "Ivo", "type": "magical", "disposition": "neutral", "is_heir": true})
	for item: Dictionary in p.g.record()["traits"]:
		p.eq("became_wizard of " + item["id"], item.get("became_wizard"),
				false if item["kind"] == "character" else null)
	return p.finish()


func test_a_character_who_became_the_wizard_is_never_offered_or_killed() -> String:
	var p := _became([State.KILL], ["wren"])
	p.roll()
	p.asks("choose_trait", ["dana", "marcus"])
	p.refuses("wren", "not_legal")
	p.say("dana")
	return _untouched(p, ["wren"])


func test_a_character_who_became_the_wizard_does_not_count_as_one_who_fits() -> String:
	# Wren is the only Magical one, so somebody is created only to be killed.
	var p := _became([{"kind": "kill_character", "type": "magical"}], ["wren"])
	p.roll()
	p.asks("create_character", [], {"to_be_killed": true})
	p.refuses("wren", "bad_value")
	p.say({"name": "Ash", "disposition": "hostile"})
	p.has("character_1", "alive", false)
	var q := _became([{"kind": "create_character", "type": "magical", "if_none_fits": true}], ["wren"])
	q.roll()
	q.asks("create_character", [], {"may_be_heir": true})
	# Without it Wren fits, and nobody is asked for.
	var r := _became([{"kind": "create_character", "type": "magical", "if_none_fits": true}], [])
	r.roll()
	r.asks("choose_entry_kind", ["experiment", "encounter"])
	return _untouched(p, ["wren"]) + _untouched(q, ["wren"]) + r.finish()


func test_a_character_who_became_the_wizard_cannot_die_of_age() -> String:
	var p := _became([], ["dana"])
	p.eq("who can", p.g.can_die_of_age(), ["marcus"])
	p.refused("declaring it", p.g.declare_dead_of_age.bind("dana"), "not_legal")
	p.reload()
	p.eq("who can after a reload", p.g.can_die_of_age(), ["marcus"])
	return _untouched(p, ["dana"])


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _make._script_errors.finish()
