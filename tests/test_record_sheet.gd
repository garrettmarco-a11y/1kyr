extends RefCounted
## The record sheet, compared with hub/specs/play-screen.md, section 10. Tests read
## the lines the sheet shows, from top to bottom.

const PACK := "res://assets/packs/ritual"
const LIMITS := {
	"TRAIT_NAME_MIN_LENGTH": Balance.TRAIT_NAME_MIN_LENGTH,
	"TRAIT_NAME_MAX_LENGTH": Balance.TRAIT_NAME_MAX_LENGTH,
	"MAX_ACTIVE_CONTAINERS": Balance.MAX_ACTIVE_CONTAINERS,
	"MAX_ENTRIES_PER_CONTAINER": Balance.MAX_ENTRIES_PER_CONTAINER,
	"MAX_ARCHIVE_ENTRIES": Balance.MAX_ARCHIVE_ENTRIES,
	"CONTAINER_NAME_MIN_LENGTH": Balance.CONTAINER_NAME_MIN_LENGTH,
	"CONTAINER_NAME_MAX_LENGTH": Balance.CONTAINER_NAME_MAX_LENGTH,
	"ENTRY_TEXT_MIN_LENGTH": Balance.ENTRY_TEXT_MIN_LENGTH,
	"ENTRY_TEXT_MAX_LENGTH": Balance.ENTRY_TEXT_MAX_LENGTH,
}

const SLOTS := "Projects and Relationships"
const SKILLS := "Skills"
const RESOURCES := "Resources"
const TRADITIONS := "Traditions (all Magical)"
const CHARACTERS := "Characters"
const ARCHIVE := "Archive"
const COMPLETED := "Completed Projects"
const LOST := "Given up and lost"


# --- The ready-made wizard ---


func test_real_pack_shows_every_section_in_order() -> String:
	return _same(_lines_of(_record(_traits(), _containers())), [
		"Record sheet",
		"Concept",
		_wizard()["concept"],
		SLOTS,
		"4 of 5 slots used",
		"Relationship: Family (1 of 3)",
		"Dana finds chalk on my floorboards; I tell her it is for yoga.",
		"Relationship: The Office (1 of 3)",
		"Marcus praises a report I do not remember writing; I thank him and go home early.",
		"Project: Learn to Read the Grimoire (1 of 3)",
		"I copy one page of the grimoire until the ink moves; I do not sleep.",
		"Project: Prove It Was Real (1 of 3)",
		"Wren and I ward an empty room; something knocks from inside.",
		"Free slot",
		SKILLS,
		"[ ] Read the Room - Mundane",
		"[ ] Work Through the Night - Mundane",
		"[ ] Draw a Warding Circle - Magical",
		RESOURCES,
		"A Rented Apartment - Mundane, stationary",
		"A Modest Savings Account - Mundane",
		"My Grandmother's Fountain Pen - Mundane",
		"A Water-Stained Grimoire - Magical",
		TRADITIONS,
		"[ ] Patient Book-Magic - linked to A Water-Stained Grimoire",
		CHARACTERS,
		"Dana, a sister - Mundane, friendly",
		"Marcus, a manager - Mundane, neutral",
		"Wren, a bookseller's apprentice - Magical, friendly, Heir",
		ARCHIVE,
		"0 of 4 entries",
		"None",
		COMPLETED,
		"None",
		LOST,
		"None",
	])


func test_empty_record_reads_none() -> String:
	var lines := _lines_of(_record(Traits.new(LIMITS), Containers.new(LIMITS)))
	for title: String in [SKILLS, RESOURCES, TRADITIONS, CHARACTERS, COMPLETED, LOST]:
		var problem := _same(_section(lines, title), ["None"])
		if problem != "":
			return "%s: %s" % [title, problem]
	return _same(_section(lines, SLOTS), ["0 of 5 slots used",
			"Free slot", "Free slot", "Free slot", "Free slot", "Free slot"])


# --- Traits ---


