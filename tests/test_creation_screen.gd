extends RefCounted
## The creation screen by itself in the tree, worked with its real controls. Case
## numbers are those of hub/specs/play-screen.md, section 13.2, with the draft of the
## Creation read in place of the saved file. The other files named
## test_creation_screen_... and test_play_screen_creation_... use the class Show below.

const Errors := preload("res://tests/test_game.gd").ScriptErrors
const Data := preload("res://tests/test_creation_data.gd")
const PackLoaderScript := preload("res://scripts/sim/pack_loader.gd")
const SOURCES := ["res://scripts/ui/creation_screen.gd", "res://scripts/ui/creation_form.gd"]

const NO_TYPE := "Not accepted: Choose Mundane or Magical."
const NO_DISPOSITION := "Not accepted: Choose friendly, neutral or hostile."
const NO_NAME := "Not accepted: Give it a name first."
const EXPERIMENT := "An Experiment: magical work, kept in a Project"
const ENCOUNTER := "An Encounter: mundane life, kept in a Relationship"
const BEGIN_NOTE := "You can still change any answer. Once you begin, they stand."

## Text that would show if anything read it as markup, a key or a format.
const ODD := "[b]Hum[/b] \"Tides\" 'M' é e\u0301 %s {0} \U01F600 \U01F468\u200D\U01F469\u200D\U01F467"

## Heading, SendButton, the named parts of the form and its fixed texts, in order.
const RITUAL_ROWS := {
	"name": ["What is your wizard's name?", "Keep this name", ["NameBox"], ["Name"]],
	"concept": ["Who is your wizard?", "Keep this concept",
		["Guidance", "WritingBox", "CharacterCount"], ["0 of 1500 characters"]],
	"character_1": ["Character 1 of 3", "Keep this Character",
		["Guidance", "NameBox", "FixedType", "DispositionChoice"],
		["Name", "Type", "Mundane", "Disposition", "Friendly", "Neutral", "Hostile"]],
	"character_2": ["Character 2 of 3", "Keep this Character",
		["Guidance", "NameBox", "FixedType", "DispositionChoice"],
		["Name", "Type", "Mundane", "Disposition", "Friendly", "Neutral", "Hostile"]],
	"character_3": ["Character 3 of 3: your Heir", "Keep this Character",
		["Guidance", "NameBox", "FixedType", "DispositionChoice"],
		["Name", "Type", "Magical", "Disposition", "Friendly", "Neutral", "Hostile"]],
	"skill_1": ["Skill 1 of 3", "Keep this Skill",
		["Guidance", "NameBox", "TypeChoice"], ["Name", "Type", "Mundane", "Magical"]],
	"skill_2": ["Skill 2 of 3", "Keep this Skill",
		["Guidance", "NameBox", "TypeChoice"], ["Name", "Type", "Mundane", "Magical"]],
	"skill_3": ["Skill 3 of 3", "Keep this Skill",
		["Guidance", "NameBox", "TypeChoice"], ["Name", "Type", "Mundane", "Magical"]],
	"resource_1": ["Resource 1 of 3", "Keep this Resource",
		["Guidance", "NameBox", "TypeChoice", "StationaryBox"],
		["Name", "Type", "Mundane", "Magical", "Stationary: it cannot be moved"]],
	"resource_2": ["Resource 2 of 3", "Keep this Resource",
		["Guidance", "NameBox", "TypeChoice", "StationaryBox"],
		["Name", "Type", "Mundane", "Magical", "Stationary: it cannot be moved"]],
	"resource_3": ["Resource 3 of 3", "Keep this Resource",
		["Guidance", "NameBox", "TypeChoice", "StationaryBox"],
		["Name", "Type", "Mundane", "Magical", "Stationary: it cannot be moved"]],
	"tradition": ["Name your Tradition", "Keep this Tradition",
		["Guidance", "NameBox", "KindNote"], ["Name", "A Tradition is always Magical."]],
	"linked": ["What comes with Tidal Arithmetic?", "Keep this",
		["Guidance", "KindChoice", "KindNote"],
		["Kind", "A Character", "A Skill", "A Resource",
			"It is new and Magical, and comes on top of what you have made."]],
	"entry_1": ["Starting entry 1 of 4", "Keep this entry",
		["Guidance", "FixedKind", "WritingHeading", "WritingBox", "CharacterCount", "NameHeading", "NameBox"],
		["Kind", ENCOUNTER, "Write one sentence: an Encounter", "One sentence is enough.",
			"0 of 500 characters", "Name the new Relationship for it"]],
	"entry_2": ["Starting entry 2 of 4", "Keep this entry",
		["Guidance", "KindChoice", "WritingHeading", "WritingBox", "CharacterCount", "NameHeading", "NameBox"],
		["Kind", EXPERIMENT, ENCOUNTER, "Write one sentence", "One sentence is enough.",
			"0 of 500 characters", "Name the new Project or Relationship for it"]],
}
const PARTS := [
	"Guidance", "NameBox", "WritingBox", "CharacterCount", "TypeChoice", "FixedType",
	"DispositionChoice", "StationaryBox", "KindChoice", "FixedKind", "KindNote", "HeirNote",
	"WritingHeading", "NameHeading", "ReviewText",
]

