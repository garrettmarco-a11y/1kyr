extends RefCounted
## What Containers does for a succession, called directly. Case numbers are those of
## hub/specs/succession.md, section 13. Where a case also needs Traits or the game, only
## the part that concerns the containers is here.
##
## Every case runs twice, side by side: in containers that are never saved, and in
## others that go through the bytes of a save at every question. After every action both
## must have given the same result and hold the same state (cases 78 to 82 and 84 to 86).

const ContainersScript := preload("res://scripts/sim/containers.gd")
const Shared := preload("res://tests/test_containers.gd")
const Real := preload("res://tests/test_save_check.gd")
const ErrorLog := preload("res://tests/test_game.gd").ScriptErrors

const ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}

var _script_errors := ErrorLog.new()
## A real save, in which only the containers are changed.
var _save: Dictionary = Real.playing().data()


class Line:
	var plain: Containers
	var saved: Containers
	var limits: Dictionary
	var problems: Array[String] = []
	var reloads := {}  # kind of question -> how often it was saved
	var _save: Dictionary
	var _on := false

	func _init(save: Dictionary, slots: int, relationships: Dictionary, projects: Dictionary) -> void:
		_save = save.duplicate(true)
		_save["game"]["completion"]["project_id"] = ""
		limits = Shared.LIMITS.merged({"MAX_ACTIVE_CONTAINERS": slots, "MIN_LINE_SLOTS": 2}, true)
		plain = ContainersScript.new(limits, Shared.Game._list(relationships),
				Shared.Game._list(projects))
		saved = ContainersScript.new(limits, Shared.Game._list(relationships),
				Shared.Game._list(projects))

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	## Says whether a succession is on in every call from here.
	func succession(on: bool) -> void:
		_on = on

	func question() -> Dictionary:
		return plain.question(_on)

	## Does the same to both. An error is a problem.
	func act(what: String, action: Callable) -> Dictionary:
		var result: Dictionary = action.call(plain)
		eq("the saved one, " + what, action.call(saved), result)
		eq("state of the saved one, " + what, saved.to_data(), plain.to_data())
		if result["result"] == "error":
			problems.append("%s was refused: %s" % [what, result["error"]])
		if result["result"] == "question":
			eq("question in the result, " + what, result["question"], question())
			_reload(result["question"]["kind"])
		return result

	func say(value: Variant) -> Dictionary:
		return act("answer %s" % [value], func(c: Containers) -> Dictionary: return c.answer(value, _on))

	func start(step: Dictionary) -> Dictionary:
		return act("start %s" % step, func(c: Containers) -> Dictionary: return c.start(step, _on))

	func _reload(kind: String) -> void:
		reloads[kind] = reloads.get(kind, 0) + 1
		_save["game"]["containers"] = saved.to_data()
		var back: Variant = Real.through_bytes(_save)
		if back == null:
			problems.append("the state at %s does not fit a save" % kind)
			return
		saved = ContainersScript.from_data(limits, back["game"]["containers"])
		eq("state after a reload at " + kind, saved.to_data(), plain.to_data())
		eq("question after a reload at " + kind, saved.question(_on), question())

	func refused(value: Variant, error: String) -> void:
		_refuse("answer %s" % str(value).left(40), error,
				func(c: Containers) -> Dictionary: return c.answer(value, _on))

	## None of the actions of a succession is possible now.
	func refused_actions(error: String) -> void:
		for action: String in ["lose_relationships", "ask_keep_project", "lose_slot", "ask_give_up"]:
			_refuse(action, error, func(c: Containers) -> Dictionary: return c.call(action))

	func _refuse(what: String, error: String, action: Callable) -> void:
		for c: Containers in [plain, saved]:
			var before := [c.to_data(), c.question(_on)]
			eq(what, action.call(c), {"result": "error", "error": error})
			eq("state after refusing " + what, [c.to_data(), c.question(_on)], before)

	func asks(kind: String, options: Array) -> void:
		eq("question", question().get("kind", ""), kind)
		eq("options of " + kind, question().get("options", []), options)

	func active() -> Array:
		return ids("containers", "active")

	func ids(list: String, state: String) -> Array:
		return plain.record()[list].filter(func(item: Dictionary) -> bool:
			return item["state"] == state).map(func(item: Dictionary) -> String: return item["id"])

	func entries_of(id: String) -> Array:
		for box: Dictionary in plain.record()["containers"]:
			if box["id"] == id:
				return box["entries"]
		return ["no such container"]

	func slots() -> int:
		return plain.record()["slots"]

	# --- The steps of a succession ---

	func lose_relationships() -> Dictionary:
		return act("lose_relationships", func(c: Containers) -> Dictionary: return c.lose_relationships())

	func ask_keep() -> Dictionary:
		return act("ask_keep_project", func(c: Containers) -> Dictionary: return c.ask_keep_project())

	func ask_give_up() -> Dictionary:
		return act("ask_give_up", func(c: Containers) -> Dictionary: return c.ask_give_up())

	func lose_slot() -> Dictionary:
		return act("lose_slot", func(c: Containers) -> Dictionary: return c.lose_slot())

	## place is a container id, or "" for a new one.
	func write(step: Dictionary, place: String) -> Dictionary:
		start(step)
		eq("question", question(), {"kind": "write_entry", "step_kind": "create_entry",
				"options": [], "entry_kind": step["entry_kind"]})
		say("A sentence.")
		eq("a place is asked for", question()["kind"], "place_entry")
		eq("new is offered", question()["options"].back(), "new")
		return say({"option": "new", "name": "Something New"} if place == "" else place)

	## Steps 3 and 4 up to the check for slots. The first Project is kept.
	func to_the_check(spread: bool, experiment_in: String = "") -> Dictionary:
		succession(true)
		lose_relationships()
		write(ENCOUNTER, "")
		write(ENCOUNTER, "" if spread else "relationship_1")
		if ask_keep()["result"] == "question":
			say(question()["options"][0])
		return write(EXPERIMENT, experiment_in)

	## The check for too few slots. pick says which option goes; nothing is saved.
	## Returns the number at every question.
	func fit(pick: int) -> Array:
		var numbers := []
		while ask_give_up()["result"] == "question":
			var asked := question()
			numbers.append(asked["too_many"])
			eq("too_many()", plain.too_many(), asked["too_many"])
			offers_all_but_the_last_relationship()
			say(asked["options"][pick]["id"])
			say("none")
			if numbers.size() > 5:
				problems.append("it never fits")
				break
		eq("too many afterwards", plain.too_many(), 0)
		eq("the game goes on", plain.game_over_reason(), "")
		return numbers

	func offers_all_but_the_last_relationship() -> void:
		var asked := question()
		var offered := []
		for box: Dictionary in plain.record()["containers"]:
			if box["state"] == "active" \
					and not (box["kind"] == "relationship" and plain.counts()["relationships"] == 1):
				offered.append({"id": box["id"], "ends_game": false})
		eq("give_up_container", asked, {"kind": "give_up_container", "options": offered,
				"no_room": false, "too_many": plain.slots_used() - slots()})

	func finish() -> String:
		return "; ".join(problems)


