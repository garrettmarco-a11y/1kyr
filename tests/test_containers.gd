extends RefCounted
## Test cases from section 14 of hub/specs/projects-relationships-archive.md.
## The number in a test's name is the case number.

const ContainersScript := preload("res://scripts/sim/containers.gd")

const LIMITS := {
	"MAX_ACTIVE_CONTAINERS": 5,
	"MAX_ENTRIES_PER_CONTAINER": 3,
	"MAX_ARCHIVE_ENTRIES": 4,
	"COMPLETION_UNCHECKS": 1,
	"CONTAINER_NAME_MIN_LENGTH": 1,
	"CONTAINER_NAME_MAX_LENGTH": 80,
	"ENTRY_TEXT_MIN_LENGTH": 1,
	"ENTRY_TEXT_MAX_LENGTH": 500,
}

const WRITE := {"kind": "create_entry"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const LOSE_ENTRY := {"kind": "lose_entry"}
const LOSE_EXPERIMENT := {"kind": "lose_entry", "entry_kind": "experiment"}
const LOSE_ENCOUNTER := {"kind": "lose_entry", "entry_kind": "encounter"}
const MOVE := {"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"]}
const MOVE_TWO := {
	"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2,
}
const MOVE_ARCHIVED := {"kind": "move_entry", "entry_kind": "experiment", "from": ["archived"]}
const REGAIN := {"kind": "regain_entry", "entry_kind": "experiment"}
const LOSE_ANY := {"kind": "lose_container"}
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}


## One game under test. It collects what went wrong; finish() ends every test.
class Game:
	var c
	var problems: Array[String] = []

	## Each dictionary maps a container id to its entry ids, or to how many
	## entries it has: "pa": 2 holds "a1" and "a2".
	func _init(relationships: Dictionary, projects: Dictionary, limits: Dictionary = LIMITS) -> void:
		c = ContainersScript.new(limits, _list(relationships), _list(projects))
		_check_rules("at the start")

	static func _list(boxes: Dictionary) -> Array:
		var list := []
		for id: String in boxes:
			var ids = boxes[id]
			if ids is int:
				ids = range(1, ids + 1).map(func(n): return "%s%d" % [id[1], n])
			list.append({
				"id": id,
				"name": "Name of " + id,
				"entries": ids.map(func(e): return {"id": e, "text": "Text of " + e}),
			})
		return list

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	## Starts a step and answers its questions; returns the last result.
	func play(step: Dictionary, answers: Array = []) -> Dictionary:
		eq("status of %s" % step, c.status(step), "ready")
		var result: Dictionary = c.start(step)
		for value in answers:
			result = say(value)
		return result

	func say(value: Variant) -> Dictionary:
		var result: Dictionary = c.answer(value)
		if result["result"] == "error":
			problems.append("answer %s was refused: %s" % [value, result["error"]])
		eq("question in the result", result.get("question", {}), c.question())
		return result

	## Answers without anything on the record changing.
	func say_quietly(value: Variant) -> Dictionary:
		var before: Dictionary = c.record()
		var result := say(value)
		eq("record after answering %s" % value, c.record(), before)
		return result

	func refused(value: Variant, error: String) -> void:
		var before := everything()
		eq("answer %s" % str(value).left(40), c.answer(value), {"result": "error", "error": error})
		eq("state after a refused answer", everything(), before)

	func refused_step(step: Dictionary, error: String) -> void:
		var before := everything()
		eq("start %s" % step, c.start(step), {"result": "error", "error": error})
		eq("state after a refused step", everything(), before)

	func skipped(step: Dictionary) -> void:
		var before := everything()
		eq("status of %s" % step, c.status(step), "skipped")
		eq("start %s" % step, c.start(step), {
			"result": "skipped", "entries": [], "containers": [],
			"completed_projects": [], "just_completed": [],
		})
		eq("state after a skipped step", everything(), before)

	func everything() -> Array:
		return [c.record(), c.question(), c.game_over_reason(), c.counts(), c.slots_used()]

	func asks(kind: String, options: Array) -> void:
		eq("question", c.question().get("kind", ""), kind)
		eq("options of " + kind, c.question().get("options", []), options)

	func container(id: String) -> Dictionary:
		return _find("containers", id)

	func entry(id: String) -> Dictionary:
		return _find("entries", id)

	func _find(list: String, id: String) -> Dictionary:
		for item: Dictionary in c.record()[list]:
			if item["id"] == id:
				return item
		problems.append("%s is not among the %s" % [id, list])
		return {"id": id, "name": "", "text": "", "kind": "", "state": "", "entries": [], "container_id": ""}

	func holds(id: String, state: String, entries: Array) -> void:
		eq(id + " state", container(id)["state"], state)
		eq(id + " entries", container(id)["entries"], entries)

	func states(ids: Array, state: String) -> void:
		for id: String in ids:
			eq(id + " state", entry(id)["state"], state)

	func archive(ids: Array) -> void:
		eq("Archive", c.record()["archive"], ids)

	func slots(n: int) -> void:
		eq("slots used", c.slots_used(), n)

	func finish() -> String:
		_check_rules("at the end")
		return "; ".join(problems)

	## The seven rules of section 3.4.
	func _check_rules(when: String) -> void:
		var record: Dictionary = c.record()
		var places := {}
		var active := 0
		var by_id := {}
		for e: Dictionary in record["entries"]:
			by_id[e["id"]] = e
			places[e["id"]] = 0
		for box: Dictionary in record["containers"]:
			var size: int = box["entries"].size()
			var project: bool = box["kind"] == "project"
			active += int(box["state"] == "active")
			var sizes: Array = {
				"active": [0, 1, 2] if project else [0, 1, 2, 3],
				"completed": [3] if project else [],
				"lost": [0],
			}[box["state"]]
			_rule(size in sizes, "3.4 rules 3 to 5: %s" % box, when)
			for id: String in box["entries"]:
				var e: Dictionary = by_id[id]
				places[id] += 1
				_rule(e["kind"] == ("experiment" if project else "encounter"), "3.4 rule 1: %s" % e, when)
				_rule(e["state"] == box["state"] and e["container_id"] == box["id"], "3.2: %s" % e, when)
		_rule(active <= 5, "3.4 rule 2", when)
		_rule(record["archive"].size() <= 4, "3.4 rule 6", when)
		for id: String in record["archive"]:
			places[id] += 1
			_rule(by_id[id]["state"] == "archived", "3.4 rule 7: %s" % id, when)
		for id: String in places:
			var state: String = by_id[id]["state"]
			var expected := 1 if state in ["active", "completed", "archived"] else 0
			_rule(places[id] == expected, "3.4 rule 7: %s is in %d places" % [id, places[id]], when)
			_rule(state != "pending" or c.game_over_reason() != "", "3.4 rule 7: %s is pending" % id, when)

	func _rule(holds_true: bool, what: String, when: String) -> void:
		if not holds_true:
			problems.append("%s, broken %s" % [what, when])


