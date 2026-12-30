extends RefCounted
## "Your answers so far", compared with hub/specs/play-screen.md, sections 18.2, 18.4
## and 18.8. The answers are those of hub/specs/wizard-creation.md, section 12.
## tests/test_trait_area.gd uses the class Stage below.

const Data := preload("res://tests/test_creation_data.gd")
const Errors := preload("res://tests/test_game.gd").ScriptErrors
const SOURCE := "res://scripts/ui/answer_list.gd"
const SIZES: Array[Vector2] = [Vector2(1024, 600), Vector2(1280, 720)]
## The height of the list during a starting entry, in the smallest window (18.2).
const LOW := 80.0

const FULL_ROWS := [
	"Name: Ines Marlow",
	"Concept: " + Data.CONCEPT,
	"Character 1: Tomas Reik - Mundane, friendly",
	"Character 2: Widow Halloran - Mundane, hostile",
	"Character 3: Pim - Magical, neutral, Heir",
	"Skill 1: Read the Tide Tables - Mundane",
	"Skill 2: Lie to Inspectors - Mundane",
	"Skill 3: Call Fog - Magical",
	"Resource 1: The Ferry Office - Mundane, stationary",
	"Resource 2: A Brass Key - Mundane",
	"Resource 3: A Jar of Still Water - Magical",
	"Tradition: Tidal Arithmetic",
	"Linked trait: a Character, The Drowned Clerk - Magical, hostile",
	"Starting entry 1: an Encounter in The Night Shift\nTomas brings me coffee at four; I hide the wet numbers under my sleeve.",
	"Starting entry 2: an Experiment in Make the Sums Hold\nThe Drowned Clerk and I add the tide tables backwards until the harbour bell rings \"once\".",
	"Starting entry 3: an Encounter in Harbour Street\nWidow Halloran counts my lamps aloud from her window; I wave with the wrong hand.",
	"Starting entry 4: an Experiment in What the Fog Wants\nPim and I call fog into the jar; it knocks to be let out.",
]
const LABELS := [
	"Name", "Concept", "Character 1", "Character 2", "Character 3",
	"Skill 1", "Skill 2", "Skill 3", "Resource 1", "Resource 2", "Resource 3",
	"Tradition", "Linked trait",
	"Starting entry 1", "Starting entry 2", "Starting entry 3", "Starting entry 4",
]
const ODD_NAMES := [
	"%s", "%d 100% %%", "{0} {name}", "[b]Tides[/b]", "\"Tides\" 'M'", "\U01F600 Tides",
	"%s {0} [b] \"\U01F468\u200D\U01F469\u200D\U01F467\"",
]

var _script_errors := Errors.new()


