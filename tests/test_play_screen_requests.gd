extends RefCounted
## The play screen: the prompt's steps, single requests, refused answers and the
## choice that ends the game. Case numbers are those of
## hub/specs/play-screen.md, section 13.2.

const Shared := preload("res://tests/test_play_screen.gd")
const SENTENCE := Shared.SENTENCE
const WRITE := Shared.WRITE
const WRITE_ENCOUNTER := Shared.WRITE_ENCOUNTER
const WRITE_EXPERIMENT := Shared.WRITE_EXPERIMENT
const CHECK := Shared.CHECK
const GAIN := Shared.GAIN
const LOSE_RESOURCE := {"kind": "lose_resource"}
const LOSE_RELATIONSHIP := {"kind": "lose_container", "container_kind": "relationship"}
const MOVE := {
	"kind": "move_entry", "entry_kind": "experiment", "from": ["active", "archived"], "up_to": 2,
}

var _script_errors := Shared.Errors.new()


# --- Steps ---


func test_case_11_marks() -> String:
	var p := Shared.rolled([GAIN, CHECK, WRITE_ENCOUNTER])
	p.eq("first", p.statuses(), ["Now", "Waiting", "Waiting"])
	p.type("NameBox", "Hum")
	p.choose("TypeChoice", "Mundane")
	p.press("SendButton")
	p.eq("second", p.statuses(), ["Done", "Now", "Waiting"])
	p.pick("read_the_room")
	p.eq("third", p.statuses(), ["Done", "Done", "Now"])
	p.write(SENTENCE)
	p.eq("the same step", p.statuses(), ["Done", "Done", "Now"])
	p.pick("family")
	p.eq("all", p.statuses(), ["Done", "Done", "Done"])
	return p.finish()


func test_the_step_marked_now_has_a_border() -> String:
	var p := Shared.rolled([GAIN, CHECK])
	var borders := []
	for row: String in ["Step1", "Step2"]:
		borders.append(p.node(row).get_theme_stylebox("panel").border_color.a > 0.0)
	p.eq("borders", borders, [true, false])
	return p.finish()


func test_case_12_condition_and_optional_skipped() -> String:
	var p := Shared.rolled([
		{"kind": "condition", "when": "project_completed", "steps": [GAIN]},
		{"kind": "optional", "steps": [CHECK]}, GAIN])
	p.has_line("RequestArea", "You may do this:")
	p.has_line("RequestArea", "No, skip it")
	p.pick("no")
	p.eq("marks", p.statuses(), ["Skipped: no Project was completed on this visit.",
			"Skipped: you chose not to.", "Now"])
	p.has_line("RequestArea", "Skipped: You may: check a Skill.")
	return p.finish()


func test_case_13_second_tradition_and_closing_entry() -> String:
	var lose := {"kind": "lose_tradition"}
	var p := Shared.rolled([lose, lose])
	p.eq("rows before", p.statuses(), ["Now", "Waiting"])
	p.pick("patient_book_magic")
	p.eq("marks", p.statuses(), ["Done", "Skipped: you have no Tradition to lose.", "Now"])
	p.eq("closing", p.lines("Step3"), ["3.", "Now", "Write about this prompt"])
	p.has_line("RequestArea", "Skipped: Lose a Tradition.")
	return p.finish()


func test_case_14_somebody_fits_already() -> String:
	var p := Shared.rolled([{"kind": "create_character", "type": "mundane",
			"disposition": "friendly", "if_none_fits": true}, WRITE])
	p.eq("marks", p.statuses(), ["Done. You already have one.", "Now"])
	return p.finish()


# --- Costs and choices ---


func test_case_15_a_tradition_is_an_alternative() -> String:
	var p := Shared.rolled([CHECK])
	p.eq("request", p.lines("Options"), ["Check: Read the Room (Mundane)",
			"Check: Work Through the Night (Mundane)", "Check: Draw a Warding Circle (Magical)",
			"Or pay with one of these instead:", "Check: Patient Book-Magic (Tradition, Magical)"])
	return p.finish()


