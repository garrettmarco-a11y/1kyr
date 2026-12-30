extends RefCounted
## Cases 75 and 76 of hub/specs/play-screen.md, section 13.2, in the main scene: the
## creation screen under the real TopBar, with and without the longest SaveLine, at the
## smallest and the launch size. What is measured inside the creation screen is that of
## test_creation_screen_layout.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Creating := preload("res://tests/test_play_screen_creation.gd")
const Data := preload("res://tests/test_creation_data.gd")
const Inside := preload("res://tests/test_creation_screen_layout.gd")
const Failed := preload("res://tests/test_play_screen_failed_save.gd")
const SIZES := Inside.SIZES

var _script_errors := Shared.Errors.new()
var _inside := Inside.new()


## A saved creation with the answers of this session, gone on with in the main scene. If
## saving fails, SaveLine has the longest of its texts after the next action. With
## free_entries all four may be Experiments, as in Inside._long().
func _open(session: Data.Session, free_entries: bool, reread: bool,
		saving_fails: bool) -> Shared.Play:
	var pack: Dictionary = PackLoader.new().load_pack(Shared.RITUAL)["pack"]
	if free_entries:
		Data.step(pack["creation"], "entries")["ask"] = [{"count": 4}]
	var disk := Shared.Folder.new()
	SaveFiles.new(disk.path).save(SavedGame.of_creation(pack, SavedGame.new_limits(), session.c,
			RandomNumberGenerator.new(), {"reread_entries": reread}))
	var p := Start.start(disk)
	p.press("ContinueButton")
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if saving_fails:
		# Another program changes the file, and the next action finds that out.
		disk.write("game.sav", PackedByteArray([1, 2, 3]))
	return p


## TopBar and SaveLine in a window of this size, whole, and the creation screen below
## them down to the margin.
func _measure_above(p: Shared.Play, size: Vector2, with_line: bool, place: String) -> void:
	p.eq("the scene keeps its size " + place, p.screen.size, size)
	var above := 0.0
	for part: String in ["TopBar", "SaveLine", "CreationScreen"]:
		if part == "SaveLine":
			p.eq("SaveLine is there " + place, p.node(part) != null, with_line)
		if p.node(part) == null:
			continue
		var rect := p.node(part).get_global_rect()
		p.eq("%s is in the window %s: %s" % [part, place, rect],
				Rect2(Vector2.ZERO, size).encloses(rect) and rect.size.y >= 20, true)
		p.eq("%s covers nothing %s" % [part, place], rect.position.y >= above, true)
		p.eq("%s is as wide as the window %s" % [part, place], rect.size.x, size.x - 20)
		above = rect.end.y
	p.eq("down to the margin " + place, above, size.y - 10)
	for label: Label in p.node("TopBar").find_children("*", "Label", true, false):
		p.eq("\"%s\" is whole %s" % [label.text, place], label.get_visible_line_count(), 1)
	if with_line and p.node("SaveLine") != null:
		var line: Label = p.node("SaveLine")
		p.eq("the longest text " + place, line.text, Failed.CHANGED)
		p.eq("two lines %s, both seen" % place,
				[line.get_line_count(), line.get_visible_line_count()], [2, 2])


## Every question and the look over, each with and without an error, with RereadLine.
func test_case_75_the_longest_answers_without_save_line() -> String:
	return await _longest_answers(false)


func test_case_75_the_longest_answers_with_save_line() -> String:
	return await _longest_answers(true)


func _longest_answers(saving_fails: bool) -> String:
	var problems := ""
	for size: Vector2 in SIZES:
		var p := _open(_inside._long(), true, true, saving_fails)
		p.screen.size = size
		var s := Creating.making(p)
		if saving_fails:
			s.press(s.row("name"))
			s.press(s.row("concept"))
		for id: String in Data.IDS + ["review"]:
			var place := "at %s, %s" % [id, size]
			if id == "review":
				# There is no row for it: an answer that is kept leads there, and takes
				# RereadLine away.
				s.press(s.row("skill_1"))
				s.send()
			else:
				s.press(s.row(id))
			await _inside._measure_columns(s, place)
			_measure_above(p, size, saving_fails, place)
			if id != "review":
				s.type("WritingBox" if id == "concept" else "NameBox", "W")
			s.send()
			p.eq("an error " + place, s.text("ErrorLine").begins_with("Not accepted: "), true)
			await _inside._measure_columns(s, place + " with an error")
			_measure_above(p, size, saving_fails, place + " with an error")
		problems += p.finish()
	return problems


func test_case_76_traits_reminder_and_writing_box_together() -> String:
	var problems := ""
	for size: Vector2 in SIZES:
		for reread: bool in [false, true]:
			for saving_fails: bool in [false, true]:
				var place := "at %s, %s, %s" % [size, reread, saving_fails]
				var p := _open(Data.at("entry_2"), false, reread, saving_fails)
				p.screen.size = size
				var s := Creating.making(p)
				if saving_fails:
					s.press(s.node("BackButton"))
					s.press(s.row("entry_2"))
				p.node("WritingBox").grab_focus()
				await s.frames()
				_measure_above(p, size, saving_fails, place)
				p.eq("RereadLine " + place, p.node("RereadLine") != null, reread)
				var window := Rect2(Vector2.ZERO, size)
				var area: ScrollContainer = p.node("TraitArea")
				var labels := area.find_children("*", "Label", true, false)
				p.eq("a heading and 11 lines", labels.size(), 12)
				for shown: Control in labels:
					p.eq("\"%s\" is seen %s" % [shown.text, place], area.get_global_rect().encloses(
							shown.get_global_rect()) and window.encloses(shown.get_global_rect()), true)
				p.eq("nothing to scroll " + place,
						[area.scroll_vertical, area.get_v_scroll_bar().visible], [0, false])
				p.eq("Reminder " + place, window.encloses(p.node("Reminder").get_global_rect()), true)
				_inside._in_view(s, p.node("QuestionArea"), p.node("WritingBox"), place)
				problems += p.finish()
	return problems


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_inside._script_errors.finish()
	return _script_errors.finish()
