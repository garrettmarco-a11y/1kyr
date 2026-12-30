extends RefCounted
## The words of the creation screen, compared with hub/specs/wizard-creation.md
## section 10. The questions and the errors are those Creation really gives.

const Words := preload("res://scripts/ui/creation_wording.gd")
const Data := preload("res://tests/test_creation_data.gd")
const CreationScript := preload("res://scripts/sim/creation.gd")
const PackLoaderScript := preload("res://scripts/sim/pack_loader.gd")
const SOURCE := "res://scripts/ui/creation_wording.gd"

const TRADITION_NAME := "Tidal Arithmetic"
const CANNOT := "Not accepted: That cannot be done now."
const ODD_NAMES := [
	"%s", "%d", "100%", "%%", "{0}", "{name}", "[b]Tides[/b]", "\"Tides\" 'M'", "\U01F600 Tides",
	"%s {0} [b] %d \"\U01F468\u200D\U01F469\u200D\U01F467\"",
]
## Different from each other and from those the game is shipped with.
const OTHER_LIMITS := {
	"TRAIT_NAME_MIN_LENGTH": 1,
	"TRAIT_NAME_MAX_LENGTH": 11,
	"CONTAINER_NAME_MIN_LENGTH": 1,
	"CONTAINER_NAME_MAX_LENGTH": 22,
	"ENTRY_TEXT_MIN_LENGTH": 1,
	"ENTRY_TEXT_MAX_LENGTH": 33,
	"CONCEPT_MIN_LENGTH": 1,
	"CONCEPT_MAX_LENGTH": 44,
}

## Id, heading, button before a kind is chosen, label.
const RITUAL_ROWS := [
	["name", "What is your wizard's name?", "Keep this name", "Name"],
	["concept", "Who is your wizard?", "Keep this concept", "Concept"],
	["character_1", "Character 1 of 3", "Keep this Character", "Character 1"],
	["character_2", "Character 2 of 3", "Keep this Character", "Character 2"],
	["character_3", "Character 3 of 3: your Heir", "Keep this Character", "Character 3"],
	["skill_1", "Skill 1 of 3", "Keep this Skill", "Skill 1"],
	["skill_2", "Skill 2 of 3", "Keep this Skill", "Skill 2"],
	["skill_3", "Skill 3 of 3", "Keep this Skill", "Skill 3"],
	["resource_1", "Resource 1 of 3", "Keep this Resource", "Resource 1"],
	["resource_2", "Resource 2 of 3", "Keep this Resource", "Resource 2"],
	["resource_3", "Resource 3 of 3", "Keep this Resource", "Resource 3"],
	["tradition", "Name your Tradition", "Keep this Tradition", "Tradition"],
	["linked", "What comes with Tidal Arithmetic?", "Keep this", "Linked trait"],
	["entry_1", "Starting entry 1 of 4", "Keep this entry", "Starting entry 1"],
	["entry_2", "Starting entry 2 of 4", "Keep this entry", "Starting entry 2"],
	["entry_3", "Starting entry 3 of 4", "Keep this entry", "Starting entry 3"],
	["entry_4", "Starting entry 4 of 4", "Keep this entry", "Starting entry 4"],
]


# --- Numbers, headings, buttons and labels: 10.1, 10.2 and 10.5 ---


## With the creation data in the game's own pack.
func test_every_question_of_the_ritual_pack() -> String:
	var loaded: Dictionary = PackLoaderScript.new().load_pack("res://assets/packs/ritual")
	if not loaded["errors"].is_empty():
		return "the pack did not load: %s" % [loaded["errors"]]
	return _whole_creation(loaded["pack"]["creation"], RITUAL_ROWS)


func test_a_pack_with_four_skills() -> String:
	var data := Data.ritual()
	Data.step(data, "skills")["ask"] = [{"count": 4}]
	var rows := RITUAL_ROWS.duplicate(true)
	rows.insert(8, ["skill_4", "", "Keep this Skill", "Skill 4"])
	for i in 4:
		rows[5 + i][1] = "Skill %d of 4" % (i + 1)
	return _whole_creation(data, rows)