func _line(slots: int, relationships: Dictionary, projects: Dictionary) -> Line:
	return Line.new(_save, slots, relationships, projects)


func _result(how: String, containers: Array = [], entries: Array = []) -> Dictionary:
	return {"result": how, "entries": entries, "containers": containers,
			"completed_projects": [], "just_completed": []}


## Puts an Encounter in the Archive, by giving up a Relationship before the death.
func _archive(p: Line, container: String, entry: String) -> void:
	p.start({"kind": "lose_container"})
	p.say(container)
	p.say(entry)


## Four times an Experiment is written in a new Project, which is then given up.
func _fill_archive(p: Line) -> void:
	for i: int in 4:
		var made := p.write(EXPERIMENT, "")
		_archive(p, made["containers"][0], made["entries"][0])


# --- Step 3 ---


func test_cases_29_and_30_every_relationship_is_lost() -> String:
	var problems := ""
	for together: bool in [true, false]:
		var p := _line(5, {"ra": 3, "rb": 0, "rc": 1}, {"pd": 1})
		_archive(p, "rc", "c1")
		p.succession(true)
		p.eq("result", p.lose_relationships(), _result("done", ["ra", "rb"], ["a1", "a2", "a3"]))
		p.eq("lost entries", p.ids("entries", "lost"), ["a1", "a2", "a3"])
		p.eq("left", p.active(), ["pd"])
		p.eq("emptied", p.entries_of("ra"), [])
		p.eq("the Archive", p.plain.record()["archive"], ["c1"])
		p.eq("the game goes on", p.plain.game_over_reason(), "")
		p.eq("nothing is asked", p.question(), {})
		p.start(ENCOUNTER)
		p.say("One.")
		p.asks("place_entry", ["new"])
		p.say({"option": "new", "name": "First"})
		p.start(ENCOUNTER)
		p.say("Two.")
		p.asks("place_entry", ["relationship_1", "new"])
		if together:
			p.say("relationship_1")
			p.eq("both in one", p.entries_of("relationship_1"), ["encounter_1", "encounter_2"])
			p.eq("active", p.active(), ["pd", "relationship_1"])
		else:
			p.say({"option": "new", "name": "Second"})
			p.eq("the first", p.entries_of("relationship_1"), ["encounter_1"])
			p.eq("the second", p.entries_of("relationship_2"), ["encounter_2"])
		problems += p.finish()
	return problems


