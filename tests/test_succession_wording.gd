extends RefCounted
## The words about a succession, compared with hub/specs/succession.md, section 10.
## All data is written by hand here, in the forms of sections 3, 5.1, 8 and 9.1. The
## helpers also check that nothing passed in was changed and that no id is in the text.

const SuccessionScript := preload("res://scripts/ui/succession_wording.gd")
const WordingScript := preload("res://scripts/ui/wording.gd")

const ANSWERING := "answering"
const READY := "ready_to_roll"
const OVER := "game_over"
const LIMITS := {
	"MAX_ACTIVE_CONTAINERS": 5,
	"MIN_LINE_SLOTS": 2,
	"MAX_ENTRIES_PER_CONTAINER": 3,
	"TRAIT_NAME_MAX_LENGTH": 80,
	"CONTAINER_NAME_MAX_LENGTH": 80,
	"ENTRY_TEXT_MAX_LENGTH": 500,
}
## The data of section 4.2.
const PACK := {
	"text": "Your new wizard will have access to the same Resources and Characters as well as the Archive.",
	"skills": {
		"text": "These can represent mundane abilities or magical spells and abilities.",
		"ask": [{"count": 3}],
	},
	"encounters": [
		{"text": "Create an Encounter involving your previous wizard."},
		{"text": "Create an Encounter with either a Resource or another Character."},
	],
	"experiment": {"text": "Create a new Experiment."},
}
const EMPTY_PACK := {
	"text": "", "skills": {"text": "", "ask": [{"count": 3}]},
	"encounters": [{"text": "A."}, {"text": "B."}], "experiment": {"text": ""},
}
const COST := {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}}
const CHOICE_COST := {"reason": "unpaid_cost", "step_kind": "choice", "filters": {},
		"costs": [{"kind": "check_skill", "type": "magical"}, {"kind": "lose_resource"}]}
const PRICE := "If it completes a Project, the line loses neither a Tradition nor a slot."
const KEEP := "Keep which Project? The others are lost, and nothing goes to the Archive."
const TOOK_OVER := ("Wren takes over and is no longer a Character. You have no Heir now."
		+ " If you die without one, the line ends.")
const OVER_COST := "The succession is over. The rest of the prompt is skipped. Roll to go on."
const NO_HEIR := " There was no living Heir, so the line ends."
const ODD_NAMES: Array[String] = ["%s", "%d of 100%", "{0}", "[b]Wren[/b]", "\"Wren\" 'W'", "🧙‍♀️ Wren"]

const TEACHER := "I open the shop with my teacher's keys; nobody asks whose they were."
const ATLAS := "Marcus comes for a forwarding address; I sell him an atlas."
const KNOCK := "I knock first this time; the empty room is polite about it."


# --- 11.2: the ten questions, in order ---


func test_the_ten_questions_of_section_11() -> String:
	var record := _record()
	var asked := 0
	for i: int in 3:
		asked += 1
		var problem := _question("question %d" % asked, _skill_request(i + 1), record,
				"Succession, step 2 of 5: Skills", {
			"question": "Name your new Skill: %d of 3" % (i + 1),
			"lines": ["These can represent mundane abilities or magical spells and abilities."],
			"button": "Gain this Skill"})
		if problem != "":
			return problem

	_lose_containers(record, "relationship", "")
	var places := [[], [["relationship_2", "The Bookshop (1 of 3)"]]]
	var sentences := [TEACHER, ATLAS]
	for i: int in 2:
		var problem := _question("question %d" % (4 + i * 2), _write_request(i + 1), record,
				"Succession, step 3 of 5: Relationships", {
			"question": "Write one sentence: an Encounter, %d of 2" % (i + 1),
			"lines": [PACK["encounters"][i]["text"]], "button": "Keep this sentence"})
		record["entries"].append(_entry("encounter_%d" % (4 + i), sentences[i], "pending", ""))
		if problem == "":
			problem = _question("question %d" % (5 + i * 2),
					_place_request("encounter_%d" % (4 + i), places[i], i + 1, 2), record,
					"Succession, step 3 of 5: Relationships", {
				"question": "Which Relationship does this go in?", "lines": [sentences[i]],
				"options": places[i], "button": "Start a new Relationship"})
		if problem != "":
			return problem
		_place(record, "encounter_%d" % (4 + i), "relationship_%d" % (2 + i),
				["The Bookshop", "People Who Ask"][i])

	var where := "Succession, step 4 of 5: Projects"
	var problem := _question("question 8", _keep_request(["learn", "prove_it", "project_1"]),
			record, where, {"question": KEEP, "options": [
		["learn", "Keep Learn to Read the Grimoire (2 of 3)\nThe ink moves.\nThe page comes up blank."],
		["prove_it", "Keep Prove It Was Real (2 of 3)\nWren and I ward a room.\nI ward it again."],
		["project_1", "Keep Starve the Lodger (2 of 3)\nA saucer of silence.\nThe jar opens at three."]]})
	_lose_containers(record, "project", "prove_it")
	if problem == "":
		problem = _question("question 9", _write_experiment(), record, where, {
			"question": "Write one sentence: an Experiment",
			"lines": ["Create a new Experiment.", PRICE], "button": "Keep this sentence"})
	record["entries"].append(_entry("experiment_5", KNOCK, "pending", ""))
	if problem == "":
		var place := [["prove_it", "Prove It Was Real (2 of 3)"]]
		problem = _question("question 10", _place_request("experiment_5", place, 1, 1, 4), record,
				where, {"question": "Which Project does this go in?", "lines": [KNOCK],
				"options": place, "button": "Start a new Project"})
	return problem