var _script_errors := Errors.new()


## A creation screen in the tree, driven through its controls. finish() ends every
## test: it frees the screen and returns what went wrong. With a screen that is in the
## tree already, as in the main scene, that one is driven and stays as it is, and
## whoever made it frees it.
class Show:
	var c: Creation
	var screen: CreationScreen
	var problems: Array[String] = []
	## The results that came with the signals, and the texts of question_shown.
	var kept := []
	var begun := []
	var numbers := []
	## The ids that came with question_opened.
	var opened := []

	func _init(session: Data.Session, limits: Dictionary = Data.LIMITS,
			size: Vector2 = Vector2(1280, 720), reread_entries: bool = false,
			made: CreationScreen = null) -> void:
		problems = session.problems
		c = session.c
		screen = made
		if made == null:
			screen = CreationScreen.new(c, limits, reread_entries)
			screen.theme = Theme.new()
			screen.theme.default_font_size = 16
			screen.size = size
		screen.answer_accepted.connect(func(result: Dictionary) -> void: kept.append(result))
		screen.question_opened.connect(func(id: String) -> void: opened.append(id))
		screen.begun.connect(func(result: Dictionary) -> void: begun.append(result))
		screen.question_shown.connect(func(text: String) -> void: numbers.append(text))
		if made == null:
			root().add_child(screen)

	static func root() -> Window:
		return (Engine.get_main_loop() as SceneTree).root

	func frames() -> void:
		await screen.get_tree().process_frame
		await screen.get_tree().process_frame

	func finish() -> String:
		screen.free()
		return "\n    ".join(problems)

	# Looking.

	func eq(what: String, got: Variant, want: Variant) -> void:
		if want == null and got == null:
			return  # "no such node" has the type of an object
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, str(want).left(900), str(got).left(900)])

	func node(node_name: String) -> Control:
		return screen.find_child(node_name, true, false)

	func text(node_name: String) -> String:
		return node(node_name).text if node(node_name) != null else "there is no %s" % node_name

	func focus() -> Control:
		return root().gui_get_focus_owner()

	func open() -> String:
		return c.current_question()["id"]

	## Every text of a label or a button inside a node, from top to bottom.
	func lines(from: Node) -> Array:
		var found := []
		for child: Node in from.get_children():
			if child is Label or child is Button:
				found.append(child.text)
			found.append_array(lines(child))
		return found

	## The named parts of the form that are there, from top to bottom.
	func parts(from: Node = node("QuestionArea")) -> Array:
		var found := []
		for child: Node in from.get_children():
			if String(child.name) in PARTS:
				found.append(String(child.name))
			found.append_array(parts(child))
		return found

	## What is typed, chosen and ticked, with the metadata of the chosen buttons.
	func held() -> Dictionary:
		var found := {}
		for box: String in ["NameBox", "WritingBox"]:
			if node(box) != null:
				found[box] = node(box).text
		if node("StationaryBox") != null:
			found["StationaryBox"] = node("StationaryBox").button_pressed
		for choice: String in ["KindChoice", "TypeChoice", "DispositionChoice"]:
			if node(choice) != null:
				found[choice] = node(choice).get_children().filter(
						func(b: Button) -> bool: return b.button_pressed).map(
						func(b: Button) -> String: return b.get_meta("answer"))
		return found

	## The buttons of AnswerList, from top to bottom.
	func rows() -> Array:
		return node("AnswerList").find_children("*", "Button", true, false)

	## The button that opens a question, or null.
	func row(id: String) -> Button:
		for button: Button in rows():
			if button.get_meta("answer") == id:
				return button
		return null

	## Where Tab leads after the form, or at the look over all of it (18.8).
	func after_form() -> Array:
		var found := [node("SendButton"), node("BackButton"), node("QuestionArea"),
				node("TraitArea"), node("AnswerList")]
		if node("ReviewText") != null:
			found.push_front(found.pop_at(2))
		return found.filter(func(part: Control) -> bool: return part != null) + rows()

	# Acting.

	func key(code: Key, more: Dictionary = {}) -> void:
		key_down(code, more)
		key_up(code)

	func key_down(code: Key, more: Dictionary = {}) -> void:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		for field: String in more:
			event.set(field, more[field])
		root().push_input(event)

	func key_up(code: Key) -> void:
		var event := InputEventKey.new()
		event.keycode = code
		root().push_input(event)

	func hold(code: Key, more: Dictionary = {}) -> void:
		key_down(code, more)
		for i in 8:
			key_down(code, more.merged({"echo": true}))
		key_up(code)

	func press(button: Button) -> void:
		if button == null:
			problems.append("there is no such button at %s" % open())
			return
		button.grab_focus()
		key(KEY_ENTER)

	func send() -> void:
		press(node("SendButton"))

	func type(box_name: String, typed: String) -> void:
		if node(box_name) == null:
			problems.append("there is no %s at %s" % [box_name, open()])
			return
		node(box_name).grab_focus()
		for letter: String in typed:
			if letter == "\n":
				key(KEY_ENTER)
			else:
				key(KEY_NONE, {"unicode": letter.unicode_at(0)})

	func retype(box_name: String, typed: String) -> void:
		if node(box_name) != null:
			node(box_name).text = ""
		type(box_name, typed)

	func radio(choice: String, value: String) -> Button:
		if node(choice) != null:
			for button: Button in node(choice).get_children():
				if button.get_meta("answer") == value:
					return button
		return null

	func choose(choice: String, value: String) -> void:
		press(radio(choice, value))

	## Fills the form from an answer of the rules. What the form does not ask for,
	## because it is fixed, is passed over.
	func fill(value: Dictionary) -> void:
		for field: Array in [["kind", "KindChoice"], ["type", "TypeChoice"], ["disposition", "DispositionChoice"]]:
			if value.has(field[0]) and node(field[1]) != null:
				choose(field[1], value[field[0]])
		if value.has("text"):
			retype("WritingBox", value["text"])
		retype_name(value)
		if value.get("stationary", false) != (node("StationaryBox") != null and node("StationaryBox").button_pressed):
			press(node("StationaryBox"))

	func retype_name(value: Dictionary) -> void:
		if value.has("name") or value.has("container_name"):
			retype("NameBox", value.get("name", value.get("container_name")))

	## Sends, and expects a refusal that changes nothing but the line.
	func refused(line: String) -> void:
		var draft := c.draft()
		var before := held()
		var had := [kept.size(), begun.size(), numbers.size(), opened.size()]
		send()
		eq("the line", text("ErrorLine"), line)
		eq("the draft after \"%s\"" % line, c.draft(), draft)
		eq("the form after \"%s\"" % line, held(), before)
		eq("the focus after \"%s\"" % line, focus(), node("SendButton"))
		eq("signals after \"%s\"" % line, [kept.size(), begun.size(), numbers.size(), opened.size()], had)