## The right column of the creation screen, with the margins and the text size of the
## screen of play, and an empty left column. finish() ends every test.
class Stage:
	var page := MarginContainer.new()
	var column := VBoxContainer.new()
	var problems: Array[String] = []
	var _window_before := root().size

	func _init(size: Vector2 = SIZES[0]) -> void:
		page.theme = Theme.new()
		page.theme.default_font_size = 16
		for side: String in ["left", "top", "right", "bottom"]:
			page.add_theme_constant_override("margin_" + side, 10)
		var columns := HBoxContainer.new()
		var left := Control.new()
		left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for part: Control in [left, VSeparator.new(), column]:
			columns.add_child(part)
		page.add_child(columns)
		# A mouse click outside the window reaches nothing, and a headless one is tiny.
		root().size = SIZES[-1]
		root().add_child(page)
		page.size = size

	static func root() -> Window:
		return (Engine.get_main_loop() as SceneTree).root

	func settle(size: Vector2 = Vector2.ZERO) -> void:
		for i in 3:
			if size != Vector2.ZERO:
				page.size = size
			await root().get_tree().process_frame

	## What was scrolled gets its new place on the next frame.
	func frame() -> void:
		await root().get_tree().process_frame

	func eq(what: String, got: Variant, want: Variant) -> void:
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	func finish() -> String:
		page.free()
		root().size = _window_before
		return "\n    ".join(problems)

	func focus() -> Control:
		return root().gui_get_focus_owner()

	func key_down(code: Key, echo: bool = false) -> void:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		event.echo = echo
		root().push_input(event)

	func key(code: Key) -> void:
		key_down(code)
		var event := InputEventKey.new()
		event.keycode = code
		root().push_input(event)

	func click(place: Vector2) -> void:
		mouse_button(place, true)
		mouse_button(place, false)

	func mouse_button(place: Vector2, down: bool) -> void:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		event.position = place
		event.global_position = place
		root().push_input(event, true)

	## Moves the mouse with the left button held down.
	func drag(place: Vector2) -> void:
		var event := InputEventMouseMotion.new()
		event.button_mask = MOUSE_BUTTON_MASK_LEFT
		event.position = place
		event.global_position = place
		root().push_input(event, true)

	## Every label and button inside, from top to bottom.
	static func texts(from: Node) -> Array:
		var found := []
		for child: Node in from.get_children():
			if child is Label or child is Button:
				found.append(child)
			else:
				found.append_array(texts(child))
		return found

	static func words(from: Node) -> Array:
		return texts(from).map(func(shown: Control) -> String: return shown.text)

	## Nothing in the area is wider than it, and every text is there to its end.
	func measure(area: ScrollContainer, place: String) -> void:
		var seen := area.get_global_rect()
		eq("%s is in the window %s" % [area.name, place],
				page.get_global_rect().encloses(seen) and seen.size.x > 400, true)
		eq("no sideways bar " + place, area.get_h_scroll_bar().visible, false)
		var shown := texts(area)
		for item: Control in shown:
			var what := "\"%s\" %s" % [item.text.left(20), place]
			var rect := item.get_global_rect()
			eq("%s is inside" % what,
					rect.position.x >= seen.position.x and rect.end.x <= seen.end.x, true)
			var room := item.size - item.get_theme_stylebox("normal").get_minimum_size()
			var needed := _needed(item, room.x)
			eq("%s is not wider than its control: %s in %s" % [what, needed, room],
					needed.x <= room.x + 0.5, true)
			eq("%s is not taller than its control: %s in %s" % [what, needed, room],
					needed.y <= room.y + 0.5, true)
			eq("%s does not trim" % what, item.text_overrun_behavior, TextServer.OVERRUN_NO_TRIMMING)
			if item is Label:
				eq("lines of " + what, item.get_visible_line_count(), item.get_line_count())
		# The last one can be reached by scrolling.
		area.scroll_vertical = 1000000
		await frame()
		eq("the end can be reached " + place,
				shown[-1].get_global_rect().end.y <= seen.end.y + 0.5, true)
		area.scroll_vertical = 0
		await frame()

	## The size of a text, wrapped the way its control wraps it.
	func _needed(item: Control, width: float) -> Vector2:
		var breaks := TextServer.BREAK_MANDATORY | TextServer.BREAK_TRIM_EDGE_SPACES
		match item.autowrap_mode:
			TextServer.AUTOWRAP_ARBITRARY:
				breaks |= TextServer.BREAK_GRAPHEME_BOUND
			TextServer.AUTOWRAP_WORD_SMART:
				breaks |= TextServer.BREAK_WORD_BOUND | TextServer.BREAK_ADAPTIVE
		# A label wraps each of its paragraphs by itself, a button all of them at once.
		var needed := Vector2.ZERO
		for text: String in item.text.split("\n") if item is Label else [item.text]:
			var part := item.get_theme_font("font").get_multiline_string_size(text,
					HORIZONTAL_ALIGNMENT_LEFT, width, item.get_theme_font_size("font_size"),
					-1, breaks)
			needed = Vector2(maxf(needed.x, part.x), needed.y + part.y)
		return needed


## The list for a creation, on a stage. pressed collects the ids it emits.
class Shown extends Stage:
	var list := AnswerList.new()
	var pressed := []

	func _init(session: Data.Session, size: Vector2 = SIZES[0]) -> void:
		super(size)
		problems.append_array(session.problems)
		list.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(list)
		list.answer_pressed.connect(func(id: String) -> void: pressed.append(id))
		show(session)

	func show(session: Data.Session) -> void:
		var draft: Dictionary = session.c.draft()
		list.show_answers(session.c.questions(), draft["answers"], session.c.wizard(), draft["open"])

	## Gives the list this height.
	func lower(height: float) -> void:
		await settle(Vector2(1024, height + 20))
		eq("height of the list", list.size.y, height)

	func buttons() -> Array:
		return texts(list).filter(func(item: Control) -> bool: return item is Button)

	func ids() -> Array:
		return buttons().map(func(item: Button) -> Variant: return item.get_meta("answer", null))

	## The rows with a border that can be seen.
	func bordered() -> Array:
		return texts(list).filter(func(item: Control) -> bool:
			var box: StyleBoxFlat = item.get_parent().get_theme_stylebox("panel")
			return box.border_color.a > 0.5 and box.get_border_width(SIDE_LEFT) > 0) \
				.map(func(item: Control) -> String: return item.text)

	## Whole, or for a row that is taller than the list, from its top on.
	func in_view(item: Control) -> bool:
		var seen := list.get_global_rect().grow(0.5)
		var rect := item.get_global_rect()
		if rect.size.y + 4 * AnswerList.BORDER > seen.size.y:
			return rect.position.y >= seen.position.y and rect.position.y < seen.position.y + 10
		return seen.encloses(rect)


