extends RefCounted
## Every question of a succession in the request area, with SuccessionArea above it, by
## hub/specs/play-screen.md, sections 23.3, 23.4 and 23.9. No game is played: lines,
## requests, records and events are written by hand in the form of
## hub/specs/succession.md. Case numbers are those of section 13.2 of play-screen.md.
##
## The other files named test_request_area_... and test_succession_area.gd use Asked,
## which puts the two controls into the tree and works them with keys, and the questions
## of ten() and others(). Each question is a Dictionary:
##   name, request, record, line, events, held (traditions_held), pack
##   want   what must be shown: "how", "step", "happened", "opening", "heading", "notes",
##          "options" as [answer, text], "form" with the names below them, and "send"

const Errors := preload("res://tests/test_game.gd").ScriptErrors
const DATA := preload("res://tests/succession_states.gd").DATA
const LIMITS := {
	"MAX_ACTIVE_CONTAINERS": 5, "MIN_LINE_SLOTS": 2, "MAX_ENTRIES_PER_CONTAINER": 3,
	"TRAIT_NAME_MAX_LENGTH": 80, "CONTAINER_NAME_MAX_LENGTH": 80, "ENTRY_TEXT_MAX_LENGTH": 500,
}
const EMPTY_TEXTS := {
	"text": "", "skills": {"text": "", "ask": [{"count": 1, "type": "magical"}, {"count": 1}]},
	"encounters": [{"text": "A."}, {"text": "B."}], "experiment": {"text": ""},
}

const COST := {"reason": "unpaid_cost", "step_kind": "lose_resource", "filters": {}}
const CHECK_COST := {"reason": "unpaid_cost", "step_kind": "check_skill", "filters": {}}
const CHOICE_COST := {"reason": "unpaid_cost", "step_kind": "choice", "filters": {},
		"costs": [{"kind": "check_skill"}, {"kind": "lose_resource"}]}

const HOW_11 := ("Prompt 5, second entry asked for a cost: lose a Resource."
		+ " Nothing was left that could pay it.")
const HOW_DIE := "Prompt 1, first entry said that you die."
const STEP_2 := "Succession, step 2 of 5: Skills"
const STEP_3 := "Succession, step 3 of 5: Relationships"
const STEP_4 := "Succession, step 4 of 5: Projects"
const STEP_5 := "Succession, step 5 of 5: The price"
const TOOK_OVER := ("Wren takes over and is no longer a Character. You have no Heir now."
		+ " If you die without one, the line ends.")
const OPENING := ("Your new wizard will have access to the same Resources and Characters"
		+ " as well as the Archive.")
const ABOUT_SKILLS := "These can represent mundane abilities or magical spells and abilities."
const PRICE := "If it completes a Project, the line loses neither a Tradition nor a slot."
const KEEP := "Keep which Project? The others are lost, and nothing goes to the Archive."
const LAST_STAYS := "Your last Relationship stays."
const WHICH_RELATIONSHIP := "Which Relationship does this go in?"
const WHICH_PROJECT := "Which Project does this go in?"

const TRAIT_FORM := ["NameBox", "TypeChoice", "SendButton"]
const WRITING_FORM := ["WritingBox", "CharacterCount", "SendButton"]
const PLACE_FORM := ["NameBox", "SendButton"]
const PARTS := ["HappenedLines", "SuccessionText", "QuestionHeading", "QuestionNotes", "Options",
		"NameBox", "TypeChoice", "FixedType", "DispositionChoice", "StationaryBox", "HeirBox",
		"HeirNote", "WritingBox", "CharacterCount", "SendButton", "ErrorLine"]

const TEACHER := "I open the shop with my teacher's keys; nobody asks whose they were."
const ATLAS := "Marcus comes for a forwarding address; I sell him an atlas."
const KNOCK := "I knock first this time; the empty room is polite about it."
const TEXTS := {
	"until_the_ink_moves": "I stare at page nine until the ink moves.",
	"warding_an_empty_room": "Wren and I ward an empty room.",
	"experiment_1": "I ward the room again, from the inside this time.",
	"experiment_2": "I read the grimoire aloud to the jar; the page comes up blank.",
	"experiment_3": "I leave out a saucer of silence and wait for the Lodger to feed.",
	"experiment_4": "The jar opens by itself at three; I measure the quiet it lets out.",
	"chalk_on_the_floorboards": "Dana finds chalk on the floorboards.",
	"encounter_2": "Dana asks what I did this week; I tell her the plot of a film.",
	"a_report_i_forgot": "Marcus covers for a report I forgot.",
	"encounter_3": "At the funeral Marcus asks how she fell; I say I was at work.",
}

var _script_errors := Errors.new()


