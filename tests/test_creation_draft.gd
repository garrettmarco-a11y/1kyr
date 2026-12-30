extends RefCounted
## Cases 56 to 59, 61 to 66 and 77 to 79 of section 13 of
## hub/specs/wizard-creation.md: the draft, other creation data and what a screen
## reads; and the limits. The number in a test's name is the case number.
## Cases 61 to 66 change the data here, not a pack file.

const Data := preload("res://tests/test_creation_data.gd")
const CreationScript := preload("res://scripts/sim/creation.gd")


# The draft


func _made_again_after_each_row(through_json: bool) -> String:
	var s := Data.new_one()
	for i in Data.ROWS.size() + 1:
		var draft: Dictionary = s.c.draft()
		if through_json:
			draft = JSON.parse_string(JSON.stringify(draft))
		var other := Data.made_again(draft)
		other.eq("everything", other.everything(), s.everything())
		for row: Dictionary in Data.ROWS.slice(i):
			other.play(row)
		other.eq("begin", other.c.begin(),
			{"error": "", "wizard": Data.WIZARD, "history": Data.STARTING_LINES})
		if other.finish() != "":
			return "after row %d: %s" % [i, other.finish()]
		if i < Data.ROWS.size():
			s.play(Data.ROWS[i])
	return s.finish()


func test_case_56_made_again_after_each_row() -> String:
	return _made_again_after_each_row(false)


func test_case_57_made_again_through_json() -> String:
	return _made_again_after_each_row(true)


func test_case_58_copies_are_handed_out() -> String:
	var s := Data.full()
	s.go("linked")
	var before := s.everything()
	var draft: Dictionary = s.c.draft()
	draft["answers"]["skill_1"]["name"] = "Changed"
	draft["answers"].erase("name")
	var asked: Dictionary = s.c.current_question()
	asked["answer"]["name"] = "Changed"
	asked["fixed"]["type"] = "mundane"
	asked["kinds"].clear()
	var wizard: Dictionary = s.c.wizard()
	wizard["skills"][0]["name"] = "Changed"
	wizard["relationships"][0]["entries"].clear()
	s.c.questions()[0]["id"] = "changed"
	s.eq("everything", s.everything(), before)
	s.go("review")
	var result := s.begin()
	result["wizard"]["skills"].clear()
	s.eq("created wizard", s.c.wizard(), Data.WIZARD)
	return s.finish()


func test_copies_are_taken() -> String:
	var data := Data.ritual()
	var limits := Data.LIMITS.duplicate()
	var draft := Data.full_draft()
	var s := Data.made_again(draft, data, limits)
	var answer := {"kind": "skill", "name": "Hum"}
	s.go("linked")
	s.say(answer)
	s.go("linked")
	var before := s.everything()
	answer["name"] = "Changed"
	draft["answers"]["skill_1"]["name"] = "Changed"
	draft["open"] = "name"
	Data.step(data, "tradition")["linked_kinds"].clear()
	data["steps"].clear()
	limits["TRAIT_NAME_MAX_LENGTH"] = 2
	s.eq("everything", s.everything(), before)
	s.say({"kind": "resource", "name": "Longer than two"})
	return s.finish()


func test_case_59_drafts_that_do_not_fit() -> String:
	var bad := {
		"nothing": null,
		"a text": "draft",
		"an empty dictionary": {},
	}
	var changes := {
		"without answers": func(d: Dictionary) -> void: d.erase("answers"),
		"without open": func(d: Dictionary) -> void: d.erase("open"),
		"without skill_1": func(d: Dictionary) -> void: d["answers"].erase("skill_1"),
		"without skill_1, which is open": func(d: Dictionary) -> void:
			d["answers"].erase("skill_1")
			d["open"] = "skill_1",
		"with skill_9": func(d: Dictionary) -> void:
			d["answers"]["skill_9"] = {"name": "Hum", "type": "mundane"},
		"with an answer to the review": func(d: Dictionary) -> void: d["answers"]["review"] = {},
		"open is nope": func(d: Dictionary) -> void: d["open"] = "nope",
		"open is a number": func(d: Dictionary) -> void: d["open"] = 1,
		"answers is a list": func(d: Dictionary) -> void: d["answers"] = [],
		"type is magic": func(d: Dictionary) -> void: d["answers"]["skill_1"]["type"] = "magic",
		"not the fixed type": func(d: Dictionary) -> void:
			d["answers"]["character_1"]["type"] = "magical",
		"fixed type left out": func(d: Dictionary) -> void: d["answers"]["character_1"].erase("type"),
		"stationary left out": func(d: Dictionary) -> void:
			d["answers"]["resource_1"].erase("stationary"),
		"an answer is a text": func(d: Dictionary) -> void: d["answers"]["name"] = "Ines",
		"a name begins with a space": func(d: Dictionary) -> void:
			d["answers"]["skill_1"]["name"] = " Hum",
		"a name is too long": func(d: Dictionary) -> void:
			d["answers"]["skill_1"]["name"] = "a".repeat(81),
		"an extra field": func(d: Dictionary) -> void: d["extra"] = true,
		"an extra field in an answer": func(d: Dictionary) -> void:
			d["answers"]["skill_1"]["stationary"] = false,
		"open cannot be reached": func(d: Dictionary) -> void:
			d["open"] = "entry_1"
			for id: String in Data.IDS.slice(Data.IDS.find("character_2")):
				d["answers"].erase(id),
		"review cannot be reached": func(d: Dictionary) -> void: d["answers"].erase("entry_4"),
	}
	for what: String in changes:
		var draft := Data.full_draft()
		changes[what].call(draft)
		bad[what] = draft
	var problems := ""
	for what: String in bad:
		var result: Dictionary = CreationScript.from_draft(Data.RITUAL, Data.LIMITS, bad[what])
		if result != {"error": "bad_draft", "creation": null}:
			problems += "%s: got %s; " % [what, result]
	return problems


