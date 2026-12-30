extends RefCounted
## The start screen and its questions at the smallest and the launch size, with a long
## save path, a long name and many mistakes (hub/specs/play-screen.md, 17.1).

const Shared := preload("res://tests/test_play_screen.gd")
const Start := preload("res://tests/test_start_screen.gd")
const Files := preload("res://tests/test_save_files.gd")
const Layout := preload("res://tests/test_play_screen_layout.gd")
const LONG := 80

var _script_errors := Shared.Errors.new()
var _layout := Layout.new()


## A save folder with a path about as long as Windows allows, inside another one,
## which removes it.
class Deep extends "res://tests/test_save_files.gd".Folder:
	var _outer: String

	func _init() -> void:
		super()
		_outer = path
		path = path.path_join("W".repeat(50)).path_join("with spaces ".repeat(4) + "x")
		DirAccess.make_dir_recursive_absolute(path)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			_remove(_outer)


func _pack(with_mistakes: bool) -> String:
	var steps := [Shared.GAIN]
	if with_mistakes:
		for i in 40:
			steps.append({"kind": "W".repeat(LONG)})
	var folder := Shared.one_prompt([steps])
	# With creation data all the buttons are there.
	Shared.write_pack({
		"pack.json": {"name": "W".repeat(LONG), "wraps": true, "prompt_limit": null},
		"creation.json": JSON.parse_string(
				FileAccess.get_file_as_string(Shared.RITUAL + "/creation.json")),
	})
	return folder


## Everything on the start screen: in the window, in the column, one below the other.
func _measure(p: Shared.Play, when: String) -> void:
	for size: Vector2 in Layout.SIZES:
		p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.screen.size = size
		await p.frame()
		await p.frame()
		var place := "%s at %s" % [when, size]
		var window := Rect2(Vector2.ZERO, size)
		var column := p.node("StartScreen").get_global_rect()
		p.eq("width of the column " + place, column.size.x, 700.0)
		p.eq("it is in the middle " + place,
				absf(column.get_center().x - size.x / 2) <= 1.0, true)
		p.eq("it is in the window %s: %s" % [place, column], window.encloses(column), true)
		var parts := p.node("StartScreen").get_children()
		for question: String in ["StartQuestion", "AsideFailed"]:
			if p.node(question) != null:
				parts = p.node(question).get_children()
		var bottom := column.position.y
		for part: Control in parts:
			var rect := part.get_global_rect()
			p.eq("%s is in the column %s: %s" % [part.name, place, rect],
					column.encloses(rect) and rect.size.y > 0, true)
			p.eq("%s is below the one before %s" % [part.name, place],
					rect.position.y >= bottom, true)
			bottom = rect.end.y
			if part is Button:
				p.eq("%s is as wide as the column %s" % [part.name, place], rect.size.x, 700.0)
		_layout._measure_inside(p, p.node("StartScreen"), column, place)
		var list: ScrollContainer = p.node("PackErrors")
		if list != null:
			p.eq("the list takes what is left " + place, absf(bottom - (size.y - 10)) <= 1.0, true)
			p.eq("some lines of it are in view %s" % place, list.size.y >= 100, true)
			p.eq("it scrolls " + place,
					list.get_v_scroll_bar().max_value > list.get_v_scroll_bar().page, true)


## Saves a game whose wizard has a long name. Returns what went wrong.
func _save_long_game(disk: Shared.Folder) -> String:
	var wizard := Shared.ritual_wizard()
	var p := Shared.Play.new(_pack(false), 1, "ready_made", disk)
	var pack: Dictionary = PackLoader.new().load_pack(p.pack_folder)["pack"]
	wizard["name"] = "W".repeat(LONG)
	p.screen.show_game(Start.Game.new(pack, p.rng, wizard, [], SavedGame.new_limits()), pack)
	p.press("RollButton")
	p.eq("saved", p.screen.save_error, "")
	return p.finish()


func test_every_state_at_both_sizes() -> String:
	for save: String in ["none", "ready", "damaged"]:
		var disk := Deep.new()
		if save != "none":
			var problem := _save_long_game(disk)
			if problem != "":
				return problem
		if save == "damaged":
			disk.write("game.sav", Files.with_changed_letter(disk.files()["game.sav"]))
		for with_mistakes: bool in [false, true]:
			var p := Start.start(disk, _pack(with_mistakes))
			var when := "with the save %s, mistakes: %s" % [save, with_mistakes]
			p.eq("ContinueButton " + when, p.node("ContinueButton") != null, save == "ready")
			p.eq("NewWizardButton " + when, p.node("NewWizardButton") != null, not with_mistakes)
			p.eq("SavePath " + when, p.node("SavePath") != null, save == "damaged")
			p.eq("PackErrors " + when, p.node("PackErrors") != null, with_mistakes)
			await _measure(p, when)
			if save != "none" and not with_mistakes:
				p.press("ReadyMadeButton")
				p.eq("asked " + when, p.node("StartQuestion") != null, true)
				p.has("StartQuestion", "W".repeat(50))
				await _measure(p, "the question " + when)
			var problem := p.finish()
			if problem != "":
				return problem
	return ""


## ChangedLine above each state of the saved game, with and without mistakes in the pack.
func test_changed_line_at_both_sizes() -> String:
	for save: String in ["none", "ready", "damaged"]:
		for with_mistakes: bool in [false, true]:
			var disk := Deep.new()
			var problem := _save_long_game(disk)
			var good: PackedByteArray = disk.files()["game.sav"]
			if save == "ready":
				# Another good save is seen first.
				var other := Start.game_saved()
				disk.write("game.sav", other.files()["game.sav"])
			var p := Start.start(disk, _pack(with_mistakes))
			match save:
				"none":
					disk.remove("game.sav")
				"ready":
					disk.write("game.sav", good)
				"damaged":
					disk.write("game.sav", Files.with_changed_letter(good))
			p.press("ContinueButton")
			var when := "changed to %s, mistakes: %s" % [save, with_mistakes]
			p.eq("ChangedLine " + when, p.node("ChangedLine") != null, true)
			p.eq("ContinueButton " + when, p.node("ContinueButton") != null, save == "ready")
			p.eq("NewWizardButton " + when, p.node("NewWizardButton") != null, not with_mistakes)
			p.eq("SavePath " + when, p.node("SavePath") != null, save == "damaged")
			p.eq("PackErrors " + when, p.node("PackErrors") != null, with_mistakes)
			await _measure(p, when)
			problem += p.finish()
			if problem != "":
				return problem
	return ""


func test_aside_failed_at_both_sizes() -> String:
	var disk := Deep.new()
	var problem := _save_long_game(disk)
	var saves := Start.Refusing.new(disk.path, SaveCheck.fits)
	saves.refuses_renaming = true
	var p := Start.start(disk, _pack(false), saves)
	p.press("ReadyMadeButton")
	p.press("PutAsideButton")
	p.eq("shown", Start.shown(p), ["AsideFailed"])
	await _measure(p, "the old game not put aside")
	return problem + p.finish()


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	_layout._script_errors.finish()
	return _script_errors.finish()
