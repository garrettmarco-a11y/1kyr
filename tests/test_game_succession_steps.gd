extends RefCounted
## The five steps, the slots, the prompt limit and lines of several wizards, played
## through the game: cases 18 to 63 of hub/specs/succession.md, section 13. Case 67 is
## checked after every action by the class Line, which with the starts and the usual
## answers is in test_game_succession.gd.

const Lines := preload("res://tests/test_game_succession.gd")
const Shared := preload("res://tests/test_game.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Line := Lines.Line

const DIE := Lines.DIE
const CHECK := Lines.CHECK
const KILL := {"kind": "kill_character"}
const MAKE_MAGICAL := Lines.MAKE_MAGICAL
const REGAIN := {"kind": "regain_entry", "entry_kind": "experiment"}
const LOSE_TRADITION := {"kind": "lose_tradition"}
const LOSE_ANY := {"kind": "lose_container"}
const TEXT := Lines.TEXT
const NEW := Lines.NEW
const ALIVE := {"name": "", "character_id": "", "death": {}}

var _script_errors := Shared.ScriptErrors.new()


func _without_an_heir(wizard: Dictionary) -> Dictionary:
	wizard["characters"][2]["is_heir"] = false
	return wizard


func _trait(record: Dictionary, id: String) -> Dictionary:
	return record["traits"].filter(func(item: Dictionary) -> bool: return item["id"] == id)[0]


# --- No succession ---


func test_case_18_nobody_steps_in() -> String:
	var p := Lines.rolled([MAKE_MAGICAL, KILL, DIE])
	var spared := Lines.rolled([MAKE_MAGICAL, KILL])
	for game: Line in [p, spared]:
		game.say_all([Lines.ORLA, "wren"])
	p.ended("prompt_death")
	p.eq("record", p.g.record(), spared.g.record())
	p.eq("count", p.g.count(), 0)
	p.has("character_1", "became_wizard", false)
	return p.finish() + spared.finish()


func test_case_19_nobody_is_the_heir() -> String:
	var p := Lines.rolled([CHECK], _without_an_heir(Lines.bare()))
	p.ended("unpaid_cost")
	p.eq("events", p.last["events"], [{"event": "wizard", "number": 1, "change": "died"}])
	p.eq("line", p.g.line(), [ALIVE.merged(
			{"death": Lines.death("unpaid_cost", Lines.unpaid("check_skill"))}, true)])
	return p.finish()


func test_case_20_the_last_relationship() -> String:
	var p := Lines.rolled([Lines.LOSE_RELATIONSHIP], Lines.wizard({"ra": 1, "pa": 1}))
	p.say_all(["ra", "none"])
	p.ended("last_relationship_lost")
	p.eq("line", p.g.line(), [ALIVE])
	p.eq("deaths", p.deaths, 0)
	return p.finish()


func test_case_21_a_pack_without_succession_data() -> String:
	var problems := ""
	for step: Dictionary in [CHECK, DIE]:
		var pack := Lines.pack([[step]], Lines.bare())
		pack["succession"] = null
		var p := Line.new(pack)
		p.roll()
		p.ended("unpaid_cost" if step == CHECK else "prompt_death")
		p.eq("events are as before", p.last["events"], [])
		p.has("wren", "is_heir", true)
		p.has("wren", "became_wizard", false)
		problems += p.finish()
	return problems


func test_case_22_a_new_heir_replaces_the_old_one() -> String:
	var p := Lines.rolled([MAKE_MAGICAL, DIE])
	p.say(Lines.heir("Ivo"))
	p.eq("wizards", p.names(), ["", "Ivo"])
	for field: Array in [["alive", true], ["is_heir", false], ["became_wizard", false]]:
		p.has("wren", field[0], field[1])
	return p.finish()


# --- Steps 1 to 3 ---


func test_case_23_what_the_first_question_finds() -> String:
	var p := Lines.new_game([[DIE]])
	var expected: Dictionary = p.g.record()
	p.roll()
	_trait(expected, "wren").merge({"became_wizard": true, "is_heir": false}, true)
	for id: String in ["read_the_room", "work_through_the_night", "draw_a_warding_circle"]:
		_trait(expected, id)["lost"] = true
	p.eq("record", p.g.record(), expected)
	return p.finish()


func test_cases_24_and_25_wren_is_no_character() -> String:
	var p := Lines.rolled([DIE, KILL])
	p.succeed()
	p.asks("choose_trait", ["dana", "marcus"])
	var q := Lines.rolled([DIE, {
		"kind": "create_character", "type": "magical", "disposition": "friendly", "if_none_fits": true,
	}])
	q.succeed()
	q.asks("create_character", [], {"type": "magical", "disposition": "friendly"})
	return p.finish() + q.finish()


func test_case_26_three_new_skills() -> String:
	var p := Lines.rolled([DIE])
	for n: int in [1, 2, 3]:
		p.asks_in(2, "create_trait", [], {"number": n, "total": 3, "trait_kind": "skill", "type": ""})
		p.say({"name": "  New %d " % n, "type": ["mundane", "magical"][n % 2]})
		p.has("skill_%d" % n, "name", "New %d" % n)
		p.has("skill_%d" % n, "type", ["mundane", "magical"][n % 2])
		p.has("skill_%d" % n, "checked", false)
	p.asks_in(3, "write_entry", [], {"number": 1, "total": 2, "entry_kind": "encounter"})
	p.eq("held", p.held("skill"), ["skill_1", "skill_2", "skill_3"])
	return p.finish()


func test_cases_27_and_28_the_pack_says_how_many() -> String:
	var problems := ""
	for ask: Array in [[{"count": 2}], [{"count": 4}],
			[{"count": 1, "type": "magical"}, {"count": 1}],
			[{"count": 2, "type": "mundane"}, {"count": 1, "type": "magical"}]]:
		var pack := Lines.pack([[DIE]])
		pack["succession"]["skills"]["ask"] = ask
		var types := []
		for group: Dictionary in ask:
			for i: int in group["count"]:
				types.append(group.get("type", ""))
		var p := Line.new(pack)
		p.roll()
		for i: int in types.size():
			p.asks_in(2, "create_trait", [],
					{"type": types[i], "number": i + 1, "total": types.size()})
			p.say(p.usual_answer())
		p.asks_in(3, "write_entry", [])
		p.eq("held", p.held("skill").size(), types.size())
		problems += p.finish()

	# The length of the list of Encounters is data too.
	var other := Lines.pack([[DIE]])
	other["succession"]["encounters"].append({"text": "A third."})
	var q := Line.new(other)
	q.roll()
	q.succeed("write_entry", 3)
	q.asks_in(3, "write_entry", [], {"total": 3})
	q.succeed()
	q.eq("written", q.g.history().size(), 4)
	return problems + q.finish()


func _case_29() -> Line:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 3, "rb": 0, "rc": 1, "pa": 1}))
	p.arrange(LOSE_ANY, ["rc", "rc1"])
	p.roll()
	p.eq("asked", p.succeed("write_entry"), ["create_trait", "create_trait", "create_trait"])
	return p