# --- Rows ---


func test_case_65_skill_3_open_for_the_first_time() -> String:
	var s := Shown.new(Data.at("skill_3"))
	var want := FULL_ROWS.slice(0, 7)
	for label: String in LABELS.slice(7):
		want.append(label + ": not answered yet")
	s.eq("rows", Stage.words(s.list), want)
	s.eq("17 rows", want.size(), 17)
	s.eq("buttons", s.ids(), Data.IDS.slice(0, 8))
	s.eq("the last button", s.buttons()[-1].text, "Skill 3: not answered yet")
	s.eq("border", s.bordered(), ["Skill 3: not answered yet"])
	await s.settle()
	var texts := Stage.texts(s.list).slice(8)
	s.eq("rows of text", texts.size(), 9)
	for item: Control in texts:
		s.eq("%s is text" % item.text, item is Label and item.focus_mode == Control.FOCUS_NONE, true)
		UiParts.scroll_to(s.list, item)
		await s.frame()
		s.list.release_focus()
		s.click(item.get_global_rect().get_center())
		s.eq("the click on %s reached the list" % item.text, s.focus(), s.list)
	s.eq("pressed", s.pressed, [])
	return s.finish()


func test_every_row_word_for_word() -> String:
	var s := Shown.new(Data.full())
	s.eq("rows", Stage.words(s.list), FULL_ROWS)
	s.eq("buttons at the look over", s.ids(), Data.IDS)
	s.eq("no border at the look over", s.bordered(), [])
	for row: Array in [
		[{"kind": "skill", "name": "Hum", "type": "magical"}, "a Skill, Hum - Magical"],
		[{"kind": "resource", "name": "A Bell", "type": "magical", "stationary": false},
				"a Resource, A Bell - Magical"],
		[{"kind": "resource", "name": "A Well", "type": "magical", "stationary": true},
				"a Resource, A Well - Magical, stationary"],
	]:
		s.show(Data.full({"linked": row[0]}))
		s.eq("linked", Stage.words(s.list)[12], "Linked trait: " + row[1])
		s.eq("the other rows", Stage.words(s.list).size(), 17)
	return s.finish()


## The linked trait must not take the place of a Character that was asked for.
func test_heir_wherever_the_pack_asks_for_them() -> String:
	var data := Data.ritual()
	Data.step(data, "characters")["ask"] = [
		{"count": 1, "type": "magical", "is_heir": true}, {"count": 1}]
	var characters := Data.step(data, "characters")
	data["steps"].erase(characters)
	data["steps"].insert(5, characters)
	var session := Data.new_one(data)
	session.fill("character")
	var s := Shown.new(session)
	var rows := Stage.words(s.list)
	for want: String in [
		"Linked trait: a Character, Name of linked - Magical, neutral",
		"Character 1: Name of character_1 - Magical, neutral, Heir",
		"Character 2: Name of character_2 - Mundane, neutral",
	]:
		s.eq("\"%s\" in %s" % [want, rows], want in rows, true)
	return s.finish()


func test_back_from_the_look_over() -> String:
	var session := Data.full()
	var s := Shown.new(session)
	session.go("skill_1")
	s.show(session)
	s.eq("rows", Stage.words(s.list), FULL_ROWS)
	s.eq("buttons", s.ids(), Data.IDS)
	s.eq("border", s.bordered(), ["Skill 1: Read the Tide Tables - Mundane"])
	return s.finish()


func test_names_are_plain_text() -> String:
	for odd: String in ODD_NAMES:
		var s := Shown.new(Data.full({
			"name": {"name": odd},
			"concept": {"text": odd},
			"character_3": {"name": odd, "type": "magical", "disposition": "neutral"},
			"tradition": {"name": odd},
			"linked": {"kind": "skill", "name": odd, "type": "magical"},
			"entry_1": {"kind": "encounter", "text": odd, "container_name": odd},
		}))
		var rows := Stage.words(s.list)
		s.eq("rows", [rows[0], rows[1], rows[4], rows[11], rows[12], rows[13]], [
			"Name: " + odd,
			"Concept: " + odd,
			"Character 3: " + odd + " - Magical, neutral, Heir",
			"Tradition: " + odd,
			"Linked trait: a Skill, " + odd + " - Magical",
			"Starting entry 1: an Encounter in " + odd + "\n" + odd,
		])
		for item: Control in Stage.texts(s.list):
			s.eq("translated", item.can_auto_translate(), false)
		var result := s.finish()
		if result != "":
			return result
	return ""