func test_case_16_nothing_left_of_the_kind_asked_for() -> String:
	var wizard := Shared.ritual_wizard()
	wizard["skills"] = []
	wizard["traditions"] = []
	wizard["resources"] = [wizard["resources"][0]]
	var p := Shared.rolled([CHECK], wizard)
	p.eq("request", p.lines("Options"), [
			"You have nothing left of the kind asked for. Pay with one of these instead:",
			"Lose: A Rented Apartment (Resource, Mundane, stationary)"])
	return p.finish()


func test_case_17_two_picks() -> String:
	var p := Shared.rolled([{"kind": "choice", "pick": 2, "options": [[CHECK], [LOSE_RESOURCE]]}])
	p.has_line("RequestArea", "Pick 2.")
	p.pick(2)
	p.pick("fountain_pen")
	p.has_line("RequestArea", "Pick 1 more.")
	p.has_line("RequestArea", "My Grandmother's Fountain Pen is lost.")
	return p.finish()


func test_case_24_checked_and_lost() -> String:
	var p := Shared.rolled([CHECK, LOSE_RESOURCE, {"kind": "lose_skill"}])
	p.pick("read_the_room")
	p.pick("savings_account")
	p.pick("read_the_room")
	p.has_line("RecordSheet", "LOST Read the Room - Mundane, checked")
	p.has_line("RecordSheet", "LOST A Modest Savings Account - Mundane")
	return p.finish()


func test_case_22_killing_the_heir() -> String:
	var p := Shared.rolled([{"kind": "kill_character"}])
	p.has_line("RequestArea", "Who is killed?")
	p.pick("wren")
	p.eq("no confirmation", p.node("GoBackButton"), null)
	p.has_line("RecordSheet",
			"DEAD Wren, a bookseller's apprentice - Magical, friendly, Heir, killed")
	return p.finish()


# --- Writing and placing ---


func test_case_07_the_writing_box() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER])
	p.eq("empty", p.node("WritingBox").text, "")
	p.eq("count", p.node("CharacterCount").text, "0 of 500 characters")
	for text: String in ["", "   "]:
		p.retype("WritingBox", text)
		p.press("SendButton")
		p.eq("line", p.node("ErrorLine").text, "Not accepted: Write something first.")
		p.eq("text", p.node("WritingBox").text, text)
	p.retype("WritingBox", "a".repeat(501))
	p.eq("count", p.node("CharacterCount").text, "501 of 500 characters: 1 too many")
	p.press("SendButton")
	p.eq("line", p.node("ErrorLine").text,
			"Not accepted: That is too long. The limit is 500 characters.")
	p.eq("whole text", p.node("WritingBox").text, "a".repeat(501))
	p.eq("history", p.screen.game.history(), [])
	p.node("WritingBox").grab_focus()
	p.key(KEY_BACKSPACE)
	p.eq("count", p.node("CharacterCount").text, "500 of 500 characters")
	p.press("SendButton")
	p.has_line("RequestArea", "a".repeat(500))
	p.eq("the line is gone", p.node("ErrorLine").text, "")
	return p.finish()


func test_case_21_giving_up_one_of_two_relationships() -> String:
	var p := Shared.rolled([LOSE_RELATIONSHIP])
	p.pick("family")
	p.eq("no confirmation", p.node("GoBackButton"), null)
	p.has_line("RequestArea", "Family is being given up. Save one entry to the Archive?")
	p.eq("answers", p.shown_answers(), ["chalk_on_the_floorboards", "none"])
	p.pick("chalk_on_the_floorboards")
	p.has_line("RequestArea", "Family is given up.")
	p.has_line("RequestArea", "An entry is saved to the Archive.")
	p.has_line("RecordSheet", "1 of 4 entries")
	return p.finish()


func test_case_23_no_room() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER],
			Shared.wizard_with({"ra": 3, "rb": 3, "rc": 3, "pa": 1, "pb": 1}))
	p.write(SENTENCE)
	p.eq("request", p.lines("RequestArea").slice(0, 2), [
			"There is no room for this. Give up one Project or Relationship first.", SENTENCE])
	p.pick("pa")
	p.pick("none")
	p.has_line("RequestArea", "Which Relationship does this go in?")
	p.eq("only a new one", p.shown_answers(), ["new"])
	p.eq("focus", p.focus(), p.node("NameBox"))
	p.new_place("Somewhere new")
	p.has_line("RecordSheet", "Relationship: Somewhere new (1 of 3)")
	return p.finish()


