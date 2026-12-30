extends RefCounted
## Cases 10 to 22 and 44 to 55 of section 13 of hub/specs/wizard-creation.md:
## refused answers, text at the limits and text kept as typed. The number in a
## test's name is the case number.

const Data := preload("res://tests/test_creation_data.gd")

const FACE := "\U01F600"
const FAMILY := "\U01F468\u200D\U01F469\u200D\U01F467"
const E_AND_ACCENT := "e\u0301"


## An answer to the question that would be accepted, with one field changed.
func _valid(id: String, field: String, value: Variant) -> Dictionary:
	var given: Dictionary = Data.DRAFT_ROW_22["answers"][id].duplicate()
	given[field] = value
	return given


# Refused answers


func test_case_10_disposition() -> String:
	var s := Data.at("character_1")
	s.refused({"name": "Tomas"}, "bad_value", "disposition")
	s.refused({"name": "Tomas", "disposition": "angry"}, "bad_value", "disposition")
	return s.finish()


func test_case_11_not_the_fixed_type() -> String:
	var s := Data.at("character_1")
	s.refused({"name": "Tomas", "type": "magical", "disposition": "friendly"}, "bad_value", "type")
	return s.finish()


func test_case_12_fixed_type_left_out() -> String:
	var s := Data.at("character_1")
	s.say({"name": "Tomas", "disposition": "friendly"})
	s.eq("draft", s.answer_of("character_1"),
		{"name": "Tomas", "type": "mundane", "disposition": "friendly"})
	return s.finish()


func test_case_13_is_heir_is_ignored() -> String:
	var s := Data.at("character_1")
	s.say({"name": "Tomas", "disposition": "friendly", "is_heir": true})
	s.eq("draft", s.answer_of("character_1"),
		{"name": "Tomas", "type": "mundane", "disposition": "friendly"})
	s.fill("character")
	var characters: Array = s.begin()["wizard"]["characters"]
	s.eq("is_heir", characters.map(func(c: Dictionary) -> bool: return c["is_heir"]),
		[false, false, true, false])
	return s.finish()


func test_case_14_type_of_a_skill() -> String:
	var s := Data.at("skill_1")
	s.refused({"name": "Hum"}, "bad_value", "type")
	s.refused({"name": "Hum", "type": "Magical"}, "bad_value", "type")
	s.refused({"name": "Hum", "type": null}, "bad_value", "type")
	return s.finish()


func test_case_15_stationary() -> String:
	var s := Data.at("resource_1")
	s.refused({"name": "Boat", "type": "mundane", "stationary": "yes"}, "bad_value", "stationary")
	s.refused({"name": "Boat", "type": "mundane", "stationary": null}, "bad_value", "stationary")
	s.refused({"name": "Boat", "type": "mundane", "stationary": 1}, "bad_value", "stationary")
	s.say({"name": "Boat", "type": "mundane"})
	s.eq("draft", s.answer_of("resource_1"), {"name": "Boat", "type": "mundane", "stationary": false})
	return s.finish()


func test_case_16_name_before_type() -> String:
	var s := Data.at("skill_1")
	s.refused({"name": ""}, "empty_name", "name")
	return s.finish()


func test_case_17_wrong_sort_of_value() -> String:
	var s := Data.at("skill_1")
	s.refused("Hum", "bad_value", "")
	s.refused(null, "bad_value", "")
	s.refused({"name": 5, "type": "mundane"}, "bad_value", "name")
	s.refused({}, "empty_name", "name")
	return s.finish()


func test_case_18_linked_kind_and_type() -> String:
	var s := Data.at("linked")
	s.refused({"name": "Hum"}, "bad_value", "kind")
	s.refused({"kind": "tradition", "name": "Hum"}, "bad_value", "kind")
	s.refused({"kind": "skill", "name": "Hum", "type": "mundane"}, "bad_value", "type")
	return s.finish()