func test_case_31_more_containers_than_slots_for_a_while() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 1, "pc": 1, "pd": 1, "pe": 1})
	p.succession(true)
	p.lose_relationships()
	p.write(ENCOUNTER, "")
	p.eq("active", p.plain.slots_used(), 5)
	p.eq("room", p.plain.status({"kind": "regain_entry", "entry_kind": "encounter"}, true), "ready")
	p.write(ENCOUNTER, "")
	p.eq("active", p.plain.slots_used(), 6)
	p.ask_keep()
	p.say("pc")
	p.eq("active", p.active(), ["pc", "relationship_1", "relationship_2"])
	p.write(EXPERIMENT, "")
	p.eq("active", p.plain.slots_used(), 4)
	p.eq("no give-up", p.ask_give_up(), _result("skipped"))
	return p.finish()


# --- Step 4 ---


func test_case_33_no_active_project() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 2})
	p.start(EXPERIMENT)
	p.say("The third.")
	p.say("pb")
	p.eq("completed", p.ids("containers", "completed"), ["pb"])
	var before: Dictionary = p.plain.record()["containers"][1]
	p.succession(true)
	p.lose_relationships()
	p.eq("nothing is asked", p.ask_keep(), _result("skipped"))
	p.eq("no question", p.question(), {})
	p.start(EXPERIMENT)
	p.say("Another.")
	p.asks("place_entry", ["new"])
	p.eq("the completed Project", p.plain.record()["containers"][1], before)
	return p.finish()


func test_case_34_the_only_project_is_asked_about() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 1})
	p.succession(true)
	p.ask_keep()
	p.eq("question", p.question(), {"kind": "keep_project", "options": ["pb"]})
	p.eq("nothing is lost", p.say("pb"), _result("done"))
	p.eq("kept", p.entries_of("pb"), ["b1"])
	return p.finish()


