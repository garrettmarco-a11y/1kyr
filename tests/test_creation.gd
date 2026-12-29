extends RefCounted
## Cases 1 to 9 and 23 to 43 of section 13 of hub/specs/wizard-creation.md: from
## the first question to "Begin", going back, and the linked trait. The number
## in a test's name is the case number. The other cases are in
## test_creation_answers.gd and test_creation_draft.gd.
## Cases 3, 60, 64 and 67 to 76 need the loader or a game and are not here.

const Data := preload("res://tests/test_creation_data.gd")


func _names(list: Array) -> Array:
	return list.map(func(item: Dictionary) -> String: return item["name"])


func _ids(list: Array) -> Array:
	return list.map(func(item: Dictionary) -> String: return item["id"])


func _heirs(wizard: Dictionary) -> Array:
	return _ids(wizard["characters"].filter(func(item: Dictionary) -> bool: return item["is_heir"]))


# From the first question to the last


func test_case_1_new_creation() -> String:
	var s := Data.new_one()
	var list: Array = s.c.questions()
	s.eq("ids", _ids(list), Data.IDS)
	for question: Dictionary in list:
		s.eq(question["id"] + " answered", question["answered"], false)
		s.eq(question["id"] + " can_open", question["can_open"], question["id"] == "name")
	s.eq("a whole question", list[4], {
		"id": "character_3", "kind": "character", "number": 3, "answered": false, "can_open": false,
	})
	s.eq("open question", s.c.current_question(), {
		"id": "name", "kind": "name", "number": 1, "total": 1, "position": 1, "positions": 17,
		"text": "", "fixed": {}, "is_heir": false, "kinds": [], "answer": {},
	})
	s.eq("draft", s.c.draft(), {"open": "name", "answers": {}})
	s.eq("wizard so far", s.c.wizard(), {
		"name": "", "concept": "", "characters": [], "skills": [], "resources": [],
		"traditions": [], "relationships": [], "projects": [],
	})
	return s.finish()


## Also case 9 in part: the data passed in is the same after a whole creation.
func test_case_2_and_9_the_whole_creation_of_section_12() -> String:
	var data := Data.ritual()
	var limits := Data.LIMITS.duplicate()
	var s := Data.new_one(data, limits)
	for i in Data.ROWS.size():
		s.play(Data.ROWS[i])
		if i + 1 == 8:
			s.eq("draft after row 8", s.c.draft(), Data.DRAFT_ROW_8)
		if i + 1 == 14:
			s.eq("linked after row 14", s.c.wizard()["traditions"][0]["linked_id"], "resource_4")
	s.eq("draft after row 22", s.c.draft(), Data.DRAFT_ROW_22)
	s.eq("result of begin", s.c.begin(), {
		"error": "", "wizard": Data.WIZARD, "history": Data.STARTING_LINES,
	})
	s.eq("wizard after begin", s.c.wizard(), Data.WIZARD)
	s.eq("creation data", data, Data.RITUAL)
	s.eq("limits", limits, Data.LIMITS)
	return s.finish()


func test_starting_lines_hold_ints() -> String:
	var s := Data.full()
	for line: Dictionary in s.begin()["history"]:
		for field: String in ["turn", "prompt", "entry"]:
			s.eq("type of " + field, typeof(line[field]), TYPE_INT)
	return s.finish()


func test_case_4_linked_skill() -> String:
	var s := Data.full({"linked": {"kind": "skill", "name": "Hum", "type": "magical"}})
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("characters", wizard["characters"].size(), 3)
	s.eq("resources", wizard["resources"].size(), 3)
	s.eq("skills", _ids(wizard["skills"]), ["skill_1", "skill_2", "skill_3", "skill_4"])
	s.eq("last skill", wizard["skills"][-1], {"id": "skill_4", "name": "Hum", "type": "magical"})
	s.eq("linked_id", wizard["traditions"][0]["linked_id"], "skill_4")
	return s.finish()


func test_case_5_linked_resource() -> String:
	var linked := {"kind": "resource", "name": "The Ninth Table", "type": "magical", "stationary": true}
	var s := Data.full({"linked": linked})
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("characters", wizard["characters"].size(), 3)
	s.eq("skills", wizard["skills"].size(), 3)
	s.eq("resources", wizard["resources"].size(), 4)
	s.eq("last resource", wizard["resources"][-1],
		{"id": "resource_4", "name": "The Ninth Table", "type": "magical", "stationary": true})
	s.eq("linked_id", wizard["traditions"][0]["linked_id"], "resource_4")
	return s.finish()


func test_case_6_all_encounters() -> String:
	var s := Data.full()
	for id: String in ["entry_2", "entry_4"]:
		s.go(id)
		s.say({"kind": "encounter", "text": "A visit", "container_name": "A friend"})
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("projects", wizard["projects"], [])
	s.eq("relationships", _ids(wizard["relationships"]),
		["relationship_1", "relationship_2", "relationship_3", "relationship_4"])
	s.eq("entries", wizard["relationships"].map(func(r: Dictionary) -> Array: return _ids(r["entries"])),
		[["encounter_1"], ["encounter_2"], ["encounter_3"], ["encounter_4"]])
	return s.finish()