func test_case_19_linked_disposition() -> String:
	var s := Data.at("linked")
	s.refused({"kind": "character", "name": "Clerk"}, "bad_value", "disposition")
	s.say({"kind": "skill", "name": "Hum", "disposition": "hostile", "stationary": "ignored"})
	s.eq("draft", s.answer_of("linked"), {"kind": "skill", "name": "Hum", "type": "magical"})
	return s.finish()


func test_case_20_not_the_fixed_kind() -> String:
	var s := Data.at("entry_1")
	s.refused({"kind": "experiment", "text": "Text", "container_name": "Box"}, "bad_value", "kind")
	return s.finish()


func test_case_21_parts_of_an_entry() -> String:
	var s := Data.at("entry_2")
	s.refused({"text": "Text", "container_name": "Box"}, "bad_value", "kind")
	s.refused({"kind": "experiment", "container_name": "Box"}, "empty_text", "text")
	s.refused({"kind": "experiment", "text": "Text"}, "empty_name", "container_name")
	return s.finish()


func test_case_22_the_review_asks_nothing() -> String:
	var s := Data.full()
	s.refused({"name": "Ina"}, "wrong_state", "")
	s.refused("Ina", "wrong_state", "")
	return s.finish()


## Section 4.3: with several things wrong, the first row that applies decides.
func test_order_of_the_checks() -> String:
	var s := Data.at("resource_1")
	s.refused({"name": "", "stationary": "yes"}, "bad_value", "stationary")
	s.refused({"name": 5, "type": 5, "stationary": 5}, "bad_value", "name")
	s.refused({"name": "a".repeat(81), "type": "odd"}, "name_too_long", "name")
	var problems := s.finish()

	s = Data.at("character_1")
	s.refused({"name": "", "type": "magical", "disposition": null}, "bad_value", "disposition")
	s.refused({"name": "Tomas", "type": "magical", "disposition": "angry"}, "bad_value", "type")
	problems += s.finish()

	# The kind of a linked trait comes before everything else.
	s = Data.at("linked")
	s.refused({"name": 5}, "bad_value", "kind")
	s.refused({"kind": 5, "name": 5}, "bad_value", "kind")
	s.refused({"kind": "resource", "name": "", "type": "mundane", "stationary": 0}, "bad_value", "stationary")
	s.refused({"kind": "character", "name": "", "type": "mundane"}, "empty_name", "name")
	s.refused({"kind": "character", "name": "Clerk", "type": "mundane"}, "bad_value", "type")
	problems += s.finish()

	# For an entry a missing kind is found only after the sorts of all values.
	s = Data.at("entry_2")
	s.refused({"text": 5}, "bad_value", "text")
	s.refused({"kind": "odd", "container_name": null}, "bad_value", "container_name")
	s.refused({"kind": "odd", "text": "", "container_name": ""}, "bad_value", "kind")
	s.refused({"kind": "encounter", "text": "", "container_name": ""}, "empty_text", "text")
	return problems + s.finish()


# Text at the limits


## Tries one text on a creation just brought to that question.
func _try(id: String, field: String, text: String, error: String, base: Dictionary = {}) -> String:
	var s := Data.at(id)
	var value := _valid(id, field, text)
	if not base.is_empty():
		value = base.merged({field: text})
	if error == "":
		s.say(value)
		if s.finish() == "":
			s.eq("kept text", s.answer_of(id)[field], text.strip_edges())
	else:
		s.refused(value, error, field)
	return "" if s.finish() == "" else "%s, %d characters: %s" % [id, text.length(), s.finish()]


func _try_lengths(id: String, field: String, longest: int, base: Dictionary = {}) -> String:
	var too_long := "text_too_long" if field == "text" else "name_too_long"
	var empty := "empty_text" if field == "text" else "empty_name"
	var problems := ""
	for length: int in [1, longest - 1, longest]:
		problems += _try(id, field, "a".repeat(length), "", base)
	problems += _try(id, field, "a".repeat(longest + 1), too_long, base)
	# 47
	for blank: String in ["", "   ", "\t\n\n"]:
		problems += _try(id, field, blank, empty, base)
	return problems


