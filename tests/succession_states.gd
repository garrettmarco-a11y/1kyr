extends RefCounted
## Games in which wizards have been succeeded, written by hand in the form of
## hub/specs/succession.md, 9.1, because the rules cannot play a succession yet. There
## are no tests in this file; test_line_on_the_sheet.gd and the others named
## test_line_... use it.
##
## A ByHand starts from a game that the rules made or played. Each of its methods then
## writes what one part of a succession does to the state. It decides nothing: the test
## says what is lost and what is kept. The words "S", "usual answers" and "Spread" are
## those of section 13 of the same spec.

const Shared := preload("res://tests/test_play_screen.gd")
const Reload := preload("res://tests/test_saved_game_reload.gd")
const Game := preload("res://scripts/sim/game.gd")

## The Ritual succession data (4.2).
const DATA := {
	"text": "Your new wizard will have access to the same Resources and Characters as well as the Archive.",
	"skills": {
		"text": "These can represent mundane abilities or magical spells and abilities.",
		"ask": [{"count": 3}],
	},
	"encounters": [
		{"text": "Create an Encounter involving your previous wizard."},
		{"text": "Create an Encounter with either a Resource or another Character."},
	],
	"experiment": {"text": "Create a new Experiment."},
}
const DIE := {"kind": "die"}
const NEW_CHARACTER := {"kind": "create_character", "type": "magical"}


## The pack S: one prompt with these steps and two entries without any. Without
## has_data it is "S without data".
static func pack(steps: Array, wizard: Dictionary = {}, has_data: bool = true) -> Dictionary:
	var made := Reload.ritual()
	made["prompts"] = [{"number": 1, "entries": [steps, [], []].map(
			func(list: Array) -> Dictionary: return {"text": "A bell rings.", "steps": list})}]
	made["prompt_limit"] = null
	if not wizard.is_empty():
		made["wizard"] = whole(wizard)
	made["succession"] = DATA.duplicate(true) if has_data else null
	return made


## A wizard as the pack loader gives it, with every field.
static func whole(wizard: Dictionary) -> Dictionary:
	var made := wizard.duplicate(true)
	for item: Dictionary in made["characters"]:
		item.merge({"description": "", "is_heir": false})
	for item: Dictionary in made["resources"]:
		item.merge({"stationary": false})
	return made


## The ready-made wizard without anything that can pay a cost.
static func bare(wren_is_heir: bool) -> Dictionary:
	var wizard := Shared.ritual_wizard()
	for list: String in ["skills", "resources", "traditions"]:
		wizard[list] = []
	wizard["characters"][2]["is_heir"] = wren_is_heir
	return wizard


## A scene that shows a new game with this pack, before its first roll.
static func opened(with_pack: Dictionary, wizard: Dictionary = {}, lines: Array = []) -> Shared.Play:
	var p := Shared.Play.new()
	p.screen.show_game(Game.new(with_pack, p.rng, wizard, lines, SavedGame.new_limits()), with_pack)
	return p