func test_a_heir_who_is_not_the_last_character() -> String:
	var data := Data.ritual()
	Data.step(data, "characters")["ask"] = [
		{"count": 1, "type": "magical", "is_heir": true}, {"count": 1},
	]
	var s := Data.new_one(data)
	s.say({"name": "Ines"})
	s.say({"text": "A concept"})
	s.eq("first", Words.heading(s.c.current_question()), "Character 1 of 2: your Heir")
	s.say({"name": "Pim", "disposition": "neutral"})
	s.eq("second", Words.heading(s.c.current_question()), "Character 2 of 2")
	return s.finish()


func test_button_of_the_linked_trait() -> String:
	var s := Data.at("linked")
	var question: Dictionary = s.c.current_question()
	for row: Array in [["", "Keep this"], ["character", "Keep this Character"],
			["skill", "Keep this Skill"], ["resource", "Keep this Resource"]]:
		s.eq("kind '%s'" % row[0], Words.send_button(question, row[0]), row[1])
	return s.finish()


func test_a_chosen_kind_does_not_change_the_button_of_an_entry() -> String:
	var s := Data.at("entry_2")
	for chosen: String in ["", "experiment", "encounter"]:
		s.eq(chosen, Words.send_button(s.c.current_question(), chosen), "Keep this entry")
	return s.finish()


func test_labels_of_a_list_of_ids() -> String:
	var s := Data.new_one()
	var questions: Array = s.c.questions()
	s.eq("some", Words.labels(["skill_3", "tradition", "linked"], questions),
			["Skill 3", "Tradition", "Linked trait"] as Array[String])
	s.eq("none", Words.labels([], questions), [] as Array[String])
	return s.finish()


func test_odd_tradition_names() -> String:
	var s := Data.at("linked")
	for odd: String in ODD_NAMES:
		s.eq("heading", Words.heading(s.c.current_question(), odd), "What comes with " + odd + "?")
	return s.finish()


# --- The fixed texts of 10.1 to 10.4 ---


func test_fixed_texts() -> String:
	return _all([
		[Words.BACK, "Back"],
		[Words.BACK_NOTE, "Going back drops what you have typed here and not kept."],
		[Words.REREAD, "Your starting entries were not changed. Read them again in case they mention what you changed."],
		[Words.ANSWERS_HEADING, "Your answers so far"],
		[Words.NAME, "Name"],
		[Words.TYPE, "Type"],
		[Words.DISPOSITION, "Disposition"],
		[Words.KIND, "Kind"],
		[Words.STATIONARY, "Stationary: it cannot be moved"],
		[Words.TRADITION_NOTE, "A Tradition is always Magical."],
		[Words.LINKED_NOTE, "It is new and Magical, and comes on top of what you have made."],
		[Words.NOT_HEIR_NOTE, "They are not your Heir."],
		[Words.TRAITS_HEADING, "Your traits so far"],
		[Words.REMINDER, "Use at least one of these traits in your sentence. The game does not check."],
		[Words.ONE_SENTENCE, "One sentence is enough."],
		[Words.BEGIN_NOTE, "You can still change any answer. Once you begin, they stand."],
	])


func test_words_of_the_choices() -> String:
	var s := Data.at("linked")
	s.eq("types", _worded(CreationScript.TYPES, Words.TYPES), ["Mundane", "Magical"])
	s.eq("dispositions", _worded(CreationScript.DISPOSITIONS, Words.DISPOSITIONS),
			["Friendly", "Neutral", "Hostile"])
	s.eq("linked kinds", _worded(s.c.current_question()["kinds"], Words.KINDS),
			["A Character", "A Skill", "A Resource"])
	s.eq("entry kinds", _worded(Data.at("entry_2").c.current_question()["kinds"], Words.KINDS), [
		"An Experiment: magical work, kept in a Project",
		"An Encounter: mundane life, kept in a Relationship",
	])
	s.eq("the fixed type", Words.TYPES[Data.at("character_1").c.current_question()["fixed"]["type"]],
			"Mundane")
	s.eq("the fixed kind", Words.KINDS[Data.at("entry_1").c.current_question()["fixed"]["kind"]],
			"An Encounter: mundane life, kept in a Relationship")
	return s.finish()