## The two controls in the tree, one above the other in a column as wide as the left one of
## the screen of play, with text of size 16. The request area has the size it is given.
class Asked:
	extends RefCounted

	var holder := Control.new()
	var standing := SuccessionArea.new()
	var area := RequestArea.new()
	var answers := []  # everything the area has sent
	var problems: Array[String] = []

	func _init(size: Vector2 = Vector2(496, 319)) -> void:
		holder.theme = Theme.new()
		holder.theme.default_font_size = 16
		var column := VBoxContainer.new()
		column.size.x = size.x
		column.add_child(standing)
		holder.add_child(column)
		area.size = size
		holder.add_child(area)
		area.answered.connect(func(answer: Variant) -> void: answers.append(answer))
		for other: Signal in [area.roll_pressed, area.age_pressed, area.went_back]:
			other.connect(func() -> void: problems.append("%s was sent" % other.get_name()))
		for other: Signal in [area.age_answered, area.end_confirmed]:
			other.connect(func(_answer: Variant) -> void: problems.append("%s was sent" % other.get_name()))
		root().add_child(holder)

	static func root() -> Window:
		return (Engine.get_main_loop() as SceneTree).root

	func finish() -> String:
		holder.free()
		return "\n    ".join(problems)

	func frame() -> void:
		await holder.get_tree().process_frame

	## What the tops of both scripts tell the caller to do, but for the scrolling.
	func ask(question: Dictionary) -> void:
		var request: Dictionary = question["request"]
		var pack: Dictionary = question["pack"]
		var given := [question["line"], request, question["record"], question["events"], pack]
		var before := given.duplicate(true)
		standing.show_succession(question["line"], request)
		area.show_request(
				SuccessionWording.event_lines(question["events"], question["record"], question["line"]),
				request, SuccessionWording.request_words(request, question["record"], LIMITS,
						question["line"], {"traditions_held": question["held"]}, pack),
				LIMITS, SuccessionWording.opening_text(request, pack["text"]), true)
		UiParts.link_tab(area.controls())
		eq("what was passed in", given, before)

	## The next frame, as the caller must wait for it. The content moves a frame later.
	func scrolled() -> void:
		await frame()
		area.scroll_to_question()
		await frame()

	# Checking.

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	func check_standing(question: Dictionary) -> void:
		var want: Dictionary = question["want"]
		var line: Array = question["line"]
		eq("SuccessionArea, " + question["name"], standing_texts(), [
			("The first wizard" if line[-2]["name"] == "" else line[-2]["name"]) + " has died.",
			want["how"], "You are now %s." % line[-1]["name"], want["step"]])

	## Every text and control of the request area, and that nothing is chosen or typed.
	func check(question: Dictionary) -> void:
		var want: Dictionary = question["want"]
		var when: String = ", " + question["name"]
		check_standing(question)
		var parts := ["HappenedLines", "QuestionHeading", "QuestionNotes"]
		if want["opening"] != "":
			parts.insert(1, "SuccessionText")
			eq("SuccessionText" + when, node("SuccessionText").text, want["opening"])
		if not question["request"]["options"].is_empty():
			parts.append("Options")
		eq("parts" + when, named(), parts + want["form"] + ["ErrorLine"])
		eq("HappenedLines" + when, texts("HappenedLines"), want["happened"])
		eq("QuestionHeading" + when, node("QuestionHeading").text, want["heading"])
		eq("QuestionNotes" + when, texts("QuestionNotes"), want["notes"])
		eq("ErrorLine" + when, node("ErrorLine").text, "")
		eq("Options" + when, options().map(func(button: Button) -> Array:
			return [button.get_meta("answer"), button.text]), want["options"])
		eq("answers" + when, shown_answers(), option_ids(question["request"]))
		if want["send"] != "":
			eq("SendButton" + when, node("SendButton").text, want["send"])

		var order: Array = want["options"].map(func(option: Array) -> String: return option[1])
		for part: String in want["form"]:
			match part:
				"TypeChoice":
					order.append_array(["Mundane", "Magical"])
				"NameBox", "WritingBox", "SendButton":
					order.append(part)
		eq("controls()" + when, order_of(area.controls()), order)
		eq("focus" + when, focus(), area.controls()[0])
		for control: Control in area.controls():
			if control is LineEdit or control is TextEdit:
				eq("typed" + when, [control.text, control.placeholder_text], ["", ""])
			elif control is Button:
				eq("chosen" + when, control.button_pressed, false)

	static func option_ids(request: Dictionary) -> Array:
		return request["options"].map(func(option: Variant) -> String:
			return option["id"] if option is Dictionary else option)

	# Looking.

	func node(node_name: String) -> Control:
		return area.find_child(node_name, true, false)

	func focus() -> Control:
		return root().gui_get_focus_owner()

	func standing_texts() -> Array:
		return ["WhoLine", "HowLine", "NowLine", "StepLine"].map(func(node_name: String) -> String:
			return standing.find_child(node_name, true, false).text)

	func named() -> Array:
		return area.find_children("*", "", true, false).map(
				func(found: Node) -> String: return found.name).filter(
				func(node_name: String) -> bool: return node_name in PARTS)

	func texts(holder_name: String) -> Array:
		return node(holder_name).get_children().map(func(label: Label) -> String: return label.text)

	func options() -> Array:
		return node("Options").get_children() if node("Options") != null else []

	func shown_answers() -> Array:
		var found := options().map(func(button: Button) -> Variant: return button.get_meta("answer"))
		if node("SendButton") != null and node("SendButton").has_meta("answer"):
			found.append(node("SendButton").get_meta("answer"))
		return found

	## The name of a box and of SendButton, and the text of any other button.
	func order_of(controls: Array) -> Array:
		return controls.map(func(control: Control) -> String:
			var is_named := not control is Button or control.name == "SendButton"
			return String(control.name) if is_named else control.text)

	## What is typed and chosen.
	func filled_in() -> Array:
		return area.controls().map(func(control: Control) -> Variant:
			return control.button_pressed if control is Button else control.text)

	# Acting.

	func key(code: Key, more: Dictionary = {}) -> void:
		var down := InputEventKey.new()
		down.keycode = code
		down.pressed = true
		for field: String in more:
			down.set(field, more[field])
		root().push_input(down)
		var up := InputEventKey.new()
		up.keycode = code
		root().push_input(up)

	func type(text: String) -> void:
		for letter: String in text:
			key(KEY_NONE, {"unicode": letter.unicode_at(0)})

	func press(control: Control) -> void:
		control.grab_focus()
		key(KEY_ENTER)