# --- 10.1: what stands with every question ---


func test_standing_lines_for_both_deaths_and_a_choice() -> String:
	var request := _request("keep_project", 4, [])
	var rows := [
		[_line(), ["The first wizard has died.",
			"Prompt 5, second entry asked for a cost: lose a Resource. Nothing was left that could pay it.",
			"You are now Wren."]],
		[[_wizard("Ines", _death(7, 1, CHOICE_COST)), _wizard("Pim")], ["Ines has died.",
			"Prompt 7, first entry asked for a cost: check a Magical Skill or lose a Resource."
				+ " Nothing was left that could pay it.",
			"You are now Pim."]],
		[[_wizard("", _death(5, 2)), _wizard("Wren")], ["The first wizard has died.",
			"Prompt 5, second entry said that you die.", "You are now Wren."]],
		# The third wizard: the second is the one who died.
		[[_wizard("", _death(5, 2, COST)), _wizard("Wren", _death(7, 4)), _wizard("Orla Finch")],
			["Wren has died.", "Prompt 7, entry 4 said that you die.", "You are now Orla Finch."]],
	]
	for row: Array in rows:
		var expected: Array = row[1] + ["Succession, step 4 of 5: Projects"]
		var problem := _same(SuccessionScript.standing_lines(row[0], request, PACK["text"]), expected)
		if problem != "":
			return problem
	return ""


func test_the_names_of_the_five_steps() -> String:
	var found := []
	for step: int in range(1, 6):
		found.append(SuccessionScript.step_line(step))
	return _same(found, ["Succession, step 1 of 5: The Heir takes over",
			"Succession, step 2 of 5: Skills", "Succession, step 3 of 5: Relationships",
			"Succession, step 4 of 5: Projects", "Succession, step 5 of 5: The price"])


func test_the_packs_text_stands_with_the_first_question_only() -> String:
	var first: Array = SuccessionScript.standing_lines(_line(), _skill_request(1), "Read this.")
	var without: Array = SuccessionScript.standing_lines(_line(), _skill_request(1), "")
	var second: Array = SuccessionScript.standing_lines(_line(), _skill_request(2), "Read this.")
	var encounter: Array = SuccessionScript.standing_lines(_line(), _write_request(1), "Read this.")
	return _same([first.size(), first[-1], without.size(), second.size(), encounter.size()],
			[5, "Read this.", 4, 4, 4])


# --- 10.2: what just happened ---


## Each action of 11.2 that changes something, with the events so far on the visit.
func test_what_happened_in_section_11() -> String:
	var record := _record()
	var lose := {"kind": "lose_resource"}
	var visit := [_trait("book", "check"), _wizard_event(1, "died"), _step(3, lose, "died"),
			_wizard_event(2, "took_over"), _trait("walls", "lose"), _trait("hum", "lose")]
	var problem := _happened("the death", visit, [], record, ["Patient Book-Magic is checked.",
			TOOK_OVER, "Every Skill of the first wizard is lost."])
	if problem == "":
		_lose_containers(record, "relationship", "")
		problem = _happened("the last Skill", [_trait("mend", "gain"), _container_event("family", "lost"),
				_container_event("office", "lost"), _entry_event("encounter_2", "lost"),
				_entry_event("encounter_3", "lost")], visit, record, ["Mend a Spine is gained.",
				"Every Relationship of the first wizard is lost. Nothing goes to the Archive."])
	if problem == "":
		_lose_containers(record, "project", "prove_it")
		problem = _happened("the kept Project", [_container_event("learn", "lost"),
				_container_event("project_1", "lost"), _entry_event("experiment_2", "lost"),
				_entry_event("experiment_3", "lost")], visit, record,
				["Learn to Read the Grimoire is lost.", "Starve the Lodger is lost."])
	if problem == "":
		record["entries"].append(_entry("experiment_5", KNOCK, "pending", ""))
		_place(record, "experiment_5", "project_2", "Answer the Knocking", "project")
		problem = _happened("the price", [_entry_event("experiment_5", "placed"),
				{"event": "slots", "slots": 4}], visit, record, [
				"Your Experiment is in Answer the Knocking.",
				"The line loses a slot for good. It has 4 slots now.", OVER_COST], {}, READY)
	return problem


func test_no_skill_to_lose_has_no_line() -> String:
	return _happened("no Skill", [_wizard_event(1, "died"), _wizard_event(2, "took_over")], [],
			_record(), [TOOK_OVER])


## A Skill paid before the death is not one of those the succession takes.
func test_a_skill_lost_before_the_death_keeps_its_line() -> String:
	return _happened("a Skill before", [_trait("hum", "lose"), _wizard_event(1, "died"),
			_wizard_event(2, "took_over"), _trait("walls", "lose")], [], _record(),
			["Hum is lost.", TOOK_OVER, "Every Skill of the first wizard is lost."])


func test_a_named_wizard_loses_everything() -> String:
	var line := [_wizard("", _death(1, 1)), _wizard("Wren", _death(5, 2)), _wizard("Orla")]
	var record := _record()
	var visit := [_wizard_event(2, "died"), _wizard_event(3, "took_over"), _trait("walls", "lose")]
	var problem := _happened("the death", visit, [], record, [
			TOOK_OVER.replace("Wren", "Orla"), "Every Skill of Wren is lost."], _going_on(), ANSWERING, line)
	if problem == "":
		problem = _happened("the Relationships", [_container_event("family", "lost")], visit, record,
				["Every Relationship of Wren is lost. Nothing goes to the Archive."], _going_on(),
				ANSWERING, line)
	return problem