func test_cases_29_and_30_every_relationship_is_lost() -> String:
	var p := _case_29()
	for id: String in ["ra", "rb"]:
		p.has(id, "state", "lost")
	for id: String in ["ra1", "ra2", "ra3"]:
		p.has(id, "state", "lost")
	p.eq("Archive", p.g.record()["archive"], ["rc1"])
	p.eq("active", p.active(), ["pa"])
	p.say(TEXT)
	p.has("encounter_1", "state", "pending")
	p.asks_in(3, "place_entry", ["new"], {"number": 1, "total": 2, "entry_id": "encounter_1"})
	p.say(NEW)
	p.say(TEXT)
	p.asks_in(3, "place_entry", ["relationship_1", "new"], {"number": 2, "entry_id": "encounter_2"})
	p.say("relationship_1")
	p.has("relationship_1", "entries", ["encounter_1", "encounter_2"])
	p.eq("Relationships", p.active("relationship"), ["relationship_1"])

	var q := _case_29()
	q.spread = true
	q.succeed("keep_project")
	q.has("relationship_1", "entries", ["encounter_1"])
	q.has("relationship_2", "entries", ["encounter_2"])
	return p.finish() + q.finish()


func test_case_31_more_containers_than_slots_for_a_while() -> String:
	var p := Lines.rolled([DIE], Lines.wizard({"pa": 1, "pb": 1, "pc": 1, "pd": 1, "ra": 1}))
	p.spread = true
	p.succeed("place_entry", 2)
	p.eq("active", p.active().size(), 5)
	p.asks_in(3, "place_entry", ["relationship_1", "new"])
	p.say(NEW)
	p.eq("active", p.active().size(), 6)
	p.asks_in(4, "keep_project", ["pa", "pb", "pc", "pd"])
	p.say("pa")
	p.eq("active", p.active().size(), 3)
	p.eq("asked", p.succeed(), ["write_entry", "place_entry"])
	p.eq("active", p.active().size(), 4)
	p.ready(1)
	return p.finish()