# --- The ten questions of 23.9 ---


static func ten() -> Array[Dictionary]:
	var line := [_wizard("", _death(5, 2, COST)), _wizard("Wren")]
	var record := _record_of_11()
	var made: Array[Dictionary] = []
	var skill := func(number: int, happened: Array, events: Array) -> void:
		made.append(_question("question %d" % number, _skill(number, 3), record, line, events, {
			"how": HOW_11, "step": STEP_2, "happened": happened,
			"opening": OPENING if number == 1 else "",
			"heading": "Name your new Skill: %d of 3" % number, "notes": [ABOUT_SKILLS],
			"form": TRAIT_FORM, "send": "Gain this Skill"}))
	var write := func(number: int, step: int, happened: Array, events: Array, heading: String,
			notes: Array, request: Dictionary) -> void:
		made.append(_question("question %d" % number, request, record, line, events, {
			"how": HOW_11, "step": STEP_3 if step == 3 else STEP_4, "happened": happened,
			"heading": heading, "notes": notes, "form": WRITING_FORM, "send": "Keep this sentence"}))
	var place := func(number: int, step: int, id: String, text: String, options: Array,
			numbers: Dictionary) -> void:
		record["entries"].append(_entry(id, text, "pending", ""))
		made.append(_question("question %d" % number, _place(step, id, options, numbers), record, line, [], {
			"how": HOW_11, "step": STEP_3 if step == 3 else STEP_4,
			"heading": WHICH_RELATIONSHIP if step == 3 else WHICH_PROJECT, "notes": [text],
			"options": options, "form": PLACE_FORM,
			"send": "Start a new Relationship" if step == 3 else "Start a new Project"}))

	skill.call(1, ["Your Experiment is in Starve the Lodger.", TOOK_OVER,
			"Every Skill of the first wizard is lost."], [_moved("experiment_4", "placed"),
			_wizard_event(1, "died"), {"event": "step", "step": 2, "step_kind": "lose_resource",
				"result": "died", "inner": false, "declined": false, "asked": false,
				"written": {"kind": "lose_resource"}},
			_wizard_event(2, "took_over"), _trait_event("skill_1", "lose")])
	record["traits"].append(_trait("skill_2", "Mend a Spine", "mundane"))
	skill.call(2, ["Mend a Spine is gained."], [_trait_event("skill_2", "gain")])
	record["traits"].append(_trait("skill_3", "Hear Paper Breathe", "magical"))
	skill.call(3, ["Hear Paper Breathe is gained."], [_trait_event("skill_3", "gain")])
	record["traits"].append(_trait("skill_4", "Lie About the Till", "mundane"))

	var gone := _lose(record, ["family", "the_office"])
	write.call(4, 3, ["Lie About the Till is gained.",
			"Every Relationship of the first wizard is lost. Nothing goes to the Archive."],
			[_trait_event("skill_4", "gain")] + gone, "Write one sentence: an Encounter, 1 of 2",
			["Create an Encounter involving your previous wizard."], _write(3, "encounter", 1, 2))
	place.call(5, 3, "encounter_4", TEACHER, [], {"number": 1, "total": 2})
	_put(record, "encounter_4", "relationship_2", "The Bookshop")
	write.call(6, 3, ["Your Encounter is in The Bookshop."], [_moved("encounter_4", "placed")],
			"Write one sentence: an Encounter, 2 of 2",
			["Create an Encounter with either a Resource or another Character."],
			_write(3, "encounter", 2, 2))
	place.call(7, 3, "encounter_5", ATLAS, [["relationship_2", "The Bookshop (1 of 3)"]],
			{"number": 2, "total": 2})
	_put(record, "encounter_5", "relationship_3", "People Who Ask")

	made.append(_question("question 8", _request("keep_project", 4,
			["learn_to_read_the_grimoire", "prove_it_was_real", "project_1"]), record, line,
			[_moved("encounter_5", "placed")], {
		"how": HOW_11, "step": STEP_4, "happened": ["Your Encounter is in People Who Ask."],
		"heading": KEEP, "options": [
			["learn_to_read_the_grimoire", "Keep Learn to Read the Grimoire (2 of 3)\n"
				+ "I stare at page nine until the ink moves.\n"
				+ "I read the grimoire aloud to the jar; the page comes up blank."],
			["prove_it_was_real", "Keep Prove It Was Real (2 of 3)\nWren and I ward an empty room.\n"
				+ "I ward the room again, from the inside this time."],
			["project_1", "Keep Starve the Lodger (2 of 3)\n"
				+ "I leave out a saucer of silence and wait for the Lodger to feed.\n"
				+ "The jar opens by itself at three; I measure the quiet it lets out."]]}))
	gone = _lose(record, ["learn_to_read_the_grimoire", "project_1"])
	write.call(9, 4, ["Learn to Read the Grimoire is lost.", "Starve the Lodger is lost."], gone,
			"Write one sentence: an Experiment", ["Create a new Experiment.", PRICE],
			_write(4, "experiment", 1, 1))
	place.call(10, 4, "experiment_5", KNOCK, [["prove_it_was_real", "Prove It Was Real (2 of 3)"]], {})
	return made


