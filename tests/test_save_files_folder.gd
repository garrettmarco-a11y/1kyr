extends RefCounted
## The save folder: stops while saving, saves that fail, old games set aside and two
## copies at once. Case numbers are those of hub/specs/save-and-resume.md, section 12.
## "Answer", "roll" and "act" are the saving of the next made-up data: data(3) is the
## game after three actions.

const Shared := preload("res://tests/test_save_files.gd")

const SAVED := {"error": ""}
const FAILED := {"error": "save_failed"}
const CHANGED := {"error": "save_changed"}


# --- Stopped while saving ---

func test_case_44_to_50_and_52_files_left_by_a_stop() -> String:
	var c := Shared.Check.new()
	var one := _bytes(1)
	var two := _bytes(2)
	var half_header := two.slice(0, two.find(0x0A) / 2)
	var after_header := two.slice(0, two.find(0x0A) + 1)
	var half := two.slice(0, two.size() / 2)
	var empty := PackedByteArray()
	# Case, game.sav, game.sav.new, what opens. The table of 6.2 is all in here.
	var rows := [
		["44", one, null, _data(1)],
		["45", one, empty, _data(1)],
		["46, half", one, half, _data(1)],
		["46, all but a byte", one, two.slice(0, -1), _data(1)],
		["46, half a header", one, half_header, _data(1)],
		["46, a header", one, after_header, _data(1)],
		["47", one, two, _data(2)],
		["48", null, two, _data(2)],
		["49", two, null, _data(2)],
		["50, empty", null, empty, "no_save"],
		["50, half", null, half, "no_save"],
		["50, half a header", null, half_header, "no_save"],
		["damaged beside a good one", one, Shared.with_changed_letter(two), _data(1)],
	]
	for row: Array in rows:
		var folder := Shared.Folder.new()
		if row[1] != null:
			folder.write("game.sav", row[1])
		if row[2] != null:
			folder.write("game.sav.new", row[2])
		var before := folder.files()
		c.same(row[0], Shared.opened(folder), row[3])
		var program := _go_on(folder)
		c.same(row[0] + ", opened only (52)", folder.files(), before)
		c.same(row[0] + ", next save", program.save(_data(3)), SAVED)
		_only_save(c, row[0], folder, 3)
	return c.text()


func test_case_51_stopped_after_each_step() -> String:
	var c := Shared.Check.new()
	for has_save: bool in [true, false]:
		for stop in range(1, 8):
			var label := "stopped after step %d, %s" % [stop, "saved before" if has_save else "first save"]
			var folder := Shared.Folder.new()
			var program := SaveFiles.new(folder.path)
			if has_save:
				program.save(_data(1))
			var made := program.make_bytes(_data(2))
			c.same(label + ", step 1", made["error"], "")
			var bytes: PackedByteArray = made["bytes"]
			var steps: Array[Callable] = [
				program.check_known, program.make_folder, program.finish_earlier_save,
				program.write_new.bind(bytes), program.check_new.bind(bytes), program.replace_save,
			]
			for i in stop - 1:
				c.same("%s, step %d" % [label, i + 2], steps[i].call(), "")
			var old: Variant = _data(1) if has_save else "no_save"
			c.same(label, Shared.opened(folder), old if stop <= 4 else _data(2))
			c.same(label + ", next save", _go_on(folder).save(_data(3)), SAVED)
			_only_save(c, label, folder, 3)
	return c.text()


## Step 4: the only whole file, or the newest, is never the one being written over.
func test_earlier_save_is_finished_before_writing() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav", _bytes(1))
	folder.write("game.sav.new", _bytes(2))
	var program := _go_on(folder)
	c.same("known", program.check_known(), "")
	c.same("finished", program.finish_earlier_save(), "")
	c.same("files", folder.files(), {"game.sav": _bytes(2)})
	return c.text()


func test_case_63_newer_version_beside_a_good_save() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav", _bytes(1))
	folder.write("game.sav.new", Shared.with_header('{"new": true}', "3"))
	var before := folder.files()
	var looked := SaveFiles.new(folder.path).look()
	c.same("result", looked["result"], "wrong_version")
	c.same("path", looked["path"], folder.path.path_join("game.sav.new"))
	c.same("save", SaveFiles.new(folder.path).save(_data(2)), CHANGED)
	c.same("files", folder.files(), before)
	return c.text()