class ByHand:
	extends RefCounted

	## The whole save, as SavedGame.of_game() gives it.
	var save: Dictionary
	var state: Dictionary  # its "game"

	func _init(from: Reload.Filed) -> void:
		save = from.data()
		state = save["game"]

	## A game on a pack of one prompt, whose first entry has just been rolled.
	static func at_prompt_1(with_pack: Dictionary, limits: Dictionary = {}, wizard: Dictionary = {},
			lines: Array = []) -> ByHand:
		var made := ByHand.new(Reload.Filed.new(with_pack, 1, wizard, lines, limits))
		made.roll()
		return made

	func roll() -> void:
		var used: Array = state["movement"]["used"]
		used[0] += 1
		state["visit"]["entry"] = used[0]
		save["screen"]["roll"] = {
			"error": "", "forward_die": 1, "back_die": 1, "move": 0, "from": 1, "prompt": 1,
			"entry": used[0], "passed": [], "stopped_at_first": false, "went_past_last": false,
			"no_entries_left": false,
		}

	# What happens in a succession.

	func die(cause: Dictionary = {}) -> void:
		state["line"][-1]["death"] = {
			"reason": "prompt_death" if cause.is_empty() else "unpaid_cost", "cause": cause,
			"prompt": state["movement"]["marker"], "entry": state["visit"]["entry"],
			"turn": state["count"] + 1,
		}

	## Step 1, and what step 2 takes away.
	func take_over(id: String) -> void:
		var heir := find(traits(), id)
		heir["is_heir"] = false
		heir["became_wizard"] = true
		state["line"].append({"name": heir["name"], "character_id": id, "death": {}})
		for item: Dictionary in traits():
			if item["kind"] == "skill":
				item["lost"] = true

	func gain_skill(name: String, type: String = "mundane") -> void:
		_add_trait({"id": _new_id("skill"), "name": name, "kind": "skill", "type": type,
				"checked": false, "lost": false})

	func create_character(name: String, is_heir: bool) -> String:
		var id := _new_id("character")
		_add_trait({"id": id, "name": name, "kind": "character", "type": "magical",
				"disposition": "neutral", "alive": true, "death_cause": "", "is_heir": is_heir,
				"became_wizard": false})
		return id

	## Every active container of this kind but the one kept, with its entries.
	func lose(kind: String, kept: String = "") -> void:
		for container: Dictionary in active(kind):
			if container["id"] != kept:
				give_up(container["id"])

	## saved goes to the Archive, if it is not "".
	func give_up(id: String, saved: String = "") -> void:
		var container := find(state["containers"]["containers"], id)
		for entry_id: String in container["entries"]:
			var is_saved := entry_id == saved
			find(state["containers"]["entries"], entry_id)["state"] = "archived" if is_saved else "lost"
			if is_saved:
				state["containers"]["archive"].append(entry_id)
		container["entries"] = []
		container["state"] = "lost"

	## Writes a sentence and places it in this container, or in a new one with this name.
	func write(text: String, place: String, new_name: String = "", kind: String = "encounter") -> void:
		var containers: Dictionary = state["containers"]
		var container_kind := "relationship" if kind == "encounter" else "project"
		var id := _next_id(kind, containers["entries"])
		if new_name != "":
			place = _next_id(container_kind, containers["containers"])
			containers["containers"].append({"id": place, "name": new_name, "kind": container_kind,
					"entries": [], "state": "active"})
		find(containers["containers"], place)["entries"].append(id)
		containers["entries"].append({"id": id, "text": text, "kind": kind, "state": "active",
				"container_id": place})
		state["history"].append({"turn": state["count"] + 1, "prompt": state["movement"]["marker"],
				"entry": state["visit"]["entry"], "id": id, "kind": kind, "text": text,
				"wizard": state["line"].size()})

	func lose_slot() -> void:
		state["containers"]["slots"] -= 1

	## A whole succession after "you die", up to the price, with the usual answers or as
	## Spread. who names the texts, so that no two wizards write the same.
	func succeed(id: String, who: String, spread: bool = false) -> void:
		take_over(id)
		for i: int in 3:
			gain_skill("%s's Skill %d" % [who, i + 1])
		lose("relationship")
		write("%s writes first." % who, "", "%s's Relationship" % who)
		if spread:
			write("%s writes second." % who, "", "%s's other Relationship" % who)
		else:
			write("%s writes second." % who, active("relationship")[0]["id"])
		lose("project", active("project")[0]["id"])
		write("%s writes third." % who, "", "%s's Project" % who, "experiment")

	# How the game stands afterwards.

	func ready(count: int) -> void:
		_close("ready_to_roll", count)

	func end(reason: String, cause: Dictionary = {}) -> void:
		_close("game_over", state["count"])
		state["traits"]["over"] = true
		var part_way := reason in ["unpaid_cost", "prompt_death", "no_slot_to_lose"]
		state["ending"] = {
			"reason": reason, "cause": cause, "count": state["count"],
			"prompt": state["movement"]["marker"] if part_way else 0,
			"entry": state["visit"]["entry"] if part_way else 0,
		}

	func _close(to_state: String, count: int) -> void:
		state.merge({"state": to_state, "count": count, "request": {}, "lists": [], "ending": {}}, true)
		state["traits"]["over"] = false

	# Using it.

	## "" if the program would open it as a saved game.
	func problem() -> String:
		return "" if SaveCheck.fits(save) else "the state written by hand is not a save that fits"

	func game(rng: RandomNumberGenerator) -> Game:
		return Game.from_data(save["pack"], rng, save["wizard"], save["limits"], state)

	## A scene that shows it, given with show_game().
	func shown() -> Shared.Play:
		var p := Shared.Play.new()
		p.eq("fits", problem(), "")
		p.screen.show_game(game(p.rng), save["pack"], save["screen"])
		return p

	## A folder with it as the saved game.
	func filed() -> Shared.Folder:
		var disk := Shared.Folder.new()
		SaveFiles.new(disk.path).save(save)
		return disk

	## Only the record sheet, not in the tree. For a state that is in a succession.
	func sheet() -> RecordSheet:
		var made := RecordSheet.new()
		made.show_record(game(RandomNumberGenerator.new()).record(), save["wizard"], save["limits"],
				state["state"] == "game_over", state["line"], save["pack"]["succession"] != null)
		return made

	# Looking.

	func traits() -> Array:
		return state["traits"]["list"]

	func active(kind: String) -> Array:
		return state["containers"]["containers"].filter(func(container: Dictionary) -> bool:
			return container["kind"] == kind and container["state"] == "active")

	static func find(items: Array, id: String) -> Dictionary:
		for item: Dictionary in items:
			if item["id"] == id:
				return item
		return {}

	## An id that no trait has. A created wizard's own already have numbers.
	func _new_id(kind: String) -> String:
		var last: Dictionary = state["traits"]["last_numbers"]
		last[kind] += 1
		while not find(traits(), "%s_%d" % [kind, last[kind]]).is_empty():
			last[kind] += 1
		return "%s_%d" % [kind, last[kind]]

	func _next_id(kind: String, items: Array) -> String:
		var number := 1
		while not find(items, "%s_%d" % [kind, number]).is_empty():
			number += 1
		return "%s_%d" % [kind, number]

	## After the last of its kind, as the rules list them.
	func _add_trait(item: Dictionary) -> void:
		var kinds := ["skill", "resource", "tradition", "character"]
		var at := 0
		for other: Dictionary in traits():
			if kinds.find(other["kind"]) <= kinds.find(item["kind"]):
				at += 1
		traits().insert(at, item)