func test_case_7_one_encounter() -> String:
	var s := Data.full()
	s.go("entry_3")
	s.say({"kind": "experiment", "text": "A test", "container_name": "Tests"})
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("relationships", _ids(wizard["relationships"]), ["relationship_1"])
	s.eq("projects", _ids(wizard["projects"]), ["project_1", "project_2", "project_3"])
	return s.finish()


func test_case_8_nothing_after_begin() -> String:
	var s := Data.full()
	s.begin()
	s.refused({"name": "Ina"}, "wrong_state", "")
	s.refused_to_open("name", "wrong_state")
	s.refused_to_open(7, "wrong_state")
	s.refused_to_begin("wrong_state")
	s.eq("draft", s.c.draft(), {})
	s.eq("open question", s.c.current_question(), {})
	s.eq("questions", s.c.questions(), [])
	s.eq("wizard", s.c.wizard(), Data.WIZARD)
	return s.finish()


# Each way creation cannot finish


func test_case_23_begin_at_once() -> String:
	var s := Data.new_one()
	s.refused_to_begin("incomplete", Data.IDS)
	return s.finish()


func test_case_24_begin_at_each_question() -> String:
	for i in Data.IDS.size():
		var s := Data.at(Data.IDS[i])
		s.refused_to_begin("incomplete", Data.IDS.slice(i))
		if s.finish() != "":
			return "at %s: %s" % [Data.IDS[i], s.finish()]
	return ""


func test_case_25_tradition_without_linked_trait() -> String:
	var s := Data.at("linked")
	s.eq("tradition so far", s.c.wizard()["traditions"],
		[{"id": "tradition_1", "name": "Tidal Arithmetic", "linked_id": ""}])
	s.refused_to_begin("incomplete", ["linked", "entry_1", "entry_2", "entry_3", "entry_4"])
	return s.finish()


func test_case_26_skill_without_a_type() -> String:
	var s := Data.at("skill_1")
	s.refused({"name": "Hum"}, "bad_value", "type")
	s.refused_to_begin("incomplete", Data.IDS.slice(Data.IDS.find("skill_1")))
	return s.finish()


func test_case_27_and_28_no_relationship() -> String:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"] = [{"count": 2}]
	var s := Data.new_one(data)
	s.fill("skill", "experiment")
	s.refused_to_begin("no_relationship")
	# 28
	s.go("entry_2")
	s.say({"kind": "encounter", "text": "Text", "container_name": "Box"})
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("relationships", wizard["relationships"].size(), 1)
	s.eq("projects", wizard["projects"].size(), 1)
	return s.finish()


## "Begin" is judged by the answers, whichever question is open.
func test_begin_with_another_question_open() -> String:
	var s := Data.full()
	s.go("skill_2")
	s.eq("wizard", s.begin()["wizard"], Data.WIZARD)
	return s.finish()


# Going back


func test_case_29_open_every_question() -> String:
	var s := Data.full()
	var answers: Dictionary = Data.DRAFT_ROW_22["answers"]
	var wizard: Dictionary = s.c.wizard()
	var list: Array = s.c.questions()
	for id: String in Data.IDS:
		s.go(id)
		s.eq("answer of " + id, s.c.current_question()["answer"], answers[id])
		s.eq("draft at " + id, s.c.draft(), {"open": id, "answers": answers})
		s.eq("wizard at " + id, s.c.wizard(), wizard)
		s.eq("questions at " + id, s.c.questions(), list)
	s.go("review")
	s.eq("draft at review", s.c.draft(), Data.DRAFT_ROW_22)
	s.eq("review", s.c.current_question(), {
		"id": "review", "kind": "review", "number": 0, "total": 0, "position": 0, "positions": 0,
		"text": "", "fixed": {}, "is_heir": false, "kinds": [], "answer": {},
	})
	return s.finish()


func test_case_30_change_one_answer() -> String:
	var s := Data.full()
	s.go("skill_1")
	s.eq("result", s.say({"name": "Row in the Dark", "type": "mundane"}),
		{"error": "", "open": "review", "replaced": true, "reread_entries": true})
	s.eq("draft", s.c.draft(),
		Data.full_draft({"skill_1": {"name": "Row in the Dark", "type": "mundane"}}))
	return s.finish()


func test_case_31_first_unanswered_opens() -> String:
	var s := Data.at("resource_2")
	s.go("name")
	s.eq("result", s.say({"name": "Ina"}),
		{"error": "", "open": "resource_2", "replaced": true, "reread_entries": false})
	return s.finish()


func test_case_32_refused_openings() -> String:
	var s := Data.at("resource_2")
	s.refused_to_open("resource_3", "not_legal")
	s.refused_to_open("review", "not_legal")
	s.refused_to_open("nope", "unknown_id")
	s.refused_to_open("", "unknown_id")
	s.refused_to_open(7, "bad_value")
	s.refused_to_open(null, "bad_value")
	return s.finish()