func test_case_32_nobody_and_nothing_to_write_about() -> String:
	var wizard := Lines.wizard({"ra": 1})
	wizard["resources"] = []
	wizard["characters"] = [wizard["characters"][2]]
	var p := Lines.rolled([DIE], wizard)
	p.succeed("write_entry", 2)
	p.asks_in(3, "write_entry", [], {"number": 2, "total": 2, "entry_kind": "encounter"})
	p.succeed()
	p.ready(1)
	return p.finish()


# --- Step 4 ---


func test_case_33_no_active_project() -> String:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 2}))
	p.arrange(Lines.WRITE_EXPERIMENT, [TEXT, "pa"])
	p.roll()
	var completed := p.item("pa")
	p.succeed("write_entry", 2)
	p.say_all([TEXT, "relationship_1"])
	p.asks_in(4, "write_entry", [], {"number": 1, "total": 1, "entry_kind": "experiment"})
	p.say(TEXT)
	p.asks_in(4, "place_entry", ["new"])
	p.say(NEW)
	p.eq("the completed Project", p.item("pa"), completed)
	p.has("pa", "state", "completed")
	p.ready(1)
	return p.finish()


func test_case_34_the_only_project_is_asked_about() -> String:
	var p := Lines.rolled([DIE], Lines.wizard({"ra": 1, "pa": 1}))
	p.succeed("keep_project")
	p.asks_in(4, "keep_project", ["pa"], {"number": 1, "total": 1, "step": 1})
	return p.finish()


func test_cases_35_and_36_the_others_are_lost() -> String:
	var p := Lines.rolled([DIE, REGAIN], Lines.wizard({"ra": 1, "pa": 2, "pb": 1, "pc": 0}))
	p.succeed("keep_project")
	p.asks_in(4, "keep_project", ["pa", "pb", "pc"])
	p.say("pc")
	for id: String in ["pa", "pb", "pa1", "pa2", "pb1"]:
		p.has(id, "state", "lost")
	p.asks_in(4, "write_entry", [], {"entry_kind": "experiment"})
	p.say(TEXT)
	p.asks_in(4, "place_entry", ["pc", "new"])
	p.eq("Archive", p.g.record()["archive"], [])
	# Case 36.
	p.say("pc")
	p.asks("choose_entry", ["pa1", "pa2", "pb1"], {"step": 2, "step_kind": "regain_entry"})
	return p.finish()


func test_cases_37_and_38_the_project_is_completed() -> String:
	var problems := ""
	for checked: bool in [true, false]:
		var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 2}))
		p.into_kept = true
		if checked:
			p.checked(["patient_book_magic"])
		p.roll()
		if checked:
			p.succeed("uncheck_after_completion")
			p.asks_in(4, "uncheck_after_completion", ["patient_book_magic", "none"], {"project_id": "pa"})
			p.eq("completed", p.g.succession()["project_completed"], true)
			p.say("patient_book_magic")
			p.has("patient_book_magic", "checked", false)
		else:
			p.eq("asked", p.succeed().slice(-2), ["write_entry", "place_entry"])
		p.has("pa", "state", "completed")
		p.eq("price", p.over_event()["price"], "none")
		p.eq("slots", p.slots(), 5)
		p.has("patient_book_magic", "lost", false)
		p.ready(1)
		problems += p.finish()
	return problems


# --- Step 5 ---