## The rows of 23.4 and the cases of 13.2 that the ten do not have.
static func others() -> Array[Dictionary]:
	var made: Array[Dictionary] = []
	var add := func(name: String, request: Dictionary, record: Dictionary, want: Dictionary,
			more: Dictionary = {}) -> void:
		var line: Array = more.get("line", [_wizard("", _death(1, 1)), _wizard("Wren")])
		var question := _question(name, request, record, line, more.get("events", []),
				{"how": HOW_DIE}.merged(want, true))
		question.merge(more, true)
		made.append(question)
	var first_skill := {"step": STEP_2, "opening": OPENING, "heading": "Name your new Skill: 1 of 3",
			"notes": [ABOUT_SKILLS], "form": TRAIT_FORM, "send": "Gain this Skill"}
	var took_over := [_wizard_event(1, "died"), _wizard_event(2, "took_over")]
	var unpaid := "Prompt 1, first entry asked for a cost: %s. Nothing was left that could pay it."

	# The deaths. Bare has no Skill, so nothing is said about any.
	var bare := _record({"p1": 1})
	add.call("case 95", _skill(1, 3), bare, first_skill.merged({"how": unpaid % "check a Skill",
			"happened": ["Your Experiment is in Name of p1.", TOOK_OVER]}),
			{"line": [_wizard("", _death(1, 1, CHECK_COST)), _wizard("Wren")],
			"events": [_moved("p1_1", "placed")] + took_over})
	add.call("case 97", _skill(1, 3), bare, first_skill.merged({
			"how": unpaid % "check a Skill or lose a Resource", "happened": [TOOK_OVER]}),
			{"line": [_wizard("", _death(1, 1, CHOICE_COST)), _wizard("Wren")], "events": took_over})
	add.call("case 98", _skill(1, 3), bare, first_skill.merged({"happened": [TOOK_OVER]}),
			{"events": took_over})
	var skilled := _record({})
	skilled["traits"].append(_trait("skill_1", "Hum", "mundane"))
	add.call("case 110", _skill(1, 3), skilled, first_skill.merged({"happened": ["Orla is created.",
			TOOK_OVER.replace("Wren", "Orla"), "Every Skill of Wren is lost."]}),
			{"line": [_wizard("", _death(1, 1)), _wizard("Wren", _death(1, 1)), _wizard("Orla")],
			"events": [_trait_event("orla", "create"), _wizard_event(2, "died"),
				_wizard_event(3, "took_over"), _trait_event("skill_1", "lose")]})
	add.call("case 112", _skill(1, 3), bare, first_skill.merged({
			"happened": [TOOK_OVER.replace("Wren", "[b]Wren[/b]")]}),
			{"line": [_wizard("", _death(1, 1)), _wizard("[b]Wren[/b]")], "events": took_over})

	# Case 102: every optional text left out, and a type that the pack fixes.
	var plain := {"pack": EMPTY_TEXTS}
	add.call("case 102, the first", _skill(1, 2, "magical"), bare, {"step": STEP_2,
			"heading": "Name your new Skill: 1 of 2", "form": ["NameBox", "FixedType", "SendButton"],
			"send": "Gain this Skill"}, plain)
	add.call("case 102, the second", _skill(2, 2), bare, {"step": STEP_2,
			"heading": "Name your new Skill: 2 of 2", "form": TRAIT_FORM, "send": "Gain this Skill"}, plain)
	add.call("one Skill", _skill(1, 1), bare, {"step": STEP_2, "heading": "Name your new Skill: 1 of 1",
			"form": TRAIT_FORM, "send": "Gain this Skill"}, plain)
	add.call("an Experiment without a text", _write(4, "experiment", 1, 1), bare, {"step": STEP_4,
			"heading": "Write one sentence: an Experiment", "notes": [PRICE], "form": WRITING_FORM,
			"send": "Keep this sentence"}, plain)

	# Case 103: three Projects, one of them empty; then what is said once it is kept.
	var three := _record({"r1": 1, "p2": 2, "p1": 1, "p0": 0})
	add.call("case 103", _request("keep_project", 4, ["p2", "p1", "p0"]), three, {"step": STEP_4,
			"heading": KEEP, "options": [
				["p2", "Keep Name of p2 (2 of 3)\nText 1 of p2.\nText 2 of p2."],
				["p1", "Keep Name of p1 (1 of 3)\nText 1 of p1."],
				["p0", "Keep Name of p0 (0 of 3)\nempty"]]})
	three = three.duplicate(true)
	add.call("case 103, once it is kept", _write(4, "experiment", 1, 1), three, {"step": STEP_4,
			"happened": ["Name of p2 is lost.", "Name of p1 is lost."],
			"heading": "Write one sentence: an Experiment", "notes": ["Create a new Experiment.", PRICE],
			"form": WRITING_FORM, "send": "Keep this sentence"}, {"events": _lose(three, ["p2", "p1"])})
	add.call("case 103, the only one", _request("keep_project", 4, ["p1"]), _record({"r1": 1, "p1": 1}),
			{"step": STEP_4, "heading": "You keep your only Project.",
			"options": [["p1", "Keep Name of p1 (1 of 3)\nText 1 of p1."]]})

	# Case 104: no Project was kept.
	var homeless := _record({"r1": 1})
	homeless["entries"].append(_entry("experiment_5", KNOCK, "pending", ""))
	add.call("case 104", _place(4, "experiment_5", []), homeless, {"step": STEP_4,
			"heading": WHICH_PROJECT, "notes": [KNOCK], "form": PLACE_FORM, "send": "Start a new Project"})

	# Case 105: the Project that the Experiment completed.
	var complete := _record({"r1": 1, "p3": 3})
	complete["containers"][1]["state"] = "completed"
	complete["traits"].append_array(_traditions())
	add.call("case 105", _request("uncheck_after_completion", 4, ["book", "none"], {"project_id": "p3"}),
			complete, {"step": STEP_4, "happened": ["Your Experiment is in Name of p3.",
				"Name of p3 is complete. Its slot is free."],
			"heading": "Name of p3 is complete. You may uncheck one Magical Skill or Tradition.",
			"options": [["book", "Uncheck: Patient Book-Magic (Magical, checked)"],
				["none", "Uncheck nothing"]]},
			{"events": [_moved("p3_3", "placed"), _container_event("p3", "completed")]})

	# Cases 106 and 107: too few slots, before the price and after it.
	var four := _record({"r1": 1, "r2": 1, "p1": 1, "p2": 0}, 3)
	var four_ways := [["r1", "Give up the Relationship Name of r1\nText 1 of r1."],
			["r2", "Give up the Relationship Name of r2\nText 1 of r2."],
			["p1", "Give up the Project Name of p1\nText 1 of p1."],
			["p2", "Give up the Project Name of p2\nempty"]]
	var give_up := "The line has %d slots, and %d Projects and Relationships. Give one up."
	add.call("case 106", _give_up(4, four_ways, 1), four,
			{"step": STEP_4, "heading": give_up % [3, 4], "options": four_ways})
	add.call("case 106, its entry", _request("save_entry", 4, ["r1_1", "none"], {"container_id": "r1"}),
			four, {"step": STEP_4,
			"heading": "Name of r1 is being given up. Save one entry to the Archive?",
			"options": [["r1_1", "Text 1 of r1."], ["none", "Save nothing"]]})
	var last := _record({"r2": 1, "p1": 1, "p2": 0}, 2)
	add.call("case 106, after a slot is lost", _give_up(5, four_ways.slice(2), 1), last,
			{"step": STEP_5, "happened": ["The line loses a slot for good. It has 2 slots now."],
			"heading": give_up % [2, 3], "notes": [LAST_STAYS], "options": four_ways.slice(2)},
			{"events": [{"event": "slots", "slots": 2}]})
	add.call("case 107", _give_up(4, four_ways, 2), _record({"r1": 1, "r2": 1, "p1": 1, "p2": 0}, 2),
			{"step": STEP_4, "heading": give_up % [2, 4], "options": four_ways})
	var given := last.duplicate(true)
	given["containers"].append(_container("r1", []))
	given["containers"][-1]["state"] = "lost"
	given["entries"].append(_entry("r1_1", "Text 1 of r1.", "lost", "r1", "encounter"))
	add.call("case 107, one is given up", _give_up(4, four_ways.slice(2), 1), given,
			{"step": STEP_4, "happened": ["Name of r1 is given up.", "An Encounter is lost."],
			"heading": give_up % [2, 3], "notes": [LAST_STAYS], "options": four_ways.slice(2)},
			{"events": [_container_event("r1", "given_up"), _moved("r1_1", "lost")]})

	# Case 108: a full Archive.
	var full := _record({"r1": 1, "p1": 1}, 4)
	var archived := []
	for i: int in 4:
		var id := "encounter_%d" % (i + 1)
		full["archive"].append(id)
		full["entries"].append(_entry(id, "Kept text %d." % (i + 1), "archived", "r1"))
		archived.append([id, "Kept text %d." % (i + 1)])
	add.call("case 108", _request("drop_archived", 5, full["archive"] + ["none"], {"entry_id": "r1_1"}),
			full, {"step": STEP_5, "heading": "The Archive is full. Which entry makes room for this one?",
			"notes": ["Text 1 of r1."],
			"options": archived + [["none", "Keep the Archive as it is, and save nothing"]]})

	# Cases 107 and 109: a Tradition is the price.
	var held := _record({"r1": 1, "p1": 1})
	held["traits"].append_array(_traditions())
	add.call("case 109", _request("choose_trait", 5,
			[{"id": "tides", "action": "lose"}, {"id": "book", "action": "lose"}]), held, {"step": STEP_5,
			"happened": ["Your Experiment is in Name of p1."],
			"heading": "The first wizard held 2 Traditions. Lose which?",
			"options": [["tides", "Lose: Tidal Arithmetic (Magical)"],
				["book", "Lose: Patient Book-Magic (Magical, checked)"]]},
			{"held": 2, "events": [_moved("p1_1", "placed")]})
	return made