func test_folder_is_made_and_other_files_are_ignored() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var deep := folder.path.path_join("a/b")
	c.same("no folder", SaveFiles.new(deep).look(),
			{"result": "no_save", "path": "", "sha256": "", "data": null})
	c.same("looking makes nothing", folder.files(), {})
	c.same("saved", SaveFiles.new(deep).save(_data(1)), SAVED)
	c.same("opened", SaveFiles.new(deep).look()["data"], _data(1))
	folder.write("game.sav.bak", _bytes(1))
	folder.write("old-game-1.sav", _bytes(1))
	folder.make_folder("game.sav")
	c.same("other files", Shared.opened(folder), "no_save")
	return c.text()


# --- Failing to save ---

func test_case_64_65_folder_in_the_way_of_writing() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := SaveFiles.new(folder.path)
	program.save(_data(1))
	folder.make_folder("game.sav.new")
	c.same("first", program.save(_data(2)), FAILED)
	c.same("second", program.save(_data(3)), FAILED)
	c.same("files", folder.files(), {"game.sav": _bytes(1), "game.sav.new": "folder"})
	c.same("opens", Shared.opened(folder), _data(1))
	folder.remove("game.sav.new")
	c.same("65", program.save(_data(4)), SAVED)
	_only_save(c, "65", folder, 4)
	return c.text()


func test_case_66_path_through_a_file() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("file", PackedByteArray([1]))
	var program := SaveFiles.new(folder.path.path_join("file/saves"))
	c.same("roll", program.save(_data(1)), FAILED)
	c.same("answer", program.save(_data(2)), FAILED)
	c.same("files", folder.files(), {"file": PackedByteArray([1])})
	folder.remove("file")
	c.same("cause gone", program.save(_data(3)), SAVED)
	return c.text()


func test_folder_in_the_way_of_replacing() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.make_folder("game.sav")
	var program := SaveFiles.new(folder.path)
	c.same("first", program.save(_data(1)), FAILED)
	c.same("second", program.save(_data(2)), FAILED)
	c.same("opens", Shared.opened(folder), _data(1))
	folder.remove("game.sav")
	c.same("cause gone", program.save(_data(3)), SAVED)
	_only_save(c, "cause gone", folder, 3)
	return c.text()


func test_case_67_68_renaming_refuses() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.refuses_renaming = true
	c.same("67", program.save(_data(2)), FAILED)
	c.same("67, files", folder.files(), {"game.sav": _bytes(1), "game.sav.new": _bytes(2)})
	c.same("67, opens", Shared.opened(folder), _data(2))
	program.refuses_renaming = false
	c.same("68", program.save(_data(3)), SAVED)
	_only_save(c, "68", folder, 3)
	return c.text()


func test_case_69_renaming_still_refuses() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.refuses_renaming = true
	program.save(_data(2))
	c.same("again", program.save(_data(3)), FAILED)
	c.same("files", folder.files(), {"game.sav": _bytes(1), "game.sav.new": _bytes(2)})
	c.same("opens", Shared.opened(folder), _data(2))
	return c.text()


func test_case_97_reading_back_refuses_once() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.refused_after_writing = 1
	c.same("first", program.save(_data(2)), FAILED)
	c.same("opens", Shared.opened(folder), _data(2))
	c.same("second", program.save(_data(3)), SAVED)
	_only_save(c, "second", folder, 3)
	return c.text()


func test_case_98_reading_back_the_first_save_refuses_once() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := Refusing.new(folder.path)
	program.refused_after_writing = 1
	c.same("start", program.save(_data(1)), FAILED)
	c.same("files", folder.files(), {"game.sav.new": _bytes(1)})
	c.same("roll", program.save(_data(2)), SAVED)
	_only_save(c, "roll", folder, 2)
	return c.text()


func test_case_99_writing_reports_an_error_once() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.reports_write_error_once = true
	c.same("first", program.save(_data(2)), FAILED)
	c.same("opens", Shared.opened(folder), _data(2))
	c.same("second", program.save(_data(3)), SAVED)
	_only_save(c, "second", folder, 3)
	return c.text()