func test_case_25_completing_a_project() -> String:
	var p := Shared.rolled([WRITE_EXPERIMENT], Shared.wizard_with({"ra": 1, "pa": 2}))
	p.write(SENTENCE)
	p.eq("free before", p.lines("RecordSheet").count("Free slot"), 3)
	p.pick("pa")
	p.has_line("RequestArea", "Name of pa is complete. Its slot is free.")
	p.eq("free after", p.lines("RecordSheet").count("Free slot"), 4)
	var sheet := p.lines("RecordSheet")
	var at := sheet.find("Completed Projects")
	p.eq("completed", sheet.slice(at + 1, at + 5),
			["Project: Name of pa", "Text 1 of pa.", "Text 2 of pa.", SENTENCE])
	return p.finish()


func test_moving_shows_the_moves_left() -> String:
	var p := Shared.rolled([MOVE])
	p.has_line("RequestArea", "2 moves left.")
	p.pick("until_the_ink_moves")
	p.pick("prove_it_was_real")
	p.has_line("RequestArea", "1 move left.")
	p.has_line("RequestArea", "Your Experiment is in Prove It Was Real.")
	p.pick("none")
	p.eq("mark", p.statuses()[0], "Done")
	return p.finish()


# --- The choice that ends the game ---


## The last Relationship, with an Heir.
func _last_relationship() -> Shared.Play:
	return Shared.rolled([LOSE_RELATIONSHIP], Shared.wizard_with({"ra": 1, "pa": 1}))


func test_case_18_the_warning() -> String:
	var p := _last_relationship()
	p.has("RequestArea", "Give up the Relationship Name of ra - THIS ENDS THE GAME")
	var request: Dictionary = p.screen.game.request()
	var record: Dictionary = p.screen.game.record()
	p.pick("ra")
	p.eq("warning", p.lines("RequestArea"), ["This ends the game.",
			"Name of ra is your last Relationship. Without one, your wizard loses touch with"
			+ " reality and the line ends, even with an Heir.",
			"Go back", "Give it up and end the game", ""])
	p.eq("request", p.screen.game.request(), request)
	p.eq("record", p.screen.game.record(), record)
	p.eq("focus", p.focus(), p.node("GoBackButton"))
	p.eq("Options", p.node("Options"), null)
	return p.finish()


func test_case_19_going_back() -> String:
	var p := _last_relationship()
	var before := p.everything()
	var request: Dictionary = p.screen.game.request()
	for back: Callable in [p.press.bind("GoBackButton"), p.key.bind(KEY_ESCAPE)]:
		p.pick("ra")
		back.call()
		p.eq("screen", p.everything(), before)
		p.eq("request", p.screen.game.request(), request)
		p.eq("focus", p.focus(), p.option("ra"))
	return p.finish()


func test_case_20_ending_the_game() -> String:
	var p := _last_relationship()
	p.pick("ra")
	p.press("EndGameButton")
	p.has_line("RequestArea", "Name of ra is being given up. Save one entry to the Archive?")
	p.pick("none")
	p.check("at the end")
	p.has_line("EndArea", "On prompt 1, first entry you gave up your last Relationship."
			+ " Your wizard lost touch with reality.")
	return p.finish()


# --- Refused answers (7.4) ---


## Sends what is in the form and expects a refusal that changes nothing else.
func _refused(p: Shared.Play, line: String) -> void:
	var game = p.screen.game
	var record: Dictionary = game.record()
	var request: Dictionary = game.request()
	p.node("SendButton").grab_focus()
	p.node("ErrorLine").text = ""
	var before := p.everything()
	p.key(KEY_ENTER)
	p.eq("line", p.node("ErrorLine").text, "Not accepted: " + line)
	p.eq("focus", p.focus(), p.node("SendButton"))
	p.eq("record", game.record(), record)
	p.eq("request", game.request(), request)
	p.node("ErrorLine").text = ""
	p.eq("typed, ticked and chosen", p.everything(), before)
	p.node("ErrorLine").text = "Not accepted: " + line


