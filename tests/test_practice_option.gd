extends RefCounted
## The launch option in the main scene: what opens, what the start screen says, and an
## option that is not known. Case numbers are those of hub/specs/practice-pack.md, section
## 10; "case 137" is that of hub/specs/play-screen.md, section 13.2. The option without a
## scene is in test_launch_options.gd, and two games side by side in
## test_practice_folders.gd, which uses the helpers here too.
##
## Nothing here plays past the first prompt of the practice pack.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Layout := preload("res://tests/test_play_screen_layout.gd")
const StartLayout := preload("res://tests/test_start_screen_layout.gd")

const PRACTICE: Array[String] = ["--practice"]
const PACK := "res://assets/packs/practice"
const PRACTICE_NAME := "Practice Game (not your real game)"
const REAL_NAME := "Thousand Year Ritual"
const LINE := "This is the practice game. It has its own save and never touches your real game. To play your real game, close this window and start again without --practice."
const UNKNOWN := "The option \"%s\" is not known, so nothing was opened. No save was read or changed.\nFor the practice game, start with: -- --practice. For your real game, start with no option."
const MISSPELT: Array[String] = ["--pratice", "--Practice", "practice", "--practice=1", ""]
const OWNERS_FOLDERS: Array[String] = ["user://saves", "user://practice-saves"]
## The keys of play-screen.md, section 11.
const KEYS := [
	[KEY_TAB, {}], [KEY_TAB, {"shift_pressed": true}], [KEY_UP, {}], [KEY_DOWN, {}], [KEY_LEFT, {}],
	[KEY_RIGHT, {}], [KEY_ENTER, {}], [KEY_KP_ENTER, {}], [KEY_SPACE, {}],
	[KEY_ENTER, {"ctrl_pressed": true}], [KEY_PAGEUP, {}], [KEY_PAGEDOWN, {}], [KEY_HOME, {}],
	[KEY_END, {}], [KEY_ESCAPE, {}],
]

var _script_errors := Shared.Errors.new()
var _start_layout := StartLayout.new()
var _owners_before := owners()


# --- Helpers ---


## The scene as the program is, with this folder in place of the owner's data folder.
## more holds other properties of the scene.
static func open(options: Array[String], data: Shared.Folder, more: Dictionary = {},
		with_seed: int = 1) -> Shared.Play:
	# Play always gives a save folder, so its scene is replaced.
	var p := Shared.Play.new(Shared.RITUAL, with_seed, "")
	p.screen.free()
	p.disk = data
	p.screen = load(Start.SCENE).instantiate()
	p.screen.rng = p.rng
	p.screen.launch_options = PackedStringArray(options)
	if data != null:
		p.screen.data_folder = data.path
	for property: String in more:
		p.screen.set(property, more[property])
	Shared.Play.root().add_child(p.screen)
	return p


## The program closed and started again. What went wrong counts for the new scene too.
static func again(p: Shared.Play, options: Array[String], more: Dictionary = {}) -> Shared.Play:
	var data := p.disk
	p.screen.free()
	var next := open(options, data, more, 99)
	next.problems = p.problems
	return next


## Everything in the data folder, or in one below it: null if that is not there.
static func below(data: Shared.Folder, folder: String = "") -> Variant:
	return Start._bytes_below(data.path.path_join(folder))


static func owners() -> Array:
	return OWNERS_FOLDERS.map(Start._bytes_below)


## The first prompt of the practice game with the usual answers of section 10.
static func answer_first_prompt(p: Shared.Play) -> void:
	p.press("RollButton")
	p.eq("entry", [p.screen._roll["prompt"], p.screen._roll["entry"]], [1, 1])
	p.write("Sentence 1")
	p.pick("the_village")
	p.pick(1)
	p.pick("trim_a_wick")
	p.eq("answered", [p.screen.game.state(), p.screen.game.count()], ["ready_to_roll", 1])


## A practice game before its first roll in the data folder.
static func practice_saved() -> Shared.Folder:
	var data := Shared.Folder.new()
	open(PRACTICE, data, {"start_with": "ready_made"}).finish()
	return data


## A copy of the practice pack in which the first prompt entry has many mistakes.
static func broken_pack() -> Shared.Folder:
	var copy := Shared.Folder.new()
	for file_name in DirAccess.get_files_at(PACK):
		copy.write(file_name, FileAccess.get_file_as_bytes(PACK.path_join(file_name)))
	var prompts: Dictionary = JSON.parse_string(copy.files()["prompts.json"].get_string_from_utf8())
	for i in 40:
		prompts["prompts"][0]["entries"][0]["steps"].append({"kind": "sing"})
	copy.write("prompts.json", JSON.stringify(prompts).to_utf8_buffer())
	return copy