func _named(container_name: String) -> Dictionary:
	return {"option": "new", "name": container_name}


func _give_up_options(ids: Array, ending: String = "") -> Array:
	return ids.map(func(id): return {"id": id, "ends_game": id == ending})


# --- Placing ---

func test_case_01_experiment_places() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.eq("question", g.c.question(), {
		"kind": "place_entry", "step_kind": "create_entry",
		"options": ["pa", "new"], "entry_id": "experiment_1",
	})
	g.refused("rb", "not_legal")
	g.say("pa")
	g.holds("pa", "active", ["a1", "experiment_1"])
	return g.finish()


func test_case_02_new_relationship() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	var result := g.play(WRITE_ENCOUNTER, ["  We talk.  ", _named("  Work  ")])
	g.eq("result", result, {
		"result": "done", "entries": ["encounter_1"], "containers": ["relationship_1"],
		"completed_projects": [], "just_completed": [],
	})
	g.eq("container", g.container("relationship_1"), {
		"id": "relationship_1", "name": "Work", "kind": "relationship",
		"entries": ["encounter_1"], "state": "active",
	})
	g.eq("entry", g.entry("encounter_1"), {
		"id": "encounter_1", "text": "We talk.", "kind": "encounter",
		"state": "active", "container_id": "relationship_1",
	})
	g.slots(3)
	return g.finish()


func test_cases_03_and_04_full_relationship() -> String:
	var g := Game.new({"rb": 3}, {"pa": 1})
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.asks("place_entry", ["new"])
	g.refused("rb", "not_legal")
	g.states(["encounter_1"], "pending")
	g.holds("rb", "active", ["b1", "b2", "b3"])
	g.say(_named("Other"))
	return g.finish()


func test_case_05_third_encounter_does_not_complete() -> String:
	var g := Game.new({"rb": 2}, {})
	var result := g.play(WRITE_ENCOUNTER, ["Text", "rb"])
	g.eq("result", result["result"], "done")
	g.eq("completed", result["completed_projects"], [])
	g.holds("rb", "active", ["b1", "b2", "encounter_1"])
	g.slots(1)
	return g.finish()


func test_case_06_only_a_relationship_with_space() -> String:
	var g := Game.new({"rb": 3, "re": 2}, {"pa": 1, "pc": 1, "pd": 1})
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.asks("place_entry", ["re"])
	g.refused(_named("Other"), "not_legal")
	g.say("re")
	g.slots(5)
	return g.finish()


func test_case_07_only_the_project() -> String:
	var g := Game.new({"rb": 3, "rc": 3, "rd": 3, "re": 3}, {"pa": 0})
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.asks("place_entry", ["pa"])
	g.say("pa")
	g.slots(5)
	return g.finish()


func test_case_08_text_limits() -> String:
	var g := Game.new({"rb": 1}, {})
	g.play(WRITE_ENCOUNTER)
	g.eq("question", g.c.question(), {
		"kind": "write_entry", "step_kind": "create_entry",
		"options": [], "entry_kind": "encounter",
	})
	g.refused("   ", "empty_text")
	g.refused("x".repeat(501), "text_too_long")
	g.say(" " + "x".repeat(500) + " ")
	g.eq("length", g.entry("encounter_1")["text"].length(), 500)
	g.say("rb")
	return g.finish()


