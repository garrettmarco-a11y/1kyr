extends RefCounted
## The words of the play screen, compared with hub/specs/play-screen.md. All data is
## written by hand here, in the forms the rules give it. Every request, event list
## and summary goes through a helper that also checks that nothing passed in was
## changed and that no id is in the text.

const WordingScript := preload("res://scripts/ui/wording.gd")
const PackLoaderScript := preload("res://scripts/sim/pack_loader.gd")

const CHECK := {"kind": "check_skill"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const EXPERIMENT := "experiment"
const ENCOUNTER := "encounter"
## Those a request or an error line may name.
const LIMITS := {
	"MAX_ENTRIES_PER_CONTAINER": 3,
	"TRAIT_NAME_MAX_LENGTH": 80,
	"CONTAINER_NAME_MAX_LENGTH": 80,
	"ENTRY_TEXT_MAX_LENGTH": 500,
}


# --- Section 4: the roll. Case 10 of section 13.2 ---


func test_roll_stopped_at_the_first() -> String:
	return _roll([2, 6, 3], [1, 2], {"stopped_at_first": true}, [
		"d10: 2   d6: 6",
		"Move: -4, back from prompt 3.",
		"That is below prompt 1, so you stop at prompt 1.",
		"You land on prompt 1, second entry.",
	])


func test_roll_past_the_last() -> String:
	return _roll([10, 5, 8], [5, 1], {"went_past_last": true}, [
		"d10: 10   d6: 5",
		"Move: +5, forward from prompt 8.",
		"That is past the last prompt, so you carry on from prompt 1.",
		"You land on prompt 5, first entry.",
	])


func test_roll_past_the_last_of_a_pack_that_does_not_wrap() -> String:
	return _roll([10, 1, 7], [8, 1], {"went_past_last": true}, [
		"d10: 10   d6: 1",
		"Move: +9, forward from prompt 7.",
		"That is past the last prompt, so you stop there.",
		"You land on prompt 8, first entry.",
	], false)


func test_roll_passed_one() -> String:
	return _roll([2, 1, 1], [3, 1], {"passed": [2]}, [
		"d10: 2   d6: 1",
		"Move: +1, forward from prompt 1.",
		"Prompt 2 has no entries left, so you move on.",
		"You land on prompt 3, first entry.",
	])


func test_roll_passed_several() -> String:
	return _roll([2, 1, 6], [2, 1], {"passed": [7, 8, 1]}, [
		"d10: 2   d6: 1",
		"Move: +1, forward from prompt 6.",
		"Prompts 7, 8 and 1 have no entries left, so you move on.",
		"You land on prompt 2, first entry.",
	])


func test_roll_stopped_at_the_first_and_passed_it() -> String:
	return _roll([1, 6, 2], [3, 3], {"stopped_at_first": true, "passed": [1, 2]}, [
		"d10: 1   d6: 6",
		"Move: -5, back from prompt 2.",
		"That is below prompt 1, so you stop at prompt 1.",
		"Prompts 1 and 2 have no entries left, so you move on.",
		"You land on prompt 3, third entry.",
	])


func test_roll_move_zero_and_a_fourth_entry() -> String:
	return _roll([3, 3, 5], [5, 4], {}, [
		"d10: 3   d6: 3",
		"Move: 0, staying on prompt 5.",
		"You land on prompt 5, entry 4.",
	])


func test_roll_that_finds_no_entry_lands_nowhere() -> String:
	return _roll([4, 2, 1], [0, 0], {"no_entries_left": true, "passed": [3]}, [
		"d10: 4   d6: 2",
		"Move: +2, forward from prompt 1.",
		"Prompt 3 has no entries left, so you move on.",
	])


# --- 5.2: what a step says ---


func test_step_table() -> String:
	var kinds := {"traits": ["skill"]}
	var rows := [
		["check_skill", {}, "Check a Skill"],
		["check_skill", {"type": "magical"}, "Check a Magical Skill"],
		["check_skill", {"type": "mundane"}, "Check a Mundane Skill"],
		["uncheck", kinds, "Uncheck a Skill"],
		["uncheck", {"traits": ["tradition"]}, "Uncheck a Tradition"],
		["uncheck", {"traits": ["tradition", "skill"]}, "Uncheck a Skill or Tradition"],
		["uncheck", {"traits": ["skill"], "type": "magical"}, "Uncheck a Magical Skill"],
		["uncheck", {"traits": ["skill", "tradition"], "type": "magical"},
			"Uncheck a Magical Skill or Tradition"],
		["gain_skill", {}, "Gain a Skill"],
		["gain_skill", {"type": "magical"}, "Gain a Magical Skill"],
		["gain_resource", {}, "Gain a Resource"],
		["gain_resource", {"type": "magical"}, "Gain a Magical Resource"],
		["lose_skill", {}, "Lose a Skill"],
		["lose_skill", {"type": "magical"}, "Lose a Magical Skill"],
		["lose_resource", {}, "Lose a Resource"],
		["lose_resource", {"type": "magical"}, "Lose a Magical Resource"],
		["lose_resource", {"stationary": true}, "Lose a stationary Resource"],
		["lose_resource", {"stationary": true, "type": "magical"},
			"Lose a Magical stationary Resource"],
		["gain_tradition", {}, "Gain a Tradition"],
		["lose_tradition", {}, "Lose a Tradition"],
		["create_character", {}, "Create a Character"],
		["create_character", {"type": "mundane"}, "Create a Mundane Character"],
		["create_character", {"disposition": "neutral"}, "Create a neutral Character"],
		["create_character", {"if_none_fits": false}, "Create a Character"],
		["create_character", {"type": "mundane", "disposition": "friendly", "if_none_fits": true},
			"Create a friendly Mundane Character, if you have none"],
		["kill_character", {}, "Kill a Character"],
		["kill_character", {"type": "magical"}, "Kill a Magical Character"],
		["kill_character", {"disposition": "hostile"}, "Kill a hostile Character"],
		["kill_character", {"type": "mundane", "disposition": "friendly"},
			"Kill a friendly Mundane Character"],
		["create_entry", {"entry_kind": EXPERIMENT}, "Write an Experiment"],
		["create_entry", {"entry_kind": ENCOUNTER}, "Write an Encounter"],
		["create_entry", {}, "Write an Experiment or an Encounter"],
		["lose_entry", {"entry_kind": EXPERIMENT}, "Lose an Experiment"],
		["lose_entry", {"entry_kind": ENCOUNTER}, "Lose an Encounter"],
		["lose_entry", {}, "Lose an Experiment or an Encounter"],
		["move_entry", {"entry_kind": EXPERIMENT, "from": ["active", "archived"]},
			"Move an Experiment"],
		["move_entry", {"entry_kind": EXPERIMENT, "from": ["active", "archived"], "up_to": 2},
			"Move up to 2 Experiments"],
		["move_entry", {"entry_kind": EXPERIMENT, "from": ["archived"]},
			"Move an Experiment from the Archive"],
		["move_entry", {"entry_kind": EXPERIMENT, "from": ["active"], "up_to": 3},
			"Move up to 3 Experiments between your Projects"],
		["move_entry", {"entry_kind": ENCOUNTER, "from": ["active"]},
			"Move an Encounter between your Relationships"],
		["move_entry", {"entry_kind": ENCOUNTER, "from": ["archived"], "up_to": 1},
			"Move up to 1 Encounter from the Archive"],
		["regain_entry", {"entry_kind": EXPERIMENT}, "Regain a lost Experiment"],
		["regain_entry", {"entry_kind": ENCOUNTER}, "Regain a lost Encounter"],
		["lose_container", {"container_kind": "project"}, "Give up a Project"],
		["lose_container", {"container_kind": "relationship"}, "Give up a Relationship"],
		["lose_container", {}, "Give up a Project or Relationship"],
	]
	for row: Array in rows:
		var step: Dictionary = {"kind": row[0]}.merged(row[1])
		var problem := _step_lines(step, [[0, row[2]]])
		if problem != "":
			return problem
	return ""


func test_choice_lists_its_options() -> String:
	return _step_lines({"kind": "choice", "pick": 1, "options": [
		[{"kind": "check_skill", "type": "magical"}], [LOSE_RESOURCE, {"kind": "gain_skill"}, CHECK],
	]}, [
		[0, "Pick 1:"],
		[1, "Check a Magical Skill"],
		[1, "Lose a Resource, then gain a Skill, then check a Skill"],
	])


func test_optional_lists_its_steps() -> String:
	return _step_lines({"kind": "optional", "steps": [CHECK, {"kind": "gain_skill"}]},
			[[0, "You may:"], [1, "Check a Skill"], [1, "Gain a Skill"]])


func test_condition_lists_its_steps() -> String:
	var headings := {
		"project_completed": "If a Project was completed:",
		"magical_character_killed": "If a Magical Character was killed:",
		"more_relationships_than_experiments": "If you have more Relationships than Experiments:",
	}
	for when: String in headings:
		var problem := _step_lines({"kind": "condition", "when": when, "steps": [CHECK, LOSE_RESOURCE]},
				[[0, headings[when]], [1, "Check a Skill"], [1, "Lose a Resource"]])
		if problem != "":
			return problem
	return ""


func test_steps_inside_steps_are_indented_further() -> String:
	return _step_lines({"kind": "optional", "steps": [_choice(2)]}, [
		[0, "You may:"], [1, "Pick 2:"], [2, "Check a Skill"], [2, "Lose a Resource"]])


func test_every_step_of_the_real_pack_has_words() -> String:
	var loaded: Dictionary = PackLoaderScript.new().load_pack("res://assets/packs/ritual")
	if loaded["pack"] == null:
		return "the pack did not load"
	var seen := 0
	for prompt: Dictionary in loaded["pack"]["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			var rows: Array = WordingScript.step_rows(entry["steps"], [], {})
			if rows.size() != entry["steps"].size():
				return "prompt %d: a step has no row" % prompt["number"]
			seen += rows.size()
			for row: Dictionary in rows:
				for line: Dictionary in row["lines"]:
					var text: String = line["text"]
					if text.strip_edges() == "" or text.contains("_") or text.contains("%"):
						return "prompt %d: \"%s\"" % [prompt["number"], text]
			for step: Dictionary in entry["steps"]:
				if WordingScript.step_text(step) == "":
					return "prompt %d: empty text for %s" % [prompt["number"], step]
	return "" if seen > 0 else "the pack has no steps"


# --- 5.2: the rows ---


func test_marks() -> String:
	var steps := [{"kind": "gain_skill"}, CHECK, {"kind": "lose_tradition"}]
	var events := [_event(1, steps[0], "done", {"asked": true})]
	var problem := _marks(steps, [], {"step": 1}, ["Now", "Waiting", "Waiting"])
	if problem == "":
		problem = _marks(steps, events, {"step": 2}, ["Done", "Now", "Waiting"])
	if problem == "":
		events += [_event(2, CHECK, "done", {"asked": true}), _event(3, steps[2], "skipped")]
		problem = _marks(steps, events, {}, ["Done", "Done", "Skipped: you have no Tradition to lose."])
	return problem


func test_closing_entry_gets_a_row_when_it_is_asked_for() -> String:
	var done := [_event(1, CHECK, "done", {"asked": true})]
	var rows: Array = WordingScript.step_rows([CHECK], done, {"step": 0})
	var problem := _same(rows[-1], {"number": 2, "mark": "Now", "status": "Now", "note": "",
			"lines": [{"indent": 0, "text": "Write about this prompt"}]})
	if problem == "":
		problem = _marks([CHECK], done, {}, ["Done"])
	if problem == "":
		done.append(_event(0, {}, "done", {"step_kind": "closing_entry", "asked": true}))
		problem = _marks([CHECK], done, {}, ["Done", "Done"])
	return problem


func test_somebody_fits_already() -> String:
	var step := {"kind": "create_character", "if_none_fits": true}
	var problem := _marks([step], [_event(1, step, "done")], {}, ["Done. You already have one."])
	if problem == "":
		problem = _marks([step], [_event(1, step, "done", {"asked": true})], {}, ["Done"])
	return problem


func test_part_skipped() -> String:
	var lose := {"kind": "lose_entry", "entry_kind": EXPERIMENT}
	var step := {"kind": "optional", "steps": [CHECK, lose, lose, {"kind": "lose_tradition"}]}
	var events := [_event(1, lose, "skipped", {"inner": true})]
	var open: Dictionary = WordingScript.step_rows([step], events, {"step": 1})[0]
	events.append(_event(1, step, "done", {"asked": true}))
	var one: Dictionary = WordingScript.step_rows([step], events, {})[0]
	events.insert(1, events[0])
	events.insert(2, _event(1, {"kind": "lose_tradition"}, "skipped", {"inner": true}))
	var two: Dictionary = WordingScript.step_rows([step], events, {})[0]
	return _same([open["status"], open["note"], one["status"], one["note"], two["note"]], [
		"Now", "", "Done", "Part skipped: you have no Experiment to lose.",
		"Part skipped: you have no Experiment to lose; you have no Tradition to lose."])


func test_skip_reasons() -> String:
	var condition := {"kind": "condition", "steps": [CHECK]}
	var optional := {"kind": "optional", "steps": [CHECK]}
	var move := {"kind": "move_entry", "from": ["active"]}
	var declined := {"declined": true, "asked": true}
	var rows := [
		[condition.merged({"when": "project_completed"}), {}, "no Project was completed on this visit"],
		[condition.merged({"when": "magical_character_killed"}), {},
			"no Magical Character was killed on this visit"],
		[condition.merged({"when": "more_relationships_than_experiments"}), {},
			"you do not have more Relationships than Experiments"],
		[optional, declined, "you chose not to"],
		[optional, {}, "it cannot be done now"],
		[_choice(1), {}, "none of these can be done now"],
		[{"kind": "uncheck", "traits": ["skill"]}, {}, "nothing that fits is checked"],
		[{"kind": "lose_tradition"}, {}, "you have no Tradition to lose"],
		[{"kind": "lose_resource", "stationary": true}, {}, "you have no stationary Resource"],
		[{"kind": "lose_entry", "entry_kind": EXPERIMENT}, {}, "you have no Experiment to lose"],
		[{"kind": "lose_entry", "entry_kind": ENCOUNTER}, {}, "you have no Encounter to lose"],
		[{"kind": "lose_entry"}, {}, "you have no entry to lose"],
		[move.merged({"entry_kind": EXPERIMENT}), {}, "no Experiment has anywhere to go"],
		[move.merged({"entry_kind": ENCOUNTER}), {}, "no Encounter has anywhere to go"],
		[move.merged({"entry_kind": EXPERIMENT, "up_to": 2}), declined, "you chose not to"],
		[{"kind": "regain_entry", "entry_kind": EXPERIMENT}, {},
			"you have no lost Experiment, or no room for one"],
		[{"kind": "regain_entry", "entry_kind": ENCOUNTER}, {},
			"you have no lost Encounter, or no room for one"],
		[{"kind": "lose_container", "container_kind": "relationship"}, {},
			"you have no Relationship to give up"],
		[{"kind": "lose_container", "container_kind": "project"}, {}, "you have no Project to give up"],
		[{"kind": "lose_container"}, {}, "you have no Project or Relationship to give up"],
		[{"kind": "gain_skill"}, {}, "it cannot be done now"],
	]
	for row: Array in rows:
		var event := _event(1, row[0], "skipped", row[1])
		var problem := _same(WordingScript.skip_reason(event), row[2])
		if problem == "":
			problem = _marks([row[0]], [event], {}, ["Skipped: %s." % row[2]])
		if problem != "":
			return problem
	return ""


# --- hub/specs/succession.md, sections 2.2, 10.2 and 17: "you die", and rows after a death ---


func test_you_die() -> String:
	var die := {"kind": "die"}
	var problem := _step_lines(die, [[0, "You die"]])
	if problem == "":
		problem = _step_lines({"kind": "optional", "steps": [die, CHECK]},
				[[0, "You may:"], [1, "You die"], [1, "Check a Skill"]])
	if problem == "":
		problem = _step_lines({"kind": "choice", "pick": 1, "options": [[die], [CHECK, die]]},
				[[0, "Pick 1:"], [1, "You die"], [1, "Check a Skill, then you die"]])
	if problem == "":
		problem = _same(WordingScript.step_text({"kind": "choice", "pick": 1,
				"options": [[die], [CHECK]]}), "Pick 1: you die or check a Skill")
	return problem


func test_rows_after_an_unpaid_cost_that_was_succeeded() -> String:
	var gain := {"kind": "gain_skill"}
	var steps := [gain, {"kind": "lose_tradition"}, LOSE_RESOURCE, CHECK, _choice(1)]
	var events := [_event(1, gain, "done", {"asked": true}), _event(2, steps[1], "skipped"),
			_wizard_event(1, "died"), _event(3, LOSE_RESOURCE, "died"), _wizard_event(2, "took_over")]
	var expected := ["Done", "Skipped: you have no Tradition to lose.",
			"Not paid: the wizard died", "Not carried out", "Not carried out"]
	# While the succession asks, its requests name the step that killed the wizard.
	var problem := _marks(steps, events, {"step": 3, "step_kind": "succession"}, expected)
	return problem if problem != "" else _marks(steps, events, {}, expected)


func test_rows_after_an_unpaid_cost_inside_a_choice() -> String:
	var skipped := {"kind": "lose_tradition"}
	var events := [_event(1, skipped, "skipped", {"inner": true}), _wizard_event(1, "died"),
			_event(1, _choice(1), "died"), _wizard_event(2, "took_over")]
	return _marks([_choice(1), CHECK], events, {}, ["Not paid: the wizard died", "Not carried out"])


func test_rows_of_you_die_with_steps_after_it() -> String:
	var die := {"kind": "die"}
	var steps := [CHECK, die, {"kind": "gain_resource"}, {"kind": "gain_skill"}]
	var events := [_event(1, CHECK, "done", {"asked": true}), _wizard_event(1, "died"),
			_wizard_event(2, "took_over")]
	var problem := _marks(steps, events, {"step": 2, "step_kind": "succession"},
			["Done", "Now", "Waiting", "Waiting"])
	if problem == "":
		events.append(_event(2, die, "done"))
		problem = _marks(steps, events, {"step": 3}, ["Done", "Done", "Now", "Waiting"])
	if problem == "":
		events.append(_event(3, steps[2], "done", {"asked": true}))
		events.append(_event(4, steps[3], "done", {"asked": true}))
		problem = _marks(steps, events, {}, ["Done", "Done", "Done", "Done"])
	return problem


## Only a condition that is judged after the succession has the longer reason.
func test_condition_after_a_succession() -> String:
	var die := {"kind": "die"}
	var rows := [
		["more_relationships_than_experiments",
			"you do not have more Relationships than Experiments",
			"not counting the succession, you do not have more Relationships than Experiments"],
		["project_completed", "no Project was completed on this visit",
			"not counting the succession, no Project was completed on this visit"],
		["magical_character_killed", "no Magical Character was killed on this visit",
			"no Magical Character was killed on this visit"],
	]
	for row: Array in rows:
		var condition := {"kind": "condition", "when": row[0], "steps": [CHECK]}
		var holder := {"kind": "optional", "steps": [CHECK, condition]}
		var events := [_event(1, condition, "skipped"), _wizard_event(1, "died"),
				_wizard_event(2, "took_over"), _event(2, die, "done"),
				_event(3, condition, "skipped"), _event(4, condition, "skipped", {"inner": true}),
				_event(4, holder, "done", {"asked": true})]
		var steps := [condition, die, condition, holder]
		var problem := _marks(steps, events, {}, ["Skipped: %s." % row[1], "Done",
				"Skipped: %s." % row[2], "Done"])
		if problem == "":
			problem = _same(WordingScript.step_rows(steps, events, {})[3]["note"],
					"Part skipped: %s." % row[2])
		if problem == "":
			problem = _same(WordingScript.skip_reason(events[0], true), row[2])
		if problem != "":
			return problem
	return ""


## What can only be said with the line of wizards has no line here.
func test_event_lines_of_a_succession() -> String:
	var events := [
		_wizard_event(1, "died"), _event(1, LOSE_RESOURCE, "died"), _wizard_event(2, "took_over"),
		{"event": "container", "id": "c_family", "change": "lost"},
		{"event": "container", "id": "c_prove", "change": "lost"},
		{"event": "slots", "slots": 4},
		{"event": "succession_over", "price": "slot", "steps_left": false},
		_event(1, {"kind": "die"}, "done"),
	]
	return _same(WordingScript.event_lines(events, _record()), ["Prove It Was Real is lost.",
			"The line loses a slot for good. It has 4 slots now."])


# --- 6.1: what just happened ---


func test_event_lines() -> String:
	var events := [
		_trait_event("room", "check"), _trait_event("room", "uncheck"),
		_trait_event("hum", "gain"), _trait_event("savings", "lose"),
		_trait_event("orla", "create"), _trait_event("dana", "kill"), _trait_event("dana", "age"),
		{"event": "entry", "id": "e_report", "change": "placed"},
		{"event": "entry", "id": "e_ward", "change": "moved"},
		{"event": "entry", "id": "e_ward", "change": "regained"},
		{"event": "entry", "id": "e_burnt", "change": "lost"},
		{"event": "entry", "id": "e_chalk", "change": "lost"},
		{"event": "entry", "id": "e_kept", "change": "saved"},
		{"event": "container", "id": "c_family", "change": "given_up"},
		{"event": "container", "id": "c_prove", "change": "completed"},
		_event(1, CHECK, "done", {"asked": true}),
		_event(2, {"kind": "lose_tradition"}, "skipped"),
		_event(3, _choice(1), "skipped"),
		_event(4, {"kind": "condition", "when": "project_completed", "steps": [
			{"kind": "gain_tradition"}, CHECK]}, "skipped"),
	]
	var record := _record()
	var before := [events.duplicate(true), record.duplicate(true)]
	var lines: Array = WordingScript.event_lines(events, record)
	if [events, record] != before:
		return "something passed in was changed"
	var problem := _same(lines, [
		"Read the Room is checked.", "Read the Room is unchecked.",
		"[b]Hum[/b] is gained.", "A Modest Savings Account is lost.",
		"Orla %s Finch is created.", "Dana is dead.", "Dana is dead.",
		"Your Encounter is in The Office.",
		"Your Experiment is in Prove It Was Real.", "Your Experiment is in Prove It Was Real.",
		"An Experiment is lost.", "An Encounter is lost.",
		"An entry is saved to the Archive.",
		"Family is given up.",
		"Prove It Was Real is complete. Its slot is free.",
		"Skipped: Lose a Tradition.",
		"Skipped: Pick 1: check a Skill or lose a Resource.",
		"Skipped: If a Project was completed: gain a Tradition, then check a Skill.",
	])
	return problem if problem != "" else _ids_in(lines)


# --- 7.2: picking requests ---


func test_choose_option() -> String:
	var outer := {"kind": "choice", "pick": 2, "options": [
		[{"kind": "check_skill", "type": "magical"}], [LOSE_RESOURCE],
		[{"kind": "lose_entry", "entry_kind": EXPERIMENT}, LOSE_RESOURCE]]}
	var request := _request("choose_option", "choice", [
		{"number": 1, "step_kinds": ["check_skill"]},
		{"number": 3, "step_kinds": ["lose_entry", "lose_resource"]}], {"picks_left": 2})
	var options := [[1, "Check a Magical Skill"], [3, "Lose an Experiment, then lose a Resource"]]
	var problem := _words(request, outer, {"question": "Pick 2.", "options": options})
	if problem == "":
		request["picks_left"] = 1
		problem = _words(request, outer, {"question": "Pick 1 more.", "options": options})
	if problem == "":
		problem = _words(request, outer.merged({"pick": 1}, true),
				{"question": "Pick 1.", "options": options})
	return problem


func test_choose_option_inside_an_optional() -> String:
	var choice := {"kind": "choice", "pick": 1, "options": [
		[{"kind": "move_entry", "entry_kind": EXPERIMENT, "from": ["archived"]}],
		[{"kind": "regain_entry", "entry_kind": EXPERIMENT}]]}
	return _words(_request("choose_option", "choice",
			[{"number": 2, "step_kinds": ["regain_entry"]}], {"picks_left": 1}),
			{"kind": "optional", "steps": [choice]},
			{"question": "Pick 1.", "options": [[2, "Regain a lost Experiment"]]})


## With more than one choice in the step, the kinds are worded without filters.
func test_choose_option_with_two_choices_in_the_step() -> String:
	var filtered := {"kind": "choice", "pick": 2, "options": [
		[{"kind": "check_skill", "type": "magical"}], [LOSE_RESOURCE, {"kind": "gain_skill"}]]}
	var other := {"kind": "choice", "pick": 1, "options": [[{"kind": "gain_skill"}], [CHECK]]}
	var outer := {"kind": "optional", "steps": [filtered, other]}
	var options := [
		{"number": 1, "step_kinds": ["check_skill"]},
		{"number": 2, "step_kinds": ["lose_resource", "gain_skill"]}]
	var texts := [[1, "Check a Skill"], [2, "Lose a Resource, then gain a Skill"]]
	var problem := _words(_request("choose_option", "choice", options, {"picks_left": 2}), outer,
			{"question": "Pick 2.", "options": texts})
	if problem == "":
		problem = _words(_request("choose_option", "choice", options, {"picks_left": 1}), outer,
				{"question": "Pick 1 more.", "options": texts})
	if problem == "":
		problem = _words(_request("choose_option", "choice",
				[{"number": 1, "step_kinds": ["gain_skill"]}], {"picks_left": 1}), outer,
				{"question": "Pick 1.", "options": [[1, "Gain a Skill"]]})
	return problem


## Every kind has words even when nothing but the kind is known.
func test_every_kind_has_words_without_fields() -> String:
	var expected := {
		"uncheck": "Uncheck a Skill or Tradition",
		"move_entry": "Move an Experiment or an Encounter",
		"regain_entry": "Regain a lost Experiment or Encounter",
		"choice": "Pick from a list",
		"optional": "Do something you may decline",
		"condition": "Do something, if its condition is true",
	}
	for kind: String in expected:
		var problem := _same(WordingScript.step_text({"kind": kind}), expected[kind])
		if problem != "":
			return problem
	return ""


func test_accept_optional() -> String:
	var steps := [{"kind": "check_skill", "type": "magical"}, _choice(1)]
	var answers := [["yes", "Yes"], ["no", "No, skip it"]]
	var request := _request("accept_optional", "optional", ["yes", "no"],
			{"step_kinds": ["check_skill", "choice"]})
	var optional := {"kind": "optional", "steps": steps}
	var problem := _words(request, optional, {"question": "You may do this:", "options": answers,
			"lines": [[1, "Check a Magical Skill"], [1, "Pick 1:"], [2, "Check a Skill"],
				[2, "Lose a Resource"]]})
	if problem == "":
		var twice := {"kind": "choice", "pick": 1, "options": [[optional], [optional]]}
		problem = _words(request, twice, {"question": "You may do this:", "options": answers,
				"lines": [[1, "Check a Skill"], [1, "Pick from a list"]]})
	return problem


func test_pay_cost() -> String:
	var problem := _words(_request("pay_cost", "check_skill", [
			_cost("room", "check"), _cost("circle", "check"), _cost("book", "check", true)]), CHECK, {
		"question": "Check a Skill",
		"options": [["room", "Check: Read the Room (Mundane)"],
			["circle", "Check: Draw a Warding Circle (Magical, checked)"]],
		"instead": ["Or pay with one of these instead:",
			["book", "Check: Patient Book-Magic (Tradition, Magical)"]],
	})
	if problem == "":
		problem = _words(_request("pay_cost", "lose_resource", [_cost("flat", "lose")]),
				{"kind": "lose_resource", "type": "mundane"}, {"question": "Lose a Resource",
				"options": [["flat", "Lose: A Rented Apartment (Mundane, stationary)"]]})
	if problem == "":
		problem = _words(_request("pay_cost", "lose_skill", [_cost("hum", "lose")]),
				{"kind": "lose_skill"}, {"question": "Lose a Skill",
				"options": [["hum", "Lose: [b]Hum[/b] (Magical)"]]})
	return problem


func test_pay_cost_with_an_empty_first_group() -> String:
	return _words(_request("pay_cost", "check_skill", [
			_cost("circle", "lose", true), _cost("flat", "lose", true), _cost("book", "check", true)]),
			CHECK, {
		"question": "Check a Skill",
		"options": [],
		"instead": ["You have nothing left of the kind asked for. Pay with one of these instead:",
			["circle", "Lose: Draw a Warding Circle (Skill, Magical, checked)"],
			["flat", "Lose: A Rented Apartment (Resource, Mundane, stationary)"],
			["book", "Check: Patient Book-Magic (Tradition, Magical)"]],
	})


func test_choose_trait() -> String:
	var problem := _words(_request("choose_trait", "uncheck", [{"id": "circle", "action": "uncheck"}]),
			{"kind": "uncheck", "traits": ["skill"]}, {"question": "Uncheck which?",
			"options": [["circle", "Uncheck: Draw a Warding Circle (Magical, checked)"]]})
	if problem == "":
		problem = _words(_request("choose_trait", "lose_tradition", [{"id": "book", "action": "lose"}]),
				{"kind": "lose_tradition"}, {"question": "Lose which Tradition?",
				"options": [["book", "Lose: Patient Book-Magic (Magical)"]]})
	if problem == "":
		problem = _words(_request("choose_trait", "kill_character",
				[{"id": "dana", "action": "kill"}, {"id": "wren", "action": "kill"}]),
				{"kind": "kill_character"}, {"question": "Who is killed?",
				"options": [["dana", "Kill: Dana (Mundane, friendly)"],
					["wren", "Kill: Wren (Magical, friendly, Heir)"]]})
	return problem


func test_uncheck_after_completion() -> String:
	return _words(_request("uncheck_after_completion", "create_entry", ["circle", "none"],
			{"project_id": "c_prove"}), {"kind": "create_entry"}, {
		"question": "Prove It Was Real is complete. You may uncheck one Magical Skill or Tradition.",
		"options": [["circle", "Uncheck: Draw a Warding Circle (Magical, checked)"],
			["none", "Uncheck nothing"]]})


func test_choose_entry_kind() -> String:
	return _words(_request("choose_entry_kind", "closing_entry", [EXPERIMENT, ENCOUNTER]), {}, {
		"question": "What will you write?",
		"options": [[EXPERIMENT, "An Experiment: magical work, kept in a Project"],
			[ENCOUNTER, "An Encounter: mundane life, kept in a Relationship"]]})


func test_choose_entry_to_lose() -> String:
	var ward := ["e_ward", "Wren and I ward an empty room.\nin Prove It Was Real"]
	var kept := ["e_kept", "I keep one page.\nin the Archive"]
	var chalk := ["e_chalk", "Dana finds chalk.\nin Family"]
	var experiment := {"kind": "lose_entry", "entry_kind": EXPERIMENT}
	var encounter := {"kind": "lose_entry", "entry_kind": ENCOUNTER}
	var either := {"kind": "choice", "pick": 1, "options": [[experiment], [encounter]]}
	var rows := [
		[experiment, [ward, kept], "Lose which Experiment?"],
		[encounter, [chalk], "Lose which Encounter?"],
		[{"kind": "lose_entry"}, [ward, chalk], "Lose which entry?"],
		[{"kind": "lose_entry"}, [ward], "Lose which entry?"],
		[either, [ward], "Lose which Experiment?"],
		[either, [chalk], "Lose which Encounter?"],
	]
	for row: Array in rows:
		var ids: Array = row[1].map(func(option: Array) -> String: return option[0])
		var problem := _words(_request("choose_entry", "lose_entry", ids), row[0],
				{"question": row[2], "options": row[1]})
		if problem != "":
			return problem
	return ""


func test_choose_entry_to_move_or_regain() -> String:
	var move := {"kind": "move_entry", "entry_kind": EXPERIMENT, "from": ["active", "archived"]}
	var ward := ["e_ward", "Wren and I ward an empty room.\nin Prove It Was Real"]
	var expected := {"question": "Move which Experiment?", "options": [ward]}
	var problem := _words(_request("choose_entry", "move_entry", ["e_ward"]), move, expected)
	expected["options"] = [ward, ["none", "Stop moving"]]
	for left: int in [2, 1]:
		if problem == "":
			expected["lines"] = [[0, "2 moves left." if left == 2 else "1 move left."]]
			problem = _words(_request("choose_entry", "move_entry", ["e_ward", "none"],
					{"moves_left": left}), move.merged({"up_to": 2}), expected)
	if problem == "":
		problem = _words(_request("choose_entry", "regain_entry", ["e_burnt"]),
				{"kind": "regain_entry", "entry_kind": EXPERIMENT}, {
				"question": "Regain which Experiment?", "options": [["e_burnt", "It burns.\nlost"]]})
	return problem


func test_give_up_container() -> String:
	var problem := _words(_request("give_up_container", "lose_container", [
			{"id": "c_office", "ends_game": false}, {"id": "c_bare", "ends_game": false},
			{"id": "c_family", "ends_game": true}], {"no_room": false}), {"kind": "lose_container"}, {
		"question": "Give up which?",
		"options": [
			["c_office", "Give up the Relationship The Office\nMarcus praises a report.\nI go home early."],
			["c_bare", "Give up the Project Learn to Read\nempty"],
			["c_family", "Give up the Relationship Family - THIS ENDS THE GAME\nDana finds chalk."]]})
	if problem == "":
		problem = _words(_request("give_up_container", "create_entry",
				[{"id": "c_bare", "ends_game": false}], {"no_room": true, "entry_id": "e_new"}),
				{"kind": "create_entry"}, {
			"question": "There is no room for this. Give up one Project or Relationship first.",
			"lines": [[0, "[i]100%[/i] true."]],
			"options": [["c_bare", "Give up the Project Learn to Read\nempty"]]})
	return problem


func test_save_entry() -> String:
	return _words(_request("save_entry", "lose_container", ["e_chalk", "none"],
			{"container_id": "c_family"}), {"kind": "lose_container"}, {
		"question": "Family is being given up. Save one entry to the Archive?",
		"options": [["e_chalk", "Dana finds chalk."], ["none", "Save nothing"]]})


func test_drop_archived() -> String:
	return _words(_request("drop_archived", "lose_container", ["e_kept", "none"],
			{"entry_id": "e_chalk"}), {"kind": "lose_container"}, {
		"question": "The Archive is full. Which entry makes room for this one?",
		"lines": [[0, "Dana finds chalk."]],
		"options": [["e_kept", "I keep one page."],
			["none", "Keep the Archive as it is, and save nothing"]]})


# --- 7.3: typing requests ---


func test_create_trait() -> String:
	for kind: String in ["Skill", "Resource", "Tradition"]:
		var problem := _words(_request("create_trait", "gain_" + kind.to_lower(), [],
				{"trait_kind": kind.to_lower(), "type": ""}), {"kind": "gain_" + kind.to_lower()}, {
			"question": "Name your new " + kind,
			"button": "Gain this " + kind,
			"tick": "Stationary: it cannot be moved" if kind == "Resource" else ""})
		if problem != "":
			return problem
	return ""


func test_create_character() -> String:
	var step := {"kind": "create_character"}
	var fields := {"type": "", "disposition": "", "to_be_killed": false, "may_be_heir": true}
	var expected := {"question": "Who are they?", "button": "Create this Character",
			"tick": "Make them the Heir (Magical Characters only)", "tick_note": "Wren is the Heir now."}
	var request := _request("create_character", "create_character", [], fields)
	var problem := _words(request, step, expected)
	if problem == "":
		var record := _record()
		for item: Dictionary in record["traits"]:
			if item["id"] == "wren":
				item["alive"] = false
		expected["tick_note"] = ""
		problem = _words(request, step, expected, record)
	if problem == "":
		request["may_be_heir"] = false
		problem = _words(request, step, {"question": "Who are they?", "button": "Create this Character"})
	if problem == "":
		request["to_be_killed"] = true
		problem = _words(request, {"kind": "kill_character"}, {
				"question": "Nobody fits. Create the Character who dies.",
				"button": "Create them, and they die"})
	return problem


func test_write_entry() -> String:
	for kind: String in ["Experiment", "Encounter"]:
		var problem := _words(_request("write_entry", "create_entry", [],
				{"entry_kind": kind.to_lower()}), {"kind": "create_entry"},
				{"question": "Write one sentence: an " + kind, "button": "Keep this sentence"})
		if problem != "":
			return problem
	return ""


func test_place_entry() -> String:
	var problem := _words(_request("place_entry", "create_entry", ["c_family", "c_office", "new"],
			{"entry_id": "e_new"}), {"kind": "create_entry"}, {
		"question": "Which Relationship does this go in?",
		"lines": [[0, "[i]100%[/i] true."]],
		"options": [["c_family", "Family (1 of 3)"], ["c_office", "The Office (2 of 3)"]],
		"button": "Start a new Relationship"})
	if problem == "":
		problem = _words(_request("place_entry", "regain_entry", ["c_bare", "new"],
				{"entry_id": "e_burnt"}), {"kind": "regain_entry", "entry_kind": EXPERIMENT}, {
			"question": "Which Project does this go in?", "lines": [[0, "It burns."]],
			"options": [["c_bare", "Learn to Read (0 of 3)"]], "button": "Start a new Project"})
	if problem == "":
		problem = _words(_request("place_entry", "move_entry", ["c_bare"], {"entry_id": "e_ward"}),
				{"kind": "move_entry", "entry_kind": EXPERIMENT, "from": ["active"]}, {
			"question": "Which Project does this go in?",
			"lines": [[0, "Wren and I ward an empty room."]],
			"options": [["c_bare", "Learn to Read (0 of 3)"]]})
	return problem


func test_character_count() -> String:
	return _same([
		WordingScript.character_count("", 500),
		WordingScript.character_count(" \n" + "a".repeat(62) + "  ", 500),
		WordingScript.character_count("a".repeat(500), 500),
		WordingScript.character_count("a".repeat(512), 500),
	], ["0 of 500 characters", "62 of 500 characters", "500 of 500 characters",
		"512 of 500 characters: 12 too many"])


# --- 7.4: a refused answer ---


func test_refusal_lines() -> String:
	var rows := [
		["empty_text", "write_entry", "Write something first."],
		["text_too_long", "write_entry", "That is too long. The limit is 500 characters."],
		["empty_name", "create_trait", "Give it a name first."],
		["name_too_long", "create_character", "That name is too long. The limit is 80 characters."],
		["name_too_long", "place_entry", "That name is too long. The limit is 80 characters."],
		["bad_value", "create_trait", "Choose Mundane or Magical."],
		["bad_value", "create_character",
			"Choose a type and a disposition. Only a Magical Character can be the Heir."],
		["bad_value", "pay_cost", "That cannot be done now."],
		["not_legal", "create_trait", "That cannot be done now."],
	]
	for row: Array in rows:
		var problem := _same(WordingScript.refusal_line(row[0], row[1], LIMITS), "Not accepted: " + row[2])
		if problem != "":
			return problem
	return ""


# --- Section 9: the end ---


func test_cause_unpaid_cost() -> String:
	var died := " You had nothing left that could pay it, so your wizard died."
	var single := {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}}
	var problem := _cause([3, 3], single, "Prompt 3, third entry asked for a cost: lose a Resource." + died)
	if problem == "":
		single = {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {"type": "magical"}}
		problem = _cause([3, 4], single, "Prompt 3, entry 4 asked for a cost: check a Magical Skill." + died)
	if problem == "":
		problem = _cause([1, 2], {"reason": "unpaid_cost", "step_kind": "choice", "filters": {},
				"costs": [CHECK, {"kind": "lose_resource", "type": "mundane"}, CHECK]},
				"Prompt 1, second entry asked for a cost: check a Skill or lose a Mundane Resource." + died)
	return problem


func test_other_causes() -> String:
	var problem := _cause([3, 2], {"reason": "last_relationship_lost"}, "On prompt 3, second entry "
			+ "you gave up your last Relationship. Your wizard lost touch with reality.")
	if problem == "":
		problem = _cause([3, 5], {"reason": "last_relationship_lost"}, "On prompt 3, entry 5 "
				+ "you gave up your last Relationship. Your wizard lost touch with reality.")
	if problem == "":
		problem = _cause([8, 1], {"reason": "prompt_limit"},
				"You have answered all 12 prompts of this game.")
	if problem == "":
		problem = _cause([0, 0], {"reason": "no_entries_left"}, "No prompt has an entry left for you.", null)
	return problem


func test_answered_and_history() -> String:
	return _same([
		WordingScript.answered_text(7, 12),
		WordingScript.answered_text(7, null),
		WordingScript.history_heading({"turn": 1, "prompt": 8, "entry": 1, "id": "e_new",
			"kind": ENCOUNTER, "text": "x"}),
		WordingScript.history_heading({"turn": 2, "prompt": 5, "entry": 4, "id": "e_ward",
			"kind": EXPERIMENT, "text": "x"}),
	], ["Prompts answered: 7 of 12", "Prompts answered: 7",
		"Prompt 8, first entry - Encounter", "Prompt 5, entry 4 - Experiment"])


func test_history_heading_before_the_first_prompt() -> String:
	var line := {"turn": 0, "prompt": 0, "entry": 0, "id": "e_new", "kind": ENCOUNTER, "text": "x"}
	return _same([
		WordingScript.history_heading(line),
		WordingScript.history_heading(line.merged({"kind": EXPERIMENT}, true)),
	], ["Before the first prompt - Encounter", "Before the first prompt - Experiment"])


# --- Limits other than those of balance.gd ---


func test_limits_are_the_ones_given() -> String:
	var limits := {"MAX_ENTRIES_PER_CONTAINER": 4, "TRAIT_NAME_MAX_LENGTH": 40,
			"CONTAINER_NAME_MAX_LENGTH": 30, "ENTRY_TEXT_MAX_LENGTH": 600}
	var request := _request("place_entry", "create_entry", ["c_office"], {"entry_id": "e_new"})
	var words := WordingScript.request_words(request, {"kind": "create_entry"}, _record(), limits)
	return _same([
		words["groups"][0]["options"][0]["text"],
		WordingScript.character_count("a".repeat(601), 600),
		WordingScript.refusal_line("text_too_long", "write_entry", limits),
		WordingScript.refusal_line("name_too_long", "create_trait", limits),
		WordingScript.refusal_line("name_too_long", "create_character", limits),
		WordingScript.refusal_line("name_too_long", "place_entry", limits),
	], [
		"The Office (2 of 4)",
		"601 of 600 characters: 1 too many",
		"Not accepted: That is too long. The limit is 600 characters.",
		"Not accepted: That name is too long. The limit is 40 characters.",
		"Not accepted: That name is too long. The limit is 40 characters.",
		"Not accepted: That name is too long. The limit is 30 characters.",
	])


# --- 10.2 and 18.5: one trait ---


func test_trait_lines() -> String:
	var skill := {"id": "s", "name": "Call Fog", "kind": "skill", "type": "magical",
			"checked": false, "lost": false}
	var resource := {"id": "r", "name": "The Ferry Office", "kind": "resource", "type": "mundane",
			"lost": false, "stationary": true}
	var tradition := {"id": "t", "name": "Tidal Arithmetic", "kind": "tradition", "type": "magical",
			"checked": false, "lost": false, "linked_id": "clerk"}
	var clerk := _character("clerk", "The Drowned Clerk", "magical", "hostile")
	var pim := _character("pim", "Pim", "magical", "neutral", true)
	var checked := {"checked": true}
	var lost := {"lost": true}
	# The trait, what changes in it, its description, whether to say Magical, the line.
	var rows := [
		[skill, {}, "", false, "[ ] Call Fog - Magical"],
		[skill, checked, "", false, "[x] Call Fog - Magical, checked"],
		[skill, lost, "", false, "LOST Call Fog - Magical"],
		[skill, {"checked": true, "lost": true}, "", true, "LOST Call Fog - Magical, checked"],
		[resource, {}, "", false, "The Ferry Office - Mundane, stationary"],
		[resource, {"stationary": false}, "", true, "The Ferry Office - Mundane"],
		[resource, lost, "", false, "LOST The Ferry Office - Mundane, stationary"],
		[tradition, {}, "", false, "[ ] Tidal Arithmetic - linked to The Drowned Clerk"],
		[tradition, {}, "", true, "[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk"],
		[tradition, checked, "", false,
			"[x] Tidal Arithmetic - checked, linked to The Drowned Clerk"],
		[tradition, checked, "", true,
			"[x] Tidal Arithmetic - Magical, checked, linked to The Drowned Clerk"],
		[tradition, lost, "", true, "LOST Tidal Arithmetic - Magical, linked to The Drowned Clerk"],
		[tradition, {"linked_id": ""}, "", false, "[ ] Tidal Arithmetic"],
		[tradition, {"linked_id": ""}, "", true, "[ ] Tidal Arithmetic - Magical"],
		[clerk, {}, "", true, "The Drowned Clerk - Magical, hostile"],
		[pim, {}, "a lamp boy", false, "Pim, a lamp boy - Magical, neutral, Heir"],
		[pim, {"alive": false, "death_cause": "prompt"}, "", false,
			"DEAD Pim - Magical, neutral, Heir, killed"],
		[clerk, {"alive": false, "death_cause": "age"}, "a ghost", false,
			"DEAD The Drowned Clerk, a ghost - Magical, hostile, of age"],
	]
	for row: Array in rows:
		var item: Dictionary = row[0].merged(row[1], true)
		var before := item.duplicate(true)
		var line := WordingScript.trait_line(item, {"clerk": "The Drowned Clerk"}, row[2], row[3])
		var problem := _same(line, row[4])
		if problem == "" and item != before:
			problem = "the trait was changed"
		if problem != "":
			return problem
	return ""


# --- Data ---


func _record() -> Dictionary:
	return {
		"traits": [
			{"id": "room", "name": "Read the Room", "kind": "skill", "type": "mundane",
				"checked": false, "lost": false},
			{"id": "circle", "name": "Draw a Warding Circle", "kind": "skill", "type": "magical",
				"checked": true, "lost": false},
			{"id": "hum", "name": "[b]Hum[/b]", "kind": "skill", "type": "magical",
				"checked": false, "lost": false},
			{"id": "flat", "name": "A Rented Apartment", "kind": "resource", "type": "mundane",
				"lost": false, "stationary": true},
			{"id": "savings", "name": "A Modest Savings Account", "kind": "resource",
				"type": "mundane", "lost": true, "stationary": false},
			{"id": "book", "name": "Patient Book-Magic", "kind": "tradition", "type": "magical",
				"checked": false, "lost": false, "linked_id": "flat"},
			_character("dana", "Dana", "mundane", "friendly"),
			_character("wren", "Wren", "magical", "friendly", true),
			_character("orla", "Orla %s Finch", "magical", "neutral"),
		],
		"containers": [
			_container("c_family", "Family", "relationship", ["e_chalk"]),
			_container("c_office", "The Office", "relationship", ["e_report", "e_early"]),
			_container("c_bare", "Learn to Read", "project", []),
			_container("c_prove", "Prove It Was Real", "project", ["e_ward"]),
		],
		"entries": [
			_entry("e_chalk", "Dana finds chalk.", ENCOUNTER, "active", "c_family"),
			_entry("e_report", "Marcus praises a report.", ENCOUNTER, "active", "c_office"),
			_entry("e_early", "I go home early.", ENCOUNTER, "active", "c_office"),
			_entry("e_ward", "Wren and I ward an empty room.", EXPERIMENT, "active", "c_prove"),
			_entry("e_kept", "I keep one page.", EXPERIMENT, "archived", "c_bare"),
			_entry("e_burnt", "It burns.", EXPERIMENT, "lost", "c_bare"),
			_entry("e_new", "[i]100%[/i] true.", ENCOUNTER, "pending", ""),
		],
		"archive": ["e_kept"],
	}


func _character(id: String, name: String, type: String, disposition: String,
		is_heir: bool = false) -> Dictionary:
	return {"id": id, "name": name, "kind": "character", "type": type, "disposition": disposition,
			"alive": true, "death_cause": "", "is_heir": is_heir}


func _container(id: String, name: String, kind: String, entries: Array) -> Dictionary:
	return {"id": id, "name": name, "kind": kind, "entries": entries, "state": "active"}


func _entry(id: String, text: String, kind: String, state: String, container_id: String) -> Dictionary:
	return {"id": id, "text": text, "kind": kind, "state": state, "container_id": container_id}


func _choice(pick: int) -> Dictionary:
	return {"kind": "choice", "pick": pick, "options": [[CHECK], [LOSE_RESOURCE]]}


func _trait_event(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


func _event(position: int, step: Dictionary, result: String, more: Dictionary = {}) -> Dictionary:
	return {"event": "step", "step": position, "step_kind": step.get("kind", ""), "result": result,
			"inner": false, "declined": false, "asked": false, "written": step}.merged(more, true)


func _wizard_event(number: int, change: String) -> Dictionary:
	return {"event": "wizard", "number": number, "change": change}


func _request(kind: String, step_kind: String, options: Array, more: Dictionary = {}) -> Dictionary:
	return {"kind": kind, "step_kind": step_kind, "step": 1, "options": options}.merged(more)


func _cost(id: String, action: String, substitute: bool = false) -> Dictionary:
	return {"id": id, "action": action, "substitute": substitute}


# --- Checks ---


## dice is the d10, the d6 and the prompt moved from; landed the prompt and entry.
func _roll(dice: Array, landed: Array, more: Dictionary, expected: Array, wraps := true) -> String:
	var roll := {"error": "", "forward_die": dice[0], "back_die": dice[1], "move": dice[0] - dice[1],
			"from": dice[2], "prompt": landed[0], "entry": landed[1], "passed": [],
			"stopped_at_first": false, "went_past_last": false, "no_entries_left": false}
	roll.merge(more, true)
	var before := roll.duplicate(true)
	var lines: Array = WordingScript.roll_lines(roll, wraps)
	return _same(lines, expected) if roll == before else "the roll was changed"


## expected lines are [indent, text].
func _step_lines(step: Dictionary, expected: Array) -> String:
	var before := step.duplicate(true)
	var lines: Array = WordingScript.step_lines(step)
	return _same(_pairs(lines), expected) if step == before else "the step was changed"


func _marks(steps: Array, events: Array, request: Dictionary, expected: Array) -> String:
	var before := [steps.duplicate(true), events.duplicate(true), request.duplicate(true)]
	var rows: Array = WordingScript.step_rows(steps, events, request)
	if [steps, events, request] != before:
		return "something passed in was changed"
	for i in rows.size():
		if rows[i]["number"] != i + 1:
			return "row %d has the number %d" % [i + 1, rows[i]["number"]]
		if not rows[i]["status"].begins_with(rows[i]["mark"]):
			return "the mark is \"%s\" in \"%s\"" % [rows[i]["mark"], rows[i]["status"]]
	return _same(rows.map(func(row: Dictionary) -> String: return row["status"]), expected)


## expected may hold "question", "lines" as [indent, text], "options" as [answer,
## text], "instead" as the second group's line and then its options, "button",
## "tick" and "tick_note". What it leaves out must be empty.
func _words(request: Dictionary, outer: Dictionary, expected: Dictionary,
		record: Dictionary = _record()) -> String:
	var before := [request.duplicate(true), outer.duplicate(true), record.duplicate(true)]
	var words: Dictionary = WordingScript.request_words(request, outer, record, LIMITS)
	if [request, outer, record] != before:
		return "something passed in was changed"
	var found := {"question": words["question"], "lines": _pairs(words["lines"]), "options": [],
			"instead": [], "button": words["button"], "tick": words["tick"],
			"tick_note": words["tick_note"]}
	var texts := [words["question"], words["button"], words["tick"], words["tick_note"]]
	for line: Dictionary in words["lines"]:
		texts.append(line["text"])
	for i: int in words["groups"].size():
		var group: Dictionary = words["groups"][i]
		var into: Array = found["options" if i == 0 else "instead"]
		if i > 0 or group["line"] != "":
			into.append(group["line"])
		for option: Dictionary in group["options"]:
			into.append([option["answer"], option["text"]])
			texts.append(option["text"])
	var wanted := {"question": "", "lines": [], "options": [], "instead": [], "button": "",
			"tick": "", "tick_note": ""}
	wanted.merge(expected, true)
	var problem := _same(found, wanted)
	return problem if problem != "" else _ids_in(texts)


func _cause(where: Array, cause: Dictionary, expected: String, limit: Variant = 12) -> String:
	var summary := {"reason": cause["reason"], "cause": cause, "prompt": where[0], "entry": where[1],
			"count": 12, "history": [], "record": _record()}
	var before := summary.duplicate(true)
	var text: String = WordingScript.cause_text(summary, limit)
	return _same(text, expected) if summary == before else "the summary was changed"


func _pairs(lines: Array) -> Array:
	return lines.map(func(line: Dictionary) -> Array: return [line["indent"], line["text"]])


## Ids of containers and entries here look like nothing a text would hold.
func _ids_in(texts: Array) -> String:
	for text: String in texts:
		if text.contains("e_") or text.contains("c_"):
			return "an id is in \"%s\"" % text
	return ""


func _same(found: Variant, expected: Variant) -> String:
	return "" if found == expected else "expected %s, got %s" % [expected, found]