static func _names(p: Shared.Play, holder: String) -> Array:
	return p.node(holder).get_children().map(func(child: Node) -> String: return child.name) \
			if p.node(holder) != null else []


# --- What opens ---


func test_case_18_no_option() -> String:
	var data := Shared.Folder.new()
	var p := open([], data)
	p.eq("screen", Start.shown(p), ["StartHeading", "NewWizardButton", "ReadyMadeButton"])
	p.eq("heading", Start.text_of(p, "StartHeading"), REAL_NAME)
	p.eq("PracticeLine", p.node("PracticeLine"), null)
	p.eq("UnknownOption", p.node("UnknownOption"), null)
	p.eq("nothing is made", below(data), {})
	p.press("ReadyMadeButton")
	p.has_line("TopBar", REAL_NAME)
	p.eq("folders", below(data).keys(), ["saves"])
	p.eq("saves", below(data, "saves").keys(), ["game.sav"])
	return p.finish()


func test_case_19_and_20_practice() -> String:
	var problem := ""
	for options: Array[String] in [PRACTICE, ["--practice", "--practice"] as Array[String]]:
		var data := Shared.Folder.new()
		var p := open(options, data)
		p.eq("screen", Start.shown(p), ["StartHeading", "PracticeLine", "ReadyMadeButton"])
		p.eq("texts", p.lines("StartScreen"), [PRACTICE_NAME, LINE, "Play the ready-made wizard"])
		p.eq("focus", p.focus(), p.node("ReadyMadeButton"))
		p.eq("nothing is made", below(data), {})
		p.press("ReadyMadeButton")
		p.has_line("TopBar", PRACTICE_NAME)
		p.has_line("PromptArea", PackLoader.new().load_pack(PACK)["pack"]["wizard"]["concept"])
		p.eq("folders", below(data).keys(), ["practice-saves"])
		p.eq("saves", below(data, "practice-saves").keys(), ["game.sav"])
		problem += p.finish()
	return problem


## The scene shows this option as not known and nothing else, and does nothing.
func _check_unknown(options: Array[String], named: String, data: Shared.Folder,
		more: Dictionary = {}) -> String:
	var before: Variant = below(data)
	var p := open(options, data, more)
	var shows := [["Label", UNKNOWN % named, false, true]]
	p.eq("shown for %s" % [options], p.everything(), shows)
	p.eq("name", Start.text_of(p, "UnknownOption"), UNKNOWN % named)
	for node_name: String in ["StartScreen", "TopBar", "RecordSheet", "CreationScreen"]:
		p.eq(node_name, p.node(node_name), null)
	for control: Control in p.screen.find_children("*", "Control", true, false):
		p.eq("%s can have the focus" % control, control.focus_mode, Control.FOCUS_NONE)
	for key: Array in KEYS:
		p.key(key[0], key[1])
		p.eq("focus after %s" % [key], p.focus(), null)
	p.eq("after every key", p.everything(), shows)
	p.eq("game and creation", [p.screen.game, p.screen.creation], [null, null])
	p.eq("save rules", p.screen.saves, null)
	p.eq("data folder", below(data), before)
	return p.finish()


func test_case_21_and_22_an_option_that_is_not_known() -> String:
	var in_use := practice_saved()
	open([], in_use, {"start_with": "ready_made"}).finish()
	var problem := ""
	for data: Shared.Folder in [Shared.Folder.new(), in_use]:
		for option in MISSPELT:
			problem += _check_unknown([option], option, data)
		problem += _check_unknown(["--practice", "--fast"], "--fast", data)
		problem += _check_unknown(["--fast", "--practice"], "--fast", data)
		for start_with: String in ["ready_made", "new_wizard"]:
			problem += _check_unknown(["--pratice"], "--pratice", data, {"start_with": start_with})
	return problem


func test_an_unknown_option_is_plain_text() -> String:
	var problem := ""
	for option: String in ["[b]--practice[/b]", "%s", "--a b\"c"]:
		problem += _check_unknown([option], option, Shared.Folder.new())
	return problem


func test_case_25_a_given_save_folder_wins() -> String:
	var problem := ""
	for options: Array[String] in [["--pratice"] as Array[String], PRACTICE]:
		var data := Shared.Folder.new()
		var saves := Shared.Folder.new()
		var p := open(options, data, {"save_folder": saves.path})
		p.eq("screen", Start.shown(p), ["StartHeading", "NewWizardButton", "ReadyMadeButton"])
		p.eq("heading", Start.text_of(p, "StartHeading"), REAL_NAME)
		p.press("ReadyMadeButton")
		p.eq("saves", saves.files().keys(), ["game.sav"])
		p.eq("data folder", below(data), {})
		problem += p.finish()
	return problem