func test_a_completed_project_cancels_the_price() -> String:
	var before := [_wizard_event(1, "died"), _step(1, {"kind": "check_skill"}, "died"),
			_wizard_event(2, "took_over")]
	var record := _record()
	var placed := [_entry_event("experiment_1", "placed"), _container_event("prove_it", "completed")]
	var completed := ["Your Experiment is in Prove It Was Real.",
			"Prove It Was Real is complete. Its slot is free.",
			"The new Experiment completed a Project, so the line loses neither a Tradition nor a slot."]
	var problem := _happened("with an uncheck to come", placed, before, record, completed)
	if problem == "":
		problem = _happened("at the end", placed, before, record, completed + [OVER_COST], {}, READY)
	if problem == "":
		problem = _happened("unchecked", [_trait("book", "uncheck")], before + placed, record,
				["Patient Book-Magic is unchecked.", OVER_COST], {}, READY)
	if problem == "":
		problem = _happened("nothing unchecked", [], before + placed, record, [OVER_COST], {}, READY)
	return problem


## Outside a succession a completed Project has only its usual line.
func test_a_project_completed_before_the_death_or_after_the_succession() -> String:
	var completed := _container_event("prove_it", "completed")
	var text := "Prove It Was Real is complete. Its slot is free."
	var problem := _happened("before", [completed, _wizard_event(1, "died"),
			_wizard_event(2, "took_over")], [], _record(), [text, TOOK_OVER])
	if problem == "":
		problem = _happened("after", [completed], [_wizard_event(1, "died"),
				_wizard_event(2, "took_over"), _step(1, {"kind": "die"}, "done")], _record(), [text], {})
	return problem


func test_a_tradition_is_lost() -> String:
	return _happened("a Tradition", [_trait("book", "lose")], [_wizard_event(1, "died"),
			_step(1, {"kind": "check_skill"}, "died"), _wizard_event(2, "took_over")], _record(),
			["Patient Book-Magic is lost.", OVER_COST], {}, READY)


func test_giving_up_in_a_succession_reads_as_always() -> String:
	return _happened("given up", [_container_event("family", "given_up"),
			_entry_event("encounter_1", "saved"), _entry_event("encounter_2", "lost")],
			[_wizard_event(1, "died"), _wizard_event(2, "took_over")], _record(),
			["Family is given up.", "An entry is saved to the Archive.", "An Encounter is lost."])


func test_the_succession_is_over_after_you_die() -> String:
	var die := {"kind": "die"}
	var condition := {"kind": "condition", "when": "project_completed", "steps": [die]}
	var before := [_wizard_event(1, "died"), _wizard_event(2, "took_over")]
	var slot := {"event": "slots", "slots": 4}
	var slot_line := "The line loses a slot for good. It has 4 slots now."
	var goes_on := "The succession is over. The prompt goes on."
	var over := "The succession is over. Roll to go on."
	var inner := _step(1, die, "done", true)
	var rows := [
		["a question follows", [slot, _step(1, die, "done")], ANSWERING, [slot_line, goes_on]],
		["the last step", [slot, _step(1, die, "done")], READY, [slot_line, over]],
		["last in a condition", [slot, inner, _step(1, condition, "done")], READY, [slot_line, over]],
		["a step after it is skipped", [slot, _step(1, die, "done"), _step(2, condition, "skipped")],
			READY, [slot_line, goes_on,
				"Skipped: If a Project was completed: you die."]],
		["another death", [slot, _step(1, die, "done"), _wizard_event(2, "died"),
			_wizard_event(3, "took_over")], ANSWERING,
			[slot_line, goes_on, TOOK_OVER.replace("Wren", "Orla")]],
	]
	var line := [_wizard("", _death(5, 2)), _wizard("Wren"), _wizard("Orla")]
	for row: Array in rows:
		var problem := _happened(row[0], row[1], before, _record(), row[3], {}, row[2], line)
		if problem != "":
			return problem
	return _happened("the end of the game", [_step(1, die, "done")], before, _record(), [], {}, OVER)


func test_the_succession_is_over_is_said_once() -> String:
	var before := [_wizard_event(1, "died"), _step(1, {"kind": "check_skill"}, "died"),
			_wizard_event(2, "took_over"), {"event": "slots", "slots": 4}]
	return _happened("a death of age", [_trait("marcus", "age")], before, _record(),
			["Marcus is dead."], {}, READY)


func test_a_death_that_ends_the_game_has_no_line() -> String:
	return _happened("no Heir", [_wizard_event(1, "died")], [], _record(), [], {}, OVER)


## Without a succession the lines are those of the play screen.
func test_ordinary_events() -> String:
	var record := _record()
	var events := [_trait("walls", "lose"), _container_event("prove_it", "completed"),
			_container_event("family", "given_up"), _entry_event("encounter_2", "lost"),
			_step(1, {"kind": "lose_tradition"}, "skipped")]
	return _happened("ordinary", events, [_trait("book", "check")], record,
			WordingScript.event_lines(events, record), {}, READY, [_wizard("")])


func test_the_number_of_slots_left_is_the_events() -> String:
	return _happened("slots", [{"event": "slots", "slots": 7}], [], _record(),
			["The line loses a slot for good. It has 7 slots now."])


# --- 10.3: the questions ---


func test_create_trait_with_a_fixed_type_and_other_numbers() -> String:
	var request := _skill_request(2)
	request.merge({"type": "magical", "total": 5}, true)
	return _words(request, _record(), {"question": "Name your new Skill: 2 of 5",
			"lines": [PACK["skills"]["text"]], "button": "Gain this Skill"})