static func every() -> Array[Dictionary]:
	return ten() + others()


## Case 133: 80 letters and 500 letters without a space, four containers of three such
## entries to give up, and three such Projects to keep.
static func longest() -> Array[Dictionary]:
	var name := "W".repeat(80)
	var text := "W".repeat(500)
	var made: Array[Dictionary] = []
	var record := _record({"r1": 3, "r2": 3, "p1": 3, "p2": 3, "p3": 3}, 3)
	for container: Dictionary in record["containers"]:
		container["name"] = name
	for entry: Dictionary in record["entries"]:
		entry["text"] = text
	var line := [_wizard(name, _death(5, 2, CHOICE_COST)), _wizard(name)]
	made.append(_question("the longest to give up", _give_up(4, [["r1"], ["r2"], ["p1"], ["p2"]], 1),
			record, line, [], {}))
	var last := record.duplicate(true)
	_lose(last, ["r2"])
	made.append(_question("the longest to give up, with the last Relationship",
			_give_up(4, [["p1"], ["p2"], ["p3"]], 1), last, line, [], {}))
	made.append(_question("the longest to keep", _request("keep_project", 4, ["p1", "p2", "p3"]),
			record, line, [_moved("r2_3", "placed")], {}))
	made.append(_question("the longest to save", _request("save_entry", 4,
			["r1_1", "r1_2", "r1_3", "none"], {"container_id": "r1"}), record, line, [], {}))
	made.append(_question("the longest to place", _place(4, "p1_1", [["p2"], ["p3"]]), record, line,
			[], {}))
	made.append(_question("the longest names lost", _write(4, "experiment", 1, 1), record, line,
			[_container_event("p1", "lost"), _container_event("p2", "lost")], {}))
	record = record.duplicate(true)
	record["traits"].append(_trait("skill_1", name, "mundane"))
	made.append(_question("the longest first question", _skill(1, 3), record, line,
			[_moved("p1_3", "placed"), _wizard_event(1, "died"), _wizard_event(2, "took_over"),
				_trait_event("skill_1", "lose")], {}))
	return made