func test_cases_39_and_40_a_slot_is_lost() -> String:
	var problems := ""
	for traditions: int in [0, 1]:
		var wizard := Lines.States.Shared.ritual_wizard()
		wizard["traditions"] = wizard["traditions"].slice(0, traditions)
		var p := Lines.rolled([DIE], wizard)
		p.eq("the last questions", p.succeed().slice(-3), ["keep_project", "write_entry", "place_entry"])
		p.eq("slots", p.slots(), 4)
		p.eq("Traditions", p.held("tradition").size(), traditions)
		p.ready(1)
		problems += p.finish()
	return problems


func test_cases_41_and_42_a_tradition_is_lost() -> String:
	var problems := ""
	for traditions: int in [2, 3]:
		var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 1}, traditions))
		p.checked(["t2"])
		p.roll()
		p.succeed("choose_trait")
		p.eq("traditions_held", p.g.succession()["traditions_held"], traditions)
		p.asks_in(5, "choose_trait", p.held("tradition"), {"number": 1, "total": 1})
		p.eq("option", p.options()[1], {"id": "t2", "action": "lose"})
		var other := p.item("t2")
		p.say("patient_book_magic")
		p.eq("slots", p.slots(), 5)
		p.has("patient_book_magic", "lost", true)
		p.has("grimoire", "lost", false)
		p.eq("the other", p.item("t2"), other)
		p.eq("left", p.held("tradition").size(), traditions - 1)
		p.ready(1)
		problems += p.finish()
	return problems


func test_case_43_only_what_is_held_at_the_death_counts() -> String:
	var p := Lines.rolled([LOSE_TRADITION, DIE], Lines.wizard({"ra": 1, "pa": 1}, 2))
	p.say("t2")
	p.succeed()
	p.eq("slots", p.slots(), 4)
	p.eq("Traditions", p.held("tradition"), ["patient_book_magic"])
	return p.finish()


func test_case_44_completing_a_project_spares_both() -> String:
	var p := Lines.rolled([DIE], Lines.wizard({"ra": 1, "pa": 2}, 2))
	p.into_kept = true
	p.succeed()
	p.eq("slots and Traditions", [p.slots(), p.held("tradition").size()], [5, 2])
	p.ready(1)
	return p.finish()


# --- Slots ---


## R(1), P(1), Spread, up to the first question that is not usual.
func _spread(slots: int, traditions: int = 1, entries: Array = [[DIE]]) -> Line:
	var p := Lines.new_game(entries, Lines.wizard({"ra": 1, "pa": 1}, traditions), slots)
	p.spread = true
	p.roll()
	return p


func test_case_45_five_slots() -> String:
	var p := _spread(5)
	p.eq("last questions", p.succeed().slice(-2), ["write_entry", "place_entry"])
	p.eq("active and slots", [p.active().size(), p.slots()], [4, 4])
	return p.finish()


func _case_46(entries: Array = [[DIE]]) -> Line:
	var p := _spread(4, 1, entries)
	p.succeed("give_up_container")
	p.eq("stage", p.g.succession()["stage"], "fit_after_price")
	p.asks_in(5, "give_up_container", ["pa", "relationship_1", "relationship_2", "project_1"],
			{"too_many": 1, "number": 1, "total": 1})
	p.say("relationship_1")
	p.asks_in(5, "save_entry", ["encounter_1", "none"], {"container_id": "relationship_1"})
	p.say("encounter_1")
	p.eq("slots and active", [p.slots(), p.active().size()], [3, 3])
	p.eq("Archive", p.g.record()["archive"], ["encounter_1"])
	p.ready(1)
	return p


func test_cases_46_and_53_four_slots() -> String:
	var write := Lines.WRITE_ENCOUNTER
	var p := _case_46([[DIE], [write, write, write]])
	p.roll()
	for i: int in 2:
		p.say(TEXT)
		p.asks("place_entry", ["relationship_2"])
		p.say("relationship_2")
	p.say(TEXT)
	p.asks("give_up_container", ["pa", "relationship_2", "project_1"], {"no_room": true})
	p.eq("too_many is for a succession", p.g.request().has("too_many"), false)
	return p.finish()