func test_examples_of_the_spec() -> String:
	var traits := _traits()
	traits.carry_out({"kind": "check_skill"}, {"id": "draw_a_warding_circle"})
	traits.carry_out({"kind": "check_skill"}, {"id": "work_through_the_night"})
	traits.carry_out({"kind": "lose_skill"}, {"id": "work_through_the_night"})
	traits.carry_out({"kind": "kill_character"}, {"id": "dana"})
	var lines := _lines_of(_record(traits, _containers()))
	for example: String in [
		"[ ] Read the Room - Mundane",
		"[x] Draw a Warding Circle - Magical, checked",
		"LOST Work Through the Night - Mundane, checked",
		"A Rented Apartment - Mundane, stationary",
		"[ ] Patient Book-Magic - linked to A Water-Stained Grimoire",
		"Wren, a bookseller's apprentice - Magical, friendly, Heir",
		"DEAD Dana, a sister - Mundane, friendly, killed",
	]:
		if lines.count(example) != 1:
			return "expected \"%s\" once in %s" % [example, lines]
	return ""


func test_held_and_living_come_before_lost_and_dead() -> String:
	var traits := _traits()
	traits.carry_out({"kind": "lose_skill"}, {"id": "work_through_the_night"})
	traits.carry_out({"kind": "lose_skill"}, {"id": "read_the_room"})
	traits.carry_out({"kind": "gain_skill"}, {"name": "Listen", "type": "magical"})
	traits.carry_out({"kind": "lose_resource"}, {"id": "savings_account"})
	traits.carry_out({"kind": "lose_resource"}, {"id": "rented_apartment"})
	traits.carry_out({"kind": "kill_character"}, {"id": "wren"})
	traits.declare_dead_of_age("dana")
	traits.carry_out({"kind": "create_character"},
			{"name": "Ellis Crane", "type": "mundane", "disposition": "hostile"})
	var lines := _lines_of(_record(traits, _containers()))
	var problem := _same(_section(lines, SKILLS), [
		"[ ] Draw a Warding Circle - Magical",
		"[ ] Listen - Magical",
		"LOST Read the Room - Mundane",
		"LOST Work Through the Night - Mundane",
	])
	if problem == "":
		problem = _same(_section(lines, RESOURCES), [
			"My Grandmother's Fountain Pen - Mundane",
			"A Water-Stained Grimoire - Magical",
			"LOST A Rented Apartment - Mundane, stationary",
			"LOST A Modest Savings Account - Mundane",
		])
	if problem == "":
		problem = _same(_section(lines, CHARACTERS), [
			"Marcus, a manager - Mundane, neutral",
			"Ellis Crane - Mundane, hostile",
			"DEAD Dana, a sister - Mundane, friendly, of age",
			"DEAD Wren, a bookseller's apprentice - Magical, friendly, Heir, killed",
		])
	return problem


func test_traditions_checked_lost_and_without_a_link() -> String:
	var traits := _traits()
	traits.carry_out({"kind": "gain_tradition"}, {"name": "Salt Lines"})
	traits.carry_out({"kind": "gain_tradition"}, {"name": "Bells"})
	traits.carry_out({"kind": "check_skill"}, {"id": "patient_book_magic"})
	traits.carry_out({"kind": "lose_tradition"}, {"id": "tradition_1"})
	# The link is still named once the linked trait is lost.
	traits.carry_out({"kind": "lose_resource"}, {"id": "grimoire"})
	return _same(_section(_lines_of(_record(traits, _containers())), TRADITIONS), [
		"[x] Patient Book-Magic - checked, linked to A Water-Stained Grimoire",
		"[ ] Bells",
		"LOST Salt Lines",
	])