func test_nothing_stands_for_an_empty_text_of_the_pack() -> String:
	var problem := _words(_skill_request(1), _record(), {"question": "Name your new Skill: 1 of 3",
			"button": "Gain this Skill"}, {"pack": EMPTY_PACK})
	if problem == "":
		problem = _words(_write_experiment(), _record(), {
				"question": "Write one sentence: an Experiment", "lines": [PRICE],
				"button": "Keep this sentence"}, {"pack": EMPTY_PACK})
	return problem


func test_the_packs_texts_are_passed_on_as_they_are() -> String:
	var text := "[i]50%[/i] of %s, {0}\n🙂 "
	var pack := {"text": text, "skills": {"text": text, "ask": [{"count": 1}]},
			"encounters": [{"text": text}], "experiment": {"text": text}}
	var problem := _words(_skill_request(1), _record(), {"question": "Name your new Skill: 1 of 3",
			"lines": [text], "button": "Gain this Skill"}, {"pack": pack})
	if problem == "":
		problem = _words(_write_request(1), _record(), {"lines": [text],
				"question": "Write one sentence: an Encounter, 1 of 2", "button": "Keep this sentence"},
				{"pack": pack})
	if problem == "":
		problem = _words(_write_experiment(), _record(), {"lines": [text, PRICE],
				"question": "Write one sentence: an Experiment", "button": "Keep this sentence"},
				{"pack": pack})
	if problem == "":
		problem = _same(SuccessionScript.standing_lines(_line(), _skill_request(1), text)[-1], text)
	return problem


func test_keep_the_only_project_and_an_empty_one() -> String:
	var record := _record()
	record["containers"].append(_container("bare", "Bare", "project", []))
	var bare := ["bare", "Keep Bare (0 of 3)\nempty"]
	var ward := "Keep Prove It Was Real (2 of %d)\nWren and I ward a room.\nI ward it again."
	var problem := _words(_keep_request(["bare"]), record,
			{"question": "You keep your only Project.", "options": [bare]})
	if problem == "":
		problem = _words(_keep_request(["prove_it", "bare"]), record,
				{"question": KEEP, "options": [["prove_it", ward % 3], bare]})
	if problem == "":
		problem = _words(_keep_request(["prove_it"]), record,
				{"question": "You keep your only Project.", "options": [["prove_it", ward % 9]]},
				{"limits": LIMITS.merged({"MAX_ENTRIES_PER_CONTAINER": 9}, true)})
	return problem


func test_give_up_container() -> String:
	var record := _record()
	_lose_containers(record, "project", "prove_it")
	record["containers"].append(_container("project_2", "Answer the Knocking", "project", []))
	record["slots"] = 3
	var family := ["family", "Give up the Relationship Family\nDana asks.\nChalk on the boards."]
	var office := ["office", "Give up the Relationship The Office\nA report.\nMarcus asks."]
	var projects := [
		["prove_it", "Give up the Project Prove It Was Real\nWren and I ward a room.\nI ward it again."],
		["project_2", "Give up the Project Answer the Knocking\nempty"]]
	var options := [family, office] + projects
	var problem := _words(_give_up_request(options, 1), record, {"options": options,
			"question": "The line has 3 slots, and 4 Projects and Relationships. Give one up."})
	if problem == "":
		record["slots"] = 2
		problem = _words(_give_up_request(options, 2), record, {"options": options,
				"question": "The line has 2 slots, and 4 Projects and Relationships. Give one up."})
	if problem == "":
		WordingScript.find_by_id(record["containers"], "family")["state"] = "lost"
		problem = _words(_give_up_request(projects, 1, 5), record, {"options": projects,
				"question": "The line has 2 slots, and 3 Projects and Relationships. Give one up.",
				"lines": ["Your last Relationship stays."]})
	return problem


func test_questions_that_read_as_always() -> String:
	var record := _record()
	var problem := _words(_request("uncheck_after_completion", 4, ["book", "none"],
			{"project_id": "prove_it"}), record, {
		"question": "Prove It Was Real is complete. You may uncheck one Magical Skill or Tradition.",
		"options": [["book", "Uncheck: Patient Book-Magic (Magical, checked)"],
			["none", "Uncheck nothing"]]})
	if problem == "":
		problem = _words(_request("save_entry", 5, ["encounter_2", "none"],
				{"container_id": "family"}), record, {
			"question": "Family is being given up. Save one entry to the Archive?",
			"options": [["encounter_2", "Dana asks."], ["none", "Save nothing"]]})
	if problem == "":
		problem = _words(_request("drop_archived", 5, ["encounter_1", "none"],
				{"entry_id": "encounter_2"}), record, {
			"question": "The Archive is full. Which entry makes room for this one?",
			"lines": ["Dana asks."], "options": [["encounter_1", "Orla sells me a jar."],
				["none", "Keep the Archive as it is, and save nothing"]]})
	return problem


func test_lose_a_tradition() -> String:
	var request := _request("choose_trait", 5,
			[{"id": "book", "action": "lose"}, {"id": "tides", "action": "lose"}])
	var options := [["book", "Lose: Patient Book-Magic (Magical, checked)"],
			["tides", "Lose: Tidal Arithmetic (Magical)"]]
	var problem := _words(request, _record(), {"options": options,
			"question": "The first wizard held 2 Traditions. Lose which?"},
			{"succession": _succession({"traditions_held": 2})})
	if problem == "":
		problem = _words(request, _record(), {"options": options,
				"question": "Ines held 3 Traditions. Lose which?"},
				{"succession": _succession({"traditions_held": 3}),
				"line": [_wizard("Ines", _death(1, 1)), _wizard("Wren")]})
	return problem


