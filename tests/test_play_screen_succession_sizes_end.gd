extends RefCounted
## The part of case 133 of hub/specs/play-screen.md, section 13.2, about the record sheet
## with five wizards and the end with two, under the longest SaveLine as well as without it:
## test_line_layout.gd has no SaveLine. Names have 80 letters, once of ordinary width and once
## all W. The questions are in test_play_screen_succession_sizes.gd.

const Games := preload("res://tests/test_play_screen_succession_sizes_games.gd")
const Shared := Games.Shared
const States := Games.States
const Lines := Games.Lines
const Layout := preload("res://tests/test_play_screen_layout.gd")
const Line := Games.Line
const PLAYING := ["RollArea", "PromptArea", "RequestArea", "RecordSheet"]
## "The line of wizards" with five wizards with wide names, by the table in 23.2, at both
## sizes. Its "long names" have spaces and those here have none, so they wrap otherwise.
const SECTION := [657.0, 553.0]
## All that stands above HistoryList in the smallest window, with wide names and the text for
## no_slot_to_lose, by 25.1.
const ABOVE_THE_LIST := 328.0
const PIXELS := 4.0

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


func _resize(p: Shared.Play, size: Vector2) -> void:
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = size
	await p.frame()
	await p.frame()


func _near(p: Shared.Play, what: String, got: float, want: float) -> void:
	p.eq("%s is %s, near %s" % [what, got, want], absf(got - want) <= PIXELS, true)


func test_case_133_a_sheet_with_five_wizards() -> String:
	var problems := ""
	for style: String in [Games.LONG, Games.WIDE]:
		var names := []
		names.resize(5)
		names.fill(Games._name(style))
		var p := States.five_wizards(names, true).shown()
		for saving_fails: bool in [false, true]:
			var above := ["TopBar"]
			if saving_fails:
				# Another program changes the file, and the next action finds that out.
				p.disk.write("game.sav", PackedByteArray([1, 2, 3]))
				p.press("AgeButton")
				p.pick("dana")
				above.append("SaveLine")
			p.eq("SaveLine", p.node("SaveLine") != null, saving_fails)
			var when := "with five wizards, %s, saving fails = %s" % [style, saving_fails]
			await _layout._measure(p, above + PLAYING, when)
			for i: int in Games.SIZES.size():
				await _resize(p, Games.SIZES[i])
				var place := "%s at %s" % [when, Games.SIZES[i]]
				var sheet: ScrollContainer = p.node("RecordSheet")
				var last := p.node("WizardRow5")
				if style == Games.WIDE:
					# The space over a heading is part of its label, and not of the section.
					_near(p, "the section " + place, last.get_global_rect().end.y - RecordSheet.SECTION_GAP
							- p.node("LineHeading").global_position.y, SECTION[i])
				var before := PLAYING.map(func(area: String) -> Rect2: return p.node(area).get_global_rect())
				# With the keys, as the player reads it.
				sheet.grab_focus()
				var below := last.get_global_rect().end.y - sheet.get_global_rect().end.y
				p.eq("the last row is below the edge " + place, below > 0, true)
				for step: int in ceili(below / UiParts.SCROLL_STEP):
					p.key(KEY_DOWN)
				await _resize(p, Games.SIZES[i])
				p.eq("the last row can be scrolled to " + place,
						sheet.get_global_rect().encloses(last.get_global_rect()), true)
				p.eq("nothing beside it moves " + place, PLAYING.map(
						func(area: String) -> Rect2: return p.node(area).get_global_rect()), before)
				sheet.scroll_vertical = 0
		problems += p.finish()
	return problems


## Two wizards who both wrote something. The last answer is given in the scene, so that its
## save can fail.
func _at_the_last_answer(reason: String, style: String) -> Dictionary:
	var steps := [Shared.WRITE_ENCOUNTER, Games.DIE]
	if reason == "prompt_death":
		steps.append(Games.DIE)
	var slots := 2 if reason == "no_slot_to_lose" else 5
	var g := Games._rules(steps, Games._wizard({"ra": 1, "pa": 1}, 1, style),
			{"MAX_ACTIVE_CONTAINERS": slots})
	g.roll()
	g.say_all([Games._text(style), "ra"])
	g.spread = true
	if reason == "no_slot_to_lose":
		g.succeed("give_up_container")
		g.say_all(["relationship_1", "none", "pa"])
		return Games._saved(g, [], ["none"], [])
	g.succeed("place_entry", 2)
	g.say_all([Games._rules_place(style), "pa", Games._text(style)])
	return Games._saved(g, [], [Games._place(style)], [])


func test_case_133_the_end_with_two_wizards() -> String:
	var problems := ""
	for style: String in [Games.LONG, Games.WIDE]:
		for reason: String in ["no_slot_to_lose", "prompt_death"]:
			var of := _at_the_last_answer(reason, style)
			for saving_fails: bool in [false, true]:
				var p: Line = await Games.opened(of, Games.SMALLEST, saving_fails)
				Games.send_all(p, of["answers"])
				var when := "%s, %s, saving fails = %s" % [reason, style, saving_fails]
				p.eq("reason", p.screen.game.summary().get("reason"), reason)
				p.eq("SaveLine " + when, p.node("SaveLine") != null, saving_fails)
				p.eq("headings " + when, p.screen.find_children("WriterHeading*", "", true, false).size(), 2)
				await _layout._measure_end(p, ["TopBar", "SaveLine"] if saving_fails else ["TopBar"],
						"EndArea", ["CauseLine", "CountLine", "HistoryList", "StartOverButton"])
				for size: Vector2 in Games.SIZES:
					await _resize(p, size)
					var list := p.node("HistoryList")
					p.eq("HistoryList is %s high at %s, %s" % [list.size.y, size, when],
							list.size.y >= 100.0, true)
					if reason == "no_slot_to_lose" and style == Games.WIDE and size == Games.SMALLEST:
						_near(p, "all above the list, " + when, list.global_position.y - UiParts.GAP
								- p.node("EndArea").global_position.y, ABOVE_THE_LIST)
				problems += p.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
