extends RefCounted
## A game closed and opened again at every question of a succession: cases 77 to 88, 90,
## 95, 97, 98 and 111 of hub/specs/succession.md, section 13. Case 89 is in
## test_saved_succession_games.gd.
##
## In cases 77 to 88 two games are played to the same question. One is reloaded from a real
## file, which checks that all is equal (test_saved_game_reload.gd). Then both are played to
## the end of the prompt with the same answers and must end equal, and so must the roll
## after that.

const Whole := preload("res://tests/test_whole_lines_play.gd")
const Files := preload("res://tests/test_save_files.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const Lines := Whole.Lines
const Player := Whole.Player

const DIE := Lines.DIE
const CHECK := Lines.CHECK
const TEXT := Lines.TEXT
const NEW := Lines.NEW
const WRITE_EXPERIMENT := Lines.WRITE_EXPERIMENT
const LOSE_PROJECT := {"kind": "lose_container", "container_kind": "project"}

var _script_errors := Whole.Shared.ScriptErrors.new()


# --- Starts: each makes a new game, just after the roll that opens its first prompt ---


## The generator has been used before the first roll and is used for it too, so that its
## state is not simply that of its seed.
func _rolled(entries: Array, wizard: Dictionary = {}, slots: int = 5) -> Player:
	var p := Player.new(Lines.pack(entries, wizard), 7, {}, [], {"MAX_ACTIVE_CONTAINERS": slots})
	p.roll_dice()
	return p


## An unpaid cost, and a step after it that is skipped.
func _case_1() -> Player:
	return _rolled([[WRITE_EXPERIMENT, CHECK, Lines.GAIN_RESOURCE]], Lines.bare())


## "You die", and a step for the new wizard.
func _case_6() -> Player:
	return _rolled([[DIE, Lines.GAIN_RESOURCE]])


func _case_8() -> Player:
	return _rolled([[Lines.choice(2, [[DIE], [Lines.GAIN_SKILL]])]])


func _case_12() -> Player:
	return _rolled([[DIE, Lines.MAKE_MAGICAL, DIE]])


func _case_35() -> Player:
	var p := _rolled([[DIE]], Lines.wizard({"ra": 1, "pa": 2, "pb": 1, "pc": 0}))
	p.instead = {"keep_project": "pc"}
	return p


## The Tradition is checked by paying with it, in the prompt that kills.
func _case_37() -> Player:
	var p := _rolled([[CHECK, DIE]], Lines.wizard({"ra": 1, "pa": 2}))
	p.into_kept = true
	p.instead = {"pay_cost": "patient_book_magic"}
	return p


func _case_41() -> Player:
	var p := _rolled([[CHECK, DIE]], Lines.wizard({"ra": 1, "pa": 1}, 2))
	p.instead = {"pay_cost": "t2"}
	return p


func _case_47() -> Player:
	var p := _rolled([[DIE]], Lines.wizard({"ra": 1, "pa": 1}), 3)
	p.spread = true
	p.instead = {"give_up_container": "relationship_1"}
	return p


## Four prompts fill the Archive: in each a Project is begun, given up, and its Experiment
## saved.
func _case_52() -> Player:
	var fill := [WRITE_EXPERIMENT, LOSE_PROJECT]
	var p := _rolled([fill, fill, fill, fill, [DIE]], Lines.wizard({"ra": 1, "pa": 1}), 4)
	p.spread = true
	for n: int in range(1, 5):
		p.say_all([TEXT, NEW, "project_%d" % n, "experiment_%d" % n])
		p.ready(n)
		p.roll_dice()
	p.eq("Archive", p.g.record()["archive"].size(), 4)
	return p


# --- Every question ---


## wizard is the number of the one who is asked. look_at is called with the game that was
## reloaded, before its next answer.
func _at(start: Callable, kind: String, step: int, number: int = 1, wizard: int = 2,
		look_at: Callable = Callable()) -> Array:
	var p: Player = start.call()
	var open: Player = start.call()
	for game: Player in [p, open]:
		game.to(kind, step, number, wizard)
	p.reload()
	if look_at.is_valid():
		look_at.call(p)
	Whole.finish_both(p, open)
	return [p, open]


func _problems(both: Array) -> String:
	var found: String = both[0].finish() + both[1].finish()
	return "" if found == "" else "\n    " + found


## At this question, after an unpaid cost and after "you die".
func _after_both_deaths(kind: String, step: int, number: int, look_at: Callable = Callable()) -> String:
	var problems := ""
	for start: Callable in [_case_1, _case_6]:
		var both := _at(start, kind, step, number, 2, look_at)
		var p: Player = both[0]
		p.eq("death", p.g.line()[0]["death"]["reason"],
				"unpaid_cost" if start == Callable(_case_1) else "prompt_death")
		# The whole prompt and the succession are over, and the roll after it was made.
		p.eq("count", p.g.count(), 1)
		p.eq("price", p.prices, ["slot"])
		problems += _problems(both)
	return problems


func test_case_77_create_trait() -> String:
	var problems := ""
	for number: int in [1, 2, 3]:
		problems += _after_both_deaths("create_trait", 2, number, func(p: Player) -> void:
			p.asks_in(2, "create_trait", [], {"number": number, "total": 3})
			p.eq("held", p.held("skill").size(), number - 1))
	return problems


func test_case_78_write_entry_for_an_encounter() -> String:
	return _after_both_deaths("write_entry", 3, 1) + _after_both_deaths("write_entry", 3, 2)


func test_case_79_place_entry_for_an_encounter() -> String:
	var problems := ""
	for number: int in [1, 2]:
		problems += _after_both_deaths("place_entry", 3, number, func(p: Player) -> void:
			p.asks_in(3, "place_entry", ["new"] if number == 1 else ["relationship_1", "new"])
			p.has("encounter_%d" % number, "state", "pending"))
	return problems


func test_case_80_keep_project() -> String:
	return _problems(_at(_case_35, "keep_project", 4, 1, 2, func(p: Player) -> void:
		p.asks_in(4, "keep_project", ["pa", "pb", "pc"])))


func test_case_81_write_entry_for_the_experiment() -> String:
	return _problems(_at(_case_35, "write_entry", 4, 1, 2, func(p: Player) -> void:
		p.eq("active Projects", p.active("project"), ["pc"])))


func test_case_82_place_entry_for_the_experiment() -> String:
	return _problems(_at(_case_35, "place_entry", 4, 1, 2, func(p: Player) -> void:
		p.asks_in(4, "place_entry", ["pc", "new"])
		p.has("experiment_1", "state", "pending")))


func test_case_83_uncheck_after_completion() -> String:
	var both := _at(_case_37, "uncheck_after_completion", 4, 1, 2, func(p: Player) -> void:
		p.asks_in(4, "uncheck_after_completion", ["patient_book_magic", "none"], {"project_id": "pa"}))
	var p: Player = both[0]
	p.eq("the save knew that a Project was completed", [p.prices, p.slots()], [["none"], 5])
	p.has("patient_book_magic", "checked", false)
	return _problems(both)


func test_case_84_give_up_container() -> String:
	var problems := ""
	for step: int in [4, 5]:
		var both := _at(_case_47, "give_up_container", step, 1, 2, func(p: Player) -> void:
			p.asks_in(step, "give_up_container",
					["pa", "relationship_1", "relationship_2", "project_1"] if step == 4 else ["pa", "project_1"],
					{"too_many": 1})
			p.eq("slots", p.slots(), 3 if step == 4 else 2))
		both[0].eq("slots at the end", both[0].slots(), 2)
		problems += _problems(both)
	return problems


func test_case_85_save_entry() -> String:
	var problems := ""
	for step: int in [4, 5]:
		var given_up := "relationship_1" if step == 4 else "pa"
		var entry := "encounter_1" if step == 4 else "pa1"
		for saved: String in [entry, "none"]:
			var start := func() -> Player:
				var game := _case_47()
				game.instead["save_entry"] = saved
				return game
			var both := _at(start, "save_entry", step, 1, 2, func(p: Player) -> void:
				p.asks_in(step, "save_entry", [entry, "none"], {"container_id": given_up})
				# The record still shows the container as it was.
				p.has(given_up, "state", "active")
				p.has(given_up, "entries", [entry])
				p.has(entry, "state", "active"))
			both[0].has(entry, "state", "lost" if saved == "none" else "archived")
			problems += _problems(both)
	return problems


func test_case_86_drop_archived() -> String:
	var problems := ""
	for dropped: String in ["experiment_2", "none"]:
		var start := func() -> Player:
			var game := _case_52()
			game.instead = {"drop_archived": dropped}
			return game
		var both := _at(start, "drop_archived", 5, 1, 2, func(p: Player) -> void:
			p.asks_in(5, "drop_archived",
					["experiment_1", "experiment_2", "experiment_3", "experiment_4", "none"], {"entry_id": "pa1"})
			p.has("pa", "state", "active"))
		both[0].has("pa1", "state", "lost" if dropped == "none" else "archived")
		problems += _problems(both)
	return problems


func test_case_87_choose_trait() -> String:
	var both := _at(_case_41, "choose_trait", 5, 1, 2, func(p: Player) -> void:
		p.asks_in(5, "choose_trait", ["patient_book_magic", "t2"])
		p.has("t2", "checked", true))
	both[0].eq("price", both[0].prices, ["tradition"])
	return _problems(both)


func test_case_88_the_first_question_afterwards() -> String:
	var problems := _problems(_at(_case_6, "create_trait", 0, 1, 2, func(p: Player) -> void:
		p.asks("create_trait", [], {"step_kind": "gain_resource", "step": 2})
		p.eq("succession", p.g.succession(), {})))
	# In case 8 the second pick is "you die" again, or the Skill.
	for pick: int in [1, 2]:
		var start := func() -> Player:
			var game := _case_8()
			game.say(1)
			game.instead = {"choose_option": pick}
			return game
		var both := _at(start, "choose_option", 0, 1, 2, func(p: Player) -> void:
			p.asks("choose_option", [1, 2], {"picks_left": 1}))
		if pick == 1:
			both[0].ended("prompt_death")
		else:
			both[0].eq("count", both[0].g.count(), 1)
		problems += _problems(both)
	return problems + _problems(_at(_case_12, "create_character", 0, 1, 2, func(p: Player) -> void:
		p.asks("create_character", [], {"may_be_heir": true})))


func test_case_88_every_question_of_the_second_succession() -> String:
	var problems := ""
	for question: Array in [
		["create_trait", 2, 1], ["create_trait", 2, 2], ["create_trait", 2, 3],
		["write_entry", 3, 1], ["place_entry", 3, 1], ["write_entry", 3, 2], ["place_entry", 3, 2],
		["keep_project", 4, 1], ["write_entry", 4, 1], ["place_entry", 4, 1],
	]:
		var both := _at(_case_12, question[0], question[1], question[2], 3)
		both[0].eq("wizards", both[0].names().size(), 3)
		both[0].eq("prices", both[0].prices, ["slot", "slot"])
		problems += _problems(both)
	# These are all of them.
	var p := _case_12()
	p.to("create_trait", 2, 1, 3)
	p.eq("questions", p.succeed().size(), 10)
	return problems + p.finish()


# --- Games that are over ---


func test_case_90_the_new_endings() -> String:
	var without_heir := Lines.bare()
	without_heir["characters"][2]["is_heir"] = false
	var two_slots := func() -> Player:
		var game := _rolled([[DIE]], Lines.wizard({"ra": 1, "pa": 1}), 2)
		game.spread = true
		return game
	var problems := ""
	for ending: Array in [
		["prompt_death", 1, _rolled.bind([[DIE]], without_heir)],
		["prompt_death", 2, _rolled.bind([[DIE, DIE]])],
		["no_slot_to_lose", 2, two_slots],
	]:
		var p: Player = ending[2].call()
		p.to_the_end_of_the_prompt()
		p.ended(ending[0])
		p.eq("wizards", p.g.line().size(), ending[1])
		var summary: Dictionary = p.g.summary()
		p.reload()
		p.eq("summary", p.g.summary(), summary)
		p.eq("line in the summary", p.g.summary()["line"], p.g.line())
		p.eq("the last wizard is dead", not p.g.line()[-1]["death"].is_empty(), ending[0] == "prompt_death")
		p.refused("rolling", p.g.roll, "game_over")
		p.refused("answering", p.g.answer.bind("none"), "game_over")
		problems += p.finish()
	return problems


# --- Conditions ---


## The same steps with a reload at every question, and with none. offered is what the step
## in the condition must ask about, or [] if the condition must be skipped.
func _case_111(steps: Array, containers: Dictionary, into_kept: bool, offered: Array) -> String:
	var games: Array[Player] = []
	for i: int in 2:
		var game := _rolled([steps], Lines.wizard(containers))
		game.spread = true
		game.into_kept = into_kept
		games.append(game)
	var p := games[0]
	var open := games[1]
	var seen := []
	while open.g.state() == "answering" and p.problems.is_empty() and open.problems.is_empty():
		p.reload()
		if p.g.request()["step_kind"] == "lose_container" and seen.is_empty():
			seen = p.option_ids(p.g.request())
		var value: Variant = open.next_answer()
		p.eq("result of %s" % [value], p.say(value), open.say(value))
	p.eq("offered in the condition", seen, offered)
	# The events of the whole visit, which went through the reloads too.
	p.eq("the condition", p.screen["visit_events"].filter(func(event: Dictionary) -> bool:
			return event["event"] == "step" and event["step_kind"] == "condition").map(
			func(event: Dictionary) -> Array: return [event["step"], event["result"]]),
			[[steps.size(), "skipped" if offered.is_empty() else "done"]])
	Whole.finish_both(p, open)
	return _problems(games)


func test_case_111_the_margin_of_cases_17_107_108_and_110() -> String:
	var more := Lines.MORE_RELATIONSHIPS
	var two := {"ra": 1, "rb": 1, "pa": 1}
	return _case_111([DIE, more], {"ra": 1, "pa": 2}, true, []) \
			+ _case_111([DIE, more], two, false, ["relationship_1", "relationship_2"]) \
			+ _case_111([DIE, WRITE_EXPERIMENT, more], two, false, []) \
			+ _case_111([DIE, Lines.MAKE_MAGICAL, DIE, more], two, false, ["relationship_3", "relationship_4"])


# --- Case 95, with a save that was made by playing ---


## Writes the data under a right header as the saved game, and opens it.
func _opened(data: Dictionary) -> String:
	var folder := Files.Folder.new()
	folder.write("game.sav", Files.with_header(JSON.stringify(data)))
	return SaveFiles.new(folder.path, SaveCheck.fits).look()["result"]


func _damages(p: Player, changes: Dictionary) -> void:
	var good := p.data()
	p.eq("the save as it is", _opened(good), "ready")
	for what: String in changes:
		var data := good.duplicate(true)
		changes[what].call(data["game"])
		p.eq(what + " changes something", data != good, true)
		p.eq(what, _opened(data), "damaged")


func test_case_95_a_save_made_by_playing() -> String:
	var problems := ""
	for start: Callable in [_case_1, _case_6]:
		# At the second Encounter, where the new wizard has a line in the history.
		var p: Player = start.call()
		p.to("place_entry", 3, 2)
		_damages(p, {
			"line []": func(game: Dictionary) -> void: game["line"] = [],
			"wizard 3 of 2": func(game: Dictionary) -> void: game["history"][-1]["wizard"] = 3,
			"the first wizard's death {}": func(game: Dictionary) -> void: game["line"][0]["death"] = {},
			"succession {}": func(game: Dictionary) -> void: game["succession"] = {},
			"stage asleep": func(game: Dictionary) -> void: game["succession"]["stage"] = "asleep",
			"slots left out": func(game: Dictionary) -> void: game["containers"].erase("slots"),
			"Wren's became_wizard false": func(game: Dictionary) -> void:
				for item: Dictionary in game["traits"]["list"]:
					if item["id"] == "wren":
						item["became_wizard"] = false,
		})
		var succession: Dictionary = p.g.succession()

		var q: Player = start.call()
		q.to("create_trait", 2, 3)
		_damages(q, {
			"number 4 of 3": func(game: Dictionary) -> void: game["succession"]["number"] = 4,
			"number 4 of 3, also in the request": func(game: Dictionary) -> void:
				game["succession"]["number"] = 4
				game["request"]["number"] = 4,
		})

		p.to_the_end_of_the_prompt()
		p.ready(1)
		_damages(p, {
			"succession filled in ready_to_roll": func(game: Dictionary) -> void:
				game["succession"] = succession.duplicate(),
		})
		problems += p.finish() + q.finish()
	return problems


# --- The pack on disk, and the start screen ---


## A copy of the Ritual pack in a folder, with this many Skills for an Heir.
func _write_ritual(folder: Files.Folder, skills: int) -> void:
	for file_name: String in DirAccess.get_files_at(Whole.Reload.RITUAL):
		if file_name.ends_with(".json"):
			folder.write(file_name, FileAccess.get_file_as_bytes(Whole.Reload.RITUAL.path_join(file_name)))
	var asked_for: Dictionary = Whole.States.DATA.duplicate(true)
	asked_for["skills"]["ask"][0]["count"] = skills
	folder.write("succession.json", JSON.stringify(asked_for).to_utf8_buffer())


func test_case_97_the_pack_changes_on_disk() -> String:
	var folder := Files.Folder.new()
	_write_ritual(folder, 3)
	var p := Player.new(PackLoader.new().load_pack(folder.path)["pack"], 1, Lines.bare())
	p.at(1, {4: 2})
	p.roll(4, 1)
	p.asks_in(2, "create_trait", [], {"number": 1, "total": 3})
	p.say(p.next_answer())

	_write_ritual(folder, 5)
	p.eq("the pack on disk", PackLoader.new().load_pack(folder.path)["pack"]["succession"]["skills"]["ask"],
			[{"count": 5}])
	p.reload()
	p.asks_in(2, "create_trait", [], {"number": 2, "total": 3})
	p.to_the_end_of_the_prompt()
	p.ready(1)
	p.eq("Skills", p.held("skill"), ["skill_1", "skill_2", "skill_3"])
	return p.finish()


func test_case_98_the_name_on_the_start_screen() -> String:
	var p := Player.new(Lines.pack([[DIE]]), 1, CreationData.WIZARD, CreationData.STARTING_LINES)
	# What the start screen reads: new objects look at the file.
	var about := func() -> Dictionary:
		p.eq("saving", p.disk.files.save(p.data()), {"error": ""})
		return SavedGame.about(SaveFiles.new(p.disk.folder.path, SaveCheck.fits).look()["data"])
	p.eq("name before the death", about.call()["name"], "Ines Marlow")
	p.roll()
	p.eq("name in the succession", about.call(), {
		"kind": "game", "position": 0, "positions": 0, "name": "Pim", "count": 0, "limit": null,
	})
	p.to_the_end_of_the_prompt()
	p.eq("after it", [about.call()["name"], about.call()["count"]], ["Pim", 1])
	return p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