static func real_pack() -> Dictionary:
	return PackLoaderScript.new().load_pack("res://assets/packs/ritual")["pack"]["creation"]


## What the form must hold for an accepted answer.
static func held_for(id: String, answer: Dictionary) -> Dictionary:
	var want := {}
	if answer.has("text"):
		want["WritingBox"] = answer["text"]
	if id != "concept":
		want["NameBox"] = answer.get("name", answer.get("container_name"))
	if answer.has("stationary"):
		want["StationaryBox"] = answer["stationary"]
	if answer.has("kind") and id != "entry_1":
		want["KindChoice"] = [answer["kind"]]
	if id.begins_with("skill") or id.begins_with("resource"):
		want["TypeChoice"] = [answer["type"]]
	if answer.has("disposition"):
		want["DispositionChoice"] = [answer["disposition"]]
	return want


# --- From the first question to "Begin" ---


## The question that was just opened for the first time, whole: case 56.
static func check_new_question(s: Show, id: String) -> void:
	s.eq("the open question", s.open(), id)
	var row: Array = RITUAL_ROWS["entry_2" if id in ["entry_3", "entry_4"] else id]
	var guidance: String = s.c.current_question()["text"]
	s.eq("number at " + id, s.screen.question_number(),
			"Question %d of 17" % (Data.IDS.find(id) + 1))
	s.eq("heading at " + id, s.text("QuestionHeading"),
			row[0].replace("entry 2", "entry " + id.right(1)))
	s.eq("button at " + id, s.text("SendButton"), row[1])
	s.eq("parts at " + id, s.parts(), row[2])
	s.eq("texts at " + id, s.lines(s.node("QuestionArea")),
			([] if id == "name" else [guidance]) + row[3])
	s.eq("no guidance at " + id, guidance == "", id == "name")
	var first: Control = s.node("NameBox")
	for other: String in ["WritingBox", "KindChoice"]:
		if s.node(other) != null:
			first = s.node(other)
	s.eq("focus at " + id, s.focus(),
			first.get_child(0) if first.name == &"KindChoice" else first)
	for value: Variant in s.held().values():
		s.eq("nothing is filled in at " + id, value in ["", [], false], true)
	s.eq("error line at " + id, s.text("ErrorLine"), "")
	s.eq("no note at " + id, s.node("BeginNote"), null)


