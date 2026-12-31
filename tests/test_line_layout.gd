extends RefCounted
## The part of case 133 of hub/specs/play-screen.md, section 13.2, that is about the
## record sheet and the end: five wizards with names of 80 letters without a space on
## the sheet, and two of them at the end, at both sizes.

const Shared := preload("res://tests/test_play_screen.gd")
const Layout := preload("res://tests/test_play_screen_layout.gd")
const States := preload("res://tests/succession_states.gd")
const CAUSE := {"reason": "unpaid_cost", "step_kind": "choice", "filters": {},
		"costs": [{"kind": "check_skill"}, {"kind": "lose_resource"}]}

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()
var _name := "W".repeat(Balance.TRAIT_NAME_MAX_LENGTH)
var _text := "W".repeat(Balance.ENTRY_TEXT_MAX_LENGTH)


func test_case_133_a_sheet_with_five_wizards() -> String:
	var names := []
	names.resize(5)
	names.fill(_name)
	var problems := ""
	for still_playing: bool in [true, false]:
		var p := States.five_wizards(names, still_playing).shown()
		p.eq("rows", p.screen.find_children("WizardRow*", "", true, false).size(), 5)
		if still_playing:
			await _layout._measure(p, ["TopBar", "RollArea", "PromptArea", "RequestArea", "RecordSheet"],
					"with five wizards")
		else:
			await _layout._measure_end(p, ["TopBar"], "EndArea",
					["CauseLine", "CountLine", "HistoryList", "StartOverButton"])
			await _measure_list(p, "with five wizards")
		for size: Vector2 in Layout.SIZES:
			p.screen.size = size
			await p.frame()
			await p.frame()
			var row := p.node("WizardRow5")
			p.eq("the sheet scrolls to the last row at %s" % size,
					p.node("RecordSheet").get_v_scroll_bar().max_value >= row.position.y + row.size.y, true)
		problems += p.finish()
	return problems


func _measure_list(p: Shared.Play, when: String) -> void:
	for size: Vector2 in Layout.SIZES:
		p.screen.size = size
		await p.frame()
		await p.frame()
		var height := p.node("HistoryList").size.y
		p.eq("HistoryList is %s high %s at %s" % [height, when, size], height >= 100.0, true)


func _two_wizards(reason: String) -> States.ByHand:
	var wizard := States.whole(Shared.wizard_with({"ra": 1, "pa": 1}))
	wizard["name"] = _name
	wizard["characters"][2]["name"] = _name
	var limits := {"MAX_ACTIVE_CONTAINERS": 2} if reason == "no_slot_to_lose" else {}
	var hand := States.ByHand.at_prompt_1(States.pack([States.DIE], wizard), limits)
	hand.write(_text, "ra")
	hand.die()
	hand.succeed("wren", "Wren")
	hand.write(_text, hand.active("relationship")[0]["id"])
	match reason:
		"no_slot_to_lose":
			hand.give_up(hand.active("project")[0]["id"])
			hand.end(reason)
		"prompt_death":
			hand.lose_slot()
			hand.die()
			hand.end(reason)
		"unpaid_cost":
			hand.lose_slot()
			hand.die(CAUSE)
			hand.end(reason, CAUSE)
	return hand


func test_case_133_the_end_with_two_wizards() -> String:
	var problems := ""
	for reason: String in ["no_slot_to_lose", "prompt_death", "unpaid_cost"]:
		var p := _two_wizards(reason).shown()
		p.eq("headings", p.screen.find_children("WriterHeading*", "", true, false).size(), 2)
		await _layout._measure_end(p, ["TopBar"], "EndArea",
				["CauseLine", "CountLine", "HistoryList", "StartOverButton"])
		await _measure_list(p, "after " + reason)
		problems += p.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
