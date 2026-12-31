extends RefCounted
## The bytes of a save file: made, checked and read back. Case numbers are those of
## hub/specs/save-and-resume.md, section 12, with made-up data in place of a game.
## The save folder is in test_save_files_folder.gd, which uses the helpers at the
## end of this file too.

## Worked out with Python's hashlib, not with the code under test.
const SMALL_HEADER := "1kyr-save 2 69 578fa8ab6129b40809027337d711fae476bcd10352fb8477e2924e50c5f2e994\n"
const SMALL_JSON := '{"a":[1,-5,true,false,null],"z":{},"é":"x\\u000by \\\\v \\"q\\"\\n日本"}'

const MAX := 9007199254740991


# --- Format ---

func test_small_file_worked_out_apart() -> String:
	var c := Check.new()
	var small := {"z": {}, "é": "x\u000by \\v \"q\"\n日本", "a": [1, -5, true, false, null]}
	var expected := (SMALL_HEADER + SMALL_JSON).to_utf8_buffer()
	c.same("made", SaveFilesFormat.make_bytes(small), {"error": "", "bytes": expected})
	c.same("read", SaveFilesFormat.check_bytes(expected), {"result": "ready", "data": small})
	return c.text()


func test_opened_data_gives_the_same_bytes() -> String:
	var c := Check.new()
	var folder := Folder.new()
	SaveFiles.new(folder.path).save(data(1))
	var before := folder.files()
	var program := SaveFiles.new(folder.path)
	var opened := program.continue_game(program.look()["sha256"])
	c.same("saved again", program.save(opened["data"]), {"error": ""})
	c.same("files", folder.files(), before)
	return c.text()


func test_what_is_handed_out_is_a_copy() -> String:
	var c := Check.new()
	var folder := Folder.new()
	var program := SaveFiles.new(folder.path)
	var given := data(1)
	program.save(given)
	c.same("given data", given, data(1))
	program.look()["data"]["list"].append("changed")
	c.same("looked at again", program.look()["data"], data(1))
	return c.text()


# --- Numbers ---

func test_case_38_every_number_is_an_int() -> String:
	var c := Check.new()
	var numbers := {"marker": 5, "deep": [[{"n": [0, -1, MAX, -MAX]}]], "flags": [true, false]}
	var read: Dictionary = SaveFilesFormat.check_bytes(bytes_of(numbers))["data"]
	# Godot does not take [1] and [1.0] for equal.
	c.same("data", read, numbers)
	c.same("type", typeof(read["deep"][0][0]["n"][2]), TYPE_INT)
	c.same("has", [5, 8].has(read["marker"]), true)
	return c.text()


func test_case_39_refused_numbers_in_a_file() -> String:
	var c := Check.new()
	for number: String in ["1.5", "1e300", "1e400", "-0.25", "9007199254740992", "-9007199254740992"]:
		for json: String in ['{"a":%s}', '{"a":[{"b":[0,%s]}]}']:
			c.same(json % number, _result(with_header(json % number)), "damaged")
	return c.text()


func test_data_that_cannot_be_saved() -> String:
	var c := Check.new()
	var folder := Folder.new()
	var program := SaveFiles.new(folder.path)
	program.save(data(1))
	var before := folder.files()
	var too_deep := []
	for i in 300:
		too_deep = [too_deep]
	var values := [1.0, 0.5, NAN, INF, MAX + 1, -MAX - 1, &"name", Vector2i.ONE, {1: "a"},
			PackedStringArray(["a"]), RefCounted.new(), too_deep]
	for value: Variant in values:
		c.same(type_string(typeof(value)), program.save({"a": [{"b": value}]}), {"error": "save_failed"})
	c.same("files", folder.files(), before)
	c.same("next save", program.save(data(2)), {"error": ""})
	return c.text()


func test_data_in_itself_cannot_be_saved() -> String:
	var ring := {}
	ring["ring"] = ring
	var error: String = SaveFilesFormat.make_bytes(ring)["error"]
	ring.clear()
	return "" if error == "save_failed" else "expected save_failed, got '%s'" % error


# --- Text ---

func test_case_40_text_comes_back_exactly() -> String:
	var c := Check.new()
	var texts: Array[String] = [
		"\"Quote\" 'single' “curly” \\n \\v [b]", "two  spaces", "a\ttab", "a\nline", "\n\nempty",
		"carriage\r\nreturn", "é", "e\u0301", "ß", "日本", "😀", "👨‍👩‍👧", "\\", "\\\\", "\\\\v", "\\u000b",
		"\\u0000", "/", "\u007f\u0085\u2028\ufeff", "", "  A line.  ",
	]
	for code in range(0x01, 0x20):
		texts.append("a%sb" % String.chr(code))
		texts.append("\\%s\\v" % String.chr(code))
	texts.append("".join(texts))
	for text in texts:
		var saved := {"text": text, "deep": [{text + "key": text}]}
		var read: Variant = SaveFilesFormat.check_bytes(bytes_of(saved))["data"]
		if read == null:
			c.same(text.c_escape(), read, saved)
			continue
		c.same(text.c_escape(), _codes(read["text"]), _codes(text))
		c.same(text.c_escape() + " deep", read, saved)
	return c.text()


