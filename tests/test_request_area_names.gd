extends RefCounted
## The parts of the request area and their names, by hub/specs/play-screen.md, sections
## 7.3 and 23.4, with requests and records written by hand; and the note about the Heir,
## by hub/specs/succession.md, section 10.5. Case numbers are those of section 13.2 of
## play-screen.md.

const Errors := preload("res://tests/test_game.gd").ScriptErrors
const Shared := preload("res://tests/test_play_screen.gd")
const LIMITS := {
	"MAX_ACTIVE_CONTAINERS": 5, "MAX_ENTRIES_PER_CONTAINER": 3, "TRAIT_NAME_MAX_LENGTH": 80,
	"CONTAINER_NAME_MAX_LENGTH": 80, "ENTRY_TEXT_MAX_LENGTH": 500,
}
const PACK_TEXT := "Your new wizard has %s, {0} and [b]the Archive[/b]."
const HAPPENED: Array[String] = ["%s is gained.", "[b]Hum[/b] is lost."]
const NOTHING: Array[String] = []
const ORDER := ["HappenedLines", "SuccessionText", "QuestionHeading", "QuestionNotes"]
const HEIR_NOW := "Wren is the Heir now."
const NO_HEIR := "You have no Heir. If you die without one, the line ends."

var _script_errors := Errors.new()


# --- The names of 23.4 ---


## Every kind of request, with what each shows below the notes.
func test_every_request_has_the_names_in_their_order() -> String:
	var rows := _requests()
	for succession_text: String in ["", PACK_TEXT]:
		for happened: Array[String] in [HAPPENED, NOTHING]:
			for row: Array in rows:
				var area := _area()
				var words := _words(row[0], row[1])
				if succession_text == "":
					area.show_request(happened, row[0], words, LIMITS)
				else:
					area.show_request(happened, row[0], words, LIMITS, succession_text)
				var expected: Array = ORDER + row[2] + ["ErrorLine"]
				if succession_text == "":
					expected.erase("SuccessionText")
				var problem := _same("names", _named(area, expected + ["SuccessionText"]), expected)
				if problem == "":
					problem = _same("lines", [_texts(area, "HappenedLines"), _texts(area, "QuestionNotes")],
							[Array(happened), words["lines"].map(
								func(line: Dictionary) -> String: return line["text"])])
				if problem == "":
					problem = _same("question", _node(area, "QuestionHeading").text, words["question"])
				if problem == "" and succession_text != "":
					problem = _same("text", _node(area, "SuccessionText").text, PACK_TEXT)
				if problem == "":
					problem = _same("focus", area.get_viewport().gui_get_focus_owner(), area.controls()[0])
				area.free()
				if problem != "":
					return "%s: %s" % [row[0]["kind"], problem]
	return ""


## Nothing is left over from the question before, and the names are exact each time.
func test_the_next_question_replaces_everything() -> String:
	var area := _area()
	var problem := ""
	for row: Array in _requests():
		area.show_request(HAPPENED, row[0], _words(row[0], row[1]), LIMITS, PACK_TEXT)
		if problem == "":
			problem = _same(row[0]["kind"], _named(area, ORDER), ORDER)
	area.show_ready(HAPPENED, true, "")
	if problem == "":
		problem = _same("ready", [_named(area, ORDER), _texts(area, "HappenedLines")],
				[["HappenedLines"], Array(HAPPENED)])
	area.show_age_list(HAPPENED, [])
	if problem == "":
		problem = _same("age list", [_named(area, ORDER), _texts(area, "HappenedLines")],
				[["HappenedLines"], Array(HAPPENED)])
	area.free()
	return problem


## A holder without lines, and a text that is left out, take no room.
func test_empty_parts_leave_no_gap() -> String:
	var row: Array = _requests()[0]
	var problem := ""
	for has_text: bool in [false, true]:
		var area := _area()
		area.size = Vector2(600, 400)
		area.show_request(NOTHING, row[0], _words(row[0], row[1]), LIMITS, PACK_TEXT if has_text else "")
		for i: int in 2:
			await area.get_tree().process_frame
		var heading := _node(area, "QuestionHeading").get_global_rect()
		var first := _node(area, "SuccessionText").get_global_rect() if has_text else heading
		if problem == "":
			problem = _same("the first line", first.position.y - area.global_position.y,
					float(RequestArea.OUTLINE_ROOM))
		if problem == "" and has_text:
			problem = _same("the question", heading.position.y - first.end.y, float(UiParts.GAP))
		if problem == "":
			problem = _same("the options", _node(area, "Options").global_position.y - heading.end.y,
					float(UiParts.GAP))
		area.free()
	return problem