func _accepted(p: Shared.Play) -> void:
	var request: Dictionary = p.screen.game.request()
	p.press("SendButton")
	p.eq("still the same request", p.screen.game.request() == request, false)
	p.has_not("RequestArea", "Not accepted")


func test_case_08_no_type_chosen() -> String:
	var p := Shared.rolled([GAIN])
	p.type("NameBox", "Hum")
	_refused(p, "Choose Mundane or Magical.")
	p.eq("name", p.node("NameBox").text, "Hum")
	p.choose("TypeChoice", "Magical")
	_accepted(p)
	return p.finish()


func test_refused_names_of_traits() -> String:
	var p := Shared.rolled([{"kind": "gain_resource"}])
	p.choose("TypeChoice", "Mundane")
	p.press_button(p.node("StationaryBox"))
	p.eq("ticked", p.node("StationaryBox").button_pressed, true)
	_refused(p, "Give it a name first.")
	p.type("NameBox", "b".repeat(81))
	_refused(p, "That name is too long. The limit is 80 characters.")
	p.eq("whole name", p.node("NameBox").text, "b".repeat(81))
	p.retype("NameBox", "b".repeat(80))
	_accepted(p)
	p.has_line("RecordSheet", "b".repeat(80) + " - Mundane, stationary")
	return p.finish()


func test_refused_characters() -> String:
	var p := Shared.rolled([{"kind": "create_character"}])
	var line := "Choose a type and a disposition. Only a Magical Character can be the Heir."
	_refused(p, "Give it a name first.")
	p.type("NameBox", "c".repeat(81))
	_refused(p, "That name is too long. The limit is 80 characters.")
	p.retype("NameBox", "Ada")
	_refused(p, line)
	p.choose("TypeChoice", "Mundane")
	_refused(p, line)
	p.choose("DispositionChoice", "Hostile")
	p.press_button(p.node("HeirBox"))
	_refused(p, line)
	p.eq("ticked", p.node("HeirBox").button_pressed, true)
	p.choose("TypeChoice", "Magical")
	_accepted(p)
	p.has_line("RecordSheet", "Ada - Magical, hostile, Heir")
	return p.finish()


func test_refused_places_and_texts() -> String:
	var p := Shared.rolled([WRITE_ENCOUNTER])
	_refused(p, "Write something first.")
	p.type("WritingBox", "d".repeat(501))
	_refused(p, "That is too long. The limit is 500 characters.")
	p.retype("WritingBox", SENTENCE)
	_accepted(p)
	_refused(p, "Give it a name first.")
	p.type("NameBox", "e".repeat(81))
	_refused(p, "That name is too long. The limit is 80 characters.")
	p.retype("NameBox", "Elsewhere")
	_accepted(p)
	return p.finish()


## Ordinary use never gets here, so the answer is sent past the controls.
func test_any_other_refusal_builds_the_controls_again() -> String:
	var p := Shared.rolled([CHECK])
	var old := p.option("read_the_room")
	p.screen._send("nobody")
	p.eq("line", p.node("ErrorLine").text, "Not accepted: That cannot be done now.")
	p.eq("built again", p.option("read_the_room") == old, false)
	p.check("after the refusal")
	p.pick("read_the_room")
	p.has_not("RequestArea", "Not accepted")
	return p.finish()


func test_forms_start_empty() -> String:
	var p := Shared.rolled([{"kind": "create_character"}, {"kind": "gain_tradition"}])
	p.eq("name", [p.node("NameBox").text, p.node("NameBox").placeholder_text], ["", ""])
	for choice: String in ["TypeChoice", "DispositionChoice"]:
		for button: Button in p.node(choice).get_children():
			p.eq(button.text, button.button_pressed, false)
	p.eq("heir", p.node("HeirBox").button_pressed, false)
	p.answer_any()
	p.has_line("RequestArea", "Name your new Tradition")
	p.eq("a Tradition has no type choice", p.node("TypeChoice"), null)
	p.has_not("RequestArea", "Type")
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