func test_cases_35_and_36_the_others_are_lost() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 2, "pc": 1, "pd": 0})
	p.succession(true)
	p.lose_relationships()
	var before := p.plain.record()
	p.ask_keep()
	p.asks("keep_project", ["pb", "pc", "pd"])
	p.eq("nothing is lost before the answer", p.plain.record(), before)
	p.eq("result", p.say("pd"), _result("done", ["pb", "pc"], ["b1", "b2", "c1"]))
	p.eq("active", p.active(), ["pd"])
	p.eq("the Archive", p.plain.record()["archive"], [])
	p.start(EXPERIMENT)
	p.say("Something else.")
	p.asks("place_entry", ["pd", "new"])
	p.say("pd")
	p.succession(false)
	p.start({"kind": "regain_entry", "entry_kind": "experiment"})
	p.asks("choose_entry", ["b1", "b2", "c1"])
	return p.finish()


## The uncheck, and that there is no price, are for the caller, who sees just_completed.
func test_cases_37_and_38_the_experiment_completes_the_project() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 2})
	var result := p.to_the_check(false, "pb")
	p.eq("just completed", result["just_completed"], ["pb"])
	p.eq("done", result["result"], "done")
	p.eq("completed", p.ids("containers", "completed"), ["pb"])
	p.eq("active", p.active(), ["relationship_1"])
	p.eq("it fits", p.fit(0), [])
	p.eq("slots", p.slots(), 5)
	return p.finish()


# --- Slots ---


func test_case_45_five_slots() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 1})
	p.to_the_check(true)
	p.eq("four are active", p.plain.slots_used(), 4)
	p.eq("step 4", p.fit(0), [])
	p.eq("the slot", p.lose_slot(), _result("done").merged({"slots": 4}))
	p.eq("step 5", p.fit(0), [])
	p.eq("slots", p.slots(), 4)
	p.eq("still active", p.plain.slots_used(), 4)
	return p.finish()


func test_cases_46_and_53_four_slots() -> String:
	var p := _line(4, {"ra": 1}, {"pb": 1})
	p.to_the_check(true)
	p.eq("step 4", p.fit(0), [])
	p.lose_slot()
	p.ask_give_up()
	p.eq("question", p.question(), {
		"kind": "give_up_container", "no_room": false, "too_many": 1,
		"options": Shared.new()._give_up_options(["pb", "relationship_1", "relationship_2", "project_1"]),
	})
	var before := p.plain.record()
	p.say("relationship_1")
	p.eq("question", p.question(), {
		"kind": "save_entry", "options": ["encounter_1", "none"], "container_id": "relationship_1",
	})
	p.eq("nothing is lost yet", p.plain.record(), before)
	p.eq("result", p.say("encounter_1"), _result("done", ["relationship_1"], ["encounter_1"]))
	p.eq("it fits", p.ask_give_up(), _result("skipped"))
	p.eq("slots", p.slots(), 3)
	p.eq("active", p.active(), ["pb", "relationship_2", "project_1"])
	p.eq("the Archive", p.plain.record()["archive"], ["encounter_1"])

	# Case 53: afterwards the slots count again, and there are three of them.
	p.succession(false)
	p.start(ENCOUNTER)
	p.say("Another.")
	p.asks("place_entry", ["relationship_2"])
	p.say("relationship_2")
	p.start(ENCOUNTER)
	p.say("And another.")
	p.say("relationship_2")
	p.start(ENCOUNTER)
	p.say("No room for this.")
	p.eq("no room", p.question(), {
		"kind": "give_up_container", "step_kind": "create_entry", "no_room": true,
		"entry_id": "encounter_5", "options": Shared.new()._give_up_options(
				["pb", "relationship_2", "project_1"], "relationship_2"),
	})
	return p.finish()


func test_cases_47_and_54_three_slots() -> String:
	var p := _line(3, {"ra": 1}, {"pb": 1})
	p.to_the_check(true)
	p.ask_give_up()
	p.eq("too many", p.question()["too_many"], 1)
	p.eq("four options", p.question()["options"].size(), 4)
	p.say("relationship_2")
	p.say("none")
	p.eq("it fits", p.ask_give_up(), _result("skipped"))
	p.lose_slot()
	p.ask_give_up()
	p.asks("give_up_container", Shared.new()._give_up_options(["pb", "project_1"]))
	p.say("pb")
	p.say("b1")
	p.eq("it fits", p.ask_give_up(), _result("skipped"))
	p.eq("one of each", p.active(), ["relationship_1", "project_1"])
	p.eq("slots", p.slots(), 2)
	p.eq("the limit is the same", p.limits["MAX_ACTIVE_CONTAINERS"], 3)
	return p.finish()