# --- 10.4: refused answers ---


func test_refused_answers() -> String:
	var limits := {"TRAIT_NAME_MAX_LENGTH": 80, "CONTAINER_NAME_MAX_LENGTH": 60,
			"ENTRY_TEXT_MAX_LENGTH": 500}
	var cannot := "That cannot be done now."
	var rows := [
		["create_trait", "empty_name", "Give it a name first."],
		["create_trait", "name_too_long", "That name is too long. The limit is 80 characters."],
		["create_trait", "bad_value", "Choose Mundane or Magical."],
		["write_entry", "empty_text", "Write something first."],
		["write_entry", "text_too_long", "That is too long. The limit is 500 characters."],
		["write_entry", "bad_value", cannot],
		["place_entry", "empty_name", "Give it a name first."],
		["place_entry", "name_too_long", "That name is too long. The limit is 60 characters."],
	]
	for kind: String in ["place_entry", "keep_project", "uncheck_after_completion",
			"give_up_container", "save_entry", "drop_archived", "choose_trait"]:
		for error: String in ["bad_value", "unknown_id", "not_legal"]:
			rows.append([kind, error, cannot])
	for row: Array in rows:
		var problem := _same(WordingScript.refusal_line(row[1], row[0], limits),
				"Not accepted: " + row[2])
		if problem != "":
			return "%s, %s: %s" % [row[0], row[1], problem]
	return ""


# --- 10.5: the Heir and the slots ---


func test_the_heir() -> String:
	var rows := [
		[{}, "Wren is the Heir now.", "Heir: Wren"],
		[{"alive": false}, "", ""],
		[{"is_heir": false}, "", ""],
		[{"is_heir": false, "became_wizard": true}, "", ""],
	]
	for row: Array in rows:
		var record := _record()
		WordingScript.find_by_id(record["traits"], "wren").merge(
				{"is_heir": true, "became_wizard": false}.merged(row[0], true), true)
		var before := record.duplicate(true)
		var expected := [row[1], row[2]]
		if row[1] == "":
			expected = ["You have no Heir. If you die without one, the line ends.",
					"Heir: none. If you die now, the line ends."]
		var problem := _same(
				[SuccessionScript.heir_note(record), SuccessionScript.heir_line(record)], expected)
		if problem != "" or record != before:
			return "%s: %s" % [row[0], problem]
	return ""


func test_slots() -> String:
	var record := _record()
	_lose_containers(record, "relationship", "")
	record["slots"] = 4
	var problem := _same(SuccessionScript.slots_lines(record, LIMITS),
			["3 of 4 slots used", "The line began with 5."])
	if problem == "":
		record["slots"] = 5
		problem = _same(SuccessionScript.slots_lines(record, LIMITS), ["3 of 5 slots used"])
	if problem == "":
		problem = _same(SuccessionScript.slots_lines(record,
				LIMITS.merged({"MAX_ACTIVE_CONTAINERS": 9}, true)),
				["3 of 5 slots used", "The line began with 9."])
	return problem


# --- 10.6: the line, and the end ---


func test_the_line_of_wizards() -> String:
	var line := [_wizard("", _death(5, 2, COST)), _wizard("Wren", _death(7, 1)),
			_wizard("Orla Finch")]
	var dead := ["1. The first wizard: died on prompt 5, second entry, unable to lose a Resource",
			"2. Wren: died on prompt 7, first entry, because the prompt said so"]
	var problem := _same(SuccessionScript.line_rows(line, false), dead + ["3. Orla Finch: the wizard now"])
	if problem == "":
		problem = _same(SuccessionScript.line_rows(line, true),
				dead + ["3. Orla Finch: the last of the line"])
	if problem == "":
		line[2]["death"] = _death(8, 4, CHOICE_COST)
		problem = _same(SuccessionScript.line_rows(line, true), dead + ["3. Orla Finch: died on"
				+ " prompt 8, entry 4, unable to check a Magical Skill or lose a Resource"])
	if problem == "":
		problem = _same([SuccessionScript.line_rows([_wizard("")], false),
				SuccessionScript.line_rows([_wizard("Ines", _death(1, 1))], true)],
				[["1. The first wizard: the wizard now"],
				["1. Ines: died on prompt 1, first entry, because the prompt said so"]])
	return problem if problem != "" else _same(SuccessionScript.LINE_HEADING, "The line of wizards")


func test_headings_of_what_you_wrote() -> String:
	return _same([SuccessionScript.wizard_heading(_line(), 1), SuccessionScript.wizard_heading(_line(), 2),
			SuccessionScript.wizard_heading([_wizard("Ines")], 1)],
			["The first wizard", "Wren, wizard 2 of the line", "Ines, wizard 1 of the line"])


## The three texts of the table in 10.6, whole.
func test_the_new_endings_as_the_spec_writes_them() -> String:
	var wren := [_wizard("", _death(1, 1)), _wizard("Wren", _death(3, 3, COST))]
	var stopped := {"reason": "no_slot_to_lose", "cause": {}, "prompt": 5, "entry": 2,
			"record": {"slots": 2}, "line": _line()}
	return _same([_ending_text("unpaid_cost", COST, wren, true),
			_ending_text("prompt_death", {}, wren, true),
			SuccessionScript.ending_text(stopped, LIMITS, null, true)], [
		"Prompt 3, third entry asked for a cost: lose a Resource. Wren had nothing left that could pay it, and died. There was no living Heir, so the line ends.",
		"Prompt 3, third entry said that you die, and Wren died. There was no living Heir, so the line ends.",
		"The first wizard died on prompt 5, second entry, and Wren took over. The line had 2 slots and had to lose one. It cannot go on with fewer than 2, so it ends here."])