func test_case_26_neither_folder() -> String:
	var before := owners()
	var problem := ""
	for options: Array[String] in [PRACTICE, ["--pratice"] as Array[String], [] as Array[String]]:
		var p := open(options, null, {"start_with": "ready_made"})
		p.eq("shown", p.everything(), [["Label", "No save folder was given.", false, true]])
		p.eq("name", p.node("NoSaveFolder") != null, true)
		p.eq("game", p.screen.game, null)
		problem += p.finish()
	return problem if owners() == before else problem + "an owner's folder has changed"


func test_a_given_pack_wins_over_that_of_the_option() -> String:
	var data := Shared.Folder.new()
	var p := open(PRACTICE, data, {"pack_folder": Shared.RITUAL})
	p.eq("heading", Start.text_of(p, "StartHeading"), REAL_NAME)
	p.eq("the line comes from the option", Start.text_of(p, "PracticeLine"), LINE)
	p.press("ReadyMadeButton")
	p.eq("folders", below(data).keys(), ["practice-saves"])
	p = again(p, [], {"pack_folder": PACK})
	p.eq("heading of the pack", Start.text_of(p, "StartHeading"), PRACTICE_NAME)
	p.eq("no line without the option", p.node("PracticeLine"), null)
	return p.finish()


# --- PracticeLine ---


