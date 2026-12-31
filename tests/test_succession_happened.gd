extends RefCounted
## What the screen says about a succession in a prompt entry: the marks and reasons of
## its steps and the lines on what just happened, by hub/specs/play-screen.md, sections
## 5.2, 23.6 and 23.9. Case numbers are those of its section 13.2.
## Events, records and lines of wizards are written by hand here, in the forms of
## section 21 and of hub/specs/succession.md, sections 3 and 8.1.

const DIE := {"kind": "die"}
const CHECK := {"kind": "check_skill"}
const GAIN_RESOURCE := {"kind": "gain_resource"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const COMPLETED := {"kind": "condition", "when": "project_completed", "steps": [GAIN_RESOURCE]}
const MORE := {"kind": "condition", "when": "more_relationships_than_experiments",
		"steps": [GAIN_RESOURCE]}
const COST := {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {}}

const TOOK_OVER := ("%s takes over and is no longer a Character. You have no Heir now."
		+ " If you die without one, the line ends.")
const SKILLS := "Every Skill of the first wizard is lost."
const RELATIONSHIPS := "Every Relationship of the first wizard is lost. Nothing goes to the Archive."
const PLACED := "Your Experiment is in Answer the Knocking."
const JOINED := "Your Experiment is in Prove It Was Real."
const COMPLETE := "Prove It Was Real is complete. Its slot is free."
const CANCELLED := "The new Experiment completed a Project, so the line loses neither a Tradition nor a slot."
const SLOT := "The line loses a slot for good. It has 4 slots now."
const OVER_COST := "The succession is over. The rest of the prompt is skipped. Roll to go on."
const OVER_GOES_ON := "The succession is over. The prompt goes on."
const OVER_ROLL := "The succession is over. Roll to go on."

const ODD_NAMES: Array[String] = ["%s", "%d of 100%", "{0}", "[b]Wren[/b]"]


# --- The cases, as data ---


func test_cases_95_and_96_an_unpaid_cost() -> String:
	var steps := [WRITE_EXPERIMENT, CHECK, GAIN_RESOURCE]
	var line := _line(_by_cost())
	var visit := [_entry("knocking_1", "placed"), _step(1, WRITE_EXPERIMENT, "done", true),
			_wizard(1, "died"), _step(2, CHECK, "died"), _wizard(2, "took_over")]
	var marks := ["Done", "Not paid: the wizard died", "Not carried out"]
	var problem := _lines("case 95", visit, line, [PLACED, TOOK_OVER % "Wren"])
	if problem == "":
		problem = _marks("case 95", steps, visit, _asks(2), marks)
	if problem == "":
		var last := [_entry("knocking_1", "placed"), _slots(4), _over("slot")]
		visit += last
		problem = _lines("case 96", last, line, [PLACED, SLOT, OVER_COST])
	# No row "Write about this prompt" either.
	return problem if problem != "" else _marks("case 96", steps, visit, {}, marks)


func test_case_98_you_die_and_a_step_after_it() -> String:
	var steps := [DIE, GAIN_RESOURCE]
	var line := _line(_by_prompt())
	var visit := [_wizard(1, "died"), _wizard(2, "took_over"), _trait("walls", "lose")]
	var problem := _lines("case 98, the death", visit, line, [TOOK_OVER % "Wren", SKILLS])
	if problem == "":
		problem = _marks("case 98, the death", steps, visit, _asks(1), ["Now", "Waiting"])
	if problem == "":
		problem = _same("case 98, row 1", Wording.step_rows(steps, visit, _asks(1))[0]["lines"],
				[{"indent": 0, "text": "You die"}])
	if problem == "":
		var last := [_entry("knocking_1", "placed"), _slots(4), _over("slot", true), _step(1, DIE, "done")]
		visit += last
		problem = _lines("case 98, afterwards", last, line, [PLACED, SLOT, OVER_GOES_ON])
	if problem == "":
		problem = _marks("case 98, afterwards", steps, visit, {"step": 2, "step_kind": "gain_resource"},
				["Done", "Now"])
	return problem


func test_case_99_you_die_alone() -> String:
	var last := [_entry("knocking_1", "placed"), _slots(4), _over("slot"), _step(1, DIE, "done")]
	var problem := _lines("case 99", last, _line(_by_prompt()), [PLACED, SLOT, OVER_ROLL])
	return problem if problem != "" else _marks("case 99", [DIE],
			[_wizard(1, "died"), _wizard(2, "took_over")] + last, {}, ["Done"])


## The steps left are all skipped, and "The prompt goes on." stands all the same.
func test_case_100_reasons_that_leave_out_the_succession() -> String:
	var rows := [
		[COMPLETED, [_entry("knocking_1", "placed"), _slots(4), _over("slot", true)],
			[PLACED, SLOT, OVER_GOES_ON, "Skipped: If a Project was completed: gain a Resource."],
			"not counting the succession, no Project was completed on this visit"],
		[MORE, [_entry("ward_1", "placed"), _container("prove_it", "completed"), _over("none", true)],
			[JOINED, COMPLETE, CANCELLED, OVER_GOES_ON,
				"Skipped: If you have more Relationships than Experiments: gain a Resource."],
			"not counting the succession, you do not have more Relationships than Experiments"],
	]
	for row: Array in rows:
		var last: Array = row[1] + [_step(1, DIE, "done"), _step(2, row[0], "skipped")]
		var problem := _lines("case 100", last, _line(_by_prompt()), row[2])
		if problem == "":
			problem = _marks("case 100", [DIE, row[0]], [_wizard(1, "died"), _wizard(2, "took_over")]
					+ last, {}, ["Done", "Skipped: %s." % row[3]])
		if problem != "":
			return problem
	return ""


## After "Uncheck nothing" the event succession_over is the only one that says anything.
func test_case_105_a_completed_project() -> String:
	var placed := [_entry("ward_1", "placed"), _container("prove_it", "completed")]
	var problem := _lines("case 105, the question is open", placed, _line(_by_prompt()), [JOINED, COMPLETE])
	for row: Array in [[_by_prompt(), false, OVER_ROLL], [_by_prompt(), true, OVER_GOES_ON],
			[_by_cost(), false, OVER_COST]]:
		var line := _line(row[0])
		var over := _over("none", row[1])
		if problem == "":
			problem = _lines("case 105, \"Uncheck nothing\"", [over], line, [CANCELLED, row[2]])
		if problem == "":
			problem = _lines("case 105, \"Uncheck nothing\" and the step", [over, _step(1, DIE, "done")],
					line, [CANCELLED, row[2]])
		if problem == "":
			problem = _lines("case 105, \"Uncheck: ...\"", [_trait("book", "uncheck"), over], line,
					["Patient Book-Magic is unchecked.", CANCELLED, row[2]])
	return problem


## Two successions in one visit: each action has only its own lines.
func test_case_110_two_successions() -> String:
	var create := {"kind": "create_character", "type": "magical"}
	var steps := [DIE, create, DIE]
	var two := _line(_by_prompt())
	var three := _line(_by_prompt(), _by_prompt()) + [_named("Orla")]
	var actions := [
		["the first death", [_wizard(1, "died"), _wizard(2, "took_over"), _trait("walls", "lose")], two,
			[TOOK_OVER % "Wren", SKILLS], _asks(1), ["Now", "Waiting", "Waiting"]],
		["the first Relationships", [_trait("mend", "gain"), _container("family", "lost"),
			_entry("family_1", "lost")], two, ["Mend a Spine is gained.", RELATIONSHIPS], _asks(1),
			["Now", "Waiting", "Waiting"]],
		["the first is over", [_entry("knocking_1", "placed"), _slots(4), _over("slot", true),
			_step(1, DIE, "done")], two, [PLACED, SLOT, OVER_GOES_ON],
			{"step": 2, "step_kind": "create_character"}, ["Done", "Now", "Waiting"]],
		["the second death", [_trait("orla", "create"), _step(2, create, "done", true),
			_wizard(2, "died"), _wizard(3, "took_over"), _trait("mend", "lose"), _trait("hear", "lose")],
			three, ["Orla is created.", TOOK_OVER % "Orla", "Every Skill of Wren is lost."], _asks(3),
			["Done", "Done", "Now"]],
		["the second Relationships", [_trait("till", "gain"), _container("bookshop", "lost"),
			_entry("bookshop_1", "lost")], three, ["Lie About the Till is gained.",
				"Every Relationship of Wren is lost. Nothing goes to the Archive."], _asks(3),
			["Done", "Done", "Now"]],
		["the second is over", [_entry("knocking_1", "placed"), _slots(3), _over("slot"),
			_step(3, DIE, "done")], three, [PLACED, "The line loses a slot for good. It has 3 slots now.",
				OVER_ROLL], {}, ["Done", "Done", "Done"]],
	]
	var visit := []
	for action: Array in actions:
		visit += action[1]
		var what: String = "case 110, " + action[0]
		var problem := _lines(what, action[1], action[2], action[3])
		if problem == "":
			problem = _marks(what, steps, visit, action[4], action[5])
		if problem != "":
			return problem
	return ""


## The first succession ends and the second death comes in the same action. The first
## wizard died by the prompt and the second of a cost.
func test_one_action_ends_a_succession_and_begins_the_next() -> String:
	var line := _line(_by_prompt(), _by_cost()) + [_named("Orla")]
	var problem := _lines("both in one action", [_entry("knocking_1", "placed"), _slots(4),
			_over("slot", true), _step(1, DIE, "done"), _wizard(2, "died"), _step(2, CHECK, "died"),
			_wizard(3, "took_over"), _trait("mend", "lose")], line,
			[PLACED, SLOT, OVER_GOES_ON, TOOK_OVER % "Orla", "Every Skill of Wren is lost."])
	if problem == "":
		problem = _lines("the end of the second", [_over("tradition")], line, [OVER_COST])
	if problem == "":
		# Without an Heir the second death ends the game, and nobody takes over.
		problem = _lines("no Heir", [_over("slot", true), _step(1, DIE, "done"), _wizard(2, "died")],
				_line(_by_prompt(), _by_cost()), [OVER_GOES_ON])
	return problem


# --- The table in 23.6, row by row ---


func test_every_row_of_the_table() -> String:
	var by_cost := _line(_by_cost())
	var by_prompt := _line(_by_prompt())
	var rows := [
		["died", [_wizard(1, "died")], by_prompt, []],
		["a step that died", [_step(2, CHECK, "died")], by_cost, []],
		["took_over", [_wizard(2, "took_over")], by_cost, [TOOK_OVER % "Wren"]],
		["Skills", [_wizard(2, "took_over"), _trait("walls", "lose"), _trait("mend", "lose"),
			_trait("hear", "lose")], by_cost, [TOOK_OVER % "Wren", SKILLS]],
		["Relationships", [_container("family", "lost"), _container("office", "lost")], by_cost,
			[RELATIONSHIPS]],
		["Projects", [_container("learn", "lost"), _container("starve", "lost")], by_cost,
			["Learn to Read the Grimoire is lost.", "Starve the Lodger is lost."]],
		["entries that go with a container", [_container("family", "lost"), _entry("family_1", "lost"),
			_container("learn", "lost"), _entry("learn_1", "lost")], by_cost,
			[RELATIONSHIPS, "Learn to Read the Grimoire is lost."]],
		["a Tradition", [_trait("book", "lose")], by_cost, ["Patient Book-Magic is lost."]],
		["slots", [_slots(4)], by_cost, [SLOT]],
		["one slot", [_slots(1)], by_cost, ["The line loses a slot for good. It has 1 slot now."]],
		["given up for lack of slots", [_container("office", "given_up"), _entry("office_1", "saved"),
			_entry("office_2", "lost")], by_cost, ["The Office is given up.",
			"An entry is saved to the Archive.", "An Encounter is lost."]],
		["a sentence that waits for its place", [], by_cost, []],
	]
	# The rows of succession_over, with every price.
	for price: String in ["tradition", "slot", "none"]:
		var before := [CANCELLED] if price == "none" else []
		rows.append(["over, a cost, " + price, [_over(price)], by_cost, before + [OVER_COST]])
		rows.append(["over, steps left, " + price, [_over(price, true)], by_prompt, before + [OVER_GOES_ON]])
		rows.append(["over, no steps left, " + price, [_over(price)], by_prompt, before + [OVER_ROLL]])
	for row: Array in rows:
		var problem := _lines(row[0], row[1], row[2], row[3])
		if problem != "":
			return problem
	return ""


## What came before the death stands first, a Skill and an entry lost by a step included.
func test_what_happened_before_the_death_comes_first() -> String:
	return _lines("before the death", [_trait("hear", "lose"), _entry("office_1", "lost"),
			_entry("starve_1", "placed"), _wizard(1, "died"), _step(3, CHECK, "died"),
			_wizard(2, "took_over"), _trait("walls", "lose")], _line(_by_cost()),
			["Hear Paper Breathe is lost.", "An Encounter is lost.",
			"Your Experiment is in Starve the Lodger.", TOOK_OVER % "Wren", SKILLS])


## A cost paid with a Skill, or a step that loses one, after the succession is over.
func test_a_skill_lost_later_has_its_own_line() -> String:
	return _lines("later", [_trait("mend", "lose")], _line(_by_prompt()), ["Mend a Spine is lost."])


func test_a_game_without_a_succession_has_the_usual_lines() -> String:
	var events := [_trait("walls", "check"), _trait("mend", "lose"), _trait("orla", "create"),
			_entry("office_1", "saved"), _entry("office_2", "lost"), _entry("ward_1", "placed"),
			_container("office", "given_up"), _container("prove_it", "completed"),
			_step(1, CHECK, "done", true), _step(2, COMPLETED, "skipped")]
	var usual := Wording.event_lines(events, _record())
	var problem := _same("how many", usual.size(), 9)
	return problem if problem != "" else _lines("the first wizard", events, [_named("")], usual)


func test_the_usual_lines_pass_over_the_new_event() -> String:
	return _same("the usual lines", Wording.event_lines(
			[_trait("book", "lose"), _over("tradition", true), _step(1, DIE, "done")], _record()),
			["Patient Book-Magic is lost."])


# --- 23.9: one succession on the screen ---


## HappenedLines of the ten rows, then the lines after the last answer.
func test_every_row_of_section_23_9() -> String:
	var line := _line(_by_cost())
	var rows := [
		[[_entry("starve_1", "placed"), _wizard(1, "died"), _step(2, {"kind": "lose_resource"}, "died"),
			_wizard(2, "took_over"), _trait("walls", "lose")],
			["Your Experiment is in Starve the Lodger.", TOOK_OVER % "Wren", SKILLS]],
		[[_trait("mend", "gain")], ["Mend a Spine is gained."]],
		[[_trait("hear", "gain")], ["Hear Paper Breathe is gained."]],
		[[_trait("till", "gain"), _container("family", "lost"), _entry("family_1", "lost"),
			_container("office", "lost"), _entry("office_1", "lost"), _entry("office_2", "lost")],
			["Lie About the Till is gained.", RELATIONSHIPS]],
		[[], []],
		[[_entry("bookshop_1", "placed")], ["Your Encounter is in The Bookshop."]],
		[[], []],
		[[_entry("people_1", "placed")], ["Your Encounter is in People Who Ask."]],
		[[_container("learn", "lost"), _entry("learn_1", "lost"), _container("starve", "lost"),
			_entry("starve_1", "lost")],
			["Learn to Read the Grimoire is lost.", "Starve the Lodger is lost."]],
		[[], []],
		[[_entry("knocking_1", "placed"), _slots(4), _over("slot")], [PLACED, SLOT, OVER_COST]],
	]
	for i: int in rows.size():
		var problem := _lines("row %d of 23.9" % (i + 1), rows[i][0], line, rows[i][1])
		if problem != "":
			return problem
	return ""


# --- Names ---


## Case 112, for other odd names too.
func test_case_112_names_come_out_as_typed() -> String:
	for name: String in ODD_NAMES:
		var record := _record()
		Wording.find_by_id(record["traits"], "book")["name"] = name
		for id: String in ["learn", "prove_it"]:
			Wording.find_by_id(record["containers"], id)["name"] = name
		var line := [_named(name, _by_prompt()), _named(name)]
		var problem := _lines(name, [_wizard(2, "took_over"), _trait("walls", "lose"),
				_container("family", "lost"), _container("learn", "lost"), _trait("book", "lose"),
				_entry("ward_1", "placed"), _container("prove_it", "completed"), _over("none", true)], line, [
			name + (TOOK_OVER % ""), "Every Skill of " + name + " is lost.",
			"Every Relationship of " + name + " is lost. Nothing goes to the Archive.",
			name + " is lost.", name + " is lost.", "Your Experiment is in " + name + ".",
			name + " is complete. Its slot is free.", CANCELLED, OVER_GOES_ON], record)
		if problem != "":
			return problem
	return ""


# --- Data ---


## Everything the events above name. A container that is lost keeps no entries, but an
## entry keeps the id of the container it was in.
func _record() -> Dictionary:
	var record := {"traits": [], "containers": [], "entries": [], "archive": [], "slots": 4}
	for row: Array in [["walls", "Listen Through Walls", "skill"], ["mend", "Mend a Spine", "skill"],
			["hear", "Hear Paper Breathe", "skill"], ["till", "Lie About the Till", "skill"],
			["book", "Patient Book-Magic", "tradition"], ["orla", "Orla", "character"]]:
		record["traits"].append({"id": row[0], "name": row[1], "kind": row[2], "type": "magical"})
	for row: Array in [["family", "Family", "relationship", 1], ["office", "The Office", "relationship", 2],
			["bookshop", "The Bookshop", "relationship", 1], ["people", "People Who Ask", "relationship", 1],
			["learn", "Learn to Read the Grimoire", "project", 1],
			["prove_it", "Prove It Was Real", "project", 0], ["starve", "Starve the Lodger", "project", 1],
			["knocking", "Answer the Knocking", "project", 1]]:
		record["containers"].append(
				{"id": row[0], "name": row[1], "kind": row[2], "entries": [], "state": "active"})
		for i: int in row[3]:
			record["entries"].append({"id": "%s_%d" % [row[0], i + 1], "text": "A sentence.",
					"kind": "encounter" if row[2] == "relationship" else "experiment",
					"state": "active", "container_id": row[0]})
	record["entries"].append({"id": "ward_1", "text": "A sentence.", "kind": "experiment",
			"state": "active", "container_id": "prove_it"})
	return record


## The first wizard, who has no name, and Wren. With a second death Wren is dead too.
func _line(first_death: Dictionary, second_death: Dictionary = {}) -> Array:
	return [_named("", first_death), _named("Wren", second_death)]


func _named(name: String, death: Dictionary = {}) -> Dictionary:
	return {"name": name, "character_id": "", "death": death}


func _by_cost() -> Dictionary:
	return {"reason": "unpaid_cost", "cause": COST, "prompt": 1, "entry": 1, "turn": 1}


func _by_prompt() -> Dictionary:
	return {"reason": "prompt_death", "cause": {}, "prompt": 1, "entry": 1, "turn": 1}


## An open question of the succession in this step.
func _asks(step: int) -> Dictionary:
	return {"step": step, "step_kind": "succession"}


func _trait(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


func _entry(id: String, change: String) -> Dictionary:
	return {"event": "entry", "id": id, "change": change}


func _container(id: String, change: String) -> Dictionary:
	return {"event": "container", "id": id, "change": change}


func _wizard(number: int, change: String) -> Dictionary:
	return {"event": "wizard", "number": number, "change": change}


func _slots(slots: int) -> Dictionary:
	return {"event": "slots", "slots": slots}


func _over(price: String, steps_left: bool = false) -> Dictionary:
	return {"event": "succession_over", "price": price, "steps_left": steps_left}


func _step(position: int, step: Dictionary, result: String, asked: bool = false) -> Dictionary:
	return {"event": "step", "step": position, "step_kind": step["kind"], "result": result,
			"inner": false, "declined": false, "asked": asked, "written": step}


# --- Checks ---


func _lines(what: String, events: Array, line: Array, expected: Array,
		record: Dictionary = _record()) -> String:
	var given := [events, record, line]
	var before := given.duplicate(true)
	var problem := _same(what, SuccessionWording.event_lines(events, record, line), expected)
	return "%s: something passed in was changed" % what if problem == "" and given != before else problem


func _marks(what: String, steps: Array, events: Array, request: Dictionary, expected: Array) -> String:
	return _same(what + ", marks", Wording.step_rows(steps, events, request).map(
			func(row: Dictionary) -> String: return row["status"]), expected)


func _same(what: String, found: Variant, expected: Variant) -> String:
	return "" if found == expected else "%s: expected %s, got %s" % [what, expected, found]