func test_case_48_two_containers_in_three_slots() -> String:
	var p := _line(3, {"ra": 1}, {"pb": 1})
	p.to_the_check(false, "pb")
	p.eq("step 4", p.fit(0), [])
	p.lose_slot()
	p.eq("step 5", p.fit(0), [])
	p.eq("active", p.active(), ["pb", "relationship_1"])
	p.eq("slots", p.slots(), 2)
	return p.finish()


func test_case_49_two_slots() -> String:
	var p := _line(2, {"ra": 1}, {"pb": 1})
	p.to_the_check(true)
	p.ask_give_up()
	p.eq("too many", p.question()["too_many"], 2)
	p.offers_all_but_the_last_relationship()
	p.say("relationship_1")
	p.say("none")
	p.ask_give_up()
	p.eq("too many", p.question()["too_many"], 1)
	p.asks("give_up_container", Shared.new()._give_up_options(["pb", "project_1"]))
	p.say("project_1")
	p.say("none")
	p.eq("it fits", p.ask_give_up(), _result("skipped"))
	p.eq("slots", p.slots(), 2)
	# No line goes on with fewer (5.7).
	p._refuse("lose_slot", "not_legal", func(c: Containers) -> Dictionary: return c.lose_slot())
	return p.finish()


func test_case_52_a_full_archive() -> String:
	var problems := ""
	for drops: bool in [true, false]:
		var p := _line(4, {"ra": 1}, {"pb": 1})
		_fill_archive(p)
		var archive: Array = p.plain.record()["archive"]
		p.eq("a full Archive", archive.size(), 4)
		p.to_the_check(true)
		p.lose_slot()
		p.ask_give_up()
		p.say("relationship_1")
		var before := p.plain.record()
		p.say("encounter_1")
		p.eq("question", p.question(), {
			"kind": "drop_archived", "options": archive + ["none"], "entry_id": "encounter_1",
		})
		p.eq("nothing is lost yet", p.plain.record(), before)
		if not drops:
			p.say("none")
			p.eq("the Archive", p.plain.record()["archive"], archive)
		else:
			p.say(archive[0])
			p.eq("the Archive", p.plain.record()["archive"], archive.slice(1) + ["encounter_1"])
			p.eq("dropped", archive[0] in p.ids("entries", "lost"), true)
		p.eq("given up", p.active(), ["pb", "relationship_2", "project_5"])
		problems += p.finish()
	return problems


## The table at the end of section 6: slots, then with one new Relationship and with
## two, how many must go at each question of step 4 and of step 5.
func test_when_there_are_too_few_slots() -> String:
	var table := {
		5: {false: [[], []], true: [[], []]},
		4: {false: [[], []], true: [[], [1]]},
		3: {false: [[], [1]], true: [[1], [1]]},
		2: {false: [[1], []], true: [[2, 1], []]},
	}
	var problems := ""
	for slots: int in table:
		for spread: bool in table[slots]:
			for pick: int in [0, -1]:
				var p := _line(slots, {"ra": 1}, {"pb": 1})
				p.to_the_check(spread)
				var asked := [p.fit(pick)]
				if slots > 2:
					p.lose_slot()
				asked.append(p.fit(pick))
				var what := "%d slots, spread %s, pick %d" % [slots, spread, pick]
				p.eq(what, asked, table[slots][spread])
				p.eq("a Relationship is left, " + what, p.plain.counts()["relationships"] > 0, true)
				problems += p.finish()
	return problems