## Without NewWizardButton and TopBar. QuestionNumber is the text for the caller.
func test_case_56_all_questions_of_the_real_pack() -> String:
	var data := real_pack()
	var s := Show.new(Data.new_one(data))
	var numbers := []
	for i in Data.IDS.size():
		var id: String = Data.IDS[i]
		check_new_question(s, id)
		numbers.append("Question %d of 17" % (i + 1))
		s.fill(Data.DRAFT_ROW_22["answers"][id] if id != "name" else {"name": "  Ines Marlow "})
		s.send()
	s.eq("numbers told", s.numbers, numbers + [""])
	s.eq("draft", s.c.draft(), Data.DRAFT_ROW_22)
	s.eq("answers told", s.kept.size(), 17)
	s.eq("begun before the button", s.begun, [])
	s.eq("button", s.text("SendButton"), "Begin")
	s.send()
	s.eq("begun", s.begun,
			[{"error": "", "wizard": Data.WIZARD, "history": Data.STARTING_LINES}])
	s.send()
	s.screen.show_open_question()
	s.eq("begun once", [s.begun.size(), s.kept.size(), s.screen.question_number()], [1, 17, ""])
	return s.finish()


func test_case_71_a_pack_with_four_skills() -> String:
	var data := real_pack()
	Data.step(data, "skills")["ask"] = [{"count": 4}]
	var s := Show.new(Data.new_one(data))
	for i in 5:
		s.fill(Data.DRAFT_ROW_22["answers"][Data.IDS[i]])
		s.send()
	s.eq("heading", s.text("QuestionHeading"), "Skill 1 of 4")
	s.eq("number", s.screen.question_number(), "Question 6 of 18")
	return s.finish()


func test_kinds_follow_the_pack() -> String:
	var data := Data.ritual()
	Data.step(data, "tradition")["linked_kinds"] = ["resource", "character"]
	var draft: Dictionary = Data.at("linked").c.draft()
	var s := Show.new(Data.made_again(draft, data))
	s.eq("kinds", s.lines(s.node("KindChoice")), ["A Resource", "A Character"])
	var out := s.finish()
	Data.step(data, "tradition")["linked_kinds"] = ["skill"]
	s = Show.new(Data.made_again(draft, data))
	s.eq("one kind is not chosen", s.held(), {"KindChoice": []})
	return out + s.finish()