# --- The headings in a starting entry: 10.3 ---


func test_entry_with_a_free_kind() -> String:
	var s := Data.at("entry_2")
	return _entry_headings(s, [
		["", "Write one sentence", "Name the new Project or Relationship for it"],
		["experiment", "Write one sentence: an Experiment", "Name the new Project for it"],
		["encounter", "Write one sentence: an Encounter", "Name the new Relationship for it"],
	])


func test_entry_with_a_fixed_encounter() -> String:
	return _entry_headings(Data.at("entry_1"), [
		["", "Write one sentence: an Encounter", "Name the new Relationship for it"],
	])


func test_entry_with_a_fixed_experiment() -> String:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"] = [{"count": 1, "entry_kind": "experiment"}, {"count": 3}]
	var draft := Data.full_draft()
	draft["open"] = "entry_1"
	for id: String in ["entry_1", "entry_2", "entry_3", "entry_4"]:
		draft["answers"].erase(id)
	return _entry_headings(Data.made_again(draft, data), [
		["", "Write one sentence: an Experiment", "Name the new Project for it"],
	])


# --- Refused answers: 10.5. Creation is made to give each error ---


func test_refused_names() -> String:
	var s := Data.at("name")
	_refused(s, {"name": " "}, "empty_name", "Not accepted: Give your wizard a name first.")
	_refused(s, {"name": "x".repeat(81)}, "name_too_long",
			"Not accepted: That name is too long. The limit is 80 characters.")
	for id: String in ["character_1", "skill_1", "resource_1", "tradition"]:
		var at := Data.at(id)
		_refused(at, {}, "empty_name", "Not accepted: Give it a name first.")
		_refused(at, {"name": "x".repeat(81)}, "name_too_long",
				"Not accepted: That name is too long. The limit is 80 characters.")
		s.problems.append_array(at.problems)
	var linked := Data.at("linked")
	_refused(linked, {"kind": "skill"}, "empty_name", "Not accepted: Give it a name first.")
	var entry := Data.at("entry_1")
	_refused(entry, {"text": "One."}, "empty_name",
			"Not accepted: Name the Project or Relationship first.")
	_refused(entry, {"text": "One.", "container_name": "x".repeat(81)}, "name_too_long",
			"Not accepted: That name is too long. The limit is 80 characters.")
	s.problems.append_array(linked.problems + entry.problems)
	return s.finish()


func test_refused_texts() -> String:
	var s := Data.at("concept")
	_refused(s, {"text": ""}, "empty_text", "Not accepted: Write something first.")
	_refused(s, {"text": "x".repeat(1501)}, "text_too_long",
			"Not accepted: That is too long. The limit is 1500 characters.")
	var entry := Data.at("entry_1")
	_refused(entry, {}, "empty_text", "Not accepted: Write something first.")
	_refused(entry, {"text": "x".repeat(501)}, "text_too_long",
			"Not accepted: That is too long. The limit is 500 characters.")
	s.problems.append_array(entry.problems)
	return s.finish()


func test_refused_choices() -> String:
	var skill := Data.at("skill_1")
	_refused(skill, {"name": "Call Fog"}, "bad_value", "Not accepted: Choose Mundane or Magical.")
	var character := Data.at("character_1")
	_refused(character, {"name": "Pim"}, "bad_value",
			"Not accepted: Choose friendly, neutral or hostile.")
	var linked := Data.at("linked")
	_refused(linked, {"name": "The Clerk"}, "bad_value",
			"Not accepted: Choose what kind of trait it is.")
	_refused(linked, {"kind": "character", "name": "The Clerk"}, "bad_value",
			"Not accepted: Choose friendly, neutral or hostile.")
	var entry := Data.at("entry_2")
	_refused(entry, {"text": "One.", "container_name": "Two"}, "bad_value",
			"Not accepted: Choose an Experiment or an Encounter.")
	skill.problems.append_array(character.problems + linked.problems + entry.problems)
	return skill.finish()


