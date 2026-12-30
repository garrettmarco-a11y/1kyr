extends RefCounted
## "Your traits so far" and its reminder, compared with hub/specs/play-screen.md,
## sections 18.2 and 18.5. The traits are those of hub/specs/wizard-creation.md,
## section 12.

const Data := preload("res://tests/test_creation_data.gd")
const Shared := preload("res://tests/test_answer_list.gd")
const Stage := Shared.Stage
const Errors := Shared.Errors
const SOURCE := "res://scripts/ui/trait_area.gd"
const HEADING := "Your traits so far"
const REMINDER := "Use at least one of these traits in your sentence. The game does not check."
## The height of the area in the smallest window, with the line about a failed save
## and the line about reading the entries again (18.2).
const LOWEST := 317.0

const LINES := [
	"[ ] Read the Tide Tables - Mundane",
	"[ ] Lie to Inspectors - Mundane",
	"[ ] Call Fog - Magical",
	"The Ferry Office - Mundane, stationary",
	"A Brass Key - Mundane",
	"A Jar of Still Water - Magical",
	"[ ] Tidal Arithmetic - Magical, linked to The Drowned Clerk",
	"Tomas Reik - Mundane, friendly",
	"Widow Halloran - Mundane, hostile",
	"Pim - Magical, neutral, Heir",
	"The Drowned Clerk - Magical, hostile",
]

var _script_errors := Errors.new()


## The area and its reminder, placed as the script says.
class Shown extends Stage:
	var area := TraitArea.new()
	var reminder := TraitArea.make_reminder()

	func _init(session: Data.Session) -> void:
		super()
		problems.append_array(session.problems)
		area.size_flags_vertical = Control.SIZE_EXPAND_FILL
		column.add_child(area)
		column.add_child(reminder)
		show(session)

	func show(session: Data.Session) -> void:
		area.show_traits(session.c.wizard(), Data.LIMITS)

	func lines() -> Array:
		return words(area).slice(1)

	## The reminder is whole, right under the area and inside the window.
	func check_reminder(place: String) -> void:
		var rect := reminder.get_global_rect()
		eq("Reminder " + place, reminder.text, REMINDER)
		eq("Reminder is outside the area", area.is_ancestor_of(reminder), false)
		eq("Reminder is in the window " + place,
				page.get_global_rect().encloses(rect) and reminder.is_visible_in_tree(), true)
		eq("Reminder is under the area " + place,
				rect.position.y >= area.get_global_rect().end.y, true)
		eq("Reminder is whole " + place,
				reminder.get_visible_line_count(), reminder.get_line_count())


func test_case_64_the_list() -> String:
	var s := Shown.new(Data.at("entry_1"))
	s.eq("heading", Stage.words(s.area)[0], HEADING)
	s.eq("lines", s.lines(), LINES)
	s.eq("names", [s.area.name, s.reminder.name], [&"TraitArea", &"Reminder"])
	await s.settle()
	s.check_reminder("before")
	for item: Control in Stage.texts(s.area):
		s.eq("%s is text" % item.text, item is Label and item.focus_mode == Control.FOCUS_NONE, true)
		s.area.release_focus()
		s.click(item.get_global_rect().get_center())
		s.eq("the click on %s reached the area" % item.text, s.focus(), s.area)
	s.eq("lines after clicks", s.lines(), LINES)
	s.check_reminder("after")
	return s.finish()


func test_a_linked_trait_is_the_last_of_its_kind() -> String:
	var s := Shown.new(Data.full())
	for row: Array in [
		[{"kind": "skill", "name": "Hum", "type": "magical"}, 3, "[ ] Hum - Magical", "Hum"],
		[{"kind": "resource", "name": "A Well", "type": "magical", "stationary": true}, 6,
				"A Well - Magical, stationary", "A Well"],
		[{"kind": "character", "name": "Orla", "type": "magical", "disposition": "friendly"}, 10,
				"Orla - Magical, friendly", "Orla"],
	]:
		s.show(Data.full({"linked": row[0]}))
		var want := LINES.slice(0, 10)
		want[6] = "[ ] Tidal Arithmetic - Magical, linked to " + row[3]
		want.insert(row[1], row[2])
		s.eq("lines with a linked " + row[0]["kind"], s.lines(), want)
	return s.finish()