# --- Refused answers ---


func test_case_59_the_name() -> String:
	var s := Show.new(Data.at("name"))
	s.refused("Not accepted: Give your wizard a name first.")
	s.type("NameBox", "W".repeat(81))
	s.refused("Not accepted: That name is too long. The limit is 80 characters.")
	s.eq("81 letters", s.text("NameBox"), "W".repeat(81))
	s.retype("NameBox", "W".repeat(80))
	s.send()
	s.eq("accepted", [s.open(), s.text("ErrorLine")], ["concept", ""])
	return s.finish()


func test_case_60_the_concept() -> String:
	var s := Show.new(Data.at("concept"))
	s.type("WritingBox", "   ")
	s.refused("Not accepted: Write something first.")
	s.node("WritingBox").text = "W".repeat(1500)
	s.type("WritingBox", "W")
	s.eq("count", s.text("CharacterCount"), "1501 of 1500 characters: 1 too many")
	s.refused("Not accepted: That is too long. The limit is 1500 characters.")
	s.node("WritingBox").grab_focus()
	s.key(KEY_BACKSPACE)
	s.eq("count", s.text("CharacterCount"), "1500 of 1500 characters")
	s.send()
	s.eq("accepted", s.c.draft()["answers"]["concept"]["text"].length(), 1500)
	return s.finish()


func test_case_61_traits() -> String:
	var s := Show.new(Data.at("character_1"))
	s.choose("DispositionChoice", "hostile")
	s.refused(NO_NAME)
	var out := s.finish()

	s = Show.new(Data.at("character_1"))
	s.refused(NO_NAME)
	s.type("NameBox", "Tomas")
	s.refused(NO_DISPOSITION)
	out += s.finish()

	s = Show.new(Data.at("skill_1"))
	s.refused(NO_NAME)
	s.type("NameBox", "Hum")
	s.refused(NO_TYPE)
	out += s.finish()

	s = Show.new(Data.at("resource_1"))
	s.press(s.node("StationaryBox"))
	s.refused(NO_NAME)
	s.type("NameBox", "A Key")
	s.refused(NO_TYPE)
	s.eq("still ticked", s.node("StationaryBox").button_pressed, true)
	out += s.finish()

	s = Show.new(Data.at("tradition"))
	s.refused(NO_NAME)
	return out + s.finish()


func test_case_62_the_linked_trait() -> String:
	var s := Show.new(Data.at("linked"))
	s.eq("button", s.text("SendButton"), "Keep this")
	s.refused("Not accepted: Choose what kind of trait it is.")

	s.choose("KindChoice", "character")
	s.eq("focus stays on the kind", s.focus(), s.radio("KindChoice", "character"))
	s.eq("button", s.text("SendButton"), "Keep this Character")
	s.eq("parts", s.parts(), ["Guidance", "KindChoice", "KindNote", "NameBox", "DispositionChoice", "HeirNote"])
	s.eq("note", s.text("HeirNote"), "They are not your Heir.")
	s.type("NameBox", "Hum")
	s.refused(NO_DISPOSITION)
	s.choose("DispositionChoice", "hostile")
	s.choose("KindChoice", "character")
	s.eq("the same kind again", s.held(),
			{"KindChoice": ["character"], "NameBox": "Hum", "DispositionChoice": ["hostile"]})

	s.choose("KindChoice", "skill")
	s.eq("button", s.text("SendButton"), "Keep this Skill")
	s.eq("a Skill", [s.parts(), s.text("NameBox")],
			[["Guidance", "KindChoice", "KindNote", "NameBox"], "Hum"])

	s.choose("KindChoice", "resource")
	s.eq("button", s.text("SendButton"), "Keep this Resource")
	s.eq("a Resource", s.held(),
			{"KindChoice": ["resource"], "NameBox": "Hum", "StationaryBox": false})
	s.press(s.node("StationaryBox"))

	s.choose("KindChoice", "skill")
	s.send()
	s.eq("draft", s.c.draft()["answers"]["linked"], {"kind": "skill", "name": "Hum", "type": "magical"})
	return s.finish()