func test_names_are_plain_text_and_ids_are_not_shown() -> String:
	var traits := _traits()
	traits.carry_out({"kind": "gain_skill"}, {"name": "[b]Hum[/b]", "type": "magical"})
	var containers := _containers()
	_write(containers, "encounter", "[i]Rain[/i]", "new", "[b]Moth[/b]")
	containers.start({"kind": "lose_entry"})
	containers.answer("a_report_i_forgot")
	var record := _record(traits, containers)
	var lines := _lines_of(record, true)
	for expected: String in ["[ ] [b]Hum[/b] - Magical",
			"Relationship: [b]Moth[/b] (1 of 3)", "[i]Rain[/i]"]:
		if not expected in lines:
			return "no line \"%s\" in %s" % [expected, lines]
	var shown := "\n".join(lines)
	for list: String in ["traits", "containers", "entries"]:
		for item: Dictionary in record[list]:
			# Ids of one word can also be ordinary words of a text.
			if item["id"].contains("_") and shown.contains(item["id"]):
				return "the id %s is shown" % item["id"]
	return ""


# --- Containers and entries ---


func test_full_relationship_and_emptied_container() -> String:
	var containers := _containers()
	_write(containers, "encounter", "Second.", "family")
	_write(containers, "encounter", "Third.\nOn two lines.", "family")
	containers.start({"kind": "lose_entry"})
	containers.answer("a_report_i_forgot")
	return _same(_section(_lines_of(_record(_traits(), containers)), SLOTS).slice(0, 7), [
		"4 of 5 slots used",
		"Relationship: Family (3 of 3, full)",
		"Dana finds chalk on my floorboards; I tell her it is for yoga.",
		"Second.",
		"Third.\nOn two lines.",
		"Relationship: The Office (0 of 3)",
		"empty",
	])


func test_completed_project_leaves_the_slots() -> String:
	var containers := _containers()
	_write(containers, "experiment", "Second.", "prove_it_was_real")
	_write(containers, "experiment", "Third.", "prove_it_was_real")
	var lines := _lines_of(_record(_traits(), containers))
	var problem := _same(_section(lines, COMPLETED), [
		"Project: Prove It Was Real",
		"Wren and I ward an empty room; something knocks from inside.",
		"Second.",
		"Third.",
	])
	if problem != "":
		return problem
	var slots := _section(lines, SLOTS)
	if slots[0] != "3 of 5 slots used" or slots.count("Free slot") != 2:
		return "wrong count of slots: %s" % [slots]
	if "\n".join(slots).contains("Prove It Was Real"):
		return "the completed Project is still among the slots"
	return ""


func test_lost_containers_and_entries() -> String:
	var containers := _containers()
	containers.start({"kind": "lose_entry"})
	containers.answer("until_the_ink_moves")
	_give_up(containers, "prove_it_was_real", "none")
	_give_up(containers, "family", "none")
	var lines := _lines_of(_record(_traits(), containers))
	return _same(_section(lines, LOST), [
		"Relationship: Family",
		"Project: Prove It Was Real",
		"Encounter, last in Family: Dana finds chalk on my floorboards; I tell her it is for yoga.",
		"Experiment, last in Learn to Read the Grimoire: "
				+ "I copy one page of the grimoire until the ink moves; I do not sleep.",
		"Experiment, last in Prove It Was Real: "
				+ "Wren and I ward an empty room; something knocks from inside.",
	])


func test_archive_is_oldest_first_with_its_count() -> String:
	var containers := _containers()
	# Saved in the other order than they were made in.
	_give_up(containers, "prove_it_was_real", "warding_an_empty_room")
	_give_up(containers, "family", "chalk_on_the_floorboards")
	var lines := _lines_of(_record(_traits(), containers))
	return _same(_section(lines, ARCHIVE), [
		"2 of 4 entries",
		"Experiment: Wren and I ward an empty room; something knocks from inside.",
		"Encounter: Dana finds chalk on my floorboards; I tell her it is for yoga.",
	])


func test_pending_entry_is_shown_only_after_the_end() -> String:
	var containers := _containers()
	containers.start({"kind": "create_entry", "entry_kind": "encounter"})
	containers.answer("Nobody answers.")
	var record := _record(_traits(), containers)
	if "\n".join(_lines_of(record)).contains("Nobody answers."):
		return "the pending entry is shown during play"
	var at_end := _lines_of(record, true)
	if at_end[0] != "The record at the end":
		return "wrong heading at the end: %s" % at_end[0]
	return _same(_section(at_end, LOST), ["Encounter, never placed: Nobody answers."])


