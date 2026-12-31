class_name SaveFilesFormat
extends RefCounted
## The bytes of a save file: plain data into bytes, and bytes back into data.
## The format is in hub/specs/save-and-resume.md, sections 3.2 to 4.2, and the
## order of the checks in section 8.1.
##
## Only version 2 is written; 1 and 2 are read. The data of a version 1 file is brought
## to the form of version 2 by save_upgrade.gd before anything else looks at it, and the
## file itself stays as it is.
##
## Plain data is a dictionary with text for keys, holding dictionaries, lists,
## text, ints, true, false and null. What the fields mean is not looked at here.
## Nothing here touches a file.

const WORD := "1kyr-save"
const VERSION := 2
const VERSION_BEFORE := 1

## The whole numbers that a float, which is what the parser gives, holds exactly.
const NUMBER_MAX := 9007199254740991

## Data nested deeper than this is neither written nor read. A game stays far below
## it, and Godot itself gives up on much deeper data, with an error in the log.
const MAX_DEPTH := 200

const LINE_FEED := 0x0A
const HEADER_FORM := "\\A" + WORD + " ([1-9][0-9]*) (0|[1-9][0-9]*) ([0-9a-f]{64})\\z"


## Returns {"error": "", "bytes": the whole file}, or save_failed and no bytes.
static func make_bytes(data: Dictionary) -> Dictionary:
	var failed := {"error": "save_failed", "bytes": PackedByteArray()}
	if not _is_plain(data, 1):
		return failed
	var body := _to_json(data).to_utf8_buffer()
	var again: Variant = _parse(body.get_string_from_utf8())
	if again == null or again != data:
		return failed
	var header := "%s %d %d %s\n" % [WORD, VERSION, body.size(), sha256(body)]
	return {"error": "", "bytes": header.to_utf8_buffer() + body}


## Rows 2 to 11 of section 8.1. bytes is null if the file could not be read.
## fits is given the data and says whether it fits; without one, everything does.
## Returns {"result": ..., "data": ...}; data is null unless the result is ready.
static func check_bytes(bytes: Variant, fits := Callable()) -> Dictionary:
	if bytes == null:
		return {"result": "cannot_open", "data": null}
	var header := _header(bytes)
	if header.has("result"):
		return {"result": header["result"], "data": null}
	if not header["version"] in [str(VERSION), str(VERSION_BEFORE)]:
		return {"result": "wrong_version", "data": null}
	var state := _body_state(header)
	if state != "whole":
		return {"result": state, "data": null}
	var data: Variant = _read_body(header["body"])
	if data != null and header["version"] == str(VERSION_BEFORE):
		data = SaveUpgrade.to_version_2(data)
	if data == null or (fits.is_valid() and not fits.call(data)):
		return {"result": "damaged", "data": null}
	return {"result": "ready", "data": data}


## Section 3.3. The version does not matter.
static func is_whole(bytes: PackedByteArray) -> bool:
	return _state(bytes) == "whole"


## Section 3.4: what a stopped save leaves behind. The version does not matter.
static func is_cut_off(bytes: PackedByteArray) -> bool:
	return _state(bytes) == "incomplete"


static func sha256(bytes: PackedByteArray) -> String:
	var context := HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	# Godot refuses to add nothing.
	if not bytes.is_empty():
		context.update(bytes)
	return context.finish().hex_encode()


# --- The header ---

## "whole", "incomplete" or "damaged", whatever the version.
static func _state(bytes: PackedByteArray) -> String:
	var header := _header(bytes)
	return header["result"] if header.has("result") else _body_state(header)


## Rows 3 to 5: {"result": ...} if one of them applies. Otherwise the parts of the
## header and the body after it. The version stays text, as it can have any length.
static func _header(bytes: PackedByteArray) -> Dictionary:
	if bytes.is_empty():
		return {"result": "incomplete"}
	var end := bytes.find(LINE_FEED)
	if end == -1:
		var word := WORD.to_utf8_buffer()
		var shared := mini(bytes.size(), word.size())
		var begins := bytes.slice(0, shared) == word.slice(0, shared)
		return {"result": "incomplete" if begins else "damaged"}
	var line := bytes.slice(0, end)
	# Only plain characters are decoded: Godot logs an error for others.
	for byte in line:
		if byte < 0x20 or byte > 0x7E:
			return {"result": "damaged"}
	var parts := RegEx.create_from_string(HEADER_FORM).search(line.get_string_from_ascii())
	if parts == null:
		return {"result": "damaged"}
	return {
		"version": parts.get_string(1),
		"length": parts.get_string(2),
		"checksum": parts.get_string(3),
		"body": bytes.slice(end + 1),
	}