func test_case_100_all_reading_refuses_from_step_6() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.refused_after_writing = 1000
	c.same("first", program.save(_data(2)), FAILED)
	c.same("second", program.save(_data(3)), FAILED)
	program.refused_reads = 0
	program.refused_after_writing = 0
	c.same("third", program.save(_data(4)), SAVED)
	_only_save(c, "third", folder, 4)
	return c.text()


func test_case_102_replacing_takes_the_save_away_and_refuses() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.takes_away_once = true
	c.same("first", program.save(_data(2)), FAILED)
	c.same("files", folder.files(), {"game.sav.new": _bytes(2)})
	c.same("opens", Shared.opened(folder), _data(2))
	c.same("second", program.save(_data(3)), SAVED)
	_only_save(c, "second", folder, 3)
	return c.text()


func test_case_112_one_letter_written_wrong() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := Refusing.new(folder.path)
	program.writes_wrong_once = true
	c.same("start", program.save(_data(1)), FAILED)
	c.same("files", folder.files(), {"game.sav.new": Shared.with_changed_letter(_bytes(1))})
	c.same("roll", program.save(_data(2)), SAVED)
	_only_save(c, "roll", folder, 2)
	return c.text()


func test_only_the_new_file_is_opened_for_writing() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.save(_data(2))
	program.set_aside(program.look()["sha256"])
	program.save(_data(1))
	c.same("written", program.written, ["game.sav.new", "game.sav.new", "game.sav.new"])
	return c.text()


# --- Setting an old game aside ---

func test_case_81_87_put_aside_and_brought_back() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	c.same("name in the question", program.next_aside_name(), "old-game-1.sav")
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(1))
	c.same("moved", folder.files(), {"old-game-1.sav": _bytes(1)})
	c.same("start", program.save(_data(5)), SAVED)
	c.same("81", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(5)})
	folder.rename("game.sav", "elsewhere.sav")
	folder.rename("old-game-1.sav", "game.sav")
	c.same("87", Shared.opened(folder), _data(1))
	# It was forgotten when the other game was started.
	c.same("the new game", program.save(_data(6)), CHANGED)
	return c.text()


func test_case_82_taken_names_are_passed_over() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	folder.write("old-game-1.sav", _bytes(7))
	folder.make_folder("old-game-2.sav")
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(3))
	c.same("files", folder.files(),
			{"old-game-1.sav": _bytes(7), "old-game-2.sav": "folder", "old-game-3.sav": _bytes(1)})
	return c.text()


func test_case_83_first_free_name() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	folder.write("old-game-2.sav", _bytes(7))
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(1))
	c.same("files", folder.files(), {"old-game-1.sav": _bytes(1), "old-game-2.sav": _bytes(7)})
	return c.text()


func test_case_84_newer_file_is_put_aside() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav", _bytes(1))
	folder.write("game.sav.new", _bytes(2))
	var program := SaveFiles.new(folder.path)
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(1))
	c.same("files", folder.files(), {"old-game-1.sav": _bytes(2)})
	return c.text()


func test_case_85_putting_aside_is_refused() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	program.refuses_renaming = true
	var before := folder.files()
	c.same("put aside", program.set_aside(program.look()["sha256"]),
			{"error": "set_aside_failed", "name": ""})
	c.same("files", folder.files(), before)
	# "Go back", then "Continue": the old game goes on.
	program.refuses_renaming = false
	c.same("continue", program.continue_game(program.look()["sha256"])["error"], "")
	c.same("act", program.save(_data(2)), SAVED)
	_only_save(c, "act", folder, 2)
	return c.text()


func test_case_86_start_without_saving() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	program.refuses_renaming = false
	c.same("act again", program.save(_data(8)), SAVED)
	c.same("files", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(8)})
	c.same("act once more", program.save(_data(9)), SAVED)
	c.same("put aside once", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(9)})
	return c.text()