# --- The wizard and the limits given ---


func test_name_comes_before_the_concept() -> String:
	var titles := []
	for wizard_name: String in ["Ines Marlow", ""]:
		var sheet := RecordSheet.new()
		sheet.show_record(_record(_traits(), _containers()),
				_wizard_with("A concept.").merged({"name": wizard_name}), LIMITS, false)
		titles.append(_shown(sheet).slice(0, 5))
		sheet.free()
	return _same(titles, [["Record sheet", "Name", "Ines Marlow", "Concept", "A concept."],
			["Record sheet", "Concept", "A concept.", SLOTS, "4 of 5 slots used"]])


## The slots are those of the record, which begin as the limit.
func test_limits_are_the_ones_given() -> String:
	var limits := {"MAX_ACTIVE_CONTAINERS": 6, "MAX_ENTRIES_PER_CONTAINER": 1,
			"MAX_ARCHIVE_ENTRIES": 2}
	var wizard := _wizard()
	var containers := Containers.new(limits.merged(LIMITS), wizard["relationships"],
			wizard["projects"])
	var sheet := RecordSheet.new()
	sheet.show_record(_record(_traits(), containers), wizard, limits, false)
	var lines := _shown(sheet)
	sheet.free()
	return _same([_section(lines, SLOTS)[0], _section(lines, SLOTS)[1], lines.count("Free slot"),
			_section(lines, ARCHIVE)[0]],
			["4 of 6 slots used", "Relationship: Family (1 of 1, full)", 2, "0 of 2 entries"])


# --- The control ---


func test_second_record_replaces_the_first_and_neither_changes() -> String:
	var first := _record(_traits(), _containers())
	var second := _record(Traits.new(LIMITS), Containers.new(LIMITS))
	var copies := [first.duplicate(true), second.duplicate(true)]
	var sheet := RecordSheet.new()
	sheet.show_record(first, _wizard_with("The first."), LIMITS, true)
	sheet.show_record(second, {"concept": "The second.", "characters": []}, LIMITS, false)
	var shown := _shown(sheet)
	sheet.free()
	var fresh := RecordSheet.new()
	fresh.show_record(second, {"concept": "The second.", "characters": []}, LIMITS, false)
	var expected := _shown(fresh)
	fresh.free()
	if [first, second] != copies:
		return "a record was changed"
	return _same(shown, expected)


func test_reading_only_with_the_text_sizes() -> String:
	var sheet := RecordSheet.new()
	sheet.show_record(_record(_traits(), _containers()), _wizard_with("A concept."), LIMITS, false)
	var problem := ""
	var headings := []
	for node: Node in sheet.find_children("*", "", true, false):
		if node is BaseButton or (node is Control and node.focus_mode != Control.FOCUS_NONE):
			problem = "%s can be pressed or focused" % node
		if node is Label:
			var font_size: int = node.get_theme_font_size("font_size")
			if font_size == RecordSheet.HEADING_SIZE:
				headings.append(node.text)
			elif font_size != RecordSheet.TEXT_SIZE:
				problem = "\"%s\" has size %d" % [node.text, font_size]
	sheet.free()
	if problem != "":
		return problem
	if [RecordSheet.TEXT_SIZE, RecordSheet.HEADING_SIZE] != [16, 20]:
		return "the sizes are not 16 and 20"
	return _same(headings, ["Record sheet", "Concept", SLOTS, SKILLS, RESOURCES, TRADITIONS,
			CHARACTERS, ARCHIVE, COMPLETED, LOST])