## Case 102: a type that the step fixes is a text with a name.
func test_case_102_a_fixed_type() -> String:
	var rows := [
		[_request("create_trait", {"trait_kind": "skill", "type": "magical"}), "Magical"],
		[_request("create_trait", {"trait_kind": "resource", "type": "mundane"}), "Mundane"],
		[_request("create_trait", {"trait_kind": "skill", "type": ""}), ""],
		[_request("create_trait", {"trait_kind": "tradition", "type": "magical"}), null],
		[_character({"type": "mundane"}), "Mundane"],
		# A disposition that is fixed has no such name.
		[_character({"disposition": "hostile"}), ""],
	]
	for row: Array in rows:
		var area := _area()
		area.show_request(NOTHING, row[0], _words(row[0], {}), LIMITS)
		var expected := []
		if row[1] != null:
			expected = ["TypeChoice"] if row[1] == "" else ["FixedType"]
		var problem := _same("%s" % row[0], _named(area, ["FixedType", "TypeChoice"]), expected)
		if problem == "" and expected == ["FixedType"]:
			problem = _same("text", _node(area, "FixedType").text, row[1])
		area.free()
		if problem != "":
			return problem
	return ""


# --- HeirNote (7.3 and succession.md, 10.5) ---


## Case 110 has the second of these on the screen. Each row: what is changed about Wren,
## the note with succession data, and the line without.
func test_case_110_the_note_about_the_heir() -> String:
	var rows := [
		["an Heir", {}, HEIR_NOW, HEIR_NOW],
		["none", {"is_heir": false}, NO_HEIR, ""],
		["a dead one", {"alive": false}, NO_HEIR, ""],
		["one who became the wizard", {"is_heir": false, "became_wizard": true}, NO_HEIR, ""],
		["an odd name", {"name": "%s {0} [b]W[/b]"}, "%s {0} [b]W[/b] is the Heir now.",
			"%s {0} [b]W[/b] is the Heir now."],
	]
	for row: Array in rows:
		var record := _record()
		record["traits"][0].merge(row[1], true)
		var problem := _heir_note(_character(), record, row[2], row[3])
		if problem != "":
			return "%s: %s" % [row[0], problem]
	# After a succession a new Heir is named, not the one before.
	var record := _record()
	record["traits"][0].merge({"is_heir": false, "became_wizard": true}, true)
	record["traits"].append(record["traits"][0].merged(
			{"id": "orla", "name": "Orla", "is_heir": true, "became_wizard": false}, true))
	return _heir_note(_character(), record, "Orla is the Heir now.", "Orla is the Heir now.")


## Without the tick box there is no note, whatever game it is.
func test_no_note_where_nobody_can_be_the_heir() -> String:
	var problem := _heir_note(_character({"may_be_heir": false}), _record(), "", "")
	if problem == "":
		problem = _heir_note(_request("create_trait", {"trait_kind": "resource", "type": ""}),
				_record(), "", "")
	return problem


func _heir_note(request: Dictionary, record: Dictionary, with_data: String, without: String) -> String:
	for has_succession: bool in [true, false]:
		var area := _area()
		var words: Dictionary
		if has_succession:
			words = Wording.request_words(request, {}, record, LIMITS, true)
			area.show_request(NOTHING, request, words, LIMITS, "", true)
		else:
			words = Wording.request_words(request, {}, record, LIMITS)
			area.show_request(NOTHING, request, words, LIMITS)
		var expected := with_data if has_succession else without
		var note := _node(area, "HeirNote")
		var problem := _same("the words", words["tick_note"], expected)
		if problem == "":
			problem = _same("HeirNote, data %s" % has_succession, note.text if note != null else "",
					with_data if has_succession else "")
		if problem == "" and expected != "":
			# Under the tick box, one level in, also where it has no name.
			var box := _node(area, "HeirBox")
			var under: Label = box.get_parent().get_child(box.get_index() + 1)
			problem = _same("under the box", [under.text,
					under.get_theme_stylebox("normal").content_margin_left], [expected, float(UiParts.INDENT)])
		area.free()
		if problem != "":
			return problem
	return ""


# --- In a game ---


## The play screen does not pass the new arguments yet, and shows what it did before.
func test_a_game_has_the_names_and_no_heir_note() -> String:
	var p := Shared.rolled([{"kind": "create_character", "type": "magical"}, Shared.CHECK])
	p.eq("names", _named(p.node("RequestArea"), ORDER + ["FixedType", "HeirBox", "HeirNote"]),
			["HappenedLines", "QuestionHeading", "QuestionNotes", "FixedType", "HeirBox"])
	p.has_line("RequestArea", HEIR_NOW)
	p.type("NameBox", "Orla")
	p.choose("DispositionChoice", "Neutral")
	p.press("SendButton")
	p.eq("happened", p.lines("HappenedLines"), ["Orla is created."])
	p.eq("question", p.node("QuestionHeading").text, "Check a Skill")
	p.pick("read_the_room")
	p.eq("happened", p.lines("HappenedLines"), ["Read the Room is checked."])
	return p.finish()