func test_case_09_name_limits() -> String:
	var g := Game.new({"rb": 1}, {})
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.refused(_named(""), "empty_name")
	g.refused(_named("   "), "empty_name")
	g.refused("new", "empty_name")
	g.refused(_named("x".repeat(81)), "name_too_long")
	g.say(_named("x".repeat(80)))
	g.eq("length", g.container("relationship_1")["name"].length(), 80)
	return g.finish()


func test_case_10_unknown_id() -> String:
	var g := Game.new({"rb": 1}, {})
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.refused("nope", "unknown_id")
	g.say("rb")
	return g.finish()


# --- No room and giving up ---

func test_case_11_give_up_for_an_encounter() -> String:
	var g := Game.new({"rb": 3, "re": 3}, {"pa": 2, "pc": 1, "pd": 1})
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.eq("question", g.c.question(), {
		"kind": "give_up_container", "step_kind": "create_entry",
		"options": _give_up_options(["rb", "re", "pa", "pc", "pd"]),
		"no_room": true, "entry_id": "encounter_1",
	})
	g.say_quietly("pa")
	g.eq("question", g.c.question(), {
		"kind": "save_entry", "step_kind": "create_entry",
		"options": ["a1", "a2", "none"], "container_id": "pa",
	})
	g.say("a1")
	g.asks("place_entry", ["new"])
	var result := g.say(_named("Club"))
	g.eq("entries changed", result["entries"], ["encounter_1", "a1", "a2"])
	g.eq("containers changed", result["containers"], ["pa", "relationship_1"])
	g.holds("pa", "lost", [])
	g.states(["a1"], "archived")
	g.states(["a2"], "lost")
	g.archive(["a1"])
	g.eq("name", g.container("relationship_1")["name"], "Club")
	g.holds("relationship_1", "active", ["encounter_1"])
	g.slots(5)
	return g.finish()


func test_case_12_give_up_for_an_experiment() -> String:
	var g := Game.new({"rb": 1, "rc": 1, "rd": 1, "re": 1, "rf": 1}, {})
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.asks("give_up_container", _give_up_options(["rb", "rc", "rd", "re", "rf"]))
	g.say_quietly("rb")
	g.asks("save_entry", ["b1", "none"])
	g.say("none")
	g.asks("place_entry", ["new"])
	g.say(_named("Ward"))
	g.holds("rb", "lost", [])
	g.states(["b1"], "lost")
	g.archive([])
	g.holds("project_1", "active", ["experiment_1"])
	return g.finish()


func test_case_13_new_before_giving_up() -> String:
	var g := Game.new({"rb": 1, "rc": 1, "rd": 1, "re": 1, "rf": 1}, {})
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.refused("new", "not_legal")
	g.refused(_named("Ward"), "not_legal")
	g.asks("give_up_container", _give_up_options(["rb", "rc", "rd", "re", "rf"]))
	for value in ["rb", "none", _named("Ward")]:
		g.say(value)
	return g.finish()


func test_case_14_give_up_an_empty_container() -> String:
	var g := Game.new({"rb": 3, "re": 3}, {"pa": 0, "pc": 1, "pd": 1})
	g.play(WRITE_ENCOUNTER, ["Text", "pa"])
	g.asks("place_entry", ["new"])
	g.holds("pa", "lost", [])
	g.slots(4)
	g.say(_named("Club"))
	return g.finish()


