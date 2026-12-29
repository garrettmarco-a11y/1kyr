class_name RecordSheet
extends ScrollContainer
## The whole record of a game, for reading only, as in hub/specs/play-screen.md,
## section 10. It only words what it is given: it holds no rules, and it never
## changes the record.
##
## Every line is one Label, so text typed by the player is always shown as plain
## text. show_record() works before the sheet is in the tree.

const TEXT_SIZE := 16
const HEADING_SIZE := 20
const LINE_GAP := 4
const SECTION_GAP := 12
const INDENT := 24

const NOTHING := "None"

var _lines := VBoxContainer.new()


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Names and entries are the player's own words, never keys to translate.
	auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lines.add_theme_constant_override("separation", LINE_GAP)
	add_child(_lines)


## Shows a record in place of the one shown before, and stays scrolled where it is.
## record holds "traits", as from Traits.all_traits(), and "containers", "entries"
## and "archive", as from Containers.record(). descriptions maps the ids of the
## pack's Characters to their descriptions.
func show_record(
		record: Dictionary, concept: String, descriptions: Dictionary, is_over: bool) -> void:
	for line: Node in _lines.get_children():
		_lines.remove_child(line)
		line.free()

	_add_heading("The record at the end" if is_over else "Record sheet")
	_add_section("Concept", [] if concept == "" else [concept])
	_add_slots(record)
	_add_traits(record["traits"], descriptions)
	_add_archive(record)
	_add_completed(record)
	_add_section("Given up and lost", _lost_lines(record, is_over))


## For starting over.
func scroll_to_top() -> void:
	scroll_vertical = 0


# --- Sections ---


func _add_slots(record: Dictionary) -> void:
	var active := _in_state(record["containers"], Containers.ACTIVE)
	var slots := Balance.MAX_ACTIVE_CONTAINERS
	_add_section("Projects and Relationships", ["%d of %d slots used" % [active.size(), slots]])
	var texts := _entry_texts(record)
	for container: Dictionary in active:
		var count: int = container["entries"].size()
		var full := ", full" if count >= Balance.MAX_ENTRIES_PER_CONTAINER else ""
		_add_line("%s (%d of %d%s)" % [
			_container_name(container), count, Balance.MAX_ENTRIES_PER_CONTAINER, full])
		_add_entries(container, texts)
	for i in slots - active.size():
		_add_line("Free slot")


func _add_traits(traits: Array, descriptions: Dictionary) -> void:
	var names := {}
	var lines := {"skill": [], "resource": [], "tradition": [], "character": []}
	for item: Dictionary in traits:
		names[item["id"]] = item["name"]
	for gone: bool in [false, true]:
		for item: Dictionary in traits:
			if _is_gone(item) == gone:
				lines[item["kind"]].append(_trait_line(item, names, descriptions))
	_add_section("Skills", lines["skill"])
	_add_section("Resources", lines["resource"])
	_add_section("Traditions (all Magical)", lines["tradition"])
	_add_section("Characters", lines["character"])


func _add_archive(record: Dictionary) -> void:
	var by_id := {}
	for entry: Dictionary in record["entries"]:
		by_id[entry["id"]] = entry
	var archive: Array = record["archive"]
	var lines := ["%d of %d entries" % [archive.size(), Balance.MAX_ARCHIVE_ENTRIES]]
	for id: String in archive:
		lines.append("%s: %s" % [_word(by_id[id]["kind"]), by_id[id]["text"]])
	if archive.is_empty():
		lines.append(NOTHING)
	_add_section("Archive", lines)


func _add_completed(record: Dictionary) -> void:
	var completed := _in_state(record["containers"], Containers.COMPLETED)
	_add_heading("Completed Projects")
	if completed.is_empty():
		_add_line(NOTHING)
	var texts := _entry_texts(record)
	for project: Dictionary in completed:
		_add_line(_container_name(project))
		_add_entries(project, texts)


func _lost_lines(record: Dictionary, is_over: bool) -> Array:
	var names := {}
	for container: Dictionary in record["containers"]:
		names[container["id"]] = container["name"]
	var lines := _in_state(record["containers"], Containers.LOST).map(_container_name)
	for entry: Dictionary in record["entries"]:
		var place := ""
		if entry["state"] == Containers.LOST:
			place = "last in %s" % names[entry["container_id"]]
		elif entry["state"] == Containers.PENDING and is_over:
			place = "never placed"
		else:
			continue
		lines.append("%s, %s: %s" % [_word(entry["kind"]), place, entry["text"]])
	return lines


# --- Wording ---


## One trait, worded as in section 10.2 of the spec.
func _trait_line(item: Dictionary, names: Dictionary, descriptions: Dictionary) -> String:
	var kind: String = item["kind"]
	var line: String = item["name"]
	var signs: Array[String] = []
	if kind != "tradition":
		signs.append(_word(item["type"]))
	if item.get("checked", false):
		signs.append("checked")
	if item.get("stationary", false):
		signs.append("stationary")
	if names.has(item.get("linked_id", "")):
		signs.append("linked to %s" % names[item["linked_id"]])

	if kind == "character":
		var description: String = descriptions.get(item["id"], "")
		if description != "":
			line += ", " + description
		signs.append(item["disposition"])
		if item["is_heir"]:
			signs.append("Heir")
		if _is_gone(item):
			line = "DEAD " + line
			signs.append("of age" if item["death_cause"] == "age" else "killed")
	elif _is_gone(item):
		line = "LOST " + line
	elif item.has("checked"):
		line = ("[x] " if item["checked"] else "[ ] ") + line
	return line if signs.is_empty() else "%s - %s" % [line, ", ".join(signs)]


func _container_name(container: Dictionary) -> String:
	return "%s: %s" % [_word(container["kind"]), container["name"]]


## A kind or type as the player reads it: "magical" is "Magical".
func _word(value: String) -> String:
	return value.capitalize()


# --- Reading the record ---


func _is_gone(item: Dictionary) -> bool:
	return not item["alive"] if item["kind"] == "character" else item["lost"]


func _in_state(items: Array, state: String) -> Array:
	return items.filter(func(item: Dictionary) -> bool: return item["state"] == state)


## Entry id -> its text.
func _entry_texts(record: Dictionary) -> Dictionary:
	var texts := {}
	for entry: Dictionary in record["entries"]:
		texts[entry["id"]] = entry["text"]
	return texts


# --- Lines ---


## A heading and its lines, or "None" under it if there are none.
func _add_section(title: String, lines: Array) -> void:
	_add_heading(title)
	for line: String in lines if not lines.is_empty() else [NOTHING]:
		_add_line(line)


func _add_entries(container: Dictionary, texts: Dictionary) -> void:
	if container["entries"].is_empty():
		_add_line("empty", INDENT)
	for id: String in container["entries"]:
		_add_line(texts[id], INDENT)


func _add_heading(text: String) -> void:
	_add_label(text, HEADING_SIZE, 0, SECTION_GAP if _lines.get_child_count() > 0 else 0)


func _add_line(text: String, indent: int = 0) -> void:
	_add_label(text, TEXT_SIZE, indent, 0)


func _add_label(text: String, font_size: int, indent: int, gap_above: int) -> void:
	var space := StyleBoxEmpty.new()
	space.content_margin_left = indent
	space.content_margin_top = gap_above
	var label := Label.new()
	label.text = text
	# Wraps between words, and inside a word that is wider than the sheet.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_stylebox_override("normal", space)
	_lines.add_child(label)