# --- Section 11 ---


## The game of section 11 after its succession: turns 1 to 7 are played with the rules
## up to the death, and the ten answers of 11.2 are written by hand. The pack gets its
## succession data only after the death, so that no Heir can take over in the rules.
static func section_11() -> ByHand:
	var ritual := Reload.ritual()
	ritual["succession"] = null
	var wizard: Dictionary = ritual["wizard"].duplicate(true)
	wizard["skills"] = []
	wizard["resources"] = wizard["resources"].slice(3)
	var p := Reload.Filed.new(ritual, 72, wizard)
	p.roll(5, 1)
	p.say_all([{"name": "Orla Finch", "type": "magical", "disposition": "neutral"}, 2, "grimoire",
			"Orla sells me a jar of quiet at the night market.",
			{"option": "new", "name": "The Night Market"}, {"name": "A Jar of Quiet", "type": "magical"}])
	p.roll(1, 3)
	p.say_all(["Dana asks what I did this week; I tell her the plot of a film.", "family",
			{"name": "Listen Through Walls", "type": "magical"}])
	p.roll(2, 2)
	p.say_all(["relationship_1", "encounter_1", "experiment",
			"I ward the room again, from the inside this time.", "prove_it_was_real"])
	p.roll(2, 1)
	p.say_all([1, "I read the grimoire aloud to the jar; the page comes up blank.",
			"learn_to_read_the_grimoire", 1, "resource_1"])
	p.roll(3, 3)
	p.say_all([{"name": "The Lodger", "type": "magical", "disposition": "hostile"},
			"I leave out a saucer of silence and wait for the Lodger to feed.",
			{"option": "new", "name": "Starve the Lodger"}, "skill_1"])
	p.roll(3, 3)
	p.say_all(["patient_book_magic", "dana", "encounter",
			"At the funeral Marcus asks how she fell; I say I was at work.", "the_office"])
	p.roll(2, 1)
	p.say_all(["The jar opens by itself at three; I measure the quiet it lets out.", "project_1"])
	p.ended("unpaid_cost")
	assert(p.problems.is_empty(), p.finish())

	var made := ByHand.new(p)
	made.save["pack"]["succession"] = DATA.duplicate(true)
	made.take_over("wren")
	made.gain_skill("Mend a Spine")
	made.gain_skill("Hear Paper Breathe", "magical")
	made.gain_skill("Lie About the Till")
	made.lose("relationship")
	made.write("I open the shop with my teacher's keys; nobody asks whose they were.", "", "The Bookshop")
	made.write("Marcus comes for a forwarding address; I sell him an atlas.", "", "People Who Ask")
	made.lose("project", "prove_it_was_real")
	made.write("I knock first this time; the empty room is polite about it.", "",
			"Answer the Knocking", "experiment")
	made.lose_slot()
	made.ready(7)
	return made


# --- Many wizards ---


## The game of case 61 of succession.md: four deaths in four prompts, each with a new
## Heir, until the line has two slots and must lose one. Before its last succession is
## over if still_playing, so that the fifth wizard is the one now. names are those of
## the first five wizards; the first may be "".
static func five_wizards(names: Array, still_playing: bool) -> ByHand:
	var wizard := whole(Shared.ritual_wizard())
	wizard["traditions"] = []
	wizard["name"] = names[0]
	wizard["characters"][2]["name"] = names[1]
	var with_pack := pack([DIE], wizard)
	var entries: Array = with_pack["prompts"][0]["entries"]
	entries.append(entries[1].duplicate(true))
	for entry: Dictionary in entries.slice(1):
		entry["steps"] = [NEW_CHARACTER.duplicate(), DIE.duplicate()]
	var made := ByHand.at_prompt_1(with_pack)
	var heir := "wren"
	for i: int in 4:
		if i > 0:
			made.ready(i)
			made.roll()
			heir = made.create_character(names[i + 1], true)
		made.die()
		made.succeed(heir, "Wizard %d" % (i + 2))
		if i < 3:
			made.lose_slot()
			_fit(made)
	_fit(made)
	if still_playing:
		made.ready(4)
	else:
		made.end("no_slot_to_lose")
	return made


## Gives up Projects until all containers have a slot.
static func _fit(made: ByHand) -> void:
	while made.active("project").size() + made.active("relationship").size() \
			> made.state["containers"]["slots"]:
		made.give_up(made.active("project")[0]["id"])