func test_traits_that_are_not_made_yet() -> String:
	var s := Shown.new(Data.at("linked"))
	var want := LINES.slice(0, 10)
	want[6] = "[ ] Tidal Arithmetic - Magical"
	s.eq("before the linked trait", s.lines(), want)
	s.show(Data.new_one())
	s.eq("without traits", Stage.words(s.area), [HEADING])
	await s.settle()
	s.check_reminder("without traits")
	return s.finish()


func test_names_are_plain_text() -> String:
	var s := Shown.new(Data.full())
	for odd: String in Shared.ODD_NAMES:
		s.show(Data.full({
			"skill_1": {"name": odd, "type": "mundane"},
			"character_3": {"name": odd, "type": "magical", "disposition": "neutral"},
			"tradition": {"name": odd},
			"linked": {"kind": "resource", "name": odd, "type": "magical", "stationary": false},
		}))
		var lines := s.lines()
		s.eq("lines", [lines[0], lines[6], lines[7], lines[10]], [
			"[ ] " + odd + " - Mundane",
			odd + " - Magical",
			"[ ] " + odd + " - Magical, linked to " + odd,
			odd + " - Magical, neutral, Heir",
		])
		for item: Control in Stage.texts(s.area):
			s.eq("translated", item.can_auto_translate(), false)
	return s.finish()


func test_the_eleven_traits_fit_without_scrolling() -> String:
	var s := Shown.new(Data.full())
	for size: Vector2 in Shared.SIZES:
		await s.settle(size)
		var texts := Stage.texts(s.area)
		s.eq("12 lines", texts.size(), 12)
		var height: float = texts[-1].get_global_rect().end.y - s.area.global_position.y
		s.eq("%s pixels at %s are enough" % [height, size], height <= LOWEST, true)
		for i: int in range(1, texts.size()):
			s.eq("space above line %d" % i, texts[i].get_global_rect().position.y,
					texts[i - 1].get_global_rect().end.y)
	# At that very height there is nothing to scroll.
	await s.settle(Shared.SIZES[0])
	await s.settle(Vector2(1024, 600 - s.area.size.y + LOWEST))
	s.eq("height of the area", s.area.size.y, LOWEST)
	s.eq("scroll bar", s.area.get_v_scroll_bar().visible, false)
	return s.finish()


func test_the_longest_names_at_both_sizes() -> String:
	var long_name := "W".repeat(Data.LIMITS["TRAIT_NAME_MAX_LENGTH"])
	var draft := Data.full_draft()
	for id: String in draft["answers"]:
		if draft["answers"][id].has("name"):
			draft["answers"][id]["name"] = long_name
	var s := Shown.new(Data.made_again(draft))
	for size: Vector2 in Shared.SIZES:
		await s.settle(size)
		await s.measure(s.area, "at %s" % size)
		s.check_reminder("at %s" % size)
	# In the height it really has, the area scrolls, with the keys too.
	await s.settle(Shared.SIZES[0])
	await s.settle(Vector2(1024, 600 - s.area.size.y + LOWEST))
	s.eq("scroll bar", s.area.get_v_scroll_bar().visible, true)
	s.area.grab_focus()
	s.eq("focus", s.focus(), s.area)
	s.key(KEY_DOWN)
	s.eq("Down", s.area.scroll_vertical, UiParts.SCROLL_STEP)
	s.key(KEY_END)
	await s.frame()
	s.eq("the last line is in view", Stage.texts(s.area)[-1].get_global_rect().end.y
			<= s.area.get_global_rect().end.y + 0.5, true)
	s.check_reminder("scrolled down")
	return s.finish()


func test_nothing_passed_in_is_changed() -> String:
	var session := Data.at("entry_1")
	var wizard: Dictionary = session.c.wizard()
	var before := wizard.duplicate(true)
	var area := TraitArea.new()
	area.show_traits(wizard, Data.LIMITS)
	area.free()
	session.eq("the wizard", wizard, before)
	return session.finish()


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