func test_case_41_vertical_tab_and_typed_backslash_v() -> String:
	var c := Check.new()
	var text := "one\u000btwo \\v three\\\u000b"
	var bytes := bytes_of({"text": text})
	var body := bytes.slice(bytes.find(0x0A) + 1).get_string_from_utf8()
	c.same("file", body, '{"text":"one\\u000btwo \\\\v three\\\\\\u000b"}')
	c.same("Godot's parser", JSON.new().parse(body), OK)
	c.same("read", SaveFilesFormat.check_bytes(bytes)["data"], {"text": text})
	return c.text()


# --- Files that cannot be opened ---

func test_case_53_empty() -> String:
	return _refused({"empty": PackedByteArray()}, "incomplete")


func test_case_54_cut_off() -> String:
	var save := bytes_of(data(1))
	var body_at := save.find(0x0A) + 1
	return _refused({
		"after 4 bytes": save.slice(0, 4),
		"after the word": save.slice(0, 9),
		"in the header": save.slice(0, 40),
		"before the line feed": save.slice(0, body_at - 1),
		"after the header": save.slice(0, body_at),
		"in the middle": save.slice(0, (body_at + save.size()) / 2),
		"before the last byte": save.slice(0, -1),
	}, "incomplete")


func test_case_55_56_57_damaged() -> String:
	var save := bytes_of(data(1))
	var header := save.slice(0, save.find(0x0A) + 1).get_string_from_utf8()
	var changes := {
		"a letter changed": with_changed_letter(save),
		"a byte added": save + PackedByteArray([0x20]),
		"hello": "hello".to_utf8_buffer(),
		"a picture": PackedByteArray([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0, 0, 0, 13]),
		"a picture without a line feed": PackedByteArray([0xFF, 0xD8, 0xFF, 0xE0, 0, 16]),
		"{}": "{}".to_utf8_buffer(),
		"only a line feed": "\n".to_utf8_buffer(),
	}
	# The same file with a header of another form.
	for form: Array in [[" 2 ", " 02 "], [" 2 ", " 0 "], [" 2 ", " +2 "], [" 2 ", "  2 "],
			[" 2 ", " 2 0"], ["1kyr", "\ufeff1kyr"], ["1kyr", "1KYR"], ["\n", " \n"], ["\n", "\r\n"], ["\n", "0\n"]]:
		var other := header.replace(form[0], form[1])
		changes[other.c_escape()] = other.to_utf8_buffer() + save.slice(header.length())
	return _refused(changes, "damaged")


func test_case_58_59_another_version() -> String:
	var newer := with_header('{"new": true}', "3")
	return _refused({
		"whole": newer,
		"cut off after its header": newer.slice(0, newer.find(0x0A) + 1),
		"a huge version": with_header("{}", "99999999999999999999999"),
	}, "wrong_version")


func test_case_60_whole_but_not_our_data() -> String:
	var deep := "[".repeat(300) + "]".repeat(300)
	var files := {}
	for body: String in ["[]", "not JSON", "", "null", "1", '{"a":1', '{} {}', '{"a":"\\v"}',
			'{"a":"\\u0000"}', '{"a":"\\ud83d"}', "\ufeff{}", '{"a":%s}' % deep]:
		files[body.c_escape()] = with_header(body)
	# Not UTF-8: a stray byte, a cut character, too long a form, a surrogate, too high.
	for hex: String in ["ff", "80", "c3", "e697", "c0af", "e08080", "eda080", "f4908080", "00"]:
		files["byte " + hex] = with_header_bytes('{"a":"'.to_utf8_buffer() + hex.hex_decode() + '"}'.to_utf8_buffer())
	return _refused(files, "damaged")


func test_length_too_large_for_an_int_is_incomplete() -> String:
	var file := ("1kyr-save 1 99999999999999999999 %s\n{}" % "0".repeat(64)).to_utf8_buffer()
	return _refused({"length": file}, "incomplete")


## Row 10 of 8.1, with a stand-in for the checks of 8.2.
func test_data_that_does_not_fit() -> String:
	var c := Check.new()
	var folder := Folder.new()
	SaveFiles.new(folder.path).save(data(1))
	var before := folder.files()
	var seen := []
	var refuse := func(given: Dictionary) -> bool:
		seen.append(given)
		return false
	var looked := SaveFiles.new(folder.path, refuse).look()
	c.same("refused", [looked["result"], looked["data"]], ["damaged", null])
	c.same("what it was given", seen, [data(1)])
	c.same("files", folder.files(), before)
	var accept := func(_given: Dictionary) -> bool: return true
	c.same("accepted", SaveFiles.new(folder.path, accept).look()["result"], "ready")
	return c.text()