## Rows 7 and 8, or "whole".
static func _body_state(header: Dictionary) -> String:
	var body: PackedByteArray = header["body"]
	var length: String = header["length"]
	# A length of more digits than an int holds is more than any file has.
	if length.length() > 18 or body.size() < length.to_int():
		return "incomplete"
	if body.size() > length.to_int() or sha256(body) != header["checksum"]:
		return "damaged"
	return "whole"


# --- The data ---

static func _is_plain(value: Variant, depth: int) -> bool:
	match typeof(value):
		TYPE_NIL, TYPE_BOOL, TYPE_STRING:
			return true
		TYPE_INT:
			return value >= -NUMBER_MAX and value <= NUMBER_MAX
		TYPE_ARRAY:
			if depth > MAX_DEPTH:
				return false
			for item: Variant in value:
				if not _is_plain(item, depth + 1):
					return false
			return true
		TYPE_DICTIONARY:
			if depth > MAX_DEPTH:
				return false
			for key: Variant in value:
				if not key is String or not _is_plain(value[key], depth + 1):
					return false
			return true
	return false


## Fields are sorted, so that the same data always gives the same bytes.
static func _to_json(data: Dictionary) -> String:
	var json := JSON.stringify(data, "", true)
	# Godot leaves most control characters as they are, which JSON does not allow.
	for code in range(0x01, 0x20):
		json = json.replace(String.chr(code), "\\u%04x" % code)
	# It writes U+000B as \v, which its own parser refuses. An escaped backslash
	# followed by a "v" looks the same from its second half on, so escaped
	# backslashes are out of the way meanwhile, as a character no longer in the text.
	var held := String.chr(0x01)
	return json.replace("\\\\", held).replace("\\v", "\\u000b").replace(held, "\\\\")


## Row 9. Returns null if the bytes are not the JSON of an object that may be here.
static func _read_body(body: PackedByteArray) -> Variant:
	# Godot drops a byte order mark, cannot keep U+0000 and replaces what is not
	# UTF-8; for the last two it also logs an error.
	if body.slice(0, 3) == PackedByteArray([0xEF, 0xBB, 0xBF]) or not _is_utf8(body):
		return null
	var text := body.get_string_from_utf8()
	if text.replace("\\\\", "").contains("\\u0000"):
		return null
	return _parse(text)


static func _parse(text: String) -> Variant:
	# JSON.parse_string() would log an error for text that is not JSON.
	var json := JSON.new()
	if json.parse(text) != OK or not json.data is Dictionary:
		return null
	return json.data if _make_ints(json.data, 1) else null


## Makes every number in a dictionary or list an int, at any depth. Returns false if
## one has a fraction or is out of range.
static func _make_ints(holder: Variant, depth: int) -> bool:
	if depth > MAX_DEPTH:
		return false
	for key: Variant in (holder.keys() if holder is Dictionary else range(holder.size())):
		var value: Variant = holder[key]
		if value is float:
			if absf(value) > NUMBER_MAX or value != floorf(value):
				return false
			holder[key] = int(value)
		elif value is Dictionary or value is Array:
			if not _make_ints(value, depth + 1):
				return false
	return true


## Whether the bytes are UTF-8 without U+0000.
static func _is_utf8(bytes: PackedByteArray) -> bool:
	var at := 0
	var size := bytes.size()
	while at < size:
		var first := bytes[at]
		at += 1
		if first < 0x80:
			if first == 0:
				return false
			continue
		var more := 0
		var lowest := 0
		var code := 0
		if first >= 0xC2 and first <= 0xDF:
			more = 1
			lowest = 0x80
			code = first & 0x1F
		elif first >= 0xE0 and first <= 0xEF:
			more = 2
			lowest = 0x800
			code = first & 0x0F
		elif first >= 0xF0 and first <= 0xF4:
			more = 3
			lowest = 0x10000
			code = first & 0x07
		else:
			return false
		if at + more > size:
			return false
		for i in more:
			var next := bytes[at + i]
			if next & 0xC0 != 0x80:
				return false
			code = (code << 6) | (next & 0x3F)
		at += more
		if code < lowest or code > 0x10FFFF or (code >= 0xD800 and code <= 0xDFFF):
			return false
	return true
