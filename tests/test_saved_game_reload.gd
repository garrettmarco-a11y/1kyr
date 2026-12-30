extends RefCounted
## What the tests of saved_game.gd share: a game and a creation that can be reloaded.
## There are no tests in this file.
##
## To reload is what section 12 of hub/specs/save-and-resume.md says: save to a real
## file, drop every object, look at the folder with new ones, and go on with a new
## generator that had another seed. Both classes check that all is equal afterwards,
## that every number is an int, and that saving again gives the same bytes.

const Files := preload("res://tests/test_save_files.gd")
const State := preload("res://tests/test_game_state.gd")
const CreationData := preload("res://tests/test_creation_data.gd")
const GameScript := preload("res://scripts/sim/game.gd")
const RITUAL := "res://assets/packs/ritual"

const NEW_GAME_SCREEN := {"roll": {}, "visit_events": [], "last_events": []}


static func ritual() -> Dictionary:
	return PackLoader.new().load_pack(RITUAL)["pack"]


## One save folder of its own, and the program that uses it.
class Disk:
	extends RefCounted

	var folder := Files.Folder.new()
	var files := SaveFiles.new(folder.path)

	## A generator that is about to go on in a place of its own.
	static func other_generator() -> RandomNumberGenerator:
		var made := RandomNumberGenerator.new()
		made.seed = 987654321
		made.randi()
		return made

	## Saves the data and opens it with new objects. Returns what go_on() returns, with
	## "data", "generator" and "problem" added.
	func reload(data: Dictionary) -> Dictionary:
		var error: String = files.save(data)["error"]
		if error != "":
			return {"problem": "the save failed: " + error}
		files = SaveFiles.new(folder.path)
		var opened := files.continue_game(files.look()["sha256"])
		if opened["error"] != "":
			return {"problem": "the save did not open: %s" % opened["result"]}
		var generator := other_generator()
		var back := SavedGame.go_on(opened["data"], generator)
		back["data"] = opened["data"]
		back["generator"] = generator
		back["problem"] = "" if back["error"] == "" else "not gone on with: " + back["error"]
		return back

	## Saves again and says whether that gave the same bytes.
	func same_bytes(data: Dictionary) -> bool:
		var before := folder.files()
		return files.save(data)["error"] == "" and before.size() == 1 and folder.files() == before

	## The JSON in the saved game.
	func json() -> String:
		var bytes: PackedByteArray = folder.files()["game.sav"]
		return bytes.slice(bytes.find(0x0A) + 1).get_string_from_utf8()


## A game under test. It keeps the data for the screen as the play screen does.
class Filed extends "res://tests/test_game_state.gd".Saved:
	var screen := NEW_GAME_SCREEN.duplicate(true)
	var disk := Disk.new()

	func _init(with_pack: Dictionary, with_seed: int = 1, with_wizard: Dictionary = {},
			lines: Array = [], with_limits: Dictionary = {}) -> void:
		super(with_pack, with_seed, with_wizard, lines,
				with_limits.merged(SavedGame.new_limits()))

	## Goes on with a game of another test, given every limit.
	static func from(other: State.Saved) -> Filed:
		var made := Filed.new(other.pack, 1, other.wizard)
		made.limits = other.limits.merged(SavedGame.new_limits())
		made.rng = other.rng
		made.g = GameScript.from_data(other.pack, other.rng, other.wizard, made.limits,
				other.g.to_data())
		made.problems = other.problems
		made._keep(other.last)
		return made

	func _accept(what: String, result: Dictionary) -> Dictionary:
		var accepted := super(what, result)
		if result.get("error") == "":
			_keep(result)
		return accepted

	func _keep(result: Dictionary) -> void:
		if result.has("roll"):
			screen["roll"] = result["roll"]
			screen["visit_events"] = []
		screen["last_events"] = result.get("events", [])
		screen["visit_events"] = screen["visit_events"] + screen["last_events"]

	func data() -> Dictionary:
		return SavedGame.of_game(pack, g, rng, screen)

	func look() -> Dictionary:
		var all := super()
		all.merge({
			"pack": pack, "wizard": g.wizard(), "limits": g.limits(), "screen": screen,
			"saved": data(),
		})
		return all.duplicate(true)

	func reload() -> void:
		var before := look()
		g = null
		var back := disk.reload(before["saved"])
		eq("reloading", back["problem"], "")
		rng = back["generator"]
		pack = back["pack"]
		limits = back["limits"]
		screen = back["screen"]
		g = back["game"]
		wizard = g.wizard()
		eq("phase", back["phase"], "game")
		eq("there is no creation", back["creation"], null)
		var after := look()
		eq("what is not plain after a reload", not_plain(after), "")
		for part: String in before:
			eq("%s after a reload" % part, after[part], before[part])
		eq("limits handed back", limits, before["limits"])
		eq("the data in the file", back["data"], before["saved"])
		eq("saving again gives the same bytes", disk.same_bytes(data()), true)


## A creation under test.
class Making extends "res://tests/test_creation_data.gd".Session:
	var pack: Dictionary
	var limits: Dictionary
	var rng := RandomNumberGenerator.new()
	var screen := {"reread_entries": false}
	var disk := Disk.new()

	## Without a draft it is a new creation.
	func _init(with_pack: Dictionary, with_seed: int = 1, draft: Dictionary = {},
			with_limits: Dictionary = {}) -> void:
		pack = with_pack
		limits = with_limits.merged(SavedGame.new_limits())
		rng.seed = with_seed
		super(Creation.new(pack["creation"], limits) if draft.is_empty() \
				else Creation.from_draft(pack["creation"], limits, draft)["creation"])

	func say(value: Variant) -> Dictionary:
		var result := super(value)
		if result["error"] == "":
			screen["reread_entries"] = result["reread_entries"]
		return result

	func data() -> Dictionary:
		return SavedGame.of_creation(pack, limits, c, rng, screen)

	func look() -> Dictionary:
		var all := everything()
		all.merge({
			"pack": pack, "limits": limits, "screen": screen, "seed": rng.seed,
			"state": rng.state, "saved": data(),
		})
		return all.duplicate(true)

	func reload() -> void:
		var before := look()
		c = null
		var back := disk.reload(before["saved"])
		eq("reloading", back["problem"], "")
		rng = back["generator"]
		pack = back["pack"]
		limits = back["limits"]
		screen = back["screen"]
		c = back["creation"]
		eq("phase", back["phase"], "creation")
		eq("there is no game", back["game"], null)
		var after := look()
		eq("what is not plain after a reload", State.Saved.not_plain(after), "")
		for part: String in before:
			eq("%s after a reload" % part, after[part], before[part])
		eq("the data in the file", back["data"], before["saved"])
		eq("saving again gives the same bytes", disk.same_bytes(data()), true)

	## "Begin": the game with the same generator and in the same folder.
	func begin_game() -> Filed:
		var begun := begin()
		var p := Filed.new(pack, 1, begun["wizard"], begun["history"], limits)
		p.rng = rng
		p.g = GameScript.new(pack, rng, begun["wizard"], begun["history"], limits)
		p.disk = disk
		p.problems.append_array(problems)
		return p