func test_case_62_nothing_is_given() -> String:
	var c := Check.new()
	c.same("nothing", SaveFilesFormat.check_bytes(null), {"result": "cannot_open", "data": null})
	return c.text()


## Each file is game.sav. It is refused, then put aside, and a new game is saved.
func _refused(files: Dictionary, result: String) -> String:
	var c := Check.new()
	for label: String in files:
		var folder := Folder.new()
		folder.write("game.sav", files[label])
		var before := folder.files()
		var program := SaveFiles.new(folder.path)
		var looked := program.look()
		c.same(label, [looked["result"], looked["data"]], [result, null])
		c.same(label + ", path", looked["path"], folder.path.path_join("game.sav"))
		c.same(label + ", looked at", folder.files(), before)
		c.same(label + ", continued", program.continue_game(looked["sha256"])["error"], "save_changed")
		c.same(label + ", put aside", program.set_aside(looked["sha256"]),
				{"error": "", "name": "old-game-1.sav"})
		c.same(label + ", saved", SaveFiles.new(folder.path).save(data(2)), {"error": ""})
		c.same(label + ", files", folder.files(),
				{"game.sav": bytes_of(data(2)), "old-game-1.sav": files[label]})
		c.same(label + ", new game", opened(folder), data(2))
	return c.text()


func _result(bytes: PackedByteArray) -> String:
	return SaveFilesFormat.check_bytes(bytes)["result"]


func _codes(text: String) -> Array:
	return range(text.length()).map(func(i: int) -> int: return text.unicode_at(i))


# --- Helpers, for the other test file too ---

## Made-up data of a game after so many actions.
static func data(actions: int) -> Dictionary:
	var texts := []
	for i in actions:
		texts.append("Answer %d: “é”, 日本." % (i + 1))
	return {"count": actions, "list": texts, "none": null, "flag": true, "inner": {"used": [0, 1, -2]}}


static func bytes_of(given: Dictionary) -> PackedByteArray:
	return SaveFilesFormat.make_bytes(given)["bytes"]


## A right header over any text or bytes, made without the code under test.
static func with_header(body: String, version := "2") -> PackedByteArray:
	return with_header_bytes(body.to_utf8_buffer(), version)


static func with_header_bytes(body: PackedByteArray, version := "2") -> PackedByteArray:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	if not body.is_empty():
		context.update(body)
	var checksum := context.finish().hex_encode()
	return ("1kyr-save %s %d %s\n" % [version, body.size(), checksum]).to_utf8_buffer() + body


## A save of data() with the "A" of an answer made a "B".
static func with_changed_letter(save: PackedByteArray) -> PackedByteArray:
	var changed := save.duplicate()
	changed[changed.find(0x41)] = 0x42
	return changed


## The data that new objects find in the folder, or the result if it is not ready.
static func opened(folder: Folder) -> Variant:
	var looked := SaveFiles.new(folder.path).look()
	return looked["data"] if looked["result"] == "ready" else looked["result"]


## An empty folder of its own for one test, removed when the test lets go of it.
class Folder:
	extends RefCounted

	static var _count := 0

	var path: String

	func _init() -> void:
		_count += 1
		path = "user://test_save_files_%d_%d" % [OS.get_process_id(), _count]
		_remove(path)
		DirAccess.make_dir_recursive_absolute(path)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			_remove(path)

	func write(file_name: String, bytes: PackedByteArray) -> void:
		var file := FileAccess.open(path.path_join(file_name), FileAccess.WRITE)
		file.store_buffer(bytes)
		file.close()

	func make_folder(folder_name: String) -> void:
		DirAccess.make_dir_absolute(path.path_join(folder_name))

	func remove(file_name: String) -> void:
		DirAccess.remove_absolute(path.path_join(file_name))

	func rename(from: String, to: String) -> void:
		DirAccess.rename_absolute(path.path_join(from), path.path_join(to))

	## The bytes of every file by its name, and "folder" for a folder.
	func files() -> Dictionary:
		var found := {}
		for file_name in DirAccess.get_files_at(path):
			found[file_name] = FileAccess.get_file_as_bytes(path.path_join(file_name))
		for folder_name in DirAccess.get_directories_at(path):
			found[folder_name] = "folder"
		return found

	static func _remove(target: String) -> void:
		if not DirAccess.dir_exists_absolute(target):
			return
		for file_name in DirAccess.get_files_at(target):
			DirAccess.remove_absolute(target.path_join(file_name))
		for folder_name in DirAccess.get_directories_at(target):
			_remove(target.path_join(folder_name))
		DirAccess.remove_absolute(target)


## Collects what is not as expected.
class Check:
	extends RefCounted

	var _wrong: Array[String] = []

	func same(what: String, got: Variant, expected: Variant) -> void:
		if typeof(got) != typeof(expected) or got != expected:
			_wrong.append("%s: expected %s, got %s" % [what, _show(expected), _show(got)])

	func text() -> String:
		return "; ".join(_wrong)

	func _show(value: Variant) -> String:
		return str(value).left(300)