func test_continue_after_starting_without_saving() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	program.refuses_renaming = false
	c.same("continue", program.continue_game(program.look()["sha256"])["data"], _data(1))
	c.same("act", program.save(_data(2)), SAVED)
	_only_save(c, "act", folder, 2)
	return c.text()


func test_case_103_104_old_file_is_held() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_beside_a_held_file(c, folder)
	program.refused_names = []
	program.refuses_renaming = false
	c.same("104", program.save(_data(8)), SAVED)
	c.same("104, files", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(8)})
	return c.text()


func test_case_105_old_file_can_be_read_but_not_renamed() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_beside_a_held_file(c, folder)
	program.refused_names = []
	c.same("reading works", program.save(_data(8)), FAILED)
	c.same("files", folder.files(), {"game.sav": _bytes(1)})
	program.refuses_renaming = false
	c.same("renaming works", program.save(_data(9)), SAVED)
	c.same("files at the end", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(9)})
	return c.text()


func test_case_106_file_can_be_read_again() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav", _bytes(1))
	var program := Refusing.new(folder.path)
	program.refused_names = ["game.sav"]
	var seen: String = program.look()["sha256"]
	c.same("still the same", program.look()["sha256"], seen)
	program.refused_names = []
	c.same("put aside", program.set_aside(seen), {"error": "save_changed", "name": ""})
	c.same("files", folder.files(), {"game.sav": _bytes(1)})
	c.same("look", program.look()["result"], "ready")
	return c.text()


func test_unreadable_file_that_can_be_renamed_is_put_aside() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav", _bytes(1))
	var program := Refusing.new(folder.path)
	program.refused_names = ["game.sav"]
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(1))
	c.same("files", folder.files(), {"old-game-1.sav": _bytes(1)})
	return c.text()


func test_readable_old_file_becomes_unreadable() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	program.refuses_renaming = false
	program.refused_names = ["game.sav"]
	c.same("held", program.save(_data(8)), FAILED)
	c.same("files", folder.files(), {"game.sav": _bytes(1)})
	program.refused_names = []
	c.same("free", program.save(_data(9)), SAVED)
	c.same("files at the end", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(9)})
	return c.text()


func test_case_107_108_109_new_file_cannot_be_read() -> String:
	var c := Shared.Check.new()
	var two := _bytes(2)
	# Case, the bytes of game.sav.new, and what is put aside in the end.
	for row: Array in [["108", two.slice(0, two.size() / 2), _bytes(1)], ["109", two, two]]:
		var folder := Shared.Folder.new()
		folder.write("game.sav", _bytes(1))
		folder.write("game.sav.new", row[1])
		var before := folder.files()
		var program := Refusing.new(folder.path)
		program.refused_names = ["game.sav.new"]
		var looked := program.look()
		c.same("107", looked["result"], "cannot_open")
		c.same("107, path", looked["path"], folder.path.path_join("game.sav.new"))
		c.same("107, put aside", program.set_aside(looked["sha256"]),
				{"error": "set_aside_failed", "name": ""})
		c.same("107, files", folder.files(), before)
		program.start_without_saving(looked["sha256"])
		c.same(row[0] + ", start", program.save(_data(6)), FAILED)
		c.same(row[0] + ", files after the start", folder.files(), before)
		program.refused_names = []
		c.same(row[0] + ", act", program.save(_data(7)), SAVED)
		c.same(row[0] + ", files", folder.files(), {"old-game-1.sav": row[2], "game.sav": _bytes(7)})
	return c.text()


func test_case_110_only_a_new_file_that_cannot_be_read() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	folder.write("game.sav.new", _bytes(1))
	var program := Refusing.new(folder.path)
	program.refused_names = ["game.sav.new"]
	c.same("look", program.look()["result"], "cannot_open")
	c.same("save", program.save(_data(2)), FAILED)
	return c.text()


func test_case_111_only_a_damaged_new_file() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var damaged := Shared.with_changed_letter(_bytes(1))
	folder.write("game.sav.new", damaged)
	var program := SaveFiles.new(folder.path)
	var looked := program.look()
	c.same("look", looked["result"], "damaged")
	c.same("put aside", program.set_aside(looked["sha256"]), _aside(1))
	c.same("start", program.save(_data(2)), SAVED)
	c.same("files", folder.files(), {"old-game-1.sav": damaged, "game.sav": _bytes(2)})
	return c.text()