func test_what_was_chosen_for_another_kind_does_not_come_back() -> String:
	var s := Show.new(Data.at("linked"))
	s.choose("KindChoice", "resource")
	s.press(s.node("StationaryBox"))
	s.choose("KindChoice", "character")
	s.choose("KindChoice", "resource")
	s.type("NameBox", "A Bell")
	s.send()
	s.eq("draft", s.c.draft()["answers"]["linked"],
			{"kind": "resource", "name": "A Bell", "type": "magical", "stationary": false})
	return s.finish()


func test_case_63_a_starting_entry() -> String:
	var s := Show.new(Data.at("entry_2"))
	s.refused("Not accepted: Choose an Experiment or an Encounter.")
	s.choose("KindChoice", "encounter")
	s.eq("headings", [s.text("WritingHeading"), s.text("NameHeading")],
			["Write one sentence: an Encounter", "Name the new Relationship for it"])
	s.eq("button", s.text("SendButton"), "Keep this entry")
	s.refused("Not accepted: Write something first.")
	s.type("WritingBox", "A lamp goes out.")
	s.refused("Not accepted: Name the Project or Relationship first.")
	s.node("WritingBox").text = "W".repeat(501)
	s.refused("Not accepted: That is too long. The limit is 500 characters.")
	s.retype("WritingBox", "A lamp goes out.")
	s.type("NameBox", "W".repeat(81))
	s.refused("Not accepted: That name is too long. The limit is 80 characters.")
	s.choose("KindChoice", "experiment")
	s.eq("headings", [s.text("WritingHeading"), s.text("NameHeading")],
			["Write one sentence: an Experiment", "Name the new Project for it"])
	s.eq("text and name stay", [s.text("WritingBox"), s.text("NameBox")],
			["A lamp goes out.", "W".repeat(81)])
	return s.finish()


func test_the_line_uses_the_limits_given() -> String:
	var limits := Data.LIMITS.merged({"TRAIT_NAME_MAX_LENGTH": 7, "CONCEPT_MAX_LENGTH": 9}, true)
	var s := Show.new(Data.new_one(Data.RITUAL, limits), limits)
	s.type("NameBox", "Ines Marlow")
	s.refused("Not accepted: That name is too long. The limit is 7 characters.")
	s.retype("NameBox", "Ines")
	s.send()
	s.eq("count", s.text("CharacterCount"), "0 of 9 characters")
	return s.finish()


## 18.7: the caller opened another question and did not say so. The form is made
## again from the open question.
func test_an_error_of_any_other_kind_makes_the_form_again() -> String:
	var s := Show.new(Data.full())
	s.c.open_question("skill_1")
	s.screen.show_open_question()
	s.type("NameBox", "x")
	s.c.open_question("review")
	s.send()
	s.eq("line", s.text("ErrorLine"), "Not accepted: That cannot be done now.")
	s.eq("shown", [s.text("QuestionHeading"), s.kept], ["Your wizard", []])
	return s.finish()


func test_the_error_goes_when_another_question_is_shown() -> String:
	var s := Show.new(Data.at("skill_2"))
	s.refused(NO_NAME)
	s.c.open_question("skill_1")
	s.screen.show_open_question()
	s.eq("line", s.text("ErrorLine"), "")
	s.eq("told", s.numbers, ["Question 7 of 17", "Question 6 of 17"])
	return s.finish()


# --- Accepted answers ---


func test_every_form_is_filled_from_its_answer() -> String:
	var s := Show.new(Data.at("name"))
	for id: String in Data.IDS:
		s.fill(Data.DRAFT_ROW_22["answers"][id])
		s.send()
	s.eq("draft", s.c.draft(), Data.DRAFT_ROW_22)
	for id: String in Data.IDS:
		var answer: Dictionary = Data.DRAFT_ROW_22["answers"][id]
		s.c.open_question(id)
		s.screen.show_open_question()
		s.eq("the form of " + id, s.held(), held_for(id, answer))
		s.send()
		s.eq("the same answer to %s again" % id, s.c.draft(), Data.DRAFT_ROW_22)
		s.eq("replaced " + id, s.kept[-1]["replaced"], false)
	return s.finish()


