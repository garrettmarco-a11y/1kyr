extends RefCounted
## The play screen: the start, rolling, the worked example and every request.
## Case numbers are those of hub/specs/play-screen.md, section 13.2. The other
## files named test_play_screen_... use the class Play below.

const Errors := preload("res://tests/test_game.gd").ScriptErrors
const Folder := preload("res://tests/test_save_files.gd").Folder
const RITUAL := "res://assets/packs/ritual"
## The process id keeps test runs that share user:// apart.
static var PACKS := "user://test_play_screen_%d" % OS.get_process_id()
const SENTENCE := "I write it down; the lamp goes out."

const WRITE := {"kind": "create_entry"}
const WRITE_ENCOUNTER := {"kind": "create_entry", "entry_kind": "encounter"}
const WRITE_EXPERIMENT := {"kind": "create_entry", "entry_kind": "experiment"}
const CHECK := {"kind": "check_skill"}
const GAIN := {"kind": "gain_skill"}
const LOSE_ANY := {"kind": "lose_container"}

var _script_errors := Errors.new()


## The main scene in the tree, driven through its controls. finish() ends every
## test: it frees the scene and returns what went wrong.
##
## Each has an empty save folder of its own, which is removed when nothing uses it any
## more, and opens on a new game with the ready-made wizard. Open the start screen
## with start_with set to "", and hand over the folder to share it.
class Play:
	var screen: Control
	var rng := RandomNumberGenerator.new()
	var problems: Array[String] = []
	var pack_folder: String
	var disk: Folder

	func _init(folder: String = RITUAL, with_seed: int = 1, start_with: String = "ready_made",
			with_disk: Folder = null, saves: SaveFiles = null) -> void:
		rng.seed = with_seed
		pack_folder = folder
		disk = with_disk if with_disk != null else Folder.new()
		var path: String = ProjectSettings.get_setting("application/run/main_scene")
		screen = load(path).instantiate()
		screen.pack_folder = folder
		screen.rng = rng
		screen.save_folder = disk.path
		screen.saves = saves
		screen.start_with = start_with
		root().add_child(screen)

	## The program closed and started again: a new scene with another generator on the
	## same folders, at the start screen. This one has no scene any more; what went
	## wrong in it counts for the new one too.
	func reopen(with_seed: int = 99) -> Play:
		screen.free()
		var next := Play.new(pack_folder, with_seed, "", disk)
		next.problems = problems
		return next

	static func root() -> Window:
		return (Engine.get_main_loop() as SceneTree).root

	func frame() -> void:
		await screen.get_tree().process_frame

	func finish() -> String:
		screen.free()
		disk = null
		return "\n    ".join(problems)

	# Checking.

	func eq(what: String, got: Variant, want: Variant) -> void:
		if want == null and got == null:
			return  # "no such node" has the type of an object
		if typeof(got) != typeof(want) or got != want:
			problems.append("%s: expected %s, got %s" % [what, want, got])

	func has(area: String, text: String) -> void:
		if not text in joined(area):
			problems.append("%s: \"%s\" is not in: %s" % [area, text, joined(area)])

	func has_not(area: String, text: String) -> void:
		if text in joined(area):
			problems.append("%s: \"%s\" is in: %s" % [area, text, joined(area)])

	func has_line(area: String, text: String) -> void:
		if not text in lines(area):
			problems.append("%s: no line \"%s\" in: %s" % [area, text, lines(area)])

	## The mark or status of each step in the prompt area.
	func statuses() -> Array:
		var found := []
		while node("Step%d" % (found.size() + 1)) != null:
			found.append(lines("Step%d" % (found.size() + 1))[1])
		return found

	## Everything the screen shows now must agree with the rules.
	func check(when: String) -> void:
		var game = screen.game
		var over: bool = game.state() == "game_over"
		eq("RollButton " + when, node("RollButton") != null, game.state() == "ready_to_roll")
		eq("EndArea " + when, node("EndArea") != null, over)
		has_line("TopBar", "Prompt %d" % game.marker())
		var sheet := RecordSheet.new()
		sheet.show_record(game.record(), game.wizard(), game.limits(), over)
		eq("sheet " + when, lines("RecordSheet"), _lines_of(sheet))
		sheet.free()
		var request: Dictionary = game.request()
		if not request.is_empty():
			eq("answers of %s %s" % [request["kind"], when], shown_answers(),
					Play.option_ids(request))
			eq("focus is in RequestArea " + when,
					node("RequestArea").is_ancestor_of(focus()), true)

	## The same for a game with or without succession data: the sheet with the line of
	## wizards, and the three points that hold in every case about a succession. Not while
	## the question of section 8 waits, nor after a refused answer.
	func check_shown(when: String) -> void:
		var game = screen.game
		var over: bool = game.state() == "game_over"
		var request: Dictionary = game.request()
		has_line("TopBar", "Prompt %d" % game.marker())
		var sheet := RecordSheet.new()
		sheet.show_record(game.record(), game.wizard(), game.limits(), over, game.line(),
				game.has_succession_data())
		eq("sheet " + when, lines("RecordSheet"), _lines_of(sheet))
		sheet.free()

		var in_succession: bool = request.get("step_kind", "") == "succession"
		eq("RollButton " + when, node("RollButton") != null, game.state() == "ready_to_roll")
		eq("EndArea " + when, is_shown("EndArea"), over)
		eq("SuccessionArea " + when, is_shown("SuccessionArea"), in_succession)
		eq("RollArea " + when, is_shown("RollArea"), not in_succession and not over)
		if not request.is_empty():
			eq("answers of %s %s" % [request["kind"], when], shown_answers(), Play.option_ids(request))
		eq("focus " + when, focus(), first_control())

	func is_shown(area: String) -> bool:
		return node(area) != null and node(area).is_visible_in_tree()

	## What has the focus when something new has opened, by the state of the rules.
	func first_control() -> Control:
		match screen.game.state():
			"ready_to_roll":
				return node("RollButton")
			"game_over":
				return node("HistoryList")
		if not options().is_empty():
			return options()[0]
		return node("WritingBox") if screen.game.request()["kind"] == "write_entry" else node("NameBox")

	static func option_ids(request: Dictionary) -> Array:
		return request["options"].map(func(option: Variant) -> Variant:
			return option.get("id", option.get("number")) if option is Dictionary else option)

	func shown_answers() -> Array:
		var found := options().map(func(b: Button) -> Variant: return b.get_meta("answer"))
		if node("SendButton") != null and node("SendButton").has_meta("answer"):
			found.append(node("SendButton").get_meta("answer"))
		return found

	# Looking.

	func node(node_name: String) -> Control:
		return screen.find_child(node_name, true, false)

	func focus() -> Control:
		return root().gui_get_focus_owner()

	func options() -> Array:
		if node("Options") == null:
			return []
		return node("Options").get_children().filter(
				func(child: Node) -> bool: return child.has_meta("answer"))

	func option(answer: Variant) -> Button:
		for button: Button in options():
			if typeof(button.get_meta("answer")) == typeof(answer) and button.get_meta("answer") == answer:
				return button
		return null

	## Every text in an area, from top to bottom.
	func lines(area: String) -> Array:
		return _lines_of(node(area)) if node(area) != null else []

	func _lines_of(from: Node) -> Array:
		var found := []
		for child: Node in from.get_children():
			if child is Label or child is Button:
				found.append(child.text)
			found.append_array(_lines_of(child))
		return found

	func joined(area: String) -> String:
		return "\n".join(lines(area))

	## Everything on the screen, with what is typed and ticked.
	func everything(from: Node = screen) -> Array:
		var found := []
		for child: Node in from.get_children():
			if child is Label or child is Button or child is LineEdit or child is TextEdit:
				var ticked: bool = child is CheckBox and child.button_pressed
				found.append([child.get_class(), child.text, ticked, child.is_visible_in_tree()])
			found.append_array(everything(child))
		return found

	## The same without what is hidden, as the areas of play are at the end.
	func visible() -> Array:
		return everything().filter(func(shown: Array) -> bool: return shown[3])

	# Acting.

	func key(code: Key, more: Dictionary = {}) -> void:
		key_down(code, more)
		key_up(code)

	func key_down(code: Key, more: Dictionary = {}) -> void:
		var event := InputEventKey.new()
		event.keycode = code
		event.pressed = true
		for field: String in more:
			event.set(field, more[field])
		root().push_input(event)

	func key_up(code: Key) -> void:
		var event := InputEventKey.new()
		event.keycode = code
		root().push_input(event)

	func press_button(button: Button) -> void:
		if button == null:
			problems.append("there is no such button on: %s" % [_lines_of(screen)])
			return
		button.grab_focus()
		key(KEY_ENTER)

	func press(node_name: String) -> void:
		press_button(node(node_name))

	func pick(answer: Variant) -> void:
		press_button(option(answer))

	func type(box_name: String, text: String) -> void:
		var box := node(box_name)
		if box == null:
			problems.append("there is no %s" % box_name)
			return
		box.grab_focus()
		for letter: String in text:
			if letter == "\n":
				key(KEY_ENTER)
			else:
				key(KEY_NONE, {"unicode": letter.unicode_at(0)})

	func retype(box_name: String, text: String) -> void:
		node(box_name).text = ""
		type(box_name, text)

	func choose(choice: String, text: String) -> void:
		for button: Button in node(choice).get_children():
			if button.text == text:
				press_button(button)
				eq("%s is chosen" % text, button.button_pressed, true)

	func write(text: String) -> void:
		type("WritingBox", text)
		press("SendButton")

	func new_place(text: String) -> void:
		type("NameBox", text)
		press("SendButton")

	## Gives a valid answer to whatever is asked. An option is the first one that
	## does not end the game, unless wanted names others.
	func answer_any(wanted: Array = []) -> void:
		var request: Dictionary = screen.game.request()
		match request["kind"]:
			"write_entry":
				write(SENTENCE)
			"create_trait", "create_character":
				type("NameBox", "Somebody or something")
				for choice: String in ["TypeChoice", "DispositionChoice"]:
					if node(choice) != null:
						press_button(node(choice).get_child(0))
				press("SendButton")
			_:
				for answer: Variant in wanted:
					if option(answer) != null:
						pick(answer)
						return
				if options().is_empty():
					new_place("Somewhere new")
					return
				pick(options()[0].get_meta("answer"))
				if node("EndGameButton") != null:
					press("EndGameButton")

	func answer_all(wanted: Array = []) -> void:
		var turns := 0
		while screen.game.state() == "answering" and turns < 60 and problems.is_empty():
			answer_any(wanted)
			turns += 1
		eq("still answering", screen.game.state() == "answering", false)