func test_nothing_passed_in_is_changed() -> String:
	var session := Data.at("skill_3")
	var questions: Array = session.c.questions()
	var draft: Dictionary = session.c.draft()
	var wizard: Dictionary = session.c.wizard()
	var before := [questions, draft, wizard].duplicate(true)
	var list := AnswerList.new()
	list.show_answers(questions, draft["answers"], wizard, draft["open"])
	list.free()
	session.eq("everything", [questions, draft, wizard], before)
	return session.finish()


# --- Pressing ---


func test_each_button_by_mouse_and_by_enter() -> String:
	var session := Data.full()
	session.go("skill_1")
	var s := Shown.new(session)
	await s.settle()
	for button: Button in s.buttons():
		var id: String = button.get_meta("answer")
		s.pressed.clear()
		UiParts.scroll_to(s.list, button)
		await s.frame()
		s.click(button.get_global_rect().get_center())
		s.eq("click on " + id, s.pressed, [id])
		s.pressed.clear()
		button.grab_focus()
		s.key_down(KEY_ENTER)
		s.eq("Enter on " + id, s.pressed, [id])
		for i in 8:
			s.key_down(KEY_ENTER, true)
		s.key(KEY_NONE)
		s.eq("holding Enter on " + id, s.pressed, [id])
		s.key(KEY_ENTER)
		s.eq("Enter again on " + id, s.pressed, [id, id])
	s.eq("the list changed nothing", s.bordered(), ["Skill 1: Read the Tide Tables - Mundane"])
	return s.finish()


## The focus scrolls such a row into view while the mouse button is still down, and
## then another row, or none, is under a hand that is not quite still.
func test_a_click_on_a_row_that_is_partly_hidden() -> String:
	var s := Shown.new(Data.full())
	await s.lower(LOW)
	var button: Button = s.buttons()[5]
	s.list.scroll_vertical = int(button.get_parent().position.y - LOW + 14)
	await s.settle()
	s.eq("partly hidden", s.in_view(button), false)
	var place := Vector2(button.get_global_rect().get_center().x,
			s.list.get_global_rect().end.y - 2)
	s.mouse_button(place, true)
	await s.frame()
	s.eq("scrolled into view", s.in_view(button), true)
	s.eq("away from the mouse", button.get_global_rect().has_point(place), false)
	s.drag(place + Vector2(1, 0))
	s.mouse_button(place + Vector2(1, 0), false)
	s.eq("pressed", s.pressed, ["skill_1"])
	return s.finish()


## As the creation screen will do: the press replaces every row.
func test_rows_can_be_replaced_while_one_is_pressed() -> String:
	var session := Data.full()
	var s := Shown.new(session)
	s.list.answer_pressed.connect(func(id: String) -> void:
		session.go(id)
		s.show(session))
	await s.settle()
	s.buttons()[5].grab_focus()
	s.key(KEY_ENTER)
	s.eq("pressed", s.pressed, ["skill_1"])
	s.eq("border", s.bordered(), ["Skill 1: Read the Tide Tables - Mundane"])
	await s.settle()
	s.click(s.buttons()[2].get_global_rect().get_center())
	s.eq("pressed", s.pressed, ["skill_1", "character_1"])
	s.eq("border", s.bordered(), ["Character 1: Tomas Reik - Mundane, friendly"])
	s.eq("rows", Stage.words(s.list).size(), 17)
	return s.finish()


# --- Keys and scrolling ---