func test_ending_unpaid_cost() -> String:
	var asked := "Prompt 3, third entry asked for a cost: %s."
	var died := " %s had nothing left that could pay it, and died."
	var as_now := " You had nothing left that could pay it, so your wizard died."
	for row: Array in [["Wren", "Wren"], ["", "The first wizard"]]:
		for cost: Array in [[COST, "lose a Resource"],
				[CHOICE_COST, "check a Magical Skill or lose a Resource"]]:
			var line := [_wizard(row[0], _death(3, 3, cost[0]))]
			var problem := _ending("unpaid_cost", cost[0], line, true,
					asked % cost[1] + died % row[1] + NO_HEIR)
			if problem == "":
				problem = _ending("unpaid_cost", cost[0], line, false, asked % cost[1] + as_now)
			if problem != "":
				return problem
	return ""


func test_ending_prompt_death() -> String:
	for row: Array in [["Wren", "Wren"], ["", "the first wizard"]]:
		var line := [_wizard(row[0], _death(3, 3))]
		var text := "Prompt 3, third entry said that you die, and %s died." % row[1]
		var problem := _ending("prompt_death", {}, line, true, text + NO_HEIR)
		if problem == "":
			problem = _ending("prompt_death", {}, line, false, text)
		if problem != "":
			return problem
	return ""


func test_ending_no_slot_to_lose() -> String:
	var problem := _ending("no_slot_to_lose", {}, _line(), true, "The first wizard died on"
			+ " prompt 3, third entry, and Wren took over. The line had 2 slots and had to lose one."
			+ " It cannot go on with fewer than 2, so it ends here.")
	if problem == "":
		problem = _ending("no_slot_to_lose", {}, [_wizard("Wren", _death(3, 3)), _wizard("Orla")],
				true, "Wren died on prompt 3, third entry, and Orla took over. The line had 4 slots"
				+ " and had to lose one. It cannot go on with fewer than 4, so it ends here.", 4)
	return problem


func test_the_other_endings_read_as_now() -> String:
	for has_succession: bool in [true, false]:
		for row: Array in [
			["last_relationship_lost", "On prompt 3, third entry you gave up your last Relationship."
				+ " Your wizard lost touch with reality."],
			["prompt_limit", "You have answered all 12 prompts of this game."],
			["no_entries_left", "No prompt has an entry left for you."],
		]:
			var problem := _ending(row[0], {}, _line(), has_succession, row[1])
			if problem != "":
				return problem
	return ""


# --- Names, and the scripts themselves ---


func test_names_come_out_as_typed() -> String:
	for name: String in ODD_NAMES:
		var line := [_wizard(name, _death(3, 3, COST)), _wizard(name)]
		var record := _record()
		for id: String in ["wren", "book"]:
			WordingScript.find_by_id(record["traits"], id)["name"] = name
		for id: String in ["prove_it", "family"]:
			WordingScript.find_by_id(record["containers"], id)["name"] = name
		WordingScript.find_by_id(record["entries"], "experiment_1")["text"] = name
		var before := [_wizard_event(1, "died"), _wizard_event(2, "took_over")]
		var rows := [
			[SuccessionScript.standing_lines(line, _skill_request(1), "").slice(0, 3), [
				name + " has died.", "Prompt 3, third entry asked for a cost: lose a Resource."
					+ " Nothing was left that could pay it.", "You are now " + name + "."]],
			[_event_lines(before + [_trait("walls", "lose")], [], record, line), [
				name + TOOK_OVER.trim_prefix("Wren"), "Every Skill of " + name + " is lost."]],
			[_event_lines([_container_event("family", "lost"), _container_event("prove_it", "lost")],
				before, record, line), ["Every Relationship of " + name
					+ " is lost. Nothing goes to the Archive.", name + " is lost."]],
			[SuccessionScript.request_words(_keep_request(["prove_it"]), record, LIMITS, line,
				_succession(), PACK)["groups"][0]["options"][0]["text"],
				"Keep " + name + " (2 of 3)\nWren and I ward a room.\n" + name],
			[SuccessionScript.request_words(_request("choose_trait", 5,
				[{"id": "book", "action": "lose"}]), record, LIMITS, line,
				_succession({"traditions_held": 2}), PACK)["question"],
				name + " held 2 Traditions. Lose which?"],
			[SuccessionScript.heir_note(record), name + " is the Heir now."],
			[SuccessionScript.heir_line(record), "Heir: " + name],
			[SuccessionScript.line_rows(line, false), [
				"1. " + name + ": died on prompt 3, third entry, unable to lose a Resource",
				"2. " + name + ": the wizard now"]],
			[SuccessionScript.wizard_heading(line, 2), name + ", wizard 2 of the line"],
			[_ending_text("unpaid_cost", COST, line, true), "Prompt 3, third entry asked for a cost:"
				+ " lose a Resource. " + name + " had nothing left that could pay it, and died." + NO_HEIR],
			[_ending_text("prompt_death", {}, line, true), "Prompt 3, third entry said that you die, and "
				+ name + " died." + NO_HEIR],
			[_ending_text("no_slot_to_lose", {}, line, true), name + " died on prompt 3, third entry, and "
				+ name + " took over. The line had 2 slots and had to lose one."
				+ " It cannot go on with fewer than 2, so it ends here."],
		]
		for row: Array in rows:
			var problem := _same(row[0], row[1])
			if problem != "":
				return problem
	return ""