func test_filled_forms_word_themselves_by_their_kind() -> String:
	var s := Show.new(Data.full({
		"linked": {"kind": "resource", "name": "A Bell", "type": "magical", "stationary": true}}))
	s.c.open_question("linked")
	s.screen.show_open_question()
	s.eq("linked", [s.text("SendButton"), s.held()], ["Keep this Resource",
			{"KindChoice": ["resource"], "NameBox": "A Bell", "StationaryBox": true}])
	s.c.open_question("entry_2")
	s.screen.show_open_question()
	s.eq("entry", [s.text("WritingHeading"), s.text("NameHeading"), s.text("CharacterCount")],
			["Write one sentence: an Experiment", "Name the new Project for it", "90 of 500 characters"])
	s.type("NameBox", "!")
	s.eq("typing goes on at the end", s.text("NameBox"), "Make the Sums Hold!")
	return s.finish()


## The caller saves in this signal: the answer is in the draft, and the screen is not
## changed yet.
func test_the_signal_comes_before_the_screen_changes() -> String:
	var s := Show.new(Data.at("name"))
	var seen := []
	s.screen.answer_accepted.connect(func(result: Dictionary) -> void:
		seen.append([result["open"], s.c.draft()["open"], s.text("QuestionHeading"), s.numbers.size()]))
	var want := []
	for i in Data.IDS.size():
		var id: String = Data.IDS[i]
		s.send()
		s.eq("no signal for the refused answer to " + id, seen.size(), i)
		var next: String = Data.IDS[i + 1] if i < 16 else "review"
		want.append([next, next, s.text("QuestionHeading"), i + 1])
		s.fill(Data.DRAFT_ROW_22["answers"][id])
		s.send()
		s.eq("signals after " + id, seen, want)
	return s.finish()


# --- The look over and "Begin" ---


## Without QuestionNumber in a top bar: there is no text for it.
func test_case_69_the_look_over() -> String:
	var s := Show.new(Data.full())
	var answers: Dictionary = Data.DRAFT_ROW_22["answers"]
	s.eq("heading", s.text("QuestionHeading"), "Your wizard")
	s.eq("parts", s.parts(), ["ReviewText"])
	s.eq("texts", s.lines(s.node("ReviewText")), [
		"Name", "Ines Marlow",
		"Concept", Data.CONCEPT,
		"Skills", "[ ] Read the Tide Tables - Mundane", "[ ] Lie to Inspectors - Mundane",
		"[ ] Call Fog - Magical",
		"Resources", "The Ferry Office - Mundane, stationary", "A Brass Key - Mundane",
		"A Jar of Still Water - Magical",
		"Traditions (all Magical)", "[ ] Tidal Arithmetic - linked to The Drowned Clerk",
		"Characters", "Tomas Reik - Mundane, friendly", "Widow Halloran - Mundane, hostile",
		"Pim - Magical, neutral, Heir", "The Drowned Clerk - Magical, hostile",
		"Starting entries",
		"Relationship: The Night Shift", answers["entry_1"]["text"],
		"Project: Make the Sums Hold", answers["entry_2"]["text"],
		"Relationship: Harbour Street", answers["entry_3"]["text"],
		"Project: What the Fog Wants", answers["entry_4"]["text"],
	])
	s.eq("under it", [s.text("BeginNote"), s.text("ErrorLine"), s.text("SendButton")],
			[BEGIN_NOTE, "", "Begin"])
	s.eq("number", [s.screen.question_number(), s.numbers], ["", [""]])
	s.eq("focus", s.focus(), s.node("QuestionArea"))
	s.key(KEY_ENTER)
	s.eq("after Enter", [s.begun, s.c.draft()], [[], Data.DRAFT_ROW_22])
	return s.finish()