# --- Tests ---


## 23.9, row by row, with the answers of succession.md, 11.2.
func test_the_ten_questions_with_their_answers() -> String:
	var a := Asked.new()
	var questions := ten()
	var want := [{"name": "Mend a Spine", "type": "mundane"},
		{"name": "Hear Paper Breathe", "type": "magical"}, {"name": "Lie About the Till", "type": "mundane"},
		TEACHER, {"option": "new", "name": "The Bookshop"}, ATLAS,
		{"option": "new", "name": "People Who Ask"}, "prove_it_was_real", KNOCK,
		{"option": "new", "name": "Answer the Knocking"}]
	a.eq("questions", questions.size(), 10)
	for i: int in questions.size():
		a.ask(questions[i])
		a.check(questions[i])
		a.eq("WhoLine %d" % (i + 1), a.standing_texts()[0], "The first wizard has died.")
		a.eq("NowLine %d" % (i + 1), a.standing_texts()[2], "You are now Wren.")
		await a.scrolled()
		a.eq("sent before the player did anything", a.answers.size(), i)
		match i + 1:
			1, 2, 3:
				a.type(want[i]["name"])
				a.key(KEY_TAB)
				if want[i]["type"] == "magical":
					a.key(KEY_DOWN)
				a.key(KEY_ENTER)
				a.press(a.node("SendButton"))
			4, 6, 9:
				a.type(want[i])
				a.key(KEY_ENTER, {"ctrl_pressed": true})
			5, 7, 10:
				if i + 1 != 5:
					a.key(KEY_TAB)
				a.type(want[i]["name"])
				a.key(KEY_ENTER)
			8:
				a.key(KEY_DOWN)
				a.key(KEY_ENTER)
		a.eq("answers", a.answers, want.slice(0, i + 1))
		if not a.problems.is_empty():
			break
	return a.finish()


## Cases 95, 97, 98, 102 to 104, 106 to 110 and 112, each at one question, and every row of
## the table in 23.4 with its words, controls and answers. All are shown one after the
## other by the same controls, so nothing of one is left in the next.
func test_every_row_and_case() -> String:
	var a := Asked.new()
	for question: Dictionary in every():
		a.answers.clear()
		a.ask(question)
		a.check(question)
		await a.frame()
		await a.frame()
		a.eq("nothing is pressed by itself, " + question["name"], a.answers, [])
		if not a.problems.is_empty():
			break
	return a.finish()