func test_cases_47_and_54_three_slots() -> String:
	var p := _spread(3)
	p.succeed("give_up_container")
	p.asks_in(4, "give_up_container", ["pa", "relationship_1", "relationship_2", "project_1"], {"too_many": 1})
	p.eq("stage", p.g.succession()["stage"], "fit_before_price")
	p.say_all(["relationship_1", "none"])
	p.eq("slots", p.slots(), 2)
	p.asks_in(5, "give_up_container", ["pa", "project_1"], {"too_many": 1})
	p.say("pa")
	p.asks_in(5, "save_entry", ["pa1", "none"])
	p.say("none")
	p.eq("active", p.active(), ["relationship_2", "project_1"])
	p.ready(1)
	p.eq("limit", p.g.limits()["MAX_ACTIVE_CONTAINERS"], 3)
	p.eq("slots", p.slots(), 2)
	return p.finish()


func test_case_48_nothing_too_many() -> String:
	var p := _spread(3)
	p.spread = false
	p.into_kept = true
	p.eq("last questions", p.succeed().slice(-2), ["write_entry", "place_entry"])
	p.eq("active and slots", [p.active(), p.slots()], [["pa", "relationship_1"], 2])
	return p.finish()


## Two slots: two containers go at the end of step 4.
func _give_up_two(traditions: int, limit: Variant = null) -> Line:
	var pack := Lines.pack([[DIE]], Lines.wizard({"ra": 1, "pa": 1}, traditions))
	pack["prompt_limit"] = limit
	var p := Line.new(pack, {}, [], {"MAX_ACTIVE_CONTAINERS": 2})
	p.spread = true
	p.roll()
	p.succeed("give_up_container")
	p.asks_in(4, "give_up_container", ["pa", "relationship_1", "relationship_2", "project_1"], {"too_many": 2})
	p.say_all(["relationship_1", "none"])
	p.asks_in(4, "give_up_container", ["pa", "project_1"], {"too_many": 1})
	p.say_all(["pa", "none"])
	return p


func test_case_49_two_slots_and_two_traditions() -> String:
	var p := _give_up_two(2)
	p.asks_in(5, "choose_trait", ["patient_book_magic", "t2"])
	p.say("t2")
	p.eq("slots", p.slots(), 2)
	p.ready(1)
	return p.finish()


func test_cases_50_and_57_no_slot_to_lose() -> String:
	var problems := ""
	for limit: Variant in [null, 1]:
		var p := _give_up_two(1, limit)
		p.ended("no_slot_to_lose")
		p.eq("slots and count", [p.slots(), p.g.count()], [2, 0])
		p.eq("summary", p.summed_up(["cause", "prompt", "entry", "count"]), [{}, 1, 1, 0])
		p.eq("who wrote", p.g.history().map(func(line: Dictionary) -> int: return line["wizard"]), [2, 2, 2])
		p.eq("Wren", p.g.line(), [ALIVE.merged({"death": Lines.death("prompt_death")}, true),
				{"name": "Wren", "character_id": "wren", "death": {}}])
		p.eq("succession", p.g.succession(), {})
		p.eq("the succession is not over", p.over_event(), {})
		problems += p.finish()
	return problems


func test_case_51_a_completed_project_saves_the_line() -> String:
	var p := Lines.rolled([DIE], Lines.wizard({"ra": 1, "pa": 2}), 2)
	p.spread = true
	p.into_kept = true
	p.eq("last questions", p.succeed().slice(-2), ["write_entry", "place_entry"])
	p.eq("active and slots", [p.active(), p.slots()], [["relationship_1", "relationship_2"], 2])
	p.ready(1)
	return p.finish()


static func full_archive() -> Line:
	var p := Lines.new_game([[DIE]], Lines.wizard({"ra": 1, "pa": 1}), 4)
	p.spread = true
	for n: int in range(1, 5):
		p.arrange(Lines.WRITE_EXPERIMENT, [TEXT, NEW])
		p.arrange(LOSE_ANY, ["project_%d" % n, "experiment_%d" % n])
	p.roll()
	p.succeed("give_up_container")
	p.say_all(["pa", "pa1"])
	return p


func test_case_52_a_full_archive() -> String:
	var p := full_archive()
	p.asks_in(5, "drop_archived", ["experiment_1", "experiment_2", "experiment_3", "experiment_4", "none"],
			{"entry_id": "pa1"})
	p.has("pa", "state", "active")
	p.say("experiment_2")
	p.eq("Archive", p.g.record()["archive"], ["experiment_1", "experiment_3", "experiment_4", "pa1"])
	p.ready(1)
	return p.finish()