func test_the_scripts_only_word_what_they_are_given() -> String:
	var texts: Array[String] = [PACK["text"], PACK["skills"]["text"], PACK["experiment"]["text"],
			PACK["encounters"][0]["text"], PACK["encounters"][1]["text"],
			"Balance", "FileAccess", "DirAccess", "load(", ".new()"]
	for path: String in ["wording", "succession_wording"]:
		var source := FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % path)
		if source == "":
			return "%s.gd could not be read" % path
		for text: String in texts:
			if source.contains(text):
				return "%s.gd holds \"%s\"" % [path, text]
	return ""


# --- Data ---


## The record of 11.2 at the death, with shorter texts, the Skill Hum, the Tradition
## Tidal Arithmetic, and the first new Skill.
func _record() -> Dictionary:
	return {
		"traits": [
			_skill("walls", "Listen Through Walls"), _skill("hum", "Hum"), _skill("mend", "Mend a Spine"),
			{"id": "book", "name": "Patient Book-Magic", "kind": "tradition", "type": "magical",
				"checked": true, "lost": false, "linked_id": ""},
			{"id": "tides", "name": "Tidal Arithmetic", "kind": "tradition", "type": "magical",
				"checked": false, "lost": false, "linked_id": ""},
			_character("marcus", "Marcus", "mundane", false), _character("wren", "Wren", "magical", true),
		],
		"containers": [
			_container("family", "Family", "relationship", ["encounter_2", "chalk"]),
			_container("office", "The Office", "relationship", ["report", "encounter_3"]),
			_container("learn", "Learn to Read the Grimoire", "project", ["ink", "experiment_2"]),
			_container("prove_it", "Prove It Was Real", "project", ["ward", "experiment_1"]),
			_container("project_1", "Starve the Lodger", "project", ["experiment_3", "experiment_4"]),
		],
		"entries": [
			_entry("encounter_1", "Orla sells me a jar.", "archived", "office"),
			_entry("encounter_2", "Dana asks.", "active", "family"),
			_entry("chalk", "Chalk on the boards.", "active", "family", "encounter"),
			_entry("report", "A report.", "active", "office", "encounter"),
			_entry("encounter_3", "Marcus asks.", "active", "office"),
			_entry("ink", "The ink moves.", "active", "learn", "experiment"),
			_entry("experiment_2", "The page comes up blank.", "active", "learn"),
			_entry("ward", "Wren and I ward a room.", "active", "prove_it", "experiment"),
			_entry("experiment_1", "I ward it again.", "active", "prove_it"),
			_entry("experiment_3", "A saucer of silence.", "active", "project_1"),
			_entry("experiment_4", "The jar opens at three.", "active", "project_1"),
		],
		"archive": ["encounter_1"],
		"slots": 5,
	}


func _skill(id: String, name: String) -> Dictionary:
	return {"id": id, "name": name, "kind": "skill", "type": "magical", "checked": false, "lost": false}


func _character(id: String, name: String, type: String, is_heir: bool) -> Dictionary:
	return {"id": id, "name": name, "kind": "character", "type": type, "disposition": "friendly",
			"alive": true, "death_cause": "", "is_heir": is_heir, "became_wizard": false}


func _container(id: String, name: String, kind: String, entries: Array) -> Dictionary:
	return {"id": id, "name": name, "kind": kind, "entries": entries, "state": "active"}


## Without a kind, the id says it.
func _entry(id: String, text: String, state: String, container_id: String,
		kind: String = "") -> Dictionary:
	return {"id": id, "text": text, "kind": kind if kind != "" else id.get_slice("_", 0),
			"state": state, "container_id": container_id}


## Loses the active containers of this kind but one, with their entries.
func _lose_containers(record: Dictionary, kind: String, kept: String) -> void:
	for container: Dictionary in record["containers"]:
		if container["kind"] == kind and container["id"] != kept:
			container["state"] = "lost"
			for entry: Dictionary in record["entries"]:
				if entry["id"] in container["entries"]:
					entry["state"] = "lost"
			container["entries"] = []


## Puts a pending entry in a new container.
func _place(record: Dictionary, entry_id: String, id: String, name: String,
		kind: String = "relationship") -> void:
	record["containers"].append(_container(id, name, kind, [entry_id]))
	WordingScript.find_by_id(record["entries"], entry_id).merge(
			{"state": "active", "container_id": id}, true)


## The line of 11.2.
func _line() -> Array:
	return [_wizard("", _death(5, 2, COST)), _wizard("Wren")]


func _wizard(name: String, death: Dictionary = {}) -> Dictionary:
	return {"name": name, "character_id": "", "death": death}


## With a cause it is a death by cost, without one by "you die".
func _death(prompt: int, entry: int, cause: Dictionary = {}) -> Dictionary:
	return {"reason": "prompt_death" if cause.is_empty() else "unpaid_cost", "cause": cause,
			"prompt": prompt, "entry": entry, "turn": 7}


func _succession(more: Dictionary = {}) -> Dictionary:
	return {"stage": "skills", "number": 1, "traditions_held": 1, "margin_at_death": -4,
			"goes_on": false, "project_completed": false}.merged(more, true)


func _going_on() -> Dictionary:
	return _succession({"goes_on": true})


func _request(kind: String, step: int, options: Array, more: Dictionary = {}) -> Dictionary:
	return {"kind": kind, "step_kind": "succession", "step": 3, "options": options,
			"succession_step": step, "number": 1, "total": 1}.merged(more, true)


func _skill_request(number: int) -> Dictionary:
	return _request("create_trait", 2, [],
			{"trait_kind": "skill", "type": "", "number": number, "total": 3})