# --- Data ---


## [request, the step it comes from, the names below the notes] for every kind there is.
func _requests() -> Array:
	var check := {"kind": "check_skill"}
	var form := ["NameBox", "TypeChoice"]
	var options := ["Options"]
	return [
		[_request("pay_cost", {"step_kind": "check_skill", "options": [
			{"id": "hum", "action": "check", "substitute": false}]}), check, options],
		[_request("choose_option", {"step_kind": "choice", "picks_left": 1, "options": [
			{"number": 1, "step_kinds": ["check_skill"]}]}),
			{"kind": "choice", "pick": 1, "options": [[check]]}, options],
		[_request("accept_optional", {"step_kind": "optional", "step_kinds": ["check_skill"],
			"options": ["yes", "no"]}), {"kind": "optional", "steps": [check]}, options],
		[_request("choose_trait", {"step_kind": "uncheck",
			"options": [{"id": "hum", "action": "uncheck"}]}), {}, options],
		[_request("uncheck_after_completion", {"project_id": "prove_it", "options": ["hum", "none"]}),
			{}, options],
		[_request("choose_entry_kind", {"options": ["experiment", "encounter"]}), {}, options],
		[_request("choose_entry", {"step_kind": "move_entry", "moves_left": 2, "options": ["ward", "none"]}),
			{"kind": "move_entry"}, options],
		[_request("give_up_container", {"no_room": true, "entry_id": "ward",
			"options": [{"id": "prove_it", "ends_game": false}]}), {}, options],
		[_request("save_entry", {"container_id": "prove_it", "options": ["ward", "none"]}), {}, options],
		[_request("drop_archived", {"entry_id": "ward", "options": ["ward", "none"]}), {}, options],
		[_request("create_trait", {"trait_kind": "resource", "type": ""}), {},
			form + ["StationaryBox", "SendButton"]],
		[_character(), {}, form + ["DispositionChoice", "HeirBox", "SendButton"]],
		[_request("write_entry", {"entry_kind": "experiment"}), {},
			["WritingBox", "CharacterCount", "SendButton"]],
		[_request("place_entry", {"entry_id": "ward", "options": ["prove_it", "new"]}), {},
			["Options", "NameBox", "SendButton"]],
		[_request("keep_project", {"step_kind": "succession", "succession_step": 4, "number": 1,
			"total": 1, "options": ["prove_it"]}), {}, options],
	]


func _request(kind: String, more: Dictionary) -> Dictionary:
	return {"kind": kind, "step_kind": kind, "step": 1, "options": []}.merged(more, true)


func _character(more: Dictionary = {}) -> Dictionary:
	return _request("create_character", {"type": "", "disposition": "", "to_be_killed": false,
			"may_be_heir": true}.merged(more, true))


func _words(request: Dictionary, outer: Dictionary) -> Dictionary:
	if request["step_kind"] == "succession":
		return SuccessionWording.request_words(request, _record(), LIMITS, [], {}, {})
	return Wording.request_words(request, outer, _record(), LIMITS)


func _record() -> Dictionary:
	return {
		"traits": [
			{"id": "wren", "name": "Wren", "kind": "character", "type": "magical",
				"disposition": "friendly", "alive": true, "is_heir": true, "became_wizard": false},
			{"id": "hum", "name": "Hum", "kind": "skill", "type": "magical", "checked": false, "lost": false},
		],
		"containers": [{"id": "prove_it", "name": "Prove It Was Real", "kind": "project",
			"entries": ["ward"], "state": "active"}],
		"entries": [{"id": "ward", "text": "I ward a room.", "kind": "experiment", "state": "active",
			"container_id": "prove_it"}],
		"archive": [], "slots": 5,
	}


# --- Looking ---


func _area() -> RequestArea:
	var area := RequestArea.new()
	Shared.Play.root().add_child(area)
	return area


func _node(area: Node, node_name: String) -> Control:
	return area.find_child(node_name, true, false)


## Those of the names that are in the area, in the order they stand there.
func _named(area: Node, names: Array) -> Array:
	return area.find_children("*", "", true, false).map(
			func(node: Node) -> String: return node.name).filter(
			func(node_name: String) -> bool: return node_name in names)


func _texts(area: Node, holder: String) -> Array:
	return _node(area, holder).get_children().map(func(label: Label) -> String: return label.text)


func _same(what: String, found: Variant, expected: Variant) -> String:
	return "" if found == expected else "%s: expected %s, got %s" % [what, expected, found]


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