func test_case_44_and_47_names() -> String:
	var problems := ""
	for id: String in ["name", "character_1", "skill_1", "resource_1", "tradition"]:
		problems += _try_lengths(id, "name", 80)
	for kind: String in ["character", "skill", "resource"]:
		problems += _try_lengths("linked", "name", 80, {"kind": kind, "disposition": "neutral"})
	for id: String in ["entry_1", "entry_2"]:
		problems += _try_lengths(id, "container_name", 80)
	return problems


func test_case_45_and_47_concept() -> String:
	return _try_lengths("concept", "text", 1500)


func test_case_46_and_47_entry_text() -> String:
	return _try_lengths("entry_1", "text", 500) + _try_lengths("entry_2", "text", 500)


func test_case_48_and_49_trimmed_before_measured() -> String:
	var s := Data.new_one()
	s.say({"name": "  " + "a".repeat(80) + "  "})
	s.eq("name", s.answer_of("name"), {"name": "a".repeat(80)})
	# 49
	s.say({"text": "\n\n" + "a".repeat(1500) + "\n"})
	s.eq("concept", s.answer_of("concept"), {"text": "a".repeat(1500)})
	return s.finish()


func test_case_50_to_52_code_points() -> String:
	var s := Data.new_one()
	s.eq("length of a family", FAMILY.length(), 5)
	s.eq("length of e and its accent", E_AND_ACCENT.length(), 2)
	var problems := s.finish()
	for pair: Array in [[FACE, 80], [FAMILY, 16], [E_AND_ACCENT, 40]]:
		problems += _try("name", "name", pair[0].repeat(pair[1]), "")
		problems += _try("name", "name", pair[0].repeat(pair[1] + 1), "name_too_long")
	return problems


func test_case_53_no_break_space() -> String:
	var s := Data.new_one()
	s.say({"name": "\u00A0"})
	s.eq("name", s.answer_of("name"), {"name": "\u00A0"})
	return s.finish()


# Text kept as typed


## The game's record belongs to another order.
func test_case_54_every_text_is_kept() -> String:
	var typed := "\"Quote\" 'single' \u201Ccurly\u201D \\n [b]  \u00E9 e\u0301 \u00DF \u65E5\u672C " + FACE
	var s := Data.new_one()
	var wanted := 0
	while s.c.current_question()["kind"] != "review" and s.problems.is_empty():
		var id: String = s.c.current_question()["id"]
		var value: Dictionary = Data.DRAFT_ROW_22["answers"][id].duplicate()
		for field: String in ["name", "text", "container_name"]:
			if value.has(field):
				value[field] = typed
				wanted += 1
		s.say(value)
		s.eq("draft of " + id, s.answer_of(id), value)
	s.eq("texts typed", wanted, 21)
	var result := s.begin()
	var wizard: Dictionary = result["wizard"]
	s.eq("name", wizard["name"], typed)
	s.eq("concept", wizard["concept"], typed)
	for list: String in ["characters", "skills", "resources", "traditions", "relationships", "projects"]:
		for item: Dictionary in wizard[list]:
			s.eq("name of " + item["id"], item["name"], typed)
			for entry: Dictionary in item.get("entries", []):
				s.eq("text of " + entry["id"], entry["text"], typed)
	s.eq("lines", result["history"].size(), 4)
	for line: Dictionary in result["history"]:
		s.eq("line of " + line["id"], line["text"], typed)
	return s.finish()


func test_case_55_line_breaks() -> String:
	var typed := "One line\nthe next\n\nafter an empty line\r\nand a carriage return"
	return _try("concept", "text", typed, "") + _try("entry_1", "text", typed, "")