## Every button sends its own answer, and every form what the rules expect of it.
func test_every_answer_that_can_be_sent() -> String:
	var a := Asked.new()
	for question: Dictionary in every():
		a.ask(question)
		a.answers.clear()
		for button: Button in a.options():
			a.press(button)
		var want: Array = Asked.option_ids(question["request"]).filter(
				func(id: String) -> bool: return id != "new")
		a.eq("options, " + question["name"], a.answers, want)
		a.answers.clear()
		var form: Array = question["want"]["form"]
		if form.is_empty():
			continue
		a.node(form[0]).grab_focus()
		a.type("Something %s")
		var sent: Variant = "Something %s"
		match question["request"]["kind"]:
			"create_trait":
				sent = {"name": "Something %s"}
				if "TypeChoice" in form:
					a.press(a.node("TypeChoice").get_child(1))
					sent["type"] = "magical"
			"place_entry":
				sent = {"option": "new", "name": "Something %s"}
		a.press(a.node("SendButton"))
		a.eq("form, " + question["name"], a.answers, [sent])
	return a.finish()


## Case 102, and the hints and labels of the forms.
func test_case_102_the_type_and_the_words_beside_the_boxes() -> String:
	var a := Asked.new()
	for question: Dictionary in every():
		a.ask(question)
		var form: Array = question["want"]["form"]
		if form.has("FixedType"):
			a.eq("FixedType", a.node("FixedType").text, "Magical")
		if form.has("TypeChoice"):
			var choices := a.node("TypeChoice").get_children()
			a.eq("TypeChoice", choices.map(func(button: Button) -> Array:
				return [button.text, button.get_meta("answer"), button.button_pressed]),
					[["Mundane", "mundane", false], ["Magical", "magical", false]])
		if form.has("WritingBox"):
			a.eq("under the box", a.node("CharacterCount").get_parent().get_children().map(
					func(label: Label) -> String: return label.text),
					["One sentence is enough.", "0 of 500 characters"])
	return a.finish()


## What is not there takes no room: a pack text, lines on what happened, and notes.
func test_empty_texts_leave_no_gap() -> String:
	var a := Asked.new()
	for question: Dictionary in every():
		if not (question["pack"] == EMPTY_TEXTS and question["request"]["kind"] == "create_trait"):
			continue
		a.ask(question)
		await a.scrolled()
		var heading := a.node("QuestionHeading").get_global_rect()
		a.eq("the question is first", heading.position.y - a.area.global_position.y,
				float(RequestArea.OUTLINE_ROOM))
		a.eq("the box follows", a.node("NameBox").global_position.y - heading.end.y, float(UiParts.GAP))
	return a.finish()


## A succession that has ended leaves no trace on the next request.
func test_a_question_of_play_follows_the_focus_as_before() -> String:
	var a := Asked.new()
	a.ask(ten()[0])
	a.eq("in a succession", a.area.follow_focus, false)
	var request := {"kind": "create_trait", "step_kind": "gain_resource", "step": 1, "options": [],
			"trait_kind": "resource", "type": ""}
	a.area.show_request([] as Array[String], request,
			Wording.request_words(request, {}, _record({}), LIMITS, true), LIMITS, "", true)
	a.eq("afterwards", a.area.follow_focus, true)
	a.eq("parts", a.named(), ["HappenedLines", "QuestionHeading", "QuestionNotes", "NameBox",
			"TypeChoice", "StationaryBox", "SendButton", "ErrorLine"])
	a.eq("own scrolling", a.node("NameBox").focus_entered.get_connections().size(), 0)
	return a.finish()


## Neither control may know a limit, open a file or ask the rules.
func test_the_scripts_only_show() -> String:
	for path: String in ["succession_area", "request_area"]:
		var source := FileAccess.get_file_as_string("res://scripts/ui/%s.gd" % path)
		if source == "":
			return "%s.gd could not be read" % path
		for word: String in ["Balance", "FileAccess", "DirAccess", "load(", "Game.", "SaveFiles", "rand"]:
			if source.contains(word):
				return "%s.gd holds \"%s\"" % [path, word]
	return ""


# --- Data ---


static func _question(name: String, request: Dictionary, record: Dictionary, line: Array,
		events: Array, want: Dictionary) -> Dictionary:
	var whole := {"happened": [], "opening": "", "notes": [], "options": [], "form": [], "send": ""}
	return {"name": name, "request": request, "record": record.duplicate(true), "line": line,
			"events": events, "held": 1, "pack": DATA, "want": whole.merged(want, true)}


static func _request(kind: String, step: int, options: Array, more: Dictionary = {}) -> Dictionary:
	return {"kind": kind, "step_kind": "succession", "step": 2, "options": options,
			"succession_step": step, "number": 1, "total": 1}.merged(more, true)


static func _skill(number: int, total: int, type: String = "") -> Dictionary:
	return _request("create_trait", 2, [],
			{"trait_kind": "skill", "type": type, "number": number, "total": total})


static func _write(step: int, kind: String, number: int, total: int) -> Dictionary:
	return _request("write_entry", step, [], {"entry_kind": kind, "number": number, "total": total})


## options are [id, text], without "new".
static func _place(step: int, entry_id: String, options: Array, more: Dictionary = {}) -> Dictionary:
	return _request("place_entry", step, options.map(func(option: Array) -> String: return option[0])
			+ ["new"], {"entry_id": entry_id}.merged(more))