# Other creation data


func test_case_61_another_number_of_skills() -> String:
	var problems := ""
	for count: int in [4, 1]:
		var data := Data.ritual()
		Data.step(data, "skills")["ask"][0]["count"] = count
		var s := Data.new_one(data)
		s.eq("questions", s.c.questions().size(), 14 + count)
		s.eq("positions", s.c.current_question()["positions"], 14 + count)
		s.fill("resource")
		var wizard: Dictionary = s.begin()["wizard"]
		s.eq("skills", wizard["skills"].size(), count)
		s.eq("last skill", wizard["skills"][-1]["id"], "skill_%d" % count)
		s.eq("linked_id", wizard["traditions"][0]["linked_id"], "resource_4")
		problems += s.finish()
	return problems


func test_case_62_a_fixed_type_for_one_skill() -> String:
	var data := Data.ritual()
	Data.step(data, "skills")["ask"] = [{"count": 1, "type": "magical"}, {"count": 2}]
	var s := Data.new_one(data)
	for row: Dictionary in Data.ROWS.slice(0, 5):
		s.play(row)
	s.is_open("skill_1")
	s.eq("fixed of skill_1", s.c.current_question()["fixed"], {"type": "magical"})
	s.say({"name": "Hum"})
	s.is_open("skill_2")
	s.eq("fixed of skill_2", s.c.current_question()["fixed"], {})
	s.eq("number", s.c.current_question()["number"], 2)
	s.eq("total", s.c.current_question()["total"], 3)
	return s.finish()


## In part: that the pack loads belongs to another order.
func test_case_63_five_starting_entries() -> String:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"][1]["count"] = 4
	var s := Data.new_one(data)
	s.fill("skill", "experiment")
	var result := s.begin()
	s.eq("relationships", result["wizard"]["relationships"].size(), 1)
	s.eq("projects", result["wizard"]["projects"].size(), 4)
	s.eq("lines", result["history"].size(), 5)
	return s.finish()


func test_case_65_no_tradition() -> String:
	var data := Data.ritual()
	data["steps"].erase(Data.step(data, "tradition"))
	var s := Data.new_one(data)
	s.eq("questions", s.c.questions().size(), 15)
	s.fill()
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("traditions", wizard["traditions"], [])
	s.eq("skills", wizard["skills"].size(), 3)
	return s.finish()


func test_case_66_skills_before_characters() -> String:
	var data := Data.ritual()
	var skills := Data.step(data, "skills")
	data["steps"].erase(skills)
	data["steps"].insert(2, skills)
	var s := Data.new_one(data)
	var ids: Array = s.c.questions().map(func(q: Dictionary) -> String: return q["id"])
	s.eq("ids", ids.slice(2, 8),
		["skill_1", "skill_2", "skill_3", "character_1", "character_2", "character_3"])
	return s.finish()


## The linked trait is last of its kind even if the pack asks for it earlier.
func test_tradition_before_skills() -> String:
	var data := Data.ritual()
	var tradition := Data.step(data, "tradition")
	data["steps"].erase(tradition)
	data["steps"].insert(2, tradition)
	var s := Data.new_one(data)
	s.fill("skill")
	var wizard: Dictionary = s.begin()["wizard"]
	s.eq("last skill", wizard["skills"][-1]["name"], "Name of linked")
	s.eq("linked_id", wizard["traditions"][0]["linked_id"], "skill_4")
	return s.finish()


func test_only_the_linked_kinds_of_the_pack() -> String:
	var data := Data.ritual()
	Data.step(data, "tradition")["linked_kinds"] = ["resource"]
	var draft := Data.at("linked").c.draft() as Dictionary
	var s := Data.made_again(draft, data)
	s.eq("kinds", s.c.current_question()["kinds"], ["resource"])
	s.refused({"kind": "skill", "name": "Hum"}, "bad_value", "kind")
	return s.finish()


