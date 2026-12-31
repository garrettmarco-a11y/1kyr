extends RefCounted
## Creations that are saved to a file and gone on with, up to the game that begins.
## Case numbers are those of hub/specs/save-and-resume.md, section 12. What "reload"
## does and checks is in test_saved_game_reload.gd.

const Shared := preload("res://tests/test_game.gd")
const State := preload("res://tests/test_game_state.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Games := preload("res://tests/test_saved_game.gd")
const Making := Reload.Making

var _script_errors := Shared.ScriptErrors.new()


## A creation at this question, or at "review", with every question before answered.
func _at(id: String) -> Making:
	var draft: Dictionary = CreationData.full_draft() if id == "review" \
			else CreationData.at(id).c.draft()
	var m := Making.new(Reload.ritual(), 1, draft)
	m.is_open(id)
	return m


## The wizard of wizard-creation.md, section 12, from the first question to the end.
func test_case_29_a_created_wizard_with_a_reload_after_every_action() -> String:
	var m := Making.new(Reload.ritual(), 7)
	var open := Making.new(Reload.ritual(), 7)
	m.reload()
	for row: Dictionary in CreationData.ROWS:
		m.play(row)
		open.play(row)
		m.reload()
		m.eq("everything after %s" % row["at"], m.look(), open.look())
	if m.finish() != "":
		return m.finish()
	var p := m.begin_game()
	var never_closed := open.begin_game()
	p.reload()
	p.eq("wizard", p.g.wizard(), CreationData.WIZARD)
	p.eq("history", p.g.history(), CreationData.lines_in_play())
	var answers := RandomNumberGenerator.new()
	answers.seed = 29
	var problems := Games.play_both(p, never_closed, answers)
	p.problems.clear()
	p.eq("the history begins with", p.g.history().slice(0, 4), CreationData.lines_in_play())
	return problems + p.finish()


func test_case_30_each_question_open_in_turn() -> String:
	var problems := ""
	for id: String in CreationData.IDS + ["review"]:
		var m := _at(id)
		m.reload()
		m.is_open(id)
		m.eq("number of questions", m.c.questions().size(), 17)
		problems += m.finish()
	return problems


func test_case_30_a_new_creation() -> String:
	var m := Making.new(Reload.ritual())
	m.reload()
	m.is_open("name")
	m.eq("draft", m.c.draft(), {"open": "name", "answers": {}})
	return m.finish()


func test_case_31_an_earlier_question_is_open() -> String:
	var m := _at("review")
	m.go("skill_2")
	m.reload()
	m.is_open("skill_2")
	m.eq("filled with", m.c.current_question()["answer"], CreationData.DRAFT_ROW_22["answers"]["skill_2"])
	return m.finish()


func test_case_32_the_line_about_reading_again() -> String:
	var m := _at("entry_2")
	m.reload()
	m.eq("before", m.screen, {"reread_entries": false})
	m.go("character_1")
	m.say({"name": "Tomas Reiker", "disposition": "friendly"})
	m.reload()
	m.eq("after renaming", m.screen, {"reread_entries": true})
	m.say({"kind": "encounter", "text": "He is Reiker now.", "container_name": "The Pier"})
	m.reload()
	m.eq("after the next answer", m.screen, {"reread_entries": false})
	return m.finish()


func test_case_34_begin() -> String:
	var m := _at("review")
	m.reload()
	var p := m.begin_game()
	p.reload()
	p.ready(0)
	p.eq("marker", p.g.marker(), 1)
	p.eq("history", p.g.history(), CreationData.lines_in_play())
	var data: Dictionary = p.disk.files.look()["data"]
	p.eq("phase and draft in the file", [data["phase"], data["draft"]], ["game", null])
	p.eq("wizard in the file", data["wizard"], CreationData.WIZARD)
	return p.finish()


func test_case_35_creation_does_not_change_the_first_roll() -> String:
	var m := Making.new(Reload.ritual(), 1)
	m.say({"name": "Ines"})
	m.say({"text": "Ines keeps the night ferry office."})
	m.is_open("character_1")
	m.reload()
	m.fill()
	var p := m.begin_game()
	var rolled: Dictionary = p.roll_dice()["roll"]
	p.eq("dice", [rolled.get("forward_die"), rolled.get("back_die")], [8, 1])
	return p.finish()


func test_case_40_every_text_typed_in_creation() -> String:
	var typed := Games.typed_text()
	var m := Making.new(Reload.ritual())
	for id: String in CreationData.IDS:
		m.is_open(id)
		var value: Dictionary = CreationData.DRAFT_ROW_22["answers"][id].duplicate()
		for field: String in ["name", "text", "container_name"]:
			if value.has(field):
				value[field] = typed
		m.say(value)
		m.reload()
		m.eq("answer to " + id, m.answer_of(id), value)
	var p := m.begin_game()
	p.reload()
	var wizard: Dictionary = p.g.wizard()
	p.eq("name and concept", [wizard["name"], wizard["concept"]], [typed, typed])
	var record: Dictionary = p.g.record()
	for item: Dictionary in record["traits"] + record["containers"]:
		p.eq("name of " + item["id"], item["name"], typed)
	for item: Dictionary in record["entries"] + p.g.history():
		p.eq("text of " + item["id"], item["text"], typed)
	return p.finish()


## Case 78, for the limits that concern creation.
func test_case_78_limits_of_its_own() -> String:
	var m := Making.new(Reload.ritual(), 1, {}, {"TRAIT_NAME_MAX_LENGTH": 90, "ENTRY_TEXT_MAX_LENGTH": 600})
	m.reload()
	m.refused({"name": "a".repeat(91)}, "name_too_long", "name")
	m.say({"name": "a".repeat(90)})
	m.reload()
	m.fill()
	m.go("entry_1")
	m.reload()
	m.refused({"text": "a".repeat(601), "container_name": "Box"}, "text_too_long", "text")
	m.say({"text": "a".repeat(600), "container_name": "Box"})
	m.reload()
	var p := m.begin_game()
	p.reload()
	p.eq("limit of the game", p.g.limits()["ENTRY_TEXT_MAX_LENGTH"], 600)
	return p.finish()


# --- A draft that is refused ---


func test_a_refused_draft_cannot_be_overlooked() -> String:
	var m := _at("skill_2")
	var nothing := {
		"error": "bad_draft", "phase": null, "creation": null, "game": null, "pack": null,
		"limits": null, "screen": null,
	}
	var generator := Reload.Disk.other_generator()
	var before := [generator.seed, generator.state]
	for draft: Variant in [{}, null, {"open": "review", "answers": {}},
			{"open": "name", "answers": {"name": {"name": ""}}}]:
		var data := m.data()
		data["draft"] = draft
		m.eq("going on from %s" % [draft], SavedGame.go_on(data, generator), nothing)
		m.eq("generator", [generator.seed, generator.state], before)
		m.eq("start screen", SavedGame.about(data), {
			"kind": "creation", "position": 0, "positions": 0, "name": "", "count": 0, "limit": null,
		})
	# The fields are the same as those of a good one.
	var good := SavedGame.go_on(m.data(), generator).keys()
	m.eq("fields", good, nothing.keys())
	return m.finish()


# --- Copies ---


func test_changing_the_data_changes_no_creation() -> String:
	var helper := State.new()
	var m := _at("entry_3")
	var before := m.look()
	var data := m.data()
	var generator := Reload.Disk.other_generator()
	var back := SavedGame.go_on(data, generator)
	m.eq("data after going on", data, before["saved"])
	helper._spoil(data)
	m.eq("the creation it was taken from", m.look(), before)
	m.eq("what came with the other", [back["pack"], back["limits"], back["screen"]],
			[before["pack"], before["limits"], before["screen"]])
	var other := Making.new(back["pack"].duplicate(true), 1, before["draft"])
	other.c = back["creation"]
	other.rng = generator
	other.screen = back["screen"].duplicate(true)
	m.eq("the creation made from it", other.look(), before)
	for part: String in ["pack", "limits", "screen"]:
		helper._spoil(back[part])
	m.eq("after changing what came with it", other.look(), before)
	m.fill()
	m.eq("after going on with the first", other.look(), before)
	return m.finish() + other.finish() + helper._script_errors.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