# --- The prompt limit ---


func test_cases_55_and_56_the_limit_comes_after_the_succession() -> String:
	var problems := ""
	for steps: Array in [[CHECK], [DIE, Lines.GAIN_RESOURCE]]:
		var pack := Lines.pack([steps], Lines.bare())
		pack["prompt_limit"] = 1
		var p := Line.new(pack)
		p.roll()
		p.eq("questions", p.succeed().size(), 10)
		if steps.size() > 1:
			p.asks("create_trait", [], {"step_kind": "gain_resource"})
			p.say({"name": "Coin", "type": "mundane"})
		p.ended("prompt_limit")
		p.eq("count", p.g.count(), 1)
		p.eq("Wren lives", p.g.line()[1]["death"], {})
		problems += p.finish()
	return problems


# --- Heirs and several wizards ---


func test_case_58_three_wizards() -> String:
	var p := Lines.new_game([[DIE], [MAKE_MAGICAL, DIE]])
	p.roll()
	p.succeed()
	p.roll()
	p.asks("create_character", [], {"may_be_heir": true})
	p.say(Lines.heir("Orla"))
	p.succeed()
	p.ready(2)
	p.eq("wizards", p.names(), ["", "Wren", "Orla"])
	p.eq("deaths", p.g.line().slice(0, 2).map(func(one: Dictionary) -> Dictionary: return one["death"]),
			[Lines.death("prompt_death"), Lines.death("prompt_death", {}, 2, 2)])
	p.eq("slots", p.slots(), 3)
	p.eq("Skills", p.held("skill"), ["skill_4", "skill_5", "skill_6"])
	p.eq("living", p.ids_of("traits", func(item: Dictionary) -> bool:
		return item["kind"] == "character" and item["alive"] and not item["became_wizard"]), ["dana", "marcus"])
	return p.finish()


func test_cases_59_and_60_no_heir_yet() -> String:
	var problems := ""
	for steps: Array in [[MAKE_MAGICAL, DIE], [DIE]]:
		var p := Lines.new_game([[DIE], steps])
		p.roll()
		p.succeed()
		p.roll()
		if steps.size() > 1:
			p.say(Lines.ORLA)
		p.ended("prompt_death")
		p.eq("wizards", p.names(), ["", "Wren"])
		p.eq("Wren's death", p.g.line()[1]["death"], Lines.death("prompt_death", {}, 2, 2))
		p.eq("count", p.g.count(), 1)
		problems += p.finish()
	return problems


func test_case_61_until_the_line_has_two_slots() -> String:
	var again := [MAKE_MAGICAL, DIE]
	var wizard := Lines.States.Shared.ritual_wizard()
	wizard["traditions"] = []
	var p := Lines.new_game([[DIE], again, again, again], wizard)
	for n: int in 4:
		p.roll()
		if n > 0:
			p.say(Lines.heir("Heir %d" % n))
		p.succeed()
		if n < 3:
			p.eq("slots", p.slots(), 4 - n)
			p.ready(n + 1)
	p.ended("no_slot_to_lose")
	p.eq("slots", p.slots(), 2)
	p.eq("wizards", p.names(), ["", "Wren", "Heir 1", "Heir 2", "Heir 3"])
	p.eq("deaths", p.deaths, 4)
	return p.finish()


func test_cases_62_and_63_the_created_wizard() -> String:
	var p := Line.new(Lines.pack([[DIE, MAKE_MAGICAL]]), CreationData.WIZARD, CreationData.STARTING_LINES)
	p.roll()
	p.succeed()
	p.eq("wizards", p.names(), ["Ines Marlow", "Pim"])
	p.eq("id", p.g.line()[1]["character_id"], "character_3")
	p.eq("lines", p.g.history().map(func(line: Dictionary) -> Array:
		return [line["wizard"], line["turn"], line["prompt"], line["entry"]]),
		[[1, 0, 0, 0], [1, 0, 0, 0], [1, 0, 0, 0], [1, 0, 0, 0], [2, 1, 1, 1], [2, 1, 1, 1], [2, 1, 1, 1]])
	p.say(Lines.ORLA)
	p.has("character_5", "name", "Orla")
	p.ready(1)
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