# --- Made-up packs ---


static func ritual_wizard() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(RITUAL + "/wizard.json"))


## A pack of one prompt that wraps. entries holds a list of steps for each entry.
## It has no creation and no succession data, whatever pack was written before it.
static func one_prompt(entries: Array, wizard: Dictionary = {}, limit: Variant = null) -> String:
	for file_name: String in ["creation.json", "succession.json"]:
		if FileAccess.file_exists(PACKS.path_join(file_name)):
			DirAccess.remove_absolute(PACKS.path_join(file_name))
	return write_pack({
		"pack.json": {"name": "One Prompt", "wraps": true, "prompt_limit": limit},
		"prompts.json": {"prompts": [{"number": 1, "entries": entries.map(
				func(steps: Array) -> Dictionary: return {"text": "A bell rings.", "steps": steps})}]},
		"wizard.json": wizard if not wizard.is_empty() else ritual_wizard(),
	})


static func write_pack(contents: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(PACKS)
	for file_name: String in contents:
		var file := FileAccess.open(PACKS.path_join(file_name), FileAccess.WRITE)
		file.store_string(JSON.stringify(contents[file_name]))
		file.close()
	return PACKS


## A game on such a pack, after its first roll.
static func rolled(steps: Array, wizard: Dictionary = {}) -> Play:
	var p := Play.new(one_prompt([steps], wizard))
	p.press("RollButton")
	return p


## The ready-made wizard with other containers: each id maps to its number of
## entries. An id begins with "r" for a Relationship or "p" for a Project.
static func wizard_with(containers: Dictionary) -> Dictionary:
	var wizard := ritual_wizard()
	wizard["relationships"] = []
	wizard["projects"] = []
	for id: String in containers:
		var entries := []
		for i: int in containers[id]:
			entries.append({"id": "%s_%d" % [id, i + 1], "text": "Text %d of %s." % [i + 1, id]})
		wizard["relationships" if id[0] == "r" else "projects"].append(
				{"id": id, "name": "Name of " + id, "entries": entries})
	return wizard


# --- The project ---


func test_project_opens_on_the_play_screen() -> String:
	var p := Play.new()
	p.eq("main scene", p.screen.scene_file_path,
			ProjectSettings.get_setting("application/run/main_scene"))
	p.eq("launch size", [ProjectSettings.get_setting("display/window/size/viewport_width"),
			ProjectSettings.get_setting("display/window/size/viewport_height")], [1280, 720])
	p.eq("smallest size", Play.root().min_size, Vector2i(1024, 600))
	p.eq("resizable", ProjectSettings.get_setting("display/window/size/resizable"), true)
	return p.finish()


func test_without_parameters_it_makes_its_own_generator() -> String:
	var path: String = ProjectSettings.get_setting("application/run/main_scene")
	var states := []
	for i in 2:
		var folder := Folder.new()
		var screen: Control = load(path).instantiate()
		screen.save_folder = folder.path
		screen.start_with = "ready_made"
		Play.root().add_child(screen)
		states.append(screen.rng.state)
		if screen.game == null:
			states.append("no game")
		screen.free()
	return "" if states.size() == 2 and states[0] != states[1] else "states: %s" % [states]


## Case 39, and the rule that limits stay in balance.gd and prompts in the pack.
func test_case_39_scripts_draw_nothing_and_repeat_nothing() -> String:
	var prompts := FileAccess.get_file_as_string(RITUAL + "/prompts.json")
	var texts := []
	for prompt: Dictionary in JSON.parse_string(prompts)["prompts"]:
		for entry: Dictionary in prompt["entries"]:
			texts.append(entry["text"].left(30))
	for file: String in DirAccess.get_files_at("res://scripts/ui"):
		if not file.ends_with(".gd"):
			continue
		var code := FileAccess.get_file_as_string("res://scripts/ui/" + file)
		for word: String in ["randi", "randf", "pick_random", "shuffle(", " 500", " 80\n"] + texts:
			if word in code:
				return "%s holds \"%s\"" % [file, word]
	return ""


# --- The start ---


func test_case_01_launch() -> String:
	var p := Play.new()
	p.check_shown("at the start")
	p.has_line("TopBar", "Thousand Year Ritual")
	p.has_line("TopBar", "Answered: 0 of 12")
	p.eq("roll", p.lines("RollArea"), ["No roll yet. You start on prompt 1."])
	var wizard := ritual_wizard()
	p.eq("prompt area", p.lines("PromptArea"), ["Your wizard", wizard["concept"],
			"Your Characters, Skills, Resources and first entries are on the record sheet."
			+ " Roll to find your first prompt."])
	p.eq("request area", p.lines("RequestArea"), ["Roll", "Someone has died of age",
			"The game saves by itself after every answer and roll. You can close the window at any time.",
			""])
	p.has_line("RecordSheet", wizard["concept"])
	for list: String in ["characters", "skills", "resources", "traditions"]:
		for item: Dictionary in wizard[list]:
			p.has("RecordSheet", item["name"])
	for list: String in ["relationships", "projects"]:
		for container: Dictionary in wizard[list]:
			p.has_line("RecordSheet", container["entries"][0]["text"])
	p.has_line("RecordSheet", "4 of 5 slots used")
	p.eq("free slots", p.lines("RecordSheet").count("Free slot"), 1)
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.eq("Options", p.node("Options"), null)
	p.eq("Name on the sheet", "Name" in p.lines("RecordSheet"), false)
	return p.finish()


func test_case_38_pack_with_mistakes() -> String:
	var folder := one_prompt([[{"kind": "sing"}, {"kind": "dance"}]])
	var errors: Array = PackLoader.new().load_pack(folder)["errors"]
	var p := Play.new(folder)
	p.eq("mistakes", errors.size(), 2)
	p.eq("list", p.lines("PackErrors"), errors.map(PackLoader.describe_error))
	p.eq("heading", p._lines_of(p.screen)[0], "The prompt pack has mistakes")
	for area: String in ["RollButton", "TopBar", "RequestArea", "RecordSheet", "NewWizardButton",
			"ReadyMadeButton", "ContinueButton", "StartHeading"]:
		p.eq(area, p.node(area), null)
	p.eq("game", p.screen.game, null)
	p.eq("focus", p.focus(), p.node("PackErrors"))
	p.eq("files", p.disk.files(), {})
	return p.finish()


# --- The roll and the worked example ---


func test_case_02_first_roll() -> String:
	var p := Play.new()
	p.press("RollButton")
	p.check_shown("after the roll")
	p.eq("roll", p.lines("RollArea"), ["d10: 8   d6: 1", "Move: +7, forward from prompt 1.",
			"You land on prompt 8, first entry."])
	var pack: Dictionary = PackLoader.new().load_pack(RITUAL)["pack"]
	p.eq("heading and text", p.lines("PromptArea").slice(0, 2),
			["Prompt 8, first entry", pack["prompts"][7]["entries"][0]["text"]])
	p.eq("RollButton", p.node("RollButton"), null)
	return p.finish()


func test_case_03_and_04_the_worked_example() -> String:
	var p := Play.new()
	p.press("RollButton")
	p.type("NameBox", "Ellis Crane")
	for fixed: Array in [["TypeChoice", "Mundane"], ["DispositionChoice", "Hostile"]]:
		if p.node(fixed[0]) != null:
			p.choose(fixed[0], fixed[1])
	p.press("SendButton")
	p.has("RecordSheet", "Ellis Crane - Mundane, hostile")
	p.has_line("Step%d" % p.statuses().size(), "Write about this prompt")
	p.eq("closing entry", p.statuses().back(), "Now")
	p.pick("encounter")
	p.write("Ellis waits by my tram stop with a flower I have already dreamt about.")
	p.pick("the_office")

	p.check_shown("in turn 2")
	p.has_line("TopBar", "Prompt 8")
	p.has_line("TopBar", "Answered: 1 of 12")
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.key(KEY_ENTER)
	p.eq("roll", p.lines("RollArea"), ["d10: 10   d6: 5", "Move: +5, forward from prompt 8.",
			"That is past the last prompt, so you carry on from prompt 1.",
			"You land on prompt 5, first entry."])
	p.eq("marks", p.statuses(), ["Now", "Waiting", "Waiting", "Waiting"])
	p.eq("step 1", p.lines("Step1"), ["1.", "Now", "Create a Magical Character"])
	p.eq("step 2", p.lines("Step2"), ["2.", "Waiting", "Pick 1:", "Check a Skill", "Lose a Resource"])
	p.eq("step 3", p.lines("Step3"), ["3.", "Waiting", "Write an Encounter"])
	p.eq("step 4", p.lines("Step4"), ["4.", "Waiting", "Gain a Magical Resource"])

	# 1
	p.has_line("RequestArea", "Who are they?")
	p.eq("type is fixed", p.node("TypeChoice"), null)
	p.has_line("RequestArea", "Magical")
	p.has_line("RequestArea", "Wren is the Heir now.")
	p.eq("focus on the name", p.focus(), p.node("NameBox"))
	p.type("NameBox", "Orla Finch")
	p.choose("DispositionChoice", "Neutral")
	p.eq("button", p.node("SendButton").text, "Create this Character")
	p.press("SendButton")
	p.has_line("RequestArea", "Orla Finch is created.")
	p.has_line("RecordSheet", "Orla Finch - Magical, neutral")
	p.eq("marks", p.statuses(), ["Done", "Now", "Waiting", "Waiting"])
	# 2
	p.eq("request 2", p.lines("RequestArea"),
			["Orla Finch is created.", "Pick 1.", "Check a Skill", "Lose a Resource", ""])
	p.pick(1)
	p.eq("marks", p.statuses(), ["Done", "Now", "Waiting", "Waiting"])
	# 3
	p.eq("request 3", p.lines("RequestArea"), ["Check a Skill", "Check: Read the Room (Mundane)",
			"Check: Work Through the Night (Mundane)", "Check: Draw a Warding Circle (Magical)",
			"Or pay with one of these instead:", "Check: Patient Book-Magic (Tradition, Magical)", ""])
	p.pick("draw_a_warding_circle")
	p.has_line("RecordSheet", "[x] Draw a Warding Circle - Magical, checked")
	p.eq("marks", p.statuses(), ["Done", "Done", "Now", "Waiting"])
	# 4
	p.has_line("RequestArea", "Write one sentence: an Encounter")
	p.type("WritingBox", "Orla shows me the jar over soup; she wants to know who else has asked.")
	p.key(KEY_ENTER, {"ctrl_pressed": true})
	p.eq("marks", p.statuses(), ["Done", "Done", "Now", "Waiting"])
	# 5
	p.has_line("RequestArea", "Which Relationship does this go in?")
	p.eq("places", p.options().map(func(b: Button) -> String: return b.text),
			["Family (1 of 3)", "The Office (2 of 3)"])
	p.eq("new", p.node("SendButton").text, "Start a new Relationship")
	p.type("NameBox", "The Night Market")
	p.key(KEY_ENTER)
	p.has_line("RequestArea", "Your Encounter is in The Night Market.")
	p.has_line("RecordSheet", "5 of 5 slots used")
	p.eq("marks", p.statuses(), ["Done", "Done", "Done", "Now"])
	# 6
	p.has_line("RequestArea", "Name your new Resource")
	p.eq("type is fixed", p.node("TypeChoice"), null)
	p.type("NameBox", "A Jar of Quiet")
	p.eq("not ticked", p.node("StationaryBox").button_pressed, false)
	p.press("SendButton")
	p.has_line("RequestArea", "A Jar of Quiet is gained.")
	p.has_line("RecordSheet", "A Jar of Quiet - Magical")
	p.eq("marks", p.statuses(), ["Done", "Done", "Done", "Done"])
	p.has_line("TopBar", "Answered: 2 of 12")
	p.has_line("PromptArea", "Prompt 5, first entry")
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.check_shown("after turn 2")

	# Case 4
	p.key(KEY_ENTER)
	p.eq("roll", p.lines("RollArea"), ["d10: 10   d6: 6", "Move: +4, forward from prompt 5.",
			"That is past the last prompt, so you carry on from prompt 1.",
			"You land on prompt 1, first entry."])
	p.has_line("PromptArea", "Prompt 1, first entry")
	return p.finish()


## The wording itself is tested in test_wording.gd.
func test_case_10_roll_area_shows_the_lines_in_order() -> String:
	var p := Play.new()
	for i in 4:
		p.press("RollButton")
		var roll: Dictionary = p.screen._roll
		p.eq("roll area", p.lines("RollArea"), Array(Wording.roll_lines(roll, true)))
		p.answer_all()
	# Stopped at prompt 1, then passed two prompts that are used up.
	p.screen._roll = {"forward_die": 1, "back_die": 6, "move": -5, "from": 2, "prompt": 3,
		"entry": 1, "passed": [1, 2], "stopped_at_first": true, "went_past_last": false,
		"no_entries_left": false}
	p.screen._show_roll()
	p.eq("all lines", p.lines("RollArea"), ["d10: 1   d6: 6", "Move: -5, back from prompt 2.",
			"That is below prompt 1, so you stop at prompt 1.",
			"Prompts 1 and 2 have no entries left, so you move on.",
			"You land on prompt 3, first entry."])
	return p.finish()


# --- Every request ---


## Cases 5 and 6. Play.check() compares the options and the sheet with the rules
## at every request on the way.
func test_case_05_and_06_every_request_kind() -> String:
	var uncheck := {"kind": "uncheck", "traits": ["skill"]}
	var move := {"kind": "move_entry", "entry_kind": "experiment", "from": ["active"], "up_to": 2}
	var regain := {"kind": "regain_entry", "entry_kind": "experiment"}
	var lose_experiment := {"kind": "lose_entry", "entry_kind": "experiment"}
	var lose_project := {"kind": "lose_container", "container_kind": "project"}
	# Steps, the wizard's containers (none for the ready-made ones), the kinds that
	# must be asked, and the options to prefer.
	var rows := [
		[[{"kind": "choice", "pick": 2, "options": [[CHECK], [{"kind": "lose_resource"}]]}], {},
			["choose_option", "pay_cost"], []],
		[[{"kind": "optional", "steps": [CHECK]}], {}, ["accept_optional", "pay_cost"], []],
		[[CHECK, uncheck, {"kind": "lose_tradition"}, {"kind": "kill_character"}], {},
			["choose_trait"], []],
		[[{"kind": "lose_skill"}, {"kind": "lose_resource"}], {}, ["pay_cost"], []],
		[[{"kind": "check_skill", "type": "magical"}, WRITE_EXPERIMENT], {"ra": 1, "pa": 2},
			["write_entry", "place_entry", "uncheck_after_completion"], ["pa"]],
		[[], {}, ["choose_entry_kind", "write_entry", "place_entry"], []],
		[[lose_experiment, regain, move], {}, ["choose_entry", "place_entry"], []],
		[[move], {}, ["choose_entry"], ["none"]],
		[[LOSE_ANY], {}, ["give_up_container", "save_entry"], []],
		[[WRITE_ENCOUNTER], {"ra": 3, "rb": 3, "rc": 3, "pa": 1, "pb": 0},
			["give_up_container", "save_entry", "place_entry"], []],
		[[lose_project, lose_project, lose_project, lose_project, LOSE_ANY],
			{"ra": 1, "pa": 1, "pb": 1, "pc": 1, "pd": 1}, ["save_entry"], []],
		[[LOSE_ANY, LOSE_ANY, LOSE_ANY, LOSE_ANY, WRITE_ENCOUNTER, LOSE_ANY],
			{"ra": 1, "rb": 1, "rc": 1, "rd": 1, "re": 1}, ["drop_archived"], []],
		[[GAIN, {"kind": "gain_resource"}, {"kind": "gain_tradition"}], {}, ["create_trait"], []],
		[[{"kind": "create_character"},
			{"kind": "kill_character", "type": "magical", "disposition": "hostile"}], {},
			["create_character"], []],
	]
	var seen := {}
	for row: Array in rows:
		var p := rolled(row[0], wizard_with(row[1]) if not row[1].is_empty() else {})
		var asked := []
		while p.screen.game.state() == "answering" and p.problems.is_empty():
			var kind: String = p.screen.game.request()["kind"]
			asked.append(kind)
			seen[kind] = true
			var before: Dictionary = p.screen.game.request()
			p.check("for %s" % [row[0]])
			p.answer_any(row[3])
			p.eq("%s was refused" % kind, p.screen.game.request() == before, false)
		p.check("after %s" % [row[0]])
		for kind: String in row[2]:
			p.eq("%s was asked in %s" % [kind, asked], kind in asked, true)
		var problem := p.finish()
		if problem != "":
			return "%s: %s" % [row[0], problem]
	return "" if seen.size() == 14 else "only %s" % [seen.keys()]


func test_all_options_are_buttons_that_send_their_answer() -> String:
	var p := rolled([WRITE_ENCOUNTER])
	p.write(SENTENCE)
	p.eq("answers", p.shown_answers(), ["family", "the_office", "new"])
	p.new_place("[i]Elsewhere[/i]")
	p.has_line("RecordSheet", "Relationship: [i]Elsewhere[/i] (1 of 3)")
	p.has_line("RequestArea", "Your Encounter is in [i]Elsewhere[/i].")
	return p.finish()


func test_case_26_names_are_plain_text() -> String:
	var p := rolled([GAIN])
	p.type("NameBox", "[b]Hum[/b]")
	p.choose("TypeChoice", "Magical")
	p.press("SendButton")
	p.has_line("RecordSheet", "[ ] [b]Hum[/b] - Magical")
	p.has_line("RequestArea", "[b]Hum[/b] is gained.")
	return p.finish()


func test_typed_text_is_never_translated() -> String:
	var translation := Translation.new()
	translation.locale = TranslationServer.get_locale()
	translation.add_message("Hum", "TRANSLATED")
	TranslationServer.add_translation(translation)
	var p := rolled([GAIN])
	p.type("NameBox", "Hum")
	p.choose("TypeChoice", "Magical")
	p.press("SendButton")
	var nodes := [p.screen]
	while not nodes.is_empty():
		var node: Node = nodes.pop_back()
		nodes.append_array(node.get_children())
		if node is Control and node.can_auto_translate():
			p.problems.append("%s translates its text" % node)
	var problem := p.finish()
	TranslationServer.remove_translation(translation)
	return problem


func test_case_29_died_of_age() -> String:
	var p := Play.new()
	p.press("AgeButton")
	p.has_line("RequestArea", "Who has died of age?")
	p.eq("list", p.shown_answers(), ["dana", "marcus", "none"])
	p.eq("last", p.options()[2].text, "Nobody")
	p.eq("RollButton", p.node("RollButton"), null)
	p.eq("focus", p.focus(), p.option("dana"))
	var before: Dictionary = p.screen.game.record()
	p.pick("none")
	p.eq("record", p.screen.game.record(), before)
	p.check_shown("after Nobody")
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.press("AgeButton")
	p.pick("dana")
	p.check_shown("after Dana")
	p.has_line("RecordSheet", "DEAD Dana, a sister - Mundane, friendly, of age")
	p.has_line("RequestArea", "Dana is dead.")
	p.eq("focus", p.focus(), p.node("RollButton"))
	p.press("AgeButton")
	p.eq("list", p.shown_answers(), ["marcus", "none"])
	p.pick("marcus")
	p.eq("nobody is left", p.node("AgeButton"), null)
	return p.finish()


func test_no_limit_in_the_pack() -> String:
	var p := Play.new(one_prompt([[GAIN]]))
	p.has_line("TopBar", "Answered: 0")
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