func test_case_33_back_and_forth() -> String:
	var s := Data.at("resource_2")
	var before := s.everything()
	s.go("resource_2")
	s.go("concept")
	s.go("resource_2")
	s.eq("everything", s.everything(), before)
	return s.finish()


func test_case_34_same_answer_again() -> String:
	var s := Data.full()
	s.go("skill_1")
	s.eq("result", s.say(s.answer_of("skill_1")),
		{"error": "", "open": "review", "replaced": false, "reread_entries": false})
	s.eq("draft", s.c.draft(), Data.DRAFT_ROW_22)
	return s.finish()


func test_case_35_refused_change() -> String:
	var s := Data.full()
	s.go("skill_1")
	s.refused({"name": "", "type": "mundane"}, "empty_name", "name")
	s.go("review")
	s.eq("draft", s.c.draft(), Data.DRAFT_ROW_22)
	return s.finish()


func test_case_36_rename_a_mentioned_character() -> String:
	var s := Data.full()
	s.go("character_3")
	var result := s.say({"name": "Oona", "disposition": "neutral"})
	s.eq("reread_entries", result["reread_entries"], true)
	s.eq("entry_4", s.answer_of("entry_4"), Data.DRAFT_ROW_22["answers"]["entry_4"])
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("name", wizard["characters"][2]["name"], "Oona")
	s.eq("heirs", _heirs(wizard), ["character_3"])
	return s.finish()


func test_case_37_rename_before_any_entry() -> String:
	var s := Data.at("entry_1")
	s.go("character_3")
	s.eq("result", s.say({"name": "Oona", "disposition": "neutral"}),
		{"error": "", "open": "entry_1", "replaced": true, "reread_entries": false})
	return s.finish()


## Section 4.4: only a changed trait asks for the entries to be read again.
func test_reread_entries_by_kind() -> String:
	for id: String in Data.IDS:
		var s := Data.full()
		s.go(id)
		var value: Dictionary = s.answer_of(id)
		value["text" if value.has("text") else "name"] = "Changed"
		var result := s.say(value)
		s.eq("replaced", result["replaced"], true)
		s.eq("reread_entries", result["reread_entries"],
			not (id in ["name", "concept"] or id.begins_with("entry")))
		if s.finish() != "":
			return "%s: %s" % [id, s.finish()]
	return ""


func test_case_38_change_the_kind_of_an_entry() -> String:
	var s := Data.full()
	s.go("entry_2")
	var value: Dictionary = s.c.current_question()["answer"]
	value["kind"] = "encounter"
	s.say(value)
	var result := s.begin()
	var wizard: Dictionary = result["wizard"]
	s.eq("relationships", _names(wizard["relationships"]),
		["The Night Shift", "Make the Sums Hold", "Harbour Street"])
	s.eq("relationship_2", wizard["relationships"][1], {
		"id": "relationship_2", "name": "Make the Sums Hold",
		"entries": [{"id": "encounter_2", "text": value["text"]}],
	})
	s.eq("projects", _names(wizard["projects"]), ["What the Fog Wants"])
	s.eq("ids of the lines", _ids(result["history"]),
		["encounter_1", "encounter_2", "encounter_3", "experiment_1"])
	s.eq("texts of the lines",
		result["history"].map(func(line: Dictionary) -> String: return line["text"]),
		Data.STARTING_LINES.map(func(line: Dictionary) -> String: return line["text"]))
	return s.finish()


# The linked trait


func test_case_39_and_40_change_the_linked_kind() -> String:
	var s := Data.full()
	s.go("linked")
	s.say({"kind": "skill", "name": "Hum"})
	s.eq("draft", s.c.draft(),
		Data.full_draft({"linked": {"kind": "skill", "name": "Hum", "type": "magical"}}))
	var wizard: Dictionary = s.c.wizard()
	s.eq("characters so far", wizard["characters"].size(), 3)
	s.eq("skills so far", wizard["skills"].size(), 4)
	# 40
	wizard = s.begin()["wizard"]
	s.eq("linked_id", wizard["traditions"][0]["linked_id"], "skill_4")
	s.eq("characters", _names(wizard["characters"]), ["Tomas Reik", "Widow Halloran", "Pim"])
	return s.finish()


func test_case_41_refused_change_of_the_linked_kind() -> String:
	var s := Data.full()
	s.go("linked")
	s.refused({"kind": "skill", "name": ""}, "empty_name", "name")
	s.eq("linked", s.answer_of("linked"), Data.DRAFT_ROW_22["answers"]["linked"])
	return s.finish()


func test_case_42_rename_the_tradition() -> String:
	var s := Data.full()
	s.go("tradition")
	s.say({"name": "Tide Sums"})
	s.eq("linked", s.answer_of("linked"), Data.DRAFT_ROW_22["answers"]["linked"])
	s.eq("traditions", s.begin()["wizard"]["traditions"],
		[{"id": "tradition_1", "name": "Tide Sums", "linked_id": "character_4"}])
	return s.finish()


func test_case_43_linked_character_is_not_the_heir() -> String:
	var s := Data.full()
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("character_4", wizard["characters"][3]["is_heir"], false)
	s.eq("heirs", _heirs(wizard), ["character_3"])
	return s.finish()