func test_case_113_put_aside_once_though_the_save_fails() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	folder.make_folder("game.sav.new")
	program.refuses_renaming = false
	c.same("first", program.save(_data(8)), FAILED)
	c.same("files", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav.new": "folder"})
	folder.remove("game.sav.new")
	c.same("second", program.save(_data(9)), SAVED)
	c.same("files at the end", folder.files(), {"old-game-1.sav": _bytes(1), "game.sav": _bytes(9)})
	return c.text()


func test_case_114_old_file_is_changed() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	folder.write("game.sav", _bytes(2))
	program.refuses_renaming = false
	c.same("first", program.save(_data(8)), CHANGED)
	c.same("second", program.save(_data(9)), CHANGED)
	c.same("files", folder.files(), {"game.sav": _bytes(2)})
	return c.text()


func test_case_115_old_file_is_taken_away() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _started_without_saving(c, folder)
	folder.remove("game.sav")
	program.refuses_renaming = false
	c.same("act", program.save(_data(8)), SAVED)
	_only_save(c, "act", folder, 8)
	return c.text()


# --- Two copies at once ---

func test_case_90_first_copy_to_save_keeps_the_file() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	_saved_once(folder)
	var a := _go_on(folder)
	var b := _go_on(folder)
	c.same("A", a.save(_data(2)), SAVED)
	c.same("B", b.save(_data(3)), CHANGED)
	c.same("B again", b.save(_data(4)), CHANGED)
	c.same("files", folder.files(), {"game.sav": _bytes(2)})
	return c.text()


## The part of cases 91 and 92 that needs no screen.
func test_start_screen_that_is_out_of_date() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var a := SaveFiles.new(folder.path)
	var b := SaveFiles.new(folder.path)
	var nothing: String = b.look()["sha256"]
	c.same("A starts", a.set_aside(a.look()["sha256"]), {"error": "", "name": ""})
	a.save(_data(1))
	c.same("B starts", b.set_aside(nothing), {"error": "save_changed", "name": ""})
	var seen: String = b.look()["sha256"]
	a.save(_data(2))
	c.same("B continues", b.continue_game(seen)["error"], "save_changed")
	c.same("B knows nothing", b.save(_data(9)), CHANGED)
	c.same("files", folder.files(), {"game.sav": _bytes(2)})
	return c.text()


func test_case_93_answered_while_the_question_is_shown() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var a := _saved_once(folder)
	var b := SaveFiles.new(folder.path)
	var seen: String = b.look()["sha256"]
	a.save(_data(2))
	c.same("B", b.set_aside(seen), {"error": "save_changed", "name": ""})
	c.same("files", folder.files(), {"game.sav": _bytes(2)})
	return c.text()


func test_case_94_file_is_deleted() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var a := _saved_once(folder)
	folder.remove("game.sav")
	c.same("A", a.save(_data(2)), SAVED)
	_only_save(c, "A", folder, 2)
	return c.text()


func test_case_101_renaming_refuses_for_one_copy() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	_saved_once(folder)
	var a := _go_on(folder)
	var b := _go_on(folder)
	b.refuses_renaming = true
	c.same("B", b.save(_data(2)), FAILED)
	c.same("files", folder.files(), {"game.sav": _bytes(1), "game.sav.new": _bytes(2)})
	c.same("A", a.save(_data(3)), CHANGED)
	b.refuses_renaming = false
	c.same("B again", b.save(_data(4)), SAVED)
	_only_save(c, "B again", folder, 4)
	return c.text()


# --- Whether it is still the same game, and whether it was ever saved ---

func test_still_the_saved_game_that_was_seen() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := Refusing.new(folder.path)
	var none: String = program.look()["sha256"]
	c.same("no saved game", program.is_still(none), true)
	folder.write("game.sav.new", _bytes(1).slice(0, 30))
	c.same("only a cut off save", program.is_still(none), true)
	folder.remove("game.sav.new")

	var other := _saved_once(folder)
	c.same("there is one by now", program.is_still(none), false)
	var good: String = program.look()["sha256"]
	var before := folder.files()
	c.same("a good one", program.is_still(good), true)
	c.same("asked by another object", SaveFiles.new(folder.path).is_still(good), true)
	c.same("asking changes no file", folder.files(), before)
	# Asking is not opening: this program still does not know the file.
	c.same("saving after asking", program.save(_data(5)), CHANGED)

	other.save(_data(2))
	c.same("changed by a second object", program.is_still(good), false)
	c.same("its own save, but an earlier one", other.is_still(good), false)
	c.same("seen again", program.is_still(program.look()["sha256"]), true)
	folder.remove("game.sav")
	c.same("deleted", program.is_still(good), false)
	c.same("none again", program.is_still(none), true)
	return c.text()


func test_still_a_saved_game_that_cannot_be_read() -> String:
	var c := Shared.Check.new()
	for held: String in ["game.sav", "game.sav.new"]:
		var folder := Shared.Folder.new()
		folder.write(held, _bytes(1))
		var program := Refusing.new(folder.path)
		var good: String = program.look()["sha256"]
		program.refused_names = [held]
		var seen: String = program.look()["sha256"]
		c.same(held + ", read before and held now", program.is_still(good), false)
		c.same(held + ", held", program.is_still(seen), true)
		folder.write(held, _bytes(2))
		c.same(held + ", another file, but held", program.is_still(seen), true)
		c.same(held + ", held is not none", program.is_still(""), false)
		program.refused_names = []
		c.same(held + ", can be read by now", program.is_still(seen), false)
	return c.text()


func test_ever_saved_in_a_new_game() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := Refusing.new(folder.path)
	c.same("new object", program.was_ever_saved(), false)
	program.set_aside(program.look()["sha256"])
	c.same("nothing to put aside", program.was_ever_saved(), false)
	program.refuses_renaming = true
	c.same("first save", program.save(_data(1)), FAILED)
	c.same("after a first save that failed", program.was_ever_saved(), false)
	program.refuses_renaming = false
	c.same("second save", program.save(_data(2)), SAVED)
	c.same("after a second save that worked", program.was_ever_saved(), true)
	program.refuses_renaming = true
	c.same("third save", program.save(_data(3)), FAILED)
	c.same("after a third save that failed", program.was_ever_saved(), true)
	return c.text()


func test_ever_saved_in_a_continued_game() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	_saved_once(folder)
	var program := Refusing.new(folder.path)
	var seen: String = program.look()["sha256"]
	c.same("only looked at", program.was_ever_saved(), false)
	program.continue_game("another")
	c.same("not continued", program.was_ever_saved(), false)
	c.same("continued", program.continue_game(seen)["error"], "")
	c.same("after continuing", program.was_ever_saved(), true)
	program.refuses_renaming = true
	c.same("save", program.save(_data(2)), FAILED)
	c.same("after a save that failed", program.was_ever_saved(), true)
	return c.text()


func test_ever_saved_after_putting_aside() -> String:
	var c := Shared.Check.new()
	var folder := Shared.Folder.new()
	var program := _saved_once(folder)
	var seen: String = program.look()["sha256"]
	c.same("another file was seen", program.set_aside("another")["error"], "save_changed")
	c.same("nothing was put aside", program.was_ever_saved(), true)
	program.refuses_renaming = true
	c.same("refused", program.set_aside(seen)["error"], "set_aside_failed")
	c.same("after a refusal", program.was_ever_saved(), true)
	program.start_without_saving(seen)
	c.same("started without saving", program.was_ever_saved(), false)
	c.same("its save", program.save(_data(5)), FAILED)
	c.same("after its save failed", program.was_ever_saved(), false)
	program.refuses_renaming = false
	c.same("its next save", program.save(_data(6)), SAVED)
	c.same("after its save worked", program.was_ever_saved(), true)
	c.same("put aside", program.set_aside(program.look()["sha256"]), _aside(2))
	c.same("after putting aside", program.was_ever_saved(), false)
	return c.text()


# --- The owner's own save ---

func test_case_96_no_rule_names_the_user_folder() -> String:
	var c := Shared.Check.new()
	var searched := 0
	for file_name in DirAccess.get_files_at("res://scripts/sim"):
		if not file_name.ends_with(".gd"):
			continue
		searched += 1
		var text := FileAccess.get_file_as_string("res://scripts/sim/" + file_name)
		c.same(file_name, text.contains("user://"), false)
		if file_name.begins_with("save_files"):
			for word: String in ["rand", "Random", "Time.", "OS."]:
				c.same("%s, %s" % [file_name, word], text.contains(word), false)
	c.same("scripts found", searched > 2, true)
	return c.text()


# --- Helpers ---

func _data(actions: int) -> Dictionary:
	return Shared.data(actions)


func _bytes(actions: int) -> PackedByteArray:
	return Shared.bytes_of(_data(actions))


func _aside(n: int) -> Dictionary:
	return {"error": "", "name": "old-game-%d.sav" % n}


## A new program that continues the saved game, or starts one if there is none.
func _go_on(folder: Shared.Folder) -> Refusing:
	var program := Refusing.new(folder.path)
	var looked := program.look()
	if looked["result"] == "ready":
		program.continue_game(looked["sha256"])
	return program


func _saved_once(folder: Shared.Folder) -> Refusing:
	var program := Refusing.new(folder.path)
	program.save(_data(1))
	return program


func _only_save(c: Shared.Check, label: String, folder: Shared.Folder, actions: int) -> void:
	c.same(label + ", files", folder.files(), {"game.sav": _bytes(actions)})
	c.same(label + ", opens", Shared.opened(folder), _data(actions))


## Case 86 up to the point where renaming works again.
func _started_without_saving(c: Shared.Check, folder: Shared.Folder) -> Refusing:
	folder.write("game.sav", _bytes(1))
	var program := Refusing.new(folder.path)
	program.refuses_renaming = true
	_start_and_act_twice(c, folder, program, "ready")
	return program


## Case 103.
func _started_beside_a_held_file(c: Shared.Check, folder: Shared.Folder) -> Refusing:
	folder.write("game.sav", _bytes(1))
	var program := Refusing.new(folder.path)
	program.refuses_renaming = true
	program.refused_names = ["game.sav"]
	_start_and_act_twice(c, folder, program, "cannot_open")
	return program


func _start_and_act_twice(c: Shared.Check, folder: Shared.Folder, program: Refusing, result: String) -> void:
	var looked := program.look()
	c.same("look", looked["result"], result)
	c.same("put aside", program.set_aside(looked["sha256"]), {"error": "set_aside_failed", "name": ""})
	program.start_without_saving(looked["sha256"])
	for actions: int in [5, 6, 7]:
		c.same("save %d" % actions, program.save(_data(actions)), FAILED)
	c.same("old file", folder.files(), {"game.sav": _bytes(1)})


## A program whose reading, writing and renaming can be made to fail.
class Refusing:
	extends SaveFiles

	var refuses_renaming := false
	## The next rename takes the file with the new name away, and then refuses.
	var takes_away_once := false
	## Names of files that cannot be read.
	var refused_names: Array = []
	## How many of the next reads refuse, and how many will after each write.
	var refused_reads := 0
	var refused_after_writing := 0
	var reports_write_error_once := false
	var writes_wrong_once := false
	## The name of every file that was opened for writing.
	var written: Array = []

	func read_file(path: String) -> Variant:
		if refused_reads > 0:
			refused_reads -= 1
			return null
		return null if refused_names.has(path.get_file()) else super(path)

	func write_file(path: String, bytes: PackedByteArray) -> Error:
		written.append(path.get_file())
		refused_reads = refused_after_writing
		refused_after_writing = 0
		if writes_wrong_once:
			writes_wrong_once = false
			return super(path, Shared.with_changed_letter(bytes))
		var error := super(path, bytes)
		if reports_write_error_once:
			reports_write_error_once = false
			return ERR_FILE_CANT_WRITE
		return error

	func rename_file(from: String, to: String) -> Error:
		if refuses_renaming:
			return ERR_FILE_NO_PERMISSION
		if takes_away_once:
			takes_away_once = false
			DirAccess.remove_absolute(to)
			return ERR_FILE_NO_PERMISSION
		return super(from, to)
