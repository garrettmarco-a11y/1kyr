extends RefCounted
## The start screen: what it offers, starting another game, and what a test gives the
## scene. Case numbers are those of hub/specs/play-screen.md, section 13.2. Coming back
## to a game is in test_start_screen_continue.gd.
##
## Left for later orders: NewWizardButton in 40, 43 and 45, what follows it in 92, and
## the messages of 50 to 54. Until then such a button only shows the screen again.

const Shared := preload("res://tests/test_play_screen.gd")
const Files := preload("res://tests/test_save_files.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Game := preload("res://scripts/sim/game.gd")
const RITUAL := Shared.RITUAL
const SCENE := "res://scenes/main.tscn"
const OWNERS_FOLDER := "user://saves"

var _script_errors := Shared.Errors.new()


# --- Helpers ---


## The start screen on this folder, or on an empty one.
static func start(disk: Shared.Folder = null, folder: String = RITUAL,
		saves: SaveFiles = null) -> Shared.Play:
	return Shared.Play.new(folder, 99, "", disk, saves)


## A copy of the real pack. A file given as null is left out.
static func ritual_copy(changes: Dictionary = {}) -> String:
	var contents := {}
	for file_name: String in ["pack.json", "prompts.json", "wizard.json", "creation.json"]:
		contents[file_name] = JSON.parse_string(
				FileAccess.get_file_as_string(RITUAL.path_join(file_name)))
	contents.merge(changes, true)
	for file_name: String in contents.keys():
		if contents[file_name] == null:
			contents.erase(file_name)
			DirAccess.remove_absolute(Shared.PACKS.path_join(file_name))
	return Shared.write_pack(contents)


## The real pack with the mistake of case 44.
static func broken_ritual() -> String:
	return ritual_copy({"prompts.json": {"prompts": "none"}})


## A game with Ines in place of the ready-made wizard.
static func with_ines(folder: String = RITUAL, with_seed: int = 1) -> Shared.Play:
	var p := Shared.Play.new(folder, with_seed)
	var pack: Dictionary = PackLoader.new().load_pack(folder)["pack"]
	p.screen.show_game(Game.new(pack, p.rng, CreationData.WIZARD, CreationData.STARTING_LINES,
			SavedGame.new_limits()), pack)
	return p


## Plays until so many prompts are answered or the game is over.
static func play(p: Shared.Play, prompts: int) -> void:
	var turns := 0
	while p.screen.game.count() < prompts and p.screen.game.state() != "game_over" \
			and turns < 100 and p.problems.is_empty():
		p.press("RollButton")
		p.answer_all()
		turns += 1


## A folder with a creation at this question, or at "review".
static func creation_saved_at(id: String) -> Shared.Folder:
	var disk := Shared.Folder.new()
	var pack: Dictionary = PackLoader.new().load_pack(RITUAL)["pack"]
	var made = CreationData.full().c if id == "review" else CreationData.at(id).c
	SaveFiles.new(disk.path).save(SavedGame.of_creation(pack, SavedGame.new_limits(), made,
			RandomNumberGenerator.new(), {"reread_entries": false}))
	return disk


## A folder with a game of the ready-made wizard, a few answers after its start.
static func game_saved() -> Shared.Folder:
	var p := Shared.Play.new()
	var disk := p.disk
	p.press("RollButton")
	p.answer_any()
	p.finish()
	return disk


## The names of what is on the start screen, from top to bottom.
static func shown(p: Shared.Play) -> Array:
	var screen := p.node("StartScreen")
	return [] if screen == null else screen.get_children().map(
			func(child: Node) -> String: return child.name)


static func real(path: String) -> String:
	var whole := ProjectSettings.globalize_path(path)
	return whole.replace("/", "\\") if OS.get_name() == "Windows" else whole


static func text_of(p: Shared.Play, node_name: String) -> String:
	return p.node(node_name).text if p.node(node_name) != null else "there is no " + node_name


# --- What it offers ---


func test_case_40_an_empty_folder() -> String:
	var p := start()
	p.eq("screen", shown(p), ["StartHeading", "ReadyMadeButton"])
	p.eq("texts", p.lines("StartScreen"), ["Thousand Year Ritual", "Play the ready-made wizard"])
	for node_name: String in ["ContinueButton", "TopBar", "RecordSheet", "CreationScreen"]:
		p.eq(node_name, p.node(node_name), null)
	p.eq("focus", p.focus(), p.node("ReadyMadeButton"))
	p.eq("game and creation", [p.screen.game, p.screen.creation], [null, null])
	p.eq("files", p.disk.files(), {})
	return p.finish()


func test_case_41_the_ready_made_wizard() -> String:
	var p := start()
	p.press("ReadyMadeButton")
	p.eq("no question", p.node("StartQuestion"), null)
	p.eq("no start screen", p.node("StartScreen"), null)
	p.check("before the first roll")
	p.eq("roll", p.lines("RollArea"), ["No roll yet. You start on prompt 1."])
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.eq("SaveNote", text_of(p, "SaveNote"), StartWording.SAVE_NOTE)
	p.eq("files", p.disk.files().keys(), ["game.sav"])
	p.eq("limits", p.screen.game.limits(), SavedGame.new_limits())
	p = p.reopen()
	p.eq("screen", shown(p), ["StartHeading", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	p.eq("focus", p.focus(), p.node("ContinueButton"))
	p.eq("button", text_of(p, "ContinueButton"), "Continue")
	p.eq("line", text_of(p, "ContinueLine"),
			"The ready-made wizard. Prompts answered: 0 of 12.")
	return p.finish()


func test_case_42_the_line_under_continue_in_creation() -> String:
	for row: Array in [["character_3", "A wizard you are making. Question 5 of 17."],
			["review", "A wizard you are making. Every question is answered."]]:
		var p := start(creation_saved_at(row[0]))
		p.eq("line", text_of(p, "ContinueLine"), row[1])
		p.eq("focus", p.focus(), p.node("ContinueButton"))
		# This version cannot go on with it.
		var before := p.disk.files()
		var screen := p.everything()
		p.press("ContinueButton")
		p.eq("screen after Continue", p.everything(), screen)
		p.eq("focus after Continue", p.focus(), p.node("ContinueButton"))
		p.eq("files after Continue", p.disk.files(), before)
		p.eq("game and creation", [p.screen.game, p.screen.creation], [null, null])
		p.press("ReadyMadeButton")
		p.eq("question", text_of(p, "QuestionText"), "The wizard you are making will be put aside,"
				+ " and you can no longer go on with it from here.")
		p.press("PutAsideButton")
		p.eq("kept", p.disk.files().get("old-game-1.sav"), before["game.sav"])
		p.check("in the new game")
		var problem := p.finish()
		if problem != "":
			return "%s: %s" % [row[0], problem]
	return ""


func test_case_42_the_line_under_continue_in_a_game() -> String:
	var p := with_ines()
	play(p, 3)
	p = p.reopen()
	p.eq("Ines", text_of(p, "ContinueLine"), "Ines Marlow. Prompts answered: 3 of 12.")
	p.press("ContinueButton")
	play(p, 12)
	p.eq("state", p.screen.game.state(), "game_over")
	p = p.reopen()
	p.eq("Ines at the end", text_of(p, "ContinueLine"),
			"Ines Marlow. This game is over. Open it to read what you wrote.")
	var problem := p.finish()
	var settings: Dictionary = JSON.parse_string(
			FileAccess.get_file_as_string(RITUAL + "/pack.json"))
	settings["prompt_limit"] = null
	for row: Array in [[RITUAL, "The ready-made wizard. Prompts answered: 3 of 12."],
			[ritual_copy({"pack.json": settings}), "The ready-made wizard. Prompts answered: 3."]]:
		p = Shared.Play.new(row[0])
		play(p, 3)
		p = p.reopen()
		p.eq("ready-made", text_of(p, "ContinueLine"), row[1])
		problem += p.finish()
	return problem


func test_case_43_a_pack_without_creation() -> String:
	var p := start(null, ritual_copy({"creation.json": null}))
	p.eq("screen", shown(p), ["StartHeading", "ReadyMadeButton"])
	p.eq("focus", p.focus(), p.node("ReadyMadeButton"))
	p.press("ReadyMadeButton")
	p.check("in the game")
	return p.finish()


func test_case_44_a_game_whose_pack_has_mistakes_now() -> String:
	var p := Shared.Play.new(ritual_copy())
	p.press("RollButton")
	p.answer_any()
	var before := p.everything()
	broken_ritual()
	var errors: Array = PackLoader.new().load_pack(p.pack_folder)["errors"]
	p.eq("there are mistakes", errors.is_empty(), false)
	p = p.reopen()
	p.eq("screen", shown(p), ["ContinueButton", "ContinueLine", "PackErrorsHeading", "PackErrors"])
	p.eq("heading", text_of(p, "PackErrorsHeading"), "The prompt pack has mistakes")
	p.eq("list", p.lines("PackErrors"), errors.map(PackLoader.describe_error))
	p.eq("focus", p.focus(), p.node("ContinueButton"))
	p.press("ContinueButton")
	p.eq("the game", p.everything(), before)
	p.answer_all()
	play(p, 2)
	p.eq("played on", p.screen.game.count() >= 2, true)
	return p.finish()


func test_the_pack_is_read_each_time() -> String:
	var p := start(null, broken_ritual())
	p.eq("with a mistake", shown(p), ["PackErrorsHeading", "PackErrors"])
	ritual_copy()
	p.node("StartScreen").open()
	p.eq("mended", shown(p), ["StartHeading", "ReadyMadeButton"])
	return p.finish()


## A folder whose saved game cannot be opened, by the result it gives.
func _bad_file(result: String) -> Shared.Folder:
	var disk := game_saved()
	var good: PackedByteArray = disk.files()["game.sav"]
	match result:
		"incomplete":
			disk.write("game.sav", good.slice(0, good.size() / 2))
		"damaged":
			disk.write("game.sav", Files.with_changed_letter(good))
		"wrong_version":
			disk.write("game.sav", Files.with_header("{}", "2"))
	return disk


## The save rules of a computer that lets nobody read, or rename.
class Refusing extends SaveFiles:
	var refuses_reading := false
	var refuses_renaming := false

	func read_file(path: String) -> Variant:
		return null if refuses_reading else super(path)

	func rename_file(from: String, to: String) -> Error:
		return ERR_FILE_CANT_WRITE if refuses_renaming else super(from, to)


func test_case_45_files_that_cannot_be_opened() -> String:
	var lines := {
		"incomplete": "part of the file is missing.",
		"damaged": "the file is damaged.",
		"wrong_version": "it was made by a different version of the game.",
		"cannot_open": "the computer did not let the game read the file. Another program may be"
				+ " using it.",
	}
	for result: String in lines:
		for folder: String in [RITUAL, broken_ritual()]:
			var disk := _bad_file(result)
			var before := disk.files()
			var saves := Refusing.new(disk.path, SaveCheck.fits)
			saves.refuses_reading = result == "cannot_open"
			var p := start(disk, folder, saves)
			var problem_part := ["SaveProblem", "SavePath", "SaveAdvice"]
			p.eq("screen", shown(p), ["StartHeading"] + problem_part + ["ReadyMadeButton"] \
					if folder == RITUAL else problem_part + ["PackErrorsHeading", "PackErrors"])
			p.eq("problem", text_of(p, "SaveProblem"),
					"Your saved game cannot be opened: " + lines[result])
			p.eq("path", text_of(p, "SavePath"),
					"The file has been left as it is: " + real(disk.path + "/game.sav"))
			p.eq("advice", text_of(p, "SaveAdvice"), "You can still start another game."
					+ " This file is then kept under another name.")
			p.eq("focus", p.focus(),
					p.node("ReadyMadeButton" if folder == RITUAL else "PackErrors"))
			p.eq("files", disk.files(), before)
			var problem := p.finish()
			if problem != "":
				return "%s: %s" % [result, problem]
	return ""


# --- Another game ---


func test_case_46_another_game_in_place_of_a_bad_file() -> String:
	for result: String in ["incomplete", "damaged", "wrong_version"]:
		var p := start(_bad_file(result))
		var old: PackedByteArray = p.disk.files()["game.sav"]
		p.press("ReadyMadeButton")
		p.eq("question", text_of(p, "QuestionText"),
				"The file that cannot be opened will be put aside.")
		p.eq("nothing is moved yet", p.disk.files(), {"game.sav": old})
		p.press("PutAsideButton")
		p.check("in the new game")
		p.eq("old file", p.disk.files().get("old-game-1.sav"), old)
		p.press("RollButton")
		var before := p.everything()
		p = p.reopen()
		p.press("ContinueButton")
		p.eq("continued", p.everything(), before)
		var problem := p.finish()
		if problem != "":
			return "%s: %s" % [result, problem]
	return ""


func test_case_47_going_back_from_the_question() -> String:
	var p := start(game_saved())
	var files := p.disk.files()
	var before := p.everything()
	for back: Callable in [p.press.bind("GoBackButton"), p.key.bind(KEY_ESCAPE)]:
		p.press("ReadyMadeButton")
		p.eq("only the question", shown(p), ["StartQuestion"])
		p.eq("question", p.lines("StartQuestion"), ["Start another game?",
				"Your game will be put aside, and you can no longer go on with it from here.",
				"The file is kept as old-game-1.sav in %s. Nothing is deleted." % real(p.disk.path),
				"Go back", "Put it aside and start"])
		p.eq("focus", p.focus(), p.node("GoBackButton"))
		back.call()
		p.eq("screen", p.everything(), before)
		p.eq("focus after it", p.focus(), p.node("ContinueButton"))
		p.eq("files", p.disk.files(), files)
	return p.finish()


func test_case_48_putting_the_old_game_aside() -> String:
	var p := start(game_saved())
	var old: PackedByteArray = p.disk.files()["game.sav"]
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("files", p.disk.files().keys(), ["game.sav", "old-game-1.sav"])
	p.eq("old game", p.disk.files()["old-game-1.sav"], old)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.check("in the new game")
	p.eq("error", p.screen.save_error, "")
	p = p.reopen()
	p.eq("new game", text_of(p, "ContinueLine"), "The ready-made wizard. Prompts answered: 0 of 12.")
	# The next one gets the next name.
	p.press("ReadyMadeButton")
	p.has("StartQuestion", "The file is kept as old-game-2.sav in ")
	return p.finish()


## What there is of case 50: the message comes with a later order.
func test_an_old_game_that_cannot_be_put_aside() -> String:
	var disk := game_saved()
	var before := disk.files()
	var saves := Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_renaming = true
	var p := start(disk, RITUAL, saves)
	var screen := p.everything()
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("screen", p.everything(), screen)
	p.eq("focus", p.focus(), p.node("ContinueButton"))
	p.eq("game", p.screen.game, null)
	p.eq("files", disk.files(), before)
	return p.finish()


# --- Two scenes on one folder ---


## Both must go on without problems.
func _finish_both(a: Shared.Play, b: Shared.Play) -> String:
	return a.finish() + b.finish()


## Cases 52 to 54 without ChangedLine: B does nothing but show what there is now.
func test_a_file_changed_by_another_scene() -> String:
	# 52: there was no saved game.
	var a := start()
	var b := start(a.disk)
	a.press("ReadyMadeButton")
	var files := a.disk.files()
	b.press("ReadyMadeButton")
	b.eq("52: screen", shown(b), ["StartHeading", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	b.eq("52: focus", b.focus(), b.node("ContinueButton"))
	b.eq("52: game", b.screen.game, null)
	b.eq("52: files", b.disk.files(), files)

	# 53: A has played on. Both buttons.
	for button: String in ["ContinueButton", "ReadyMadeButton"]:
		a.press("RollButton")
		a.answer_all()
		files = a.disk.files()
		var line := text_of(b, "ContinueLine")
		b.press(button)
		b.eq("53: no game after " + button, b.screen.game, null)
		b.eq("53: no question after " + button, b.node("StartQuestion"), null)
		b.eq("53: line has changed", text_of(b, "ContinueLine") == line, false)
		b.eq("53: focus", b.focus(), b.node("ContinueButton"))
		b.eq("53: files", b.disk.files(), files)

	# 54: B shows the question.
	b.press("ReadyMadeButton")
	b.eq("54: asked", shown(b), ["StartQuestion"])
	a.press("RollButton")
	files = a.disk.files()
	b.press("PutAsideButton")
	b.eq("54: game", b.screen.game, null)
	b.eq("54: screen", shown(b), ["StartHeading", "ContinueButton", "ContinueLine", "ReadyMadeButton"])
	b.eq("54: files", b.disk.files(), files)

	# Now it has seen the file, and can go on with it.
	b.press("ContinueButton")
	b.eq("the same game", b.everything(), a.everything())
	return _finish_both(a, b)


# --- Keyboard ---


## Case 55, for the controls there are now.
func test_case_55_keyboard() -> String:
	var problem := ""
	for state: Array in [
		[null, RITUAL, ["ReadyMadeButton"]],
		[game_saved(), RITUAL, ["ContinueButton", "ReadyMadeButton"]],
		[game_saved(), broken_ritual(), ["ContinueButton", "PackErrors"]],
	]:
		var p := start(state[0], state[1])
		_tab_round(p, state[2])
		var before := p.everything()
		p.key(KEY_ESCAPE)
		p.eq("screen after Esc", p.everything(), before)
		p.eq("focus after Esc", p.focus(), p.node(state[2][0]))
		if p.node("ContinueButton") != null and p.node("ReadyMadeButton") != null:
			_up_and_down(p, "ContinueButton", "ReadyMadeButton")
			p.press("ReadyMadeButton")
			_tab_round(p, ["GoBackButton", "PutAsideButton"])
			_up_and_down(p, "GoBackButton", "PutAsideButton")
		problem += p.finish()
	return problem


func _tab_round(p: Shared.Play, names: Array) -> void:
	for shift: bool in [false, true]:
		for i: int in names.size():
			p.eq("Tab %d, shift %s" % [i, shift], p.focus(), p.node(names[-i if shift else i]))
			p.key(KEY_TAB, {"shift_pressed": shift})
		p.eq("round again", p.focus(), p.node(names[0]))


func _up_and_down(p: Shared.Play, first: String, last: String) -> void:
	for step: Array in [[KEY_UP, first], [KEY_DOWN, last], [KEY_DOWN, last], [KEY_UP, first]]:
		p.key(step[0])
		p.eq("after an arrow", p.focus(), p.node(step[1]))


func test_one_key_press_presses_one_button() -> String:
	var p := start(game_saved())
	p.node("ReadyMadeButton").grab_focus()
	p.key_down(KEY_ENTER)
	for i in 8:
		p.key_down(KEY_ENTER, {"echo": true})
	p.key_up(KEY_ENTER)
	p.eq("still asked", shown(p), ["StartQuestion"])
	p.node("PutAsideButton").grab_focus()
	p.key(KEY_SPACE)
	p.eq("not rolled", p.screen.game.state(), "ready_to_roll")
	return p.finish()


# --- What a test gives the scene ---


## Every file below a folder with its bytes, or null if there is no such folder. This
## only reads, unlike the class Folder, which would remove it.
static func _bytes_below(path: String) -> Variant:
	if not DirAccess.dir_exists_absolute(path):
		return null
	var found := {}
	for file_name in DirAccess.get_files_at(path):
		found[file_name] = FileAccess.get_file_as_bytes(path.path_join(file_name))
	for folder_name in DirAccess.get_directories_at(path):
		found[folder_name] = _bytes_below(path.path_join(folder_name))
	return found


func test_case_91_no_save_folder() -> String:
	var before: Variant = _bytes_below(OWNERS_FOLDER)
	for start_with: String in ["", "ready_made"]:
		var screen: Control = load(SCENE).instantiate()
		screen.start_with = start_with
		Shared.Play.root().add_child(screen)
		var labels := screen.find_children("*", "Label", true, false)
		var shows := labels.map(func(label: Label) -> Array: return [label.name, label.text])
		var there := screen.find_child("StartScreen", true, false) != null \
				or screen.find_child("RecordSheet", true, false) != null \
				or screen.find_child("CreationScreen", true, false) != null
		var has_game: bool = screen.game != null or screen.creation != null
		screen.free()
		if shows != [[&"NoSaveFolder", "No save folder was given."]] or there or has_game:
			return "shows %s, a screen: %s, a game: %s" % [shows, there, has_game]
	return "" if _bytes_below(OWNERS_FOLDER) == before else "the owner's folder has changed"


func test_case_92_straight_to_a_new_game() -> String:
	var pressed := start()
	pressed.press("ReadyMadeButton")
	var want := pressed.everything()
	var problem := pressed.finish()
	var p := Shared.Play.new()
	p.eq("ready_made", p.everything(), want)
	p.eq("saved", p.disk.files().keys(), ["game.sav"])
	problem += p.finish()
	# There is no such button yet, so nothing is pressed.
	p = Shared.Play.new(RITUAL, 1, "new_wizard")
	p.eq("new_wizard", shown(p), ["StartHeading", "ReadyMadeButton"])
	p.eq("nothing saved", p.disk.files(), {})
	return problem + p.finish()


func test_case_93_nothing_is_gone_round() -> String:
	var disk := game_saved()
	var before := disk.files()
	var p := Shared.Play.new(RITUAL, 1, "ready_made", disk)
	p.eq("asked", shown(p), ["StartQuestion"])
	p.eq("focus", p.focus(), p.node("GoBackButton"))
	p.eq("files", disk.files(), before)
	var problem := p.finish()
	p = Shared.Play.new(broken_ritual())
	p.eq("mistakes", shown(p), ["PackErrorsHeading", "PackErrors"])
	p.eq("nothing saved", p.disk.files(), {})
	return problem + p.finish()


# --- The scripts ---


func test_the_owners_folder_stands_in_one_place() -> String:
	var found := 0
	for file: String in DirAccess.get_files_at("res://scripts/ui"):
		if file.ends_with(".gd"):
			var code := FileAccess.get_file_as_string("res://scripts/ui/" + file)
			found += code.count("user://")
			if "NOT_SAVED" in code or "does not save" in code:
				return "%s still says that it does not save" % file
	return "" if found == 1 else "user:// is there %d times" % found


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