func _write_request(number: int) -> Dictionary:
	return _request("write_entry", 3, [], {"entry_kind": "encounter", "number": number, "total": 2})


func _write_experiment() -> Dictionary:
	return _request("write_entry", 4, [], {"entry_kind": "experiment"})


## places are [id, text]; "new" is always there too.
func _place_request(entry_id: String, places: Array, number: int, total: int,
		step: int = 3) -> Dictionary:
	return _request("place_entry", step, places.map(func(place: Array) -> String: return place[0])
			+ ["new"], {"entry_id": entry_id, "number": number, "total": total})


func _keep_request(ids: Array) -> Dictionary:
	return _request("keep_project", 4, ids)


func _give_up_request(options: Array, too_many: int, step: int = 4) -> Dictionary:
	return _request("give_up_container", step, options.map(func(option: Array) -> Dictionary:
		return {"id": option[0], "ends_game": false}), {"no_room": false, "too_many": too_many})


func _trait(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


func _entry_event(id: String, change: String) -> Dictionary:
	return {"event": "entry", "id": id, "change": change}


func _container_event(id: String, change: String) -> Dictionary:
	return {"event": "container", "id": id, "change": change}


func _wizard_event(number: int, change: String) -> Dictionary:
	return {"event": "wizard", "number": number, "change": change}


func _step(position: int, step: Dictionary, result: String, inner: bool = false) -> Dictionary:
	return {"event": "step", "step": position, "step_kind": step["kind"], "result": result,
			"inner": inner, "declined": false, "asked": false, "written": step}


# --- Checks ---


## One question of section 11.2: the lines of 10.1, then those of 10.3.
func _question(what: String, request: Dictionary, record: Dictionary, where: String,
		expected: Dictionary) -> String:
	var standing := ["The first wizard has died.",
			"Prompt 5, second entry asked for a cost: lose a Resource. Nothing was left that could pay it.",
			"You are now Wren.", where]
	if what == "question 1":
		standing.append(PACK["text"])
	var line := _line()
	var problem := _same(SuccessionScript.standing_lines(line, request, PACK["text"]), standing)
	if problem == "" and line != _line():
		problem = "the line was changed"
	if problem == "":
		problem = _words(request, record, expected)
	return "" if problem == "" else "%s: %s" % [what, problem]


## expected may hold "question", "lines", "options" as [answer, text] and "button".
## What it leaves out must be empty. with may replace what else is passed in.
func _words(request: Dictionary, record: Dictionary, expected: Dictionary,
		with: Dictionary = {}) -> String:
	var given := [request, record, with.get("limits", LIMITS), with.get("line", _line()),
			with.get("succession", _succession()), with.get("pack", PACK)]
	var before := given.duplicate(true)
	var words: Dictionary = SuccessionScript.request_words.callv(given)
	if given != before:
		return "something passed in was changed"
	var found := {"question": words["question"], "options": [], "button": words["button"],
			"lines": words["lines"].map(func(line: Dictionary) -> String: return line["text"])}
	var texts: Array = [found["question"]] + found["lines"]
	for group: Dictionary in words["groups"]:
		if group["line"] != "":
			return "an option has a line above it"
		for option: Dictionary in group["options"]:
			found["options"].append([option["answer"], option["text"]])
			texts.append(option["text"])
	if words["tick"] != "" or words["tick_note"] != "" or words.size() != 6:
		return "not the form of Wording.request_words: %s" % words
	var problem := _same(found, {"question": "", "lines": [], "options": [], "button": ""}
			.merged(expected, true))
	return problem if problem != "" else _ids_in(texts)


func _happened(what: String, events: Array, before: Array, record: Dictionary, expected: Array,
		succession: Dictionary = _succession(), state: String = ANSWERING, line: Array = _line()) -> String:
	var visit := before + events
	var given := [events, visit, record, line, succession]
	var copy := given.duplicate(true)
	var lines: Array = SuccessionScript.event_lines(events, visit, record, line, succession, state)
	var problem := _same(lines, expected)
	if problem == "" and given != copy:
		problem = "something passed in was changed"
	if problem == "":
		problem = _ids_in(lines)
	return "" if problem == "" else "%s: %s" % [what, problem]


func _event_lines(events: Array, before: Array, record: Dictionary, line: Array) -> Array:
	return SuccessionScript.event_lines(events, before + events, record, line, _succession(), ANSWERING)


func _ending(reason: String, cause: Dictionary, line: Array, has_succession: bool, expected: String,
		slots: int = 2) -> String:
	return _same(_ending_text(reason, cause, line, has_succession, slots), expected)


## slots is how many the line has, and also the fewest it can go on with.
func _ending_text(reason: String, cause: Dictionary, line: Array, has_succession: bool,
		slots: int = 2) -> String:
	var record := _record()
	record["slots"] = slots
	var summary := {"reason": reason, "cause": cause, "prompt": 3, "entry": 3, "count": 12,
			"history": [], "record": record, "line": line}
	var before := summary.duplicate(true)
	var text: String = SuccessionScript.ending_text(summary,
			LIMITS.merged({"MIN_LINE_SLOTS": slots}, true), 12, has_succession)
	return text if summary == before else "the summary was changed"


func _ids_in(texts: Array) -> String:
	for text: String in texts:
		for id: String in ["encounter_", "experiment_", "relationship_", "project_", "prove_it"]:
			if text.contains(id):
				return "an id is in \"%s\"" % text
	return ""


func _same(found: Variant, expected: Variant) -> String:
	return "" if found == expected else "expected %s, got %s" % [expected, found]