func test_controls_and_arrows() -> String:
	var s := Shown.new(Data.at("skill_3"))
	await s.lower(LOW)
	var buttons := s.buttons()
	s.eq("Tab order", Array(s.list.controls()), [s.list] + buttons)
	buttons[0].grab_focus()
	for i: int in buttons.size():
		s.eq("Down %d" % i, s.focus(), buttons[i])
		s.eq("button %d is in view" % i, s.in_view(buttons[i]), true)
		s.key(KEY_DOWN)
		await s.frame()
	s.eq("stays at the last", s.focus(), buttons[-1])
	for i: int in range(buttons.size() - 1, -1, -1):
		s.eq("Up %d" % i, s.focus(), buttons[i])
		s.eq("button %d is in view, going up" % i, s.in_view(buttons[i]), true)
		s.key(KEY_UP)
		await s.frame()
	s.eq("stays at the first", s.focus(), buttons[0])

	UiParts.link_tab(s.list.controls())
	for control: Control in buttons.slice(1) + [s.list, buttons[0]]:
		s.key(KEY_TAB)
		await s.frame()
		s.eq("Tab", s.focus(), control)
		s.eq("in view after Tab", control == s.list or s.in_view(control), true)
	return s.finish()


func test_the_list_scrolls_with_the_keys() -> String:
	var s := Shown.new(Data.full())
	await s.lower(LOW)
	s.list.grab_focus()
	s.eq("focus", s.focus(), s.list)
	s.key(KEY_DOWN)
	s.eq("Down", s.list.scroll_vertical, UiParts.SCROLL_STEP)
	s.key(KEY_UP)
	s.eq("Up", s.list.scroll_vertical, 0)
	s.key(KEY_END)
	await s.frame()
	s.eq("the last row is in view", s.in_view(s.buttons()[-1]), true)
	s.key(KEY_HOME)
	s.eq("Home", s.list.scroll_vertical, 0)
	s.key(KEY_ENTER)
	s.eq("Enter on the list itself", s.pressed, [])
	return s.finish()


func test_scrolls_no_further_than_needed_to_the_open_row() -> String:
	var session := Data.full()
	session.go("skill_1")
	var s := Shown.new(session)
	await s.lower(LOW)
	var row: Control = s.buttons()[5].get_parent()
	var top := int(row.global_position.y - s.list.global_position.y)
	var lowest := top + int(row.size.y) - int(LOW)
	s.list.scroll_to_open()
	s.eq("from above", s.list.scroll_vertical, lowest)
	s.list.scroll_vertical = lowest + 5
	await s.frame()
	s.list.scroll_to_open()
	s.eq("in view already", s.list.scroll_vertical, lowest + 5)
	s.list.scroll_vertical = 1000000
	await s.frame()
	s.list.scroll_to_open()
	s.eq("from below", s.list.scroll_vertical, top)

	# The next question opens. The list stays where it is, but for what is needed.
	session.go("skill_2")
	s.show(session)
	await s.settle()
	s.eq("after new rows", s.list.scroll_vertical, top)
	s.eq("skill_2 is in view already", s.in_view(s.buttons()[6]), true)
	s.list.scroll_to_open()
	s.eq("so nothing scrolls", s.list.scroll_vertical, top)

	session.go("review")
	s.show(session)
	await s.settle()
	s.list.scroll_to_open()
	s.eq("at the look over", s.list.scroll_vertical, top)
	return s.finish()


# --- Sizes ---


func test_the_longest_answers_at_both_sizes() -> String:
	var long_name := "W".repeat(Data.LIMITS["TRAIT_NAME_MAX_LENGTH"])
	var draft := Data.full_draft()
	for id: String in draft["answers"]:
		var answer: Dictionary = draft["answers"][id]
		for field: String in ["name", "container_name"]:
			if answer.has(field):
				answer[field] = long_name
		if answer.has("text"):
			var limit := "CONCEPT" if id == "concept" else "ENTRY_TEXT"
			answer["text"] = "W".repeat(Data.LIMITS[limit + "_MAX_LENGTH"])
	for open: String in ["review", "entry_2"]:
		draft["open"] = open
		var s := Shown.new(Data.made_again(draft))
		for size: Vector2 in SIZES:
			await s.settle(size)
			await s.measure(s.list, "at %s with %s open" % [size, open])
		for item: Button in s.buttons():
			s.eq("text size", item.get_theme_font_size("font_size"), 16)
		var result := s.finish()
		if result != "":
			return result
	return ""


func test_ordinary_answers_at_both_sizes() -> String:
	var s := Shown.new(Data.at("entry_3"))
	for size: Vector2 in SIZES:
		await s.settle(size)
		await s.measure(s.list, "at %s" % size)
	return s.finish()


# --- The script ---


func test_script_keeps_to_what_it_is_given() -> String:
	var code := FileAccess.get_file_as_string(SOURCE)
	if code == "":
		return "cannot read " + SOURCE
	for word: String in ["Balance", "FileAccess", "DirAccess", "user://", "load("]:
		if word in code:
			return "%s holds \"%s\"" % [SOURCE, word]
	return ""


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