## PA(2), RB(1), Arc(4). Three archived Experiments come from the start, x1 to
## x3; the fourth had to be written in play and is "experiment_1".
func _full_archive() -> Game:
	var g := Game.new({"rb": 1}, {"pa": 2, "px": ["x1"], "py": ["x2"], "pz": ["x3"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(LOSE_PROJECT, ["py", "x2"])
	g.play(LOSE_PROJECT, ["pz", "x3"])
	g.play(WRITE_EXPERIMENT, ["Text", _named("Spare")])
	g.play(LOSE_PROJECT, ["project_1", "experiment_1"])
	g.archive(["x1", "x2", "x3", "experiment_1"])
	g.slots(2)
	return g


func _case_15() -> Game:
	var g := _full_archive()
	g.play(LOSE_PROJECT)
	g.asks("give_up_container", _give_up_options(["pa"]))
	g.say_quietly("pa")
	g.asks("save_entry", ["a1", "a2", "none"])
	g.say_quietly("a1")
	return g


func test_case_15_drop_for_a_full_archive() -> String:
	var g := _case_15()
	g.eq("question", g.c.question(), {
		"kind": "drop_archived", "step_kind": "lose_container",
		"options": ["x1", "x2", "x3", "experiment_1", "none"], "entry_id": "a1",
	})
	g.refused("a2", "not_legal")
	g.refused("nope", "unknown_id")
	var result := g.say("x2")
	g.eq("entries changed", result["entries"], ["x2", "a1", "a2"])
	g.archive(["x1", "x3", "experiment_1", "a1"])
	g.states(["x2", "a2"], "lost")
	g.holds("pa", "lost", [])
	return g.finish()


func test_case_16_save_none_after_all() -> String:
	var g := _case_15()
	g.eq("result", g.say("none")["result"], "done")
	g.archive(["x1", "x2", "x3", "experiment_1"])
	g.states(["a1", "a2"], "lost")
	g.holds("pa", "lost", [])
	return g.finish()


func test_case_17_archive_with_room() -> String:
	var g := Game.new({"rb": 1}, {"pa": 2, "px": ["x1"], "py": ["x2"], "pz": ["x3"]})
	for i in [["px", "x1"], ["py", "x2"], ["pz", "x3"]]:
		g.play(LOSE_PROJECT, i)
	g.eq("result", g.play(LOSE_PROJECT, ["pa", "a2"])["result"], "done")
	g.archive(["x1", "x2", "x3", "a2"])
	return g.finish()


func test_case_18_lose_a_relationship() -> String:
	var g := Game.new({"rb": 1, "rc": 1}, {"pa": 1})
	g.play(LOSE_RELATIONSHIP)
	g.eq("question", g.c.question(), {
		"kind": "give_up_container", "step_kind": "lose_container",
		"options": _give_up_options(["rb", "rc"]), "no_room": false,
	})
	g.refused("pa", "not_legal")
	g.say("rb")
	g.say("none")
	return g.finish()


func test_case_19_lose_either_kind() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	g.play(LOSE_ANY)
	g.asks("give_up_container", _give_up_options(["rb", "pa"], "rb"))
	g.say("pa")
	g.say("none")
	g.eq("game over", g.c.game_over_reason(), "")
	return g.finish()


## Completes PC by writing a third Experiment, "experiment_1", in it.
func _with_completed_pc(relationships: Dictionary, projects: Dictionary) -> Game:
	projects["pc"] = 2
	var g := Game.new(relationships, projects)
	g.eq("completed", g.play(WRITE_EXPERIMENT, ["Text", "pc"])["completed_projects"], ["pc"])
	return g


func test_case_20_only_a_completed_project() -> String:
	var g := _with_completed_pc({"rb": 1}, {})
	g.skipped(LOSE_PROJECT)
	return g.finish()


func test_case_21_completed_project_is_protected() -> String:
	var g := _with_completed_pc({"rb": 1}, {"pa": 1})
	g.play(LOSE_PROJECT)
	g.asks("give_up_container", _give_up_options(["pa"]))
	g.refused("pc", "not_legal")
	g.holds("pc", "completed", ["c1", "c2", "experiment_1"])
	g.say("pa")
	g.say("none")
	return g.finish()


# --- Completion. The uncheck itself belongs to the turn engine. ---

func test_cases_22_23_24_and_29_writing_completes() -> String:
	var g := Game.new({"rb": 1}, {"pa": 2})
	var result := g.play(WRITE_EXPERIMENT, ["Text", "pa"])
	g.eq("result", result, {
		"result": "done", "entries": ["experiment_1", "a1", "a2"], "containers": ["pa"],
		"completed_projects": ["pa"], "just_completed": ["pa"],
	})
	g.holds("pa", "completed", ["a1", "a2", "experiment_1"])
	g.states(["a1", "a2", "experiment_1"], "completed")
	g.slots(1)
	return g.finish()


func test_case_25_moving_completes() -> String:
	var g := Game.new({"rb": 1}, {"pa": 2, "pc": 1})
	var result := g.play(MOVE, ["c1", "pa"])
	g.eq("result", result["result"], "done")
	g.eq("completed", result["just_completed"], ["pa"])
	g.eq("containers changed", result["containers"], ["pc", "pa"])
	g.holds("pa", "completed", ["a1", "a2", "c1"])
	g.holds("pc", "active", [])
	g.slots(2)
	return g.finish()


func test_case_26_moving_from_the_archive_completes() -> String:
	var g := _full_archive()
	g.eq("completed", g.play(MOVE, ["x1", "pa"])["just_completed"], ["pa"])
	g.holds("pa", "completed", ["a1", "a2", "x1"])
	g.archive(["x2", "x3", "experiment_1"])
	return g.finish()


func test_case_27_regaining_completes() -> String:
	var g := Game.new({"rb": 1}, {"pa": 2, "py": ["y"]})
	g.play(LOSE_PROJECT, ["py", "none"])
	g.eq("completed", g.play(REGAIN, ["y", "pa"])["just_completed"], ["pa"])
	g.holds("pa", "completed", ["a1", "a2", "y"])
	return g.finish()


func test_case_28_two_moves_complete_two_projects() -> String:
	var g := Game.new({"rb": 1}, {"pa": 2, "pc": 2, "px": ["x1"], "py": ["x2"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(LOSE_PROJECT, ["py", "x2"])
	g.play(MOVE_TWO, ["x1"])
	# The first completion is reported between the two moves.
	var result := g.say("pa")
	g.eq("result", result["result"], "question")
	g.eq("just completed", result["just_completed"], ["pa"])
	g.holds("pa", "completed", ["a1", "a2", "x1"])
	g.asks("choose_entry", ["x2", "none"])
	result = g.say("x2")
	g.eq("just completed", result["just_completed"], [])
	result = g.say("pc")
	g.eq("result", result["result"], "done")
	g.eq("just completed", result["just_completed"], ["pc"])
	g.eq("completed", result["completed_projects"], ["pa", "pc"])
	return g.finish()


func test_case_30_completion_frees_a_slot() -> String:
	var g := Game.new({"rb": 3, "rc": 3, "rd": 3, "re": 3}, {"pa": 2})
	g.play(WRITE_EXPERIMENT, ["Text", "pa"])
	g.slots(4)
	g.play(WRITE_ENCOUNTER, ["Text"])
	g.asks("place_entry", ["new"])
	g.say(_named("Club"))
	g.slots(5)
	return g.finish()


func test_case_31_nothing_goes_in_a_completed_project() -> String:
	var g := _with_completed_pc({"rb": 1}, {})
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.asks("place_entry", ["new"])
	g.refused("pc", "not_legal")
	g.say(_named("Next"))
	return g.finish()


# --- Losing a single entry ---

func test_case_32_what_can_be_lost() -> String:
	var g := _with_completed_pc({"rb": 1, "rx": ["x2"]}, {"pa": 1, "px": ["x1"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(LOSE_RELATIONSHIP, ["rx", "x2"])
	g.play(LOSE_EXPERIMENT)
	g.eq("question", g.c.question(), {
		"kind": "choose_entry", "step_kind": "lose_entry", "options": ["a1", "x1"],
	})
	g.refused("x2", "not_legal")
	g.refused("none", "not_legal")
	g.say("x1")
	return g.finish()


func test_case_33_an_emptied_project_stays() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	g.eq("result", g.play(LOSE_EXPERIMENT, ["a1"]), {
		"result": "done", "entries": ["a1"], "containers": ["pa"],
		"completed_projects": [], "just_completed": [],
	})
	g.states(["a1"], "lost")
	g.eq("last container", g.entry("a1")["container_id"], "pa")
	g.holds("pa", "active", [])
	g.play(WRITE_EXPERIMENT, ["Text"])
	g.asks("place_entry", ["pa", "new"])
	g.say("pa")
	return g.finish()


func test_case_34_completed_experiments_cannot_be_lost() -> String:
	var g := _with_completed_pc({"rb": 1}, {})
	g.skipped(LOSE_EXPERIMENT)
	g.holds("pc", "completed", ["c1", "c2", "experiment_1"])
	return g.finish()


func test_case_35_completed_experiment_as_an_answer() -> String:
	var g := _with_completed_pc({"rb": 1}, {"pa": 1})
	g.play(LOSE_EXPERIMENT)
	g.asks("choose_entry", ["a1"])
	g.refused("c1", "not_legal")
	g.say("a1")
	return g.finish()


func test_case_36_losing_the_last_encounter() -> String:
	var g := Game.new({"rb": 1}, {})
	g.eq("result", g.play(LOSE_ENCOUNTER, ["b1"])["result"], "done")
	g.holds("rb", "active", [])
	g.eq("game over", g.c.game_over_reason(), "")
	g.eq("Relationships", g.c.counts()["relationships"], 1)
	return g.finish()


func test_case_37_losing_an_archived_entry() -> String:
	var g := Game.new({"rb": 1}, {"px": ["x1"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(LOSE_ENTRY)
	g.asks("choose_entry", ["b1", "x1"])
	g.say("x1")
	g.archive([])
	g.states(["x1"], "lost")
	return g.finish()


# --- Moving and regaining ---

func test_case_38_nowhere_to_go() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	g.skipped(MOVE)
	g.skipped(MOVE_TWO)
	return g.finish()


func test_case_39_no_project_to_move_to() -> String:
	var g := Game.new({"rb": 1}, {"px": ["x1"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.skipped(MOVE)
	return g.finish()


func test_case_40_no_entry_moves_twice() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "pc": 1})
	g.play(MOVE_TWO)
	g.eq("question", g.c.question(), {
		"kind": "choose_entry", "step_kind": "move_entry",
		"options": ["a1", "c1", "none"], "moves_left": 2,
	})
	g.say("a1")
	g.asks("place_entry", ["pc"])
	g.say("pc")
	g.eq("question", g.c.question(), {
		"kind": "choose_entry", "step_kind": "move_entry",
		"options": ["c1", "none"], "moves_left": 1,
	})
	g.refused("a1", "not_legal")
	g.eq("result", g.say("none")["result"], "done")
	g.holds("pa", "active", [])
	g.holds("pc", "active", ["c1", "a1"])
	return g.finish()


func test_case_40_second_move() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "pc": 1})
	g.play(MOVE_TWO, ["a1", "pc", "c1"])
	g.asks("place_entry", ["pa"])
	g.eq("result", g.say("pa")["result"], "done")
	g.holds("pa", "active", ["c1"])
	g.holds("pc", "active", ["a1"])
	return g.finish()


func test_case_41_archived_only() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "pc": 1, "px": ["x1"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(MOVE_ARCHIVED)
	g.asks("choose_entry", ["x1"])
	g.refused("a1", "not_legal")
	g.refused("none", "not_legal")
	g.say("x1")
	g.asks("place_entry", ["pa", "pc"])
	g.refused(_named("Other"), "not_legal")
	g.say("pc")
	g.holds("pc", "active", ["c1", "x1"])
	g.archive([])
	return g.finish()


func test_case_42_regain_in_a_new_project() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "py": ["y"]})
	g.play(LOSE_PROJECT, ["py", "none"])
	g.play(REGAIN)
	g.asks("choose_entry", ["y"])
	g.say("y")
	g.asks("place_entry", ["pa", "new"])
	g.say(_named("Again"))
	g.eq("entry", g.entry("y"), {
		"id": "y", "text": "Text of y", "kind": "experiment",
		"state": "active", "container_id": "project_1",
	})
	g.eq("name", g.container("project_1")["name"], "Again")
	g.holds("py", "lost", [])
	return g.finish()


func test_case_43_no_room_to_regain() -> String:
	var g := Game.new({"rb": 1, "rc": 1, "rd": 1, "re": 1}, {"py": ["y"]})
	g.play(LOSE_PROJECT, ["py", "none"])
	g.play(WRITE_ENCOUNTER, ["Text", _named("Fifth")])
	g.slots(5)
	g.skipped(REGAIN)
	return g.finish()


func test_case_44_nothing_to_regain() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1})
	g.skipped(REGAIN)
	return g.finish()


func test_case_45_regain_a_dropped_entry() -> String:
	var g := _case_15()
	g.say("x2")
	g.play(REGAIN)
	g.asks("choose_entry", ["a2", "x2"])
	g.say("x2")
	g.asks("place_entry", ["new"])
	g.say(_named("Return"))
	g.eq("name", g.container("project_2")["name"], "Return")
	g.holds("project_2", "active", ["x2"])
	return g.finish()


# --- Counting ---

func test_cases_46_and_47_counts() -> String:
	var g := _with_completed_pc({"rb": 1, "rc": 0, "rx": ["x2"]}, {"px": ["x1", "y"]})
	g.play(LOSE_PROJECT, ["px", "x1"])
	g.play(LOSE_RELATIONSHIP, ["rx", "x2"])
	g.play(WRITE_EXPERIMENT, ["Text", _named("PA")])
	g.states(["y"], "lost")
	g.eq("counts", g.c.counts(),
		{"relationships": 2, "projects": 1, "experiments": 2, "encounters": 2})
	g.eq("more", g.c.counts()["relationships"] > g.c.counts()["experiments"], false)
	return g.finish()


func test_case_48_completed_experiments_do_not_count() -> String:
	var g := _with_completed_pc({"rb": 1, "rc": ["r1"]}, {})
	g.eq("counts", g.c.counts(),
		{"relationships": 2, "projects": 0, "experiments": 0, "encounters": 2})
	g.play(LOSE_RELATIONSHIP)
	g.asks("give_up_container", _give_up_options(["rb", "rc"]))
	g.say("rc")
	g.eq("result", g.say("none")["result"], "done")
	g.eq("game over", g.c.game_over_reason(), "")
	return g.finish()


# --- The last Relationship ---

func test_case_49_losing_the_last_relationship() -> String:
	var g := Game.new({"rb": 2}, {"pa": 1})
	g.play(LOSE_RELATIONSHIP)
	g.asks("give_up_container", _give_up_options(["rb"], "rb"))
	g.say_quietly("rb")
	g.eq("result", g.say("b1"), {
		"result": "game_over", "reason": "last_relationship_lost",
		"entries": ["b1", "b2"], "containers": ["rb"],
		"completed_projects": [], "just_completed": [],
	})
	g.eq("reason", g.c.game_over_reason(), "last_relationship_lost")
	g.archive(["b1"])
	g.states(["b1"], "archived")
	g.states(["b2"], "lost")
	g.holds("rb", "lost", [])
	return g.finish()


func _case_50() -> Game:
	var g := Game.new({"rb": 3}, {"pa": 1, "pc": 1, "pd": 1, "pe": 1})
	g.play(WRITE_ENCOUNTER, ["We meet once more."])
	g.asks("give_up_container", _give_up_options(["rb", "pa", "pc", "pd", "pe"], "rb"))
	return g


func test_cases_50_and_52_game_over_while_making_room() -> String:
	var g := _case_50()
	g.say_quietly("rb")
	var result := g.say("none")
	g.eq("result", result["result"], "game_over")
	g.eq("reason", result["reason"], "last_relationship_lost")
	g.eq("open question", g.c.question(), {})
	g.eq("entry", g.entry("encounter_1"), {
		"id": "encounter_1", "text": "We meet once more.", "kind": "encounter",
		"state": "pending", "container_id": "",
	})
	# Case 52: every later change is refused.
	for step in [WRITE, WRITE_EXPERIMENT, LOSE_ENTRY, MOVE, MOVE_TWO, REGAIN, LOSE_ANY, {}]:
		g.refused_step(step, "game_over")
	for value in ["pa", "new", _named("Club"), "nope", 5]:
		g.refused(value, "game_over")
	return g.finish()


func test_case_51_give_up_a_project_instead() -> String:
	var g := _case_50()
	g.say("pa")
	g.say("none")
	g.eq("result", g.say(_named("Club"))["result"], "done")
	g.eq("Relationships", g.c.counts()["relationships"], 2)
	g.eq("game over", g.c.game_over_reason(), "")
	return g.finish()


func test_case_53_another_relationship_is_left() -> String:
	var g := Game.new({"rb": 1, "rc": 1}, {})
	g.eq("result", g.play(LOSE_RELATIONSHIP, ["rb", "none"])["result"], "done")
	g.eq("game over", g.c.game_over_reason(), "")
	return g.finish()


func test_case_54_archived_encounter_is_not_a_relationship() -> String:
	var g := Game.new({"rb": 1, "rx": ["x1"]}, {})
	g.play(LOSE_RELATIONSHIP, ["rx", "x1"])
	g.eq("result", g.play(LOSE_RELATIONSHIP, ["rb", "none"])["result"], "game_over")
	g.archive(["x1"])
	return g.finish()


# --- The ready-made wizard ---

func _wizard() -> Game:
	return Game.new(
		{"family": ["chalk_on_the_floorboards"], "the_office": ["a_report_i_forgot"]},
		{
			"learn_to_read_the_grimoire": ["until_the_ink_moves"],
			"prove_it_was_real": ["warding_an_empty_room"],
		})


func test_case_55_the_wizard() -> String:
	var g := _wizard()
	g.slots(4)
	g.eq("counts", g.c.counts(),
		{"relationships": 2, "projects": 2, "experiments": 2, "encounters": 2})
	g.archive([])
	g.eq("made order", g.c.record()["containers"].map(func(box): return box["id"]),
		["family", "the_office", "learn_to_read_the_grimoire", "prove_it_was_real"])
	return g.finish()


func test_case_56_the_wizard_completes_a_project() -> String:
	var g := _wizard()
	g.play(WRITE_ENCOUNTER, ["One", _named("Club")])
	g.slots(5)
	g.play(WRITE_EXPERIMENT, ["Two", "prove_it_was_real"])
	g.slots(5)
	var result := g.play(WRITE_EXPERIMENT, ["Three", "prove_it_was_real"])
	g.eq("completed", result["completed_projects"], ["prove_it_was_real"])
	g.eq("result", result["result"], "done")
	g.slots(4)
	return g.finish()


# --- Not in the table ---

func test_open_kind_is_asked_first() -> String:
	var g := Game.new({"rb": 1}, {})
	g.play(WRITE)
	g.eq("question", g.c.question(), {
		"kind": "choose_entry_kind", "step_kind": "create_entry",
		"options": ["experiment", "encounter"],
	})
	g.refused("project", "unknown_id")
	g.refused("none", "not_legal")
	g.say("experiment")
	g.say("Text")
	g.asks("place_entry", ["new"])
	g.say(_named("First"))
	g.holds("project_1", "active", ["experiment_1"])
	return g.finish()


func test_wrong_state_and_bad_value() -> String:
	var g := Game.new({"rb": 1}, {})
	g.refused("rb", "wrong_state")
	g.refused_step({"kind": "check_skill"}, "bad_value")
	g.play(WRITE_ENCOUNTER)
	g.refused_step(LOSE_ANY, "wrong_state")
	g.refused(5, "bad_value")
	g.refused(_named("Text"), "bad_value")
	g.say("Text")
	for value in [null, 5, {}, {"option": 5}, {"option": "new", "name": 5}]:
		g.refused(value, "bad_value")
	g.say("rb")
	return g.finish()


func test_errors_while_giving_up() -> String:
	var g := Game.new({"rb": 1, "rc": 1}, {"pa": 2})
	g.play(LOSE_ANY)
	for value in ["a1", "none"]:
		g.refused(value, "not_legal")
	g.say_quietly("pa")
	for value in ["b1", "pa", "new"]:
		g.refused(value, "not_legal")
	g.refused("nope", "unknown_id")
	g.say("a2")
	g.archive(["a2"])
	return g.finish()


func test_stopping_before_the_first_move_is_skipped() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "pc": 1})
	var before: Dictionary = g.c.record()
	g.eq("result", g.play(MOVE_TWO, ["none"])["result"], "skipped")
	g.eq("record", g.c.record(), before)
	return g.finish()


func test_encounters_move_only_where_there_is_space() -> String:
	var g := Game.new({"rb": 1, "rc": 3, "rd": 1}, {"pa": 1})
	g.play({"kind": "move_entry", "entry_kind": "encounter", "from": ["active"]})
	g.asks("choose_entry", ["b1", "c1", "c2", "c3", "d1"])
	g.say("b1")
	g.asks("place_entry", ["rd"])
	g.say("rd")
	g.holds("rb", "active", [])
	g.holds("rd", "active", ["d1", "b1"])
	return g.finish()


func test_saving_lists_entries_in_the_order_made() -> String:
	var g := Game.new({"rb": 1}, {"pa": 1, "pc": 1})
	g.play(MOVE, ["a1", "pc"])
	g.holds("pc", "active", ["c1", "a1"])
	g.play(LOSE_PROJECT, ["pc"])
	g.asks("save_entry", ["a1", "c1", "none"])
	g.say("none")
	return g.finish()


func test_new_ids_pass_over_existing_ones() -> String:
	var g := Game.new({"relationship_1": ["encounter_2"]}, {})
	g.play(WRITE_ENCOUNTER, ["One", _named("Same")])
	g.play(WRITE_ENCOUNTER, ["Two", _named("Same")])
	g.holds("relationship_2", "active", ["encounter_1"])
	g.holds("relationship_3", "active", ["encounter_3"])
	return g.finish()


func test_limits_are_the_ones_passed_in() -> String:
	var limits := LIMITS.duplicate()
	limits["MAX_ACTIVE_CONTAINERS"] = 2
	limits["MAX_ARCHIVE_ENTRIES"] = 1
	limits["ENTRY_TEXT_MAX_LENGTH"] = 4
	limits["CONTAINER_NAME_MAX_LENGTH"] = 3
	var g := Game.new({"rb": 3}, {"pa": 1}, limits)
	g.play(WRITE_ENCOUNTER)
	g.refused("12345", "text_too_long")
	g.say("1234")
	g.asks("give_up_container", _give_up_options(["rb", "pa"], "rb"))
	g.say("pa")
	g.say("a1")
	g.refused(_named("1234"), "name_too_long")
	g.say(_named("123"))
	g.play(LOSE_RELATIONSHIP, ["rb", "b1"])
	g.asks("drop_archived", ["a1", "none"])
	g.say("a1")
	g.archive(["b1"])
	return g.finish()


func test_data_is_copied_in_and_out() -> String:
	var relationships := [{"id": "rb", "name": "B", "entries": [{"id": "b1", "text": "One"}]}]
	var original := relationships.duplicate(true)
	var g := Game.new({"rx": 1}, {})
	g.c = ContainersScript.new(LIMITS, relationships, [])
	g.play(WRITE_ENCOUNTER, ["Text", "rb"])
	g.play(LOSE_ENCOUNTER, ["b1"])
	g.eq("data passed in", relationships, original)
	var before: Dictionary = g.c.record()
	var copy: Dictionary = g.c.record()
	copy["containers"][0]["entries"].clear()
	copy["entries"][0]["text"] = "Changed"
	copy["archive"].append("b1")
	g.eq("record", g.c.record(), before)
	g.play(LOSE_ANY)
	g.c.question()["options"].clear()
	g.asks("give_up_container", _give_up_options(["rb"], "rb"))
	return g.finish()


# --- The state (save-and-resume.md, 2.7) ---


## Gives a step's answers to one game that is made again before each of them, and to
## one that is not.
func _made_again(relationships: Dictionary, projects: Dictionary, step: Dictionary,
		answers: Array) -> String:
	var g := Game.new(relationships, projects)
	var open := Game.new(relationships, projects)
	g.play(step)
	open.play(step)
	for value: Variant in answers:
		var before: Dictionary = g.c.to_data()
		var question: Dictionary = g.c.question()
		var data: Dictionary = JSON.parse_string(JSON.stringify(before))
		if data["step"].has("up_to"):
			data["step"]["up_to"] = int(data["step"]["up_to"])
		g.c = ContainersScript.from_data(LIMITS, data)
		for list: String in ["containers", "entries", "archive", "moved", "changed_entries"]:
			data[list].clear()
		data["step"].clear()
		g.c.to_data()["entries"][0]["text"] = "Changed"
		g.eq("state", g.c.to_data(), before)
		g.eq("question", g.c.question(), question)
		g.eq("answer to %s" % [value], g.say(value), open.say(value))
		g.eq("state after %s" % [value], g.c.to_data(), open.c.to_data())
	g.eq("no question is open", g.c.question(), {})
	return g.finish() + open.finish()


func test_containers_made_again_at_each_question() -> String:
	return (_made_again({"rb": 3, "rc": 1, "rd": 1, "re": 1, "rf": 1}, {}, WRITE,
					["experiment", "Text", "rb", "b2", _named("New")])
			+ _made_again({"rb": 1}, {"pa": 2, "pc": 2, "pd": 0}, MOVE_TWO, ["a1", "pc", "a2", "pd"])
			+ _made_again({"rb": 1}, {"pa": 1}, LOSE_RELATIONSHIP, ["rb", "none"]))
