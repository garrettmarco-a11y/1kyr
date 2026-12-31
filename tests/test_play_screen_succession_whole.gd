extends RefCounted
## Whole games with successions in the main scene: cases 135 and 136 of
## hub/specs/play-screen.md, section 13.2, and the practice game up to the roll after its
## first succession. The class Line is explained in test_play_screen_succession.gd.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const PackData := preload("res://tests/test_pack_succession.gd")
const Practice := preload("res://tests/test_practice_option.gd")
const Line := Screen.Line
const ORLA := {"type": "magical", "disposition": "friendly", "is_heir": true}

var _script_errors := Shared.Errors.new()


# --- Case 135 ---


## Always the first option, and valid forms. A new Character who may be the Heir is Magical
## and becomes the Heir. Returns how many wizards there were.
func _play_to_the_end(p: Line, with_seed: int) -> int:
	var actions := 0
	while p.screen.game.state() != "game_over" and actions < 600 and p.problems.is_empty():
		actions += 1
		if p.screen.game.state() == "ready_to_roll":
			p.roll()
			continue
		p.eq("there is a control", p.screen._request_area.controls().is_empty(), false)
		if p.node("HeirBox") != null:
			p.say(ORLA.merged({"name": "Heir %d" % actions}))
		elif p.node("WritingBox") != null:
			p.say("Sentence %d." % actions)
		else:
			p.answer_any()
			p.check_shown("after action %d" % actions)
	p.eq("seed %d ends" % with_seed, p.screen.game.state(), "game_over")
	return p.screen.game.line().size()


func _case_135(with_seed: int) -> String:
	var p := Line.new(Shared.RITUAL, with_seed)
	var wizards := _play_to_the_end(p, with_seed)
	var summary: Dictionary = p.screen.game.summary()
	p.eq("wizards", wizards, summary.get("line", []).size())
	for line: Dictionary in summary.get("history", []):
		p.has_line("HistoryList", line["text"])
	return p.finish()


func test_case_135_seed_1() -> String:
	return _case_135(1)


func test_case_135_seed_2() -> String:
	return _case_135(2)


func test_case_135_seed_3() -> String:
	return _case_135(3)


func test_case_135_seed_4() -> String:
	return _case_135(4)


func test_case_135_seed_5() -> String:
	return _case_135(5)


# --- Case 136 ---


## Case 105 of succession.md. That the bytes are those of the practice pack is case 3 of
## practice-pack.md, in test_practice_pack.gd.
func test_case_136_the_ritual_pack_has_the_file() -> String:
	var p := Line.new()
	p.eq("succession data", p.screen._pack["succession"], PackData.loaded())
	p.eq("the rules say so", p.screen.game.has_succession_data(), true)
	return p.finish()


func _texts_in(value: Variant) -> Array:
	if value is String:
		return [value]
	var found := []
	for item: Variant in value.values() if value is Dictionary else value if value is Array else []:
		found.append_array(_texts_in(item))
	return found


func _scripts_below(folder: String) -> Array:
	var found := []
	for file: String in DirAccess.get_files_at(folder):
		if file.ends_with(".gd"):
			found.append(folder.path_join(file))
	for inner: String in DirAccess.get_directories_at(folder):
		found.append_array(_scripts_below(folder.path_join(inner)))
	return found


## Case 106 of succession.md.
func test_case_136_no_script_holds_a_text_of_the_file() -> String:
	var texts := _texts_in(PackData.written())
	var scripts := _scripts_below("res://scripts")
	if texts.size() != 5 or scripts.size() < 30:
		return "%d texts and %d scripts" % [texts.size(), scripts.size()]
	for path: String in scripts:
		var code := FileAccess.get_file_as_string(path)
		for text: String in texts:
			if text in code:
				return "%s holds \"%s\"" % [path, text]
	return ""


## Whether there is succession data, and what follows from it, is asked of the rules.
func test_the_play_screen_does_not_look_for_the_data_itself() -> String:
	var code := FileAccess.get_file_as_string("res://scripts/ui/play_screen.gd")
	for word: String in ["_has_succession", "get(\"succession\")", "traditions_held", "\"is_heir\""]:
		if word in code:
			return "play_screen.gd holds %s" % word
	return "" if "has_succession_data()" in code else "the rules are not asked"


# --- The practice game ---


func test_the_first_succession_of_the_practice_game() -> String:
	var p := Line.new(Practice.PACK)
	p.has_line("TopBar", Practice.PRACTICE_NAME)
	Practice.answer_first_prompt(p)
	p.roll()
	p.eq("SuccessionArea", p.standing(), ["The first wizard has died.",
			"Prompt 1, second entry said that you die.", "You are now Bram.", Screen.STEPS[2]])
	p.succeed("choose_trait")
	p.eq("question", p.text("QuestionHeading"), "The first wizard held 2 Traditions. Lose which?")
	p.say("lamp_lore")
	p.eq("HappenedLines", p.happened(), ["Lamp Lore is lost.", Screen.GOES_ON])
	p.say({"name": "A Spare Wick", "type": "mundane"})
	p.say(p.options()[0].get_meta("answer"))
	p.eq("answered", [p.screen.game.state(), p.screen.game.count()], ["ready_to_roll", 2])
	p.roll()
	p.eq("third entry", p.lines("PromptArea")[0], "Prompt 1, third entry")
	p.eq("HeirNote", p.text("HeirNote"),
			"You have no Heir. If you die without one, the line ends.")
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
