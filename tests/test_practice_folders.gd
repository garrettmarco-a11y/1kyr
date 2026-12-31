extends RefCounted
## The practice game and the real game in one data folder, each with a save folder of its
## own, and coming back to the practice game. Case numbers are those of
## hub/specs/practice-pack.md, section 10.
##
## Case 27 plays the practice game to its end. More whole practice games are in
## test_practice_game.gd.

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Files := preload("res://tests/test_save_files.gd")
const Option := preload("res://tests/test_practice_option.gd")
const Whole := preload("res://tests/test_practice_game.gd")
const PRACTICE := Option.PRACTICE

var _script_errors := Shared.Errors.new()
var _owners_before := Option.owners()


## A data folder with a real game in progress, an older one set aside and a save that was
## never finished. Keeps in seen what was on the screen, and the record.
func _real_game(seen: Dictionary = {}) -> Shared.Folder:
	var data := Shared.Folder.new()
	var p := Option.open([], data, {"start_with": "ready_made"})
	data.write("saves/old-game-1.sav", data_bytes(data, "saves/game.sav"))
	p.press("RollButton")
	p.answer_any()
	seen["screen"] = p.visible()
	seen["record"] = p.screen.game.record()
	var problem := p.finish()
	assert(problem == "", problem)
	var whole := data_bytes(data, "saves/game.sav")
	data.write("saves/game.sav.new", whole.slice(0, whole.size() / 2))
	return data


static func data_bytes(data: Shared.Folder, path: String) -> PackedByteArray:
	return FileAccess.get_file_as_bytes(data.path.path_join(path))


## Case 27, and then case 30.
func test_case_27_and_30_a_practice_game_beside_a_real_one() -> String:
	var seen := {}
	var data := _real_game(seen)
	var before: Dictionary = Option.below(data, "saves")
	var p := Whole.Practice.new(data)
	_starts_beside_the_real_game(p, before)
	p.turns(1, 5)
	p.ends_as_case_7()
	var old := data_bytes(data, "practice-saves/game.sav")
	p.press("StartOverButton")
	p.eq("the finished game", p.text("ContinueLine"),
			"Ona. This game is over. Open it to read what you wrote.")
	_puts_aside_and_starts_another(p, before, old)
	return _case_30(p, data, seen)


## The same when the practice game is closed after its first prompt, and put aside then.
func test_case_27_and_30_with_an_unfinished_practice_game() -> String:
	var seen := {}
	var data := _real_game(seen)
	var before: Dictionary = Option.below(data, "saves")
	var p := Option.open(PRACTICE, data)
	_starts_beside_the_real_game(p, before)
	Option.answer_first_prompt(p)
	var old := data_bytes(data, "practice-saves/game.sav")
	p = Option.again(p, PRACTICE)
	_puts_aside_and_starts_another(p, before, old)
	return _case_30(p, data, seen)


func _starts_beside_the_real_game(p: Shared.Play, before: Dictionary) -> void:
	p.eq("files of the real game", before.keys(), ["game.sav", "game.sav.new", "old-game-1.sav"])
	p.eq("no saved practice game", Start.shown(p), ["StartHeading", "PracticeLine", "ReadyMadeButton"])
	p.press("ReadyMadeButton")


## From the start screen, and then the scene is freed. old is the save of the old game.
func _puts_aside_and_starts_another(p: Shared.Play, before: Dictionary, old: PackedByteArray) -> void:
	var data := p.disk
	p.eq("offered", p.node("ContinueButton") != null, true)
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("another game", [p.screen.game.state(), p.screen.game.count()], ["ready_to_roll", 0])
	p.has_line("TopBar", Option.PRACTICE_NAME)
	p.eq("no failed save", p.screen.save_error, "")
	p.screen.free()
	p.eq("saves", Option.below(data, "saves"), before)
	p.eq("practice-saves", Option.below(data, "practice-saves").keys(), ["game.sav", "old-game-1.sav"])
	p.eq("old practice game", data_bytes(data, "practice-saves/old-game-1.sav"), old)
	p.eq("folders", DirAccess.get_directories_at(data.path).size(), 2)