# The reading a screen needs


func test_case_77_wizard_so_far() -> String:
	var s := Data.at("entry_1")
	var want := Data.WIZARD.duplicate(true)
	want["relationships"] = []
	want["projects"] = []
	s.eq("wizard so far", s.c.wizard(), want)
	return s.finish()


func test_case_78_open_question() -> String:
	var s := Data.at("character_3")
	s.eq("character_3", s.c.current_question(), {
		"id": "character_3", "kind": "character", "number": 3, "total": 3,
		"position": 5, "positions": 17, "text": Data.step(Data.RITUAL, "characters")["text"],
		"fixed": {"type": "magical"}, "is_heir": true, "kinds": [], "answer": {},
	})
	var problems := s.finish()
	s = Data.at("linked")
	s.eq("linked", s.c.current_question(), {
		"id": "linked", "kind": "linked", "number": 1, "total": 1,
		"position": 13, "positions": 17, "text": Data.step(Data.RITUAL, "tradition")["linked_text"],
		"fixed": {"type": "magical"}, "is_heir": false,
		"kinds": ["character", "skill", "resource"], "answer": {},
	})
	problems += s.finish()
	s = Data.at("entry_2")
	s.eq("entry_2", s.c.current_question(), {
		"id": "entry_2", "kind": "entry", "number": 2, "total": 4,
		"position": 15, "positions": 17, "text": Data.step(Data.RITUAL, "entries")["text"],
		"fixed": {}, "is_heir": false, "kinds": ["experiment", "encounter"], "answer": {},
	})
	s.go("entry_1")
	s.eq("fixed of entry_1", s.c.current_question()["fixed"], {"kind": "encounter"})
	s.eq("kinds of entry_1", s.c.current_question()["kinds"], [])
	return problems + s.finish()


func test_case_79_a_text_that_names_no_trait() -> String:
	var s := Data.at("entry_1")
	s.say({"text": "It rains.", "container_name": "Weather"})
	s.is_open("entry_2")
	return s.finish()


# Limits and the script itself


## Every limit differs from balance.gd and from the others.
func test_the_limits_passed_in_are_used() -> String:
	var limits := {
		"TRAIT_NAME_MIN_LENGTH": 2, "TRAIT_NAME_MAX_LENGTH": 90,
		"CONTAINER_NAME_MIN_LENGTH": 3, "CONTAINER_NAME_MAX_LENGTH": 70,
		"ENTRY_TEXT_MIN_LENGTH": 4, "ENTRY_TEXT_MAX_LENGTH": 600,
		"CONCEPT_MIN_LENGTH": 5, "CONCEPT_MAX_LENGTH": 1600,
		"MAX_ACTIVE_CONTAINERS": 6,
	}
	var uses := [
		["name", "name", "TRAIT_NAME"], ["concept", "text", "CONCEPT"],
		["character_1", "name", "TRAIT_NAME"], ["skill_1", "name", "TRAIT_NAME"],
		["resource_1", "name", "TRAIT_NAME"], ["tradition", "name", "TRAIT_NAME"],
		["linked", "name", "TRAIT_NAME"], ["entry_1", "text", "ENTRY_TEXT"],
		["entry_1", "container_name", "CONTAINER_NAME"],
	]
	var problems := ""
	for use: Array in uses:
		var s := Data.made_again(Data.full_draft(), Data.RITUAL, limits)
		var field: String = use[1]
		var word := "text" if field == "text" else "name"
		var shortest: int = limits[use[2] + "_MIN_LENGTH"]
		var longest: int = limits[use[2] + "_MAX_LENGTH"]
		var value: Dictionary = s.answer_of(use[0])
		for length: int in [shortest, longest]:
			s.go(use[0])
			value[field] = "a".repeat(length)
			s.say(value)
		s.go(use[0])
		value[field] = "a".repeat(shortest - 1)
		s.refused(value, "empty_" + word, field)
		value[field] = "a".repeat(longest + 1)
		s.refused(value, word + "_too_long", field)
		problems += s.finish()
	return problems


func test_the_script_stands_alone() -> String:
	var script: GDScript = CreationScript
	for word: String in ["Balance", "PackLoader", "RandomNumberGenerator", "randi", "randf", "res://"]:
		if script.source_code.contains(word):
			return "creation.gd holds the word " + word
	for step: Dictionary in Data.RITUAL["steps"]:
		for text: String in [step["text"], step.get("linked_text", "")]:
			if text != "" and script.source_code.contains(text.left(20)):
				return "creation.gd holds text from the pack: " + text.left(20)
	return "" if script.get_instance_base_type() == "RefCounted" else "it is not a RefCounted"