## Its place in the other states of the start screen.
func test_the_line_comes_right_after_the_heading() -> String:
	var data := practice_saved()
	var p := open(PRACTICE, data)
	p.eq("with a saved game", Start.shown(p),
			["StartHeading", "PracticeLine", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	p.eq("focus", p.focus(), p.node("ContinueButton"))
	data.write("practice-saves/game.sav", "no game".to_utf8_buffer())
	p.press("ContinueButton")
	p.eq("changed, and cannot be opened", Start.shown(p), ["StartHeading", "PracticeLine",
			"ChangedLine", "SaveProblem", "SavePath", "SaveAdvice", "ReadyMadeButton"])
	return p.finish()


func test_case_33_a_pack_with_mistakes() -> String:
	var pack := broken_pack()
	var p := open(PRACTICE, Shared.Folder.new(), {"pack_folder": pack.path})
	p.eq("screen", Start.shown(p), ["PracticeLine", "PackErrorsHeading", "PackErrors"])
	p.eq("line", Start.text_of(p, "PracticeLine"), LINE)
	p.eq("mistakes", p.lines("PackErrors").size(), 40)
	p.eq("focus", p.focus(), p.node("PackErrors"))
	return p.finish()


func test_case_32_start_another_game() -> String:
	var data := practice_saved()
	var p := open(PRACTICE, data)
	p.press("ReadyMadeButton")
	p.eq("only the question", Start.shown(p), ["StartQuestion"])
	p.eq("names", _names(p, "StartQuestion"), ["PracticeLine", "QuestionTitle", "QuestionText",
			"KeptLine", "GoBackButton", "PutAsideButton"])
	p.eq("texts", p.lines("StartQuestion").slice(0, 2), [LINE, "Start another game?"])
	p.eq("KeptLine", Start.text_of(p, "KeptLine"), "The file is kept as old-game-1.sav in %s."
			% Start.real(data.path + "/practice-saves") + " Nothing is deleted.")
	p.eq("focus", p.focus(), p.node("GoBackButton"))
	p.press("GoBackButton")
	p.eq("back", Start.shown(p),
			["StartHeading", "PracticeLine", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	return p.finish()


## The start screen of a practice game that nobody can rename.
func _open_refusing(data: Shared.Folder) -> Shared.Play:
	var saves := Start.Refusing.new(data.path + "/practice-saves", SaveCheck.fits)
	saves.refuses_renaming = true
	return open(PRACTICE, data, {"saves": saves})


func test_the_old_practice_game_cannot_be_put_aside() -> String:
	var data := practice_saved()
	var before: Variant = below(data)
	var p := _open_refusing(data)
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("only the message", Start.shown(p), ["AsideFailed"])
	p.eq("names", _names(p, "AsideFailed"), ["PracticeLine", "QuestionTitle", "QuestionText",
			"GoBackButton", "StartUnsavedButton"])
	p.eq("texts", p.lines("AsideFailed").slice(0, 2), [LINE, "The old game could not be put aside."])
	p.eq("focus", p.focus(), p.node("GoBackButton"))
	p.eq("files", below(data), before)
	return p.finish()


# --- Sizes and keys: case 137 ---


## Tab goes round these and no others, both ways.
func _tab_round(p: Shared.Play, names: Array) -> void:
	for shift: bool in [false, true]:
		for i: int in names.size():
			p.eq("Tab %d, shift %s" % [i, shift], p.focus(), p.node(names[-i if shift else i]))
			p.key(KEY_TAB, {"shift_pressed": shift})
		p.eq("round again", p.focus(), p.node(names[0]))


func test_case_137_the_start_screen_at_both_sizes() -> String:
	var pack := broken_pack()
	var press_ready_made := func(p: Shared.Play) -> void: p.press("ReadyMadeButton")
	var press_both := func(p: Shared.Play) -> void:
		p.press("ReadyMadeButton")
		p.press("PutAsideButton")
	var nothing := func(_p: Shared.Play) -> void: pass
	# What is opened, what is done first, the holder of the line and its place there, or -1
	# for none, and the Tab order.
	var rows := {
		"case 18": [open.bind([] as Array[String], Shared.Folder.new()), nothing, "StartScreen", -1,
			["NewWizardButton", "ReadyMadeButton"]],
		"case 19": [open.bind(PRACTICE, Shared.Folder.new()), nothing, "StartScreen", 1,
			["ReadyMadeButton"]],
		"case 32": [open.bind(PRACTICE, practice_saved()), press_ready_made, "StartQuestion", 0,
			["GoBackButton", "PutAsideButton"]],
		"case 33": [open.bind(PRACTICE, Shared.Folder.new(), {"pack_folder": pack.path}), nothing,
			"StartScreen", 0, ["PackErrors"]],
		"not put aside": [_open_refusing.bind(practice_saved()), press_both, "AsideFailed", 0,
			["GoBackButton", "StartUnsavedButton"]],
	}
	var problem := ""
	for name: String in rows:
		var row: Array = rows[name]
		var p: Shared.Play = row[0].call()
		row[1].call(p)
		p.eq("place of the line in " + name, _names(p, row[2]).find("PracticeLine"), row[3])
		p.eq("UnknownOption in " + name, p.node("UnknownOption"), null)
		await _start_layout._measure(p, name)
		for size: Vector2 in Layout.SIZES:
			p.screen.size = size
			await p.frame()
			await p.frame()
			var line: Label = p.node("PracticeLine")
			if line != null:
				p.eq("lines in %s at %s" % [name, size],
						[line.get_line_count(), line.get_visible_line_count()], [2, 2])
				p.eq("focus of the line", line.focus_mode, Control.FOCUS_NONE)
			_tab_round(p, row[4])
		problem += p.finish()
	return problem


func test_case_137_an_option_that_is_not_known_at_both_sizes() -> String:
	var p := open(["--pratice"], Shared.Folder.new())
	for size: Vector2 in Layout.SIZES:
		p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.screen.size = size
		await p.frame()
		await p.frame()
		var line: Label = p.node("UnknownOption")
		var rect := line.get_global_rect()
		p.eq("in the window at %s: %s" % [size, rect], Rect2(Vector2.ZERO, size).encloses(rect), true)
		p.eq("from the top, over the whole width at %s" % size, [rect.position, rect.size.x],
				[Vector2(10, 10), size.x - 20])
		_start_layout._layout._measure_text(p, line, "at %s" % size)
		p.eq("focus", p.focus(), null)
		for key: Array in KEYS:
			p.key(key[0], key[1])
		p.eq("focus after every key", p.focus(), null)
		p.eq("the same text", p.everything(), [["Label", UNKNOWN % "--pratice", false, true]])
	return p.finish()


func test_freeing_the_scene_leaves_no_node() -> String:
	var tree := Shared.Play.root().get_tree()
	for options: Array[String] in [["--pratice"] as Array[String], PRACTICE]:
		await tree.process_frame
		await tree.process_frame
		var before := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
		var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
		var problem := open(options, Shared.Folder.new()).finish()
		await tree.process_frame
		await tree.process_frame
		var left := [Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) - before,
				Performance.get_monitor(Performance.OBJECT_NODE_COUNT) - nodes]
		if problem != "" or left != [0.0, 0.0]:
			return "%s: left %s. %s" % [options, left, problem]
	return ""


# --- The scripts ---


## Section 9. Comments may name them, and so may the texts for the player.
func test_the_folders_and_the_option_stand_in_one_script() -> String:
	var problem := ""
	for word: String in ["user://", "assets/packs/ritual", "assets/packs/practice", "practice-saves",
			"--practice"]:
		var found := []
		for file_name in DirAccess.get_files_at("res://scripts/ui"):
			if not file_name.ends_with(".gd") or word == "--practice" and file_name == "start_wording.gd":
				continue
			for line in FileAccess.get_file_as_string("res://scripts/ui/" + file_name).split("\n"):
				if line.contains(word) and not line.strip_edges().begins_with("#"):
					found.append(file_name)
		if found != ["launch_options.gd"]:
			problem += "%s is in %s; " % [word, found]
	return problem


## Case 34 for this file. That of the whole suite is compared from outside.
func test_the_owners_folders_are_as_they_were() -> String:
	return "" if owners() == _owners_before else "an owner's folder has changed"


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_start_layout._layout._script_errors.finish()
	_start_layout._script_errors.finish()
	return _script_errors.finish()