func test_an_empty_container_goes_without_a_question() -> String:
	var p := _line(3, {"ra": 1}, {"pb": 0})
	p.to_the_check(true)
	p.ask_give_up()
	p.eq("done at once", p.say("pb"), _result("done", ["pb"]))
	return p.finish()


# --- Refused answers ---


func test_case_70_place_entry() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 1})
	p.succession(true)
	p.lose_relationships()
	p.write(ENCOUNTER, "")
	p.start(ENCOUNTER)
	p.say("Two.")
	p.refused(5, "bad_value")
	p.refused("nope", "unknown_id")
	for listed_nowhere: String in ["ra", "pb", "none"]:
		p.refused(listed_nowhere, "not_legal")
	p.refused("new", "empty_name")
	p.refused({"option": "new"}, "empty_name")
	p.refused({"option": "new", "name": "   "}, "empty_name")
	p.refused({"option": "new", "name": "x".repeat(81)}, "name_too_long")
	return p.finish()


func test_case_71_keep_project() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 2, "pc": 1})
	p.write(EXPERIMENT, "pb")
	p.succession(true)
	p.ask_keep()
	p.asks("keep_project", ["pc"])
	for value: Variant in [5, null, {"option": "pc"}, ["pc"]]:
		p.refused(value, "bad_value")
	p.refused("nope", "unknown_id")
	for id: String in ["ra", "pb", "none", "new"]:
		p.refused(id, "not_legal")
	p.say("pc")
	return p.finish()


func test_cases_73_and_74_giving_up() -> String:
	var p := _line(3, {"ra": 1}, {"pb": 1})
	_fill_archive(p)
	var archived: String = p.plain.record()["archive"][0]
	p.eq("a full Archive", p.plain.record()["archive"].size(), 4)
	p.to_the_check(false)
	p.lose_slot()
	p.ask_give_up()
	p.refused(5, "bad_value")
	p.refused({"option": "pb"}, "bad_value")
	p.refused("nope", "unknown_id")
	p.refused("relationship_1", "not_legal")
	p.refused("none", "not_legal")
	p.say("pb")
	p.refused(5, "bad_value")
	p.refused({"option": "b1"}, "bad_value")
	p.refused("nope", "unknown_id")
	p.refused("encounter_1", "not_legal")
	p.say("b1")
	p.refused(5, "bad_value")
	p.refused("nope", "unknown_id")
	p.refused("encounter_1", "not_legal")
	p.say(archived)
	return p.finish()


func test_the_actions_are_refused_at_other_times() -> String:
	var p := _line(5, {"ra": 1}, {"pb": 1})
	p.succession(true)
	p.start(ENCOUNTER)
	p.refused_actions("wrong_state")
	p.say("One.")
	p.refused_actions("wrong_state")
	p.say("ra")
	p.succession(false)
	p.start({"kind": "lose_container", "container_kind": "relationship"})
	p.eq("outside a succession the last Relationship is offered",
			p.question()["options"], [{"id": "ra", "ends_game": true}])
	p.say("ra")
	p.say("none")
	p.eq("the game is over", p.plain.game_over_reason(), "last_relationship_lost")
	p.refused_actions("game_over")
	return p.finish()


# --- Saving ---


func test_every_question_was_saved_and_told_apart() -> String:
	var p := _line(3, {"ra": 1}, {"pb": 1})
	p.to_the_check(true)
	p.fit(0)
	p.lose_slot()
	p.fit(0)
	p.eq("questions saved", p.reloads, {"write_entry": 3, "place_entry": 3, "keep_project": 1,
			"give_up_container": 2, "save_entry": 2})
	# That a succession is on is not in the data: the slots count when it is not said.
	var q := _line(2, {"ra": 1}, {"pb": 1})
	q.succession(true)
	q.start(ENCOUNTER)
	q.say("One.")
	q.eq("not said", q.saved.question()["options"], ["ra"])
	q.eq("said", q.saved.question(true)["options"], ["ra", "new"])
	return "; ".join([p.finish(), q.finish()].filter(func(text: String) -> bool: return text != ""))


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