func test_long_text_wraps_inside_the_sheet() -> String:
	var containers := _containers()
	var word := "W".repeat(Balance.ENTRY_TEXT_MAX_LENGTH)
	var sentence := "one two ".repeat(60).strip_edges()
	_write(containers, "encounter", word, "family")
	_write(containers, "encounter", sentence, "family")
	var traits := _traits()
	traits.carry_out({"kind": "gain_skill"},
			{"name": "W".repeat(Balance.TRAIT_NAME_MAX_LENGTH), "type": "magical"})
	var sheet := await _sheet_in_tree(_record(traits, containers))
	var problem := ""
	if sheet.horizontal_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		problem = "sideways scrolling is on"
	if sheet.size.x != 400:
		problem = "the sheet grew to %s" % sheet.size.x
	for label: Label in sheet.find_children("*", "Label", true, false):
		if label.get_global_rect().end.x > sheet.get_global_rect().end.x:
			problem = "\"%s\" is wider than the sheet" % label.text
		if label.text in [word, sentence] and label.get_line_count() < 2:
			problem = "\"%s\" does not wrap" % label.text
		if label.get_visible_line_count() != label.get_line_count():
			problem = "\"%s\" is cut off" % label.text
	sheet.free()
	return problem


func test_showing_keeps_the_scroll_position() -> String:
	var containers := _containers()
	var sheet := await _sheet_in_tree(_record(_traits(), containers))
	sheet.scroll_vertical = 250
	await _frames()
	_write(containers, "encounter", "One more.", "the_office")
	sheet.show_record(_record(_traits(), containers), _wizard_with("A concept."), LIMITS, false)
	var at_once := sheet.scroll_vertical
	await _frames()
	var later := sheet.scroll_vertical
	sheet.scroll_to_top()
	await _frames()
	var top := sheet.scroll_vertical
	sheet.free()
	return _same([at_once, later, top], [250, 250, 0])


# --- Helpers ---


func _wizard() -> Dictionary:
	return PackLoader.new().load_pack(PACK)["pack"]["wizard"]


func _traits() -> Traits:
	return Traits.new(LIMITS, _wizard())


func _containers() -> Containers:
	var wizard := _wizard()
	return Containers.new(LIMITS, wizard["relationships"], wizard["projects"])


func _wizard_with(concept: String) -> Dictionary:
	return _wizard().merged({"concept": concept}, true)


func _record(traits: Traits, containers: Containers) -> Dictionary:
	var record := containers.record()
	record["traits"] = traits.all_traits()
	return record


func _write(containers: Containers, kind: String, text: String, place: String,
		new_name: String = "") -> void:
	containers.start({"kind": "create_entry", "entry_kind": kind})
	containers.answer(text)
	containers.answer({"option": place, "name": new_name})


func _give_up(containers: Containers, id: String, saved: String) -> void:
	containers.start({"kind": "lose_container"})
	containers.answer(id)
	containers.answer(saved)


## What a sheet that is not in the tree shows for this record of the real pack.
func _lines_of(record: Dictionary, is_over: bool = false) -> Array:
	var sheet := RecordSheet.new()
	sheet.show_record(record, _wizard(), LIMITS, is_over)
	var lines := _shown(sheet)
	sheet.free()
	return lines


func _shown(sheet: RecordSheet) -> Array:
	var lines := []
	for label: Label in sheet.find_children("*", "Label", true, false):
		lines.append(label.text)
	return lines


## The lines between this heading and the next.
func _section(lines: Array, title: String) -> Array:
	var titles := [SLOTS, SKILLS, RESOURCES, TRADITIONS, CHARACTERS, ARCHIVE, COMPLETED, LOST]
	var from := lines.find(title) + 1
	var next := titles.find(title) + 1
	return lines.slice(from, lines.find(titles[next]) if next < titles.size() else lines.size())


func _sheet_in_tree(record: Dictionary) -> RecordSheet:
	var sheet := RecordSheet.new()
	sheet.show_record(record, _wizard_with("A concept."), LIMITS, false)
	(Engine.get_main_loop() as SceneTree).root.add_child(sheet)
	sheet.size = Vector2(400, 300)
	await _frames()
	return sheet


## Godot sets sizes on the next frame; wrapped text may need another.
func _frames() -> void:
	for i in 3:
		await (Engine.get_main_loop() as SceneTree).process_frame


func _same(got: Array, expected: Array) -> String:
	return "" if got == expected else "expected %s, got %s" % [expected, got]