static func _give_up(step: int, options: Array, too_many: int) -> Dictionary:
	return _request("give_up_container", step, options.map(func(option: Array) -> Dictionary:
		return {"id": option[0], "ends_game": false}), {"no_room": false, "too_many": too_many})


static func _wizard(name: String, death: Dictionary = {}) -> Dictionary:
	return {"name": name, "character_id": "", "death": death}


## Without a cause it is a death by "you die".
static func _death(prompt: int, entry: int, cause: Dictionary = {}) -> Dictionary:
	return {"reason": "prompt_death" if cause.is_empty() else "unpaid_cost", "cause": cause,
			"prompt": prompt, "entry": entry, "turn": 7}


static func _trait(id: String, name: String, type: String, kind: String = "skill",
		checked: bool = false) -> Dictionary:
	return {"id": id, "name": name, "kind": kind, "type": type, "checked": checked, "lost": false}


static func _traditions() -> Array:
	return [_trait("tides", "Tidal Arithmetic", "magical", "tradition"),
			_trait("book", "Patient Book-Magic", "magical", "tradition", true)]


## The id begins with "r" for a Relationship or "p" for a Project.
static func _container(id: String, entries: Array, name: String = "") -> Dictionary:
	return {"id": id, "name": name if name != "" else "Name of " + id, "entries": entries,
			"kind": "relationship" if id[0] == "r" else "project", "state": "active"}


## Without a kind, the id says it.
static func _entry(id: String, text: String, state: String, container_id: String,
		kind: String = "") -> Dictionary:
	return {"id": id, "text": text, "kind": kind if kind != "" else id.get_slice("_", 0),
			"state": state, "container_id": container_id}


## A record with these containers, each id with its number of entries.
static func _record(containers: Dictionary, slots: int = 5) -> Dictionary:
	var made := {"traits": [], "containers": [], "entries": [], "archive": [], "slots": slots}
	made["traits"].append({"id": "orla", "name": "Orla", "kind": "character", "type": "magical",
			"disposition": "neutral", "alive": true, "is_heir": false, "became_wizard": true})
	for id: String in containers:
		var ids := []
		for i: int in containers[id]:
			ids.append("%s_%d" % [id, i + 1])
			made["entries"].append(_entry(ids[-1], "Text %d of %s." % [i + 1, id], "active", id,
					"encounter" if id[0] == "r" else "experiment"))
		made["containers"].append(_container(id, ids))
	return made


## The record of succession.md, 11.2, once the Skill of the first wizard is lost. The first
## entries of the ready-made wizard have made-up texts.
static func _record_of_11() -> Dictionary:
	var made := _record({})
	made["traits"].append(_trait("skill_1", "Listen Through Walls", "magical", "skill", true))
	made["traits"][-1]["lost"] = true
	made["traits"].append(_trait("patient_book_magic", "Patient Book-Magic", "magical", "tradition", true))
	made["archive"].append("encounter_1")
	made["entries"].append(_entry("encounter_1", "Orla sells me a jar of quiet at the night market.",
			"archived", "relationship_1"))
	for row: Array in [
		["family", "Family", "relationship", ["chalk_on_the_floorboards", "encounter_2"]],
		["the_office", "The Office", "relationship", ["a_report_i_forgot", "encounter_3"]],
		["learn_to_read_the_grimoire", "Learn to Read the Grimoire", "project",
			["until_the_ink_moves", "experiment_2"]],
		["prove_it_was_real", "Prove It Was Real", "project", ["warding_an_empty_room", "experiment_1"]],
		["project_1", "Starve the Lodger", "project", ["experiment_3", "experiment_4"]],
	]:
		made["containers"].append({"id": row[0], "name": row[1], "kind": row[2], "entries": row[3],
				"state": "active"})
		for id: String in row[3]:
			made["entries"].append(_entry(id, TEXTS[id], "active", row[0],
					"encounter" if row[2] == "relationship" else "experiment"))
	return made


## Loses these containers with their entries, and returns the events of it.
static func _lose(record: Dictionary, ids: Array) -> Array:
	var events := []
	for id: String in ids:
		var container := Wording.find_by_id(record["containers"], id)
		events.append(_container_event(id, "lost"))
		for entry_id: String in container["entries"]:
			Wording.find_by_id(record["entries"], entry_id)["state"] = "lost"
			events.append(_moved(entry_id, "lost"))
		container["entries"] = []
		container["state"] = "lost"
	return events


## Puts a pending entry in a new container.
static func _put(record: Dictionary, entry_id: String, id: String, name: String) -> void:
	record["containers"].append(_container(id, [entry_id], name))
	Wording.find_by_id(record["entries"], entry_id).merge({"state": "active", "container_id": id}, true)


static func _wizard_event(number: int, change: String) -> Dictionary:
	return {"event": "wizard", "number": number, "change": change}


static func _trait_event(id: String, action: String) -> Dictionary:
	return {"event": "trait", "id": id, "action": action}


static func _moved(id: String, change: String) -> Dictionary:
	return {"event": "entry", "id": id, "change": change}


static func _container_event(id: String, change: String) -> Dictionary:
	return {"event": "container", "id": id, "change": change}


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