## The limits this creation was made with, each in its own place.
func test_other_limits() -> String:
	var problems: Array[String] = []
	for row: Array in [
		["name", {"name": "x".repeat(12)}, "That name is too long. The limit is 11 characters."],
		["skill_1", {"name": "x".repeat(12)}, "That name is too long. The limit is 11 characters."],
		["concept", {"text": "x".repeat(45)}, "That is too long. The limit is 44 characters."],
		["entry_1", {"text": "x".repeat(34)}, "That is too long. The limit is 33 characters."],
		["entry_1", {"text": "One.", "container_name": "x".repeat(23)},
			"That name is too long. The limit is 22 characters."],
	]:
		var s := Data.new_one(Data.RITUAL, OTHER_LIMITS)
		while s.c.current_question()["id"] != row[0]:
			_answer_shortly(s)
		var result: Dictionary = s.c.answer(row[1])
		s.eq(row[0], _line(s, result, OTHER_LIMITS), "Not accepted: " + row[2])
		problems.append_array(s.problems)
	return "; ".join(problems)


func test_begin_too_early() -> String:
	var s := Data.at("skill_3")
	var result: Dictionary = s.c.begin()
	s.eq("error", result["error"], "incomplete")
	s.eq("line", _line(s, result), "Not accepted: You cannot begin yet. Still missing: Skill 3, Resource 1, Resource 2, Resource 3, Tradition, Linked trait, Starting entry 1, Starting entry 2, Starting entry 3, Starting entry 4.")
	# The example in the spec. Creation never leaves such a gap.
	result = {"error": "incomplete", "field": "", "missing": ["skill_3", "tradition", "linked"]}
	s.eq("the example", _line(s, result),
			"Not accepted: You cannot begin yet. Still missing: Skill 3, Tradition, Linked trait.")
	return s.finish()


func test_begin_without_a_relationship() -> String:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"] = [{"count": 2}]
	var s := Data.new_one(data)
	s.fill("skill", "experiment")
	var result: Dictionary = s.c.begin()
	s.eq("error", result["error"], "no_relationship")
	s.eq("line", _line(s, result), "Not accepted: You cannot begin without a Relationship. Make at least one starting entry an Encounter.")
	return s.finish()


func test_any_other_error() -> String:
	var s := Data.at("resource_1")
	_refused(s, "text", "bad_value", CANNOT)
	_refused(s, {"name": 5}, "bad_value", CANNOT)
	_refused(s, {"name": "A Key", "type": "mundane", "stationary": "yes"}, "bad_value", CANNOT)
	for row: Array in [[5, "bad_value"], ["skill_9", "unknown_id"], ["entry_4", "not_legal"]]:
		var result: Dictionary = s.c.open_question(row[0])
		s.eq("error", result["error"], row[1])
		s.eq("line of " + row[1], _line(s, result), CANNOT)
	var bad_draft: Dictionary = CreationScript.from_draft(Data.RITUAL, Data.LIMITS, {})
	s.eq("error", bad_draft["error"], "bad_draft")
	s.eq("line of bad_draft", _line(s, bad_draft), CANNOT)
	s.eq("an unknown error", _line(s, {"error": "no_such_error", "field": "name"}), CANNOT)

	var full := Data.full()
	_refused(full, {"name": "Ines"}, "wrong_state", CANNOT)
	full.begin()
	_refused(full, {"name": "Ines"}, "wrong_state", CANNOT)
	var again: Dictionary = full.c.begin()
	full.eq("error", again["error"], "wrong_state")
	full.eq("begin twice", _line(full, again), CANNOT)
	s.problems.append_array(full.problems)
	return s.finish()


# --- The script ---