## The same words as on the record sheet of the game that begins.
func test_the_look_over_has_the_lines_of_the_record_sheet() -> String:
	var s := Show.new(Data.full())
	var sheet := RecordSheet.new()
	var limits := Data.LIMITS.merged({"MAX_ACTIVE_CONTAINERS": 5,
			"MAX_ENTRIES_PER_CONTAINER": 3, "MAX_ARCHIVE_ENTRIES": 4})
	sheet.show_record({"traits": Traits.new(Data.LIMITS, Data.WIZARD).all_traits(),
			"containers": [], "entries": [], "archive": []}, Data.WIZARD, limits, false)
	var on_sheet := s.lines(sheet)
	sheet.free()
	var shown := s.lines(s.node("ReviewText"))
	s.eq("name and concept", shown.slice(0, 4), on_sheet.slice(1, 5))
	s.eq("traits", shown.slice(4, shown.find("Starting entries")),
			on_sheet.slice(on_sheet.find("Skills"), on_sheet.find("Archive")))
	return s.finish()


func test_a_kind_the_pack_does_not_ask_for_reads_none() -> String:
	var data := {"steps": [{"kind": "name", "text": ""}, {"kind": "concept", "text": ""},
			{"kind": "entries", "text": "", "ask": [{"count": 1}]}]}
	var session := Data.new_one(data)
	session.fill()
	var s := Show.new(session)
	s.eq("texts", s.lines(s.node("ReviewText")).slice(4, 12), ["Skills", "None", "Resources",
			"None", "Traditions (all Magical)", "None", "Characters", "None"])
	return s.finish()


func test_begin_without_a_relationship() -> String:
	var data := Data.ritual()
	Data.step(data, "entries")["ask"] = [{"count": 2}]
	var session := Data.new_one(data)
	session.fill("skill", "experiment")
	var s := Show.new(session)
	s.refused("Not accepted: You cannot begin without a Relationship. Make at least one starting entry an Encounter.")
	s.eq("still the look over", [s.open(), s.text("QuestionHeading"), s.text("BeginNote")],
			["review", "Your wizard", BEGIN_NOTE])
	s.c.open_question("entry_2")
	s.screen.show_open_question()
	s.choose("KindChoice", "encounter")
	s.eq("text and name stay", [s.text("WritingBox"), s.text("NameBox")],
			["Text of entry_2", "Box of entry_2"])
	s.send()
	s.send()
	s.eq("begun", s.begun.size(), 1)
	return s.finish()


# --- Text as typed ---


func test_odd_text_is_shown_as_typed() -> String:
	var s := Show.new(Data.at("name"))
	for id: String in Data.IDS:
		var answer: Dictionary = Data.DRAFT_ROW_22["answers"][id].duplicate()
		for field: String in ["name", "text", "container_name"]:
			if answer.has(field):
				answer[field] = ODD
		s.fill(answer)
		s.send()
		if id == "tradition":
			s.eq("in the heading", s.text("QuestionHeading"), "What comes with %s?" % ODD)
	var shown := s.lines(s.node("ReviewText"))
	for line: String in [ODD, "[ ] %s - Mundane" % ODD, "%s - Magical, neutral, Heir" % ODD,
			"[ ] %s - linked to %s" % [ODD, ODD], "Relationship: " + ODD, "Project: " + ODD]:
		s.eq("\"%s\" is shown" % line, line in shown, true)
	s.eq("name, concept and four entries", shown.count(ODD), 6)
	for id: String in Data.IDS:
		s.c.open_question(id)
		s.screen.show_open_question()
		for box: String in ["NameBox", "WritingBox"]:
			if s.node(box) != null:
				s.eq("%s at %s" % [box, id], s.text(box), ODD)
	s.eq("nothing is translated", s.node("QuestionHeading").can_auto_translate(), false)
	return s.finish()


# --- The scripts ---


func test_the_scripts_open_no_file_and_use_no_balance() -> String:
	for path: String in SOURCES:
		var source := FileAccess.get_file_as_string(path)
		if source == "":
			return "%s could not be read" % path
		for word: String in ["Balance", "FileAccess", "DirAccess", "ResourceLoader", "load(",
				"SaveFiles", "Game.new", "user://", "RichTextLabel"]:
			if word in source:
				return "%s holds %s" % [path, word]
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