## Case 30: the real game after practice, which is over by then. seen is from _real_game().
func _case_30(practised: Shared.Play, data: Shared.Folder, seen: Dictionary) -> String:
	var practice: Dictionary = Option.below(data, "practice-saves")
	var real := Option.open([], data, {}, 99)
	real.problems = practised.problems
	real.press("ContinueButton")
	real.eq("the real game", real.visible(), seen["screen"])
	real.eq("its record", real.screen.game.record(), seen["record"])
	real.has_line("TopBar", Option.REAL_NAME)
	real.eq("practice-saves after it", Option.below(data, "practice-saves"), practice)
	return real.finish()


func test_case_28_a_real_game_that_cannot_be_opened() -> String:
	var problem := ""
	for bad: String in ["damaged", "another version"]:
		var data := _real_game()
		data.write("saves/game.sav", Files.with_header("{}", "3") if bad == "another version" \
				else Files.with_changed_letter(data_bytes(data, "saves/game.sav")))
		var before: Variant = Option.below(data)
		var p := Option.open(PRACTICE, data)
		p.eq("screen, " + bad, Start.shown(p), ["StartHeading", "PracticeLine", "ReadyMadeButton"])
		p.eq("data folder, " + bad, Option.below(data), before)
		p = Option.again(p, [])
		p.eq("the real game sees it, " + bad, p.node("SaveProblem") != null, true)
		problem += p.finish()
	return problem


func test_case_29_a_real_game_beside_a_practice_game() -> String:
	var data := Shared.Folder.new()
	var p := Option.open(PRACTICE, data, {"start_with": "ready_made"})
	Option.answer_first_prompt(p)
	var before: Dictionary = Option.below(data, "practice-saves")
	p = Option.again(p, [])
	p.eq("screen", Start.shown(p), ["StartHeading", "NewWizardButton", "ReadyMadeButton"])
	p.press("ReadyMadeButton")
	Start.play(p, 1)
	p.eq("played", p.screen.game.count(), 1)
	p.eq("saves", Option.below(data, "saves").keys(), ["game.sav"])
	p.eq("practice-saves", Option.below(data, "practice-saves"), before)
	return p.finish()


func test_case_31_one_place_for_the_save_rules() -> String:
	var data := Shared.Folder.new()
	var p := Option.open(PRACTICE, data)
	p.eq("practice", p.screen.saves._folder, data.path + "/practice-saves")
	p = Option.again(p, [])
	p.eq("real", p.screen.saves._folder, data.path + "/saves")
	var made := []
	for file_name in DirAccess.get_files_at("res://scripts/ui"):
		if file_name.ends_with(".gd"):
			var code := FileAccess.get_file_as_string("res://scripts/ui/" + file_name)
			for i in code.count("SaveFiles.new("):
				made.append(file_name)
			for word: String in ["FileAccess", "DirAccess"]:
				p.eq("%s holds %s" % [file_name, word], code.contains(word), false)
	p.eq("made in", made, ["play_screen.gd"])
	return p.finish()


func test_continue_leads_back_to_the_practice_game() -> String:
	var data := Shared.Folder.new()
	var p := Option.open(PRACTICE, data)
	p.press("ReadyMadeButton")
	Option.answer_first_prompt(p)
	var screen := p.visible()
	var game: Dictionary = p.screen.game.to_data()
	var random := p.rng.state
	var files: Variant = Option.below(data)
	p = Option.again(p, PRACTICE)
	p.eq("line", Start.text_of(p, "ContinueLine"), "The ready-made wizard. Prompts answered: 1 of 5.")
	p.press("ContinueButton")
	p.eq("screen", p.visible(), screen)
	p.eq("game", p.screen.game.to_data(), game)
	p.eq("generator", p.rng.state, random)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.has_line("TopBar", Option.PRACTICE_NAME)
	p.eq("files", Option.below(data), files)
	return p.finish()


## Case 34 for this file. That of the whole suite is compared from outside.
func test_the_owners_folders_are_as_they_were() -> String:
	return "" if Option.owners() == _owners_before else "an owner's folder has changed"


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