func test_nothing_passed_in_is_changed() -> String:
	var s := Data.at("linked")
	var question: Dictionary = s.c.current_question()
	var questions: Array = s.c.questions()
	var result: Dictionary = s.c.begin()
	var limits := Data.LIMITS.duplicate()
	var before := [question, questions, result, limits].duplicate(true)
	Words.question_number(question)
	Words.heading(question, TRADITION_NAME)
	Words.send_button(question, "skill")
	Words.refusal_line(result, question, questions, limits)
	return "" if [question, questions, result, limits] == before else "something was changed"


func test_the_script_only_makes_text() -> String:
	var source := FileAccess.get_file_as_string(SOURCE)
	if source == "":
		return "the script could not be read"
	for word: String in ["Balance", "balance.gd", "user://", "FileAccess", "DirAccess", "load(",
			".new(", "extends Node", "extends Control"]:
		if source.contains(word):
			return "the script contains \"%s\"" % word
	return ""


# --- Helpers ---


## Goes through a creation from the first question to the look over. rows are as in
## RITUAL_ROWS.
func _whole_creation(data: Dictionary, rows: Array) -> String:
	var s := Data.new_one(data)
	var all: Array = s.c.questions()
	s.eq("number of questions", all.size(), rows.size())
	for i in rows.size():
		var row: Array = rows[i]
		var question: Dictionary = s.c.current_question()
		s.eq("id", question["id"], row[0])
		s.eq("number at " + row[0], Words.question_number(question),
				"Question %d of %d" % [i + 1, rows.size()])
		s.eq("heading at " + row[0], Words.heading(question, TRADITION_NAME), row[1])
		s.eq("button at " + row[0], Words.send_button(question), row[2])
		s.eq("label of " + row[0], Words.label(question["kind"], question["number"]), row[3])
		s.eq("label by id of " + row[0], Words.labels([row[0]], all), [row[3]] as Array[String])
		_answer_shortly(s)
	var review: Dictionary = s.c.current_question()
	s.eq("id", review["id"], "review")
	s.eq("number at the look over", Words.question_number(review), "")
	s.eq("heading at the look over", Words.heading(review), "Your wizard")
	s.eq("button at the look over", Words.send_button(review), "Begin")
	return s.finish()


## Answers the open question with something valid and short.
func _answer_shortly(s: Data.Session) -> void:
	var question: Dictionary = s.c.current_question()
	var value := {"name": "A", "text": "B", "container_name": "C", "type": "mundane",
			"disposition": "neutral"}
	match question["kind"]:
		"linked":
			value["kind"] = "skill"
		"entry":
			value["kind"] = "encounter"
	value.merge(question["fixed"], true)
	s.say(value)


## rows are [chosen kind, heading of the text, heading of the name].
func _entry_headings(s: Data.Session, rows: Array) -> String:
	var question: Dictionary = s.c.current_question()
	for row: Array in rows:
		s.eq("text, '%s'" % row[0], Words.writing_heading(question, row[0]), row[1])
		s.eq("name, '%s'" % row[0], Words.name_heading(question, row[0]), row[2])
	return s.finish()


## Gives an answer that Creation must refuse with this error, and compares the line.
func _refused(s: Data.Session, value: Variant, error: String, expected: String) -> void:
	var result: Dictionary = s.c.answer(value)
	s.eq("error of %s" % str(value).left(60), result["error"], error)
	s.eq("line of %s" % str(value).left(60), _line(s, result), expected)


func _line(s: Data.Session, result: Dictionary, limits: Dictionary = Data.LIMITS) -> String:
	return Words.refusal_line(result, s.c.current_question(), s.c.questions(), limits)


func _worded(values: Array, words: Dictionary) -> Array:
	return values.map(func(value: String) -> String: return words[value])


## pairs are [found, expected].
func _all(pairs: Array) -> String:
	var problems: Array[String] = []
	for pair: Array in pairs:
		if pair[0] != pair[1]:
			problems.append("expected \"%s\", got \"%s\"" % [pair[1], pair[0]])
	return "; ".join(problems)
