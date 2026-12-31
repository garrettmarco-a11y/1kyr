extends RefCounted
## Case 128 of hub/specs/play-screen.md, section 13.2, for the record sheet, the end
## and "Continue": a game without succession data reads as it did before the line of
## wizards was shown.
##
## The texts from before are in texts_without_succession.json. write_all() wrote them
## with the program as it was at commit c976a98, the last one without the line on the
## sheet. Written again with a later one they would prove nothing. The games are those of
## version_1_saves.gd, and three with its made-up pack, so no change to the real pack
## concerns them.

const Shared := preload("res://tests/test_play_screen.gd")
const Saves := preload("res://tests/version_1_saves.gd")
const Game := preload("res://scripts/sim/game.gd")
const FILE := "res://tests/texts_without_succession.json"
## Nodes that only a game with succession data has, or a line that has lost a slot.
const NEW_NODES := ["HeirLine", "LineHeading", "WizardRow*", "SlotsBeganLine", "WriterHeading*",
		"SuccessionArea"]
## Which of the saves are played to their end. The others only show "Continue".
const PLAYED := ["before_the_first_roll", "between_two_prompts", "before_an_unpaid_cost",
		"request_drop_archived", "request_uncheck_after_completion", "ended_unpaid_cost",
		"ended_unpaid_cost_in_a_choice", "ended_last_relationship_lost", "ended_prompt_limit",
		"ended_no_entries_left", Saves.CREATED]
const NEW_CHARACTER := {"kind": "create_character", "type": "magical"}

var _script_errors := Shared.Errors.new()


## What the two parts show now.
static func _shown(p: Shared.Play) -> Dictionary:
	for name: String in NEW_NODES:
		p.eq(name, p.screen.find_children(name, "", true, false).size(), 0)
	return {"sheet": p.lines("RecordSheet"), "end": p.lines("EndArea")}


## The texts at this moment and after playing to the end.
static func _to_the_end(p: Shared.Play) -> Array:
	var texts := [_shown(p)]
	var actions := 0
	while p.screen.game.state() != "game_over" and actions < 60 and p.problems.is_empty():
		actions += 1
		if p.screen.game.state() == "ready_to_roll":
			p.press("RollButton")
		else:
			p.answer_any()
		_shown(p)
	p.eq("state", p.screen.game.state(), "game_over")
	return texts + [_shown(p)]


static func _saved(name: String, problems: Array) -> Dictionary:
	var disk := Shared.Folder.new()
	disk.write("game.sav", Saves.bytes_of(name))
	var p := Shared.Play.new(Shared.RITUAL, 1, "", disk)
	var texts := {"continue": p.node("ContinueLine").text}
	if name in PLAYED:
		p.press("ContinueButton")
		texts["shown"] = _to_the_end(p)
	_finish(name, p, problems)
	return texts


## The other Character is made the Heir if new_heir is true.
static func _new_character(wren_is_heir: bool, new_heir: bool, problems: Array) -> Dictionary:
	var pack := Saves.pack([[NEW_CHARACTER, Saves.WRITE_ENCOUNTER]], 1)
	pack["wizard"]["characters"][2]["is_heir"] = wren_is_heir
	var p := Shared.Play.new()
	p.screen.show_game(Game.new(pack, p.rng), pack)
	p.press("RollButton")
	p.node("NameBox").text = "Orla"
	p.press_button(p.node("DispositionChoice").get_child(0))
	p.node("HeirBox").button_pressed = new_heir
	p.press("SendButton")
	var texts := {"shown": _to_the_end(p)}
	_finish("a new Character", p, problems)
	return texts


static func _finish(name: String, p: Shared.Play, problems: Array) -> void:
	var problem := p.finish()
	if problem != "":
		problems.append("%s: %s" % [name, problem])


static func _texts(problems: Array) -> Dictionary:
	var texts := {}
	for name: String in Saves.names():
		texts[name] = _saved(name, problems)
	texts["new Character, Wren the Heir"] = _new_character(true, false, problems)
	texts["new Heir after Wren"] = _new_character(true, true, problems)
	texts["new Character, no Heir"] = _new_character(false, false, problems)
	return texts


## Returns what went wrong, or "". See the top of this file.
static func write_all() -> String:
	if "WizardRow" in FileAccess.get_file_as_string("res://scripts/ui/record_sheet.gd"):
		return "only the program from before the line on the sheet can write this file"
	var problems := []
	var texts := _texts(problems)
	var file := FileAccess.open(FILE, FileAccess.WRITE)
	file.store_string(JSON.stringify(texts, "\t") + "\n")
	file.close()
	return "\n".join(problems)


func test_case_128_the_texts_are_those_from_before() -> String:
	var before: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	var problems := []
	var now := _texts(problems)
	if now.keys().size() != 29 or before.size() != 29:
		problems.append("%d games now, %d before" % [now.size(), before.size()])
	for name: String in before:
		if now.get(name) != before[name]:
			problems.append("%s: expected %s, got %s" % [name, before[name], now.get(name)])
	return "\n    ".join(problems)


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
