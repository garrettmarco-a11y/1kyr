extends RefCounted
## The games of cases 133 and 134 of hub/specs/play-screen.md, section 13.2, which between
## them ask every question of case 130. There are no tests in this file: the others named
## test_play_screen_succession_sizes... and test_play_screen_succession_keys... play these
## games in the main scene. The class Line is explained in test_play_screen_succession.gd.
##
## A game is a Dictionary:
##   save     the bytes of game.sav, to be opened with "Continue"
##   lead     what is answered before the first question that is looked at; ROLL is the roll
##   answers  the answer to each question that is looked at, in the form of Line.say()
##   asks     what label() says of each of those questions, in the same order
## What comes long before the questions is played with the rules, so that only the questions
## that are looked at cost time. Each of them is opened by an answer given in the scene.
##
## The names and texts of a game are of one of three styles:
##   USUAL  those of section 23.9
##   LONG   80 letters and 500 letters without a space, of ordinary width
##   WIDE   names of 80 times the letter W, and the texts of LONG
## In LONG and WIDE the first wizard has a name too.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Lines := Screen.Lines
const States := Screen.States
const Line := Screen.Line
const DIE := Screen.DIE
const MAKE_MAGICAL := {"kind": "create_character", "type": "magical"}
const LOSE_RESOURCE := {"kind": "lose_resource"}
const CHOICE := {"kind": "choice", "pick": 1, "options": [[Shared.CHECK], [LOSE_RESOURCE]]}
const SMALLEST := Vector2(1024, 600)
const SIZES: Array[Vector2] = [SMALLEST, Vector2(1280, 720)]
const ROLL := "roll"

const USUAL := "usual"
const LONG := "long"
const WIDE := "wide"

## The questions of a succession in which nothing is given up, but for its number.
const TEN: Array[String] = [
	"create_trait 1 in step 2", "create_trait 2 in step 2", "create_trait 3 in step 2",
	"write_entry 1 in step 3", "place_entry 1 in step 3",
	"write_entry 2 in step 3", "place_entry 2 in step 3",
	"keep_project 1 in step 4", "write_entry 1 in step 4", "place_entry 1 in step 4",
]
## The others of case 130.
const GIVING_UP: Array[String] = [
	"give_up_container 1 in step 4", "save_entry 1 in step 4", "drop_archived 1 in step 4",
	"give_up_container 1 in step 5", "save_entry 1 in step 5", "drop_archived 1 in step 5",
]
const UNCHECK := "uncheck_after_completion 1 in step 4"
const CHOOSE_TRAIT := "choose_trait 1 in step 5"

const _LETTERS := "abcdefghijklmnopqrstuvwxyz"
const _PROJECTS := ["Learn to Read the Grimoire", "Prove It Was Real", "Starve the Lodger"]
const _TEXTS := [
	"I copy one page of the grimoire until the ink moves; I do not sleep.",
	"I read the grimoire aloud to the jar; the page comes up blank.",
	"Wren and I ward an empty room; something knocks from inside.",
	"I ward the room again, from the inside this time.",
	"I leave out a saucer of silence and wait for the Lodger to feed.",
	"The jar opens by itself at three; I measure the quiet it lets out.",
]

## Each game is made once: how it is played before the scene opens it is always the same.
static var _made := {}


# --- The games ---


## Every game of a style, by name. Between them they ask every() at least once.
static func names_of_games() -> Array[String]:
	return ["ten questions", "giving up", "uncheck", "choose trait", "second succession"]


static func game(name: String, style: String) -> Dictionary:
	var key := "%s, %s" % [name, style]
	if not _made.has(key):
		match name:
			"ten questions":
				_made[key] = _section_11() if style == USUAL else _ten_questions(style)
			"giving up":
				_made[key] = _giving_up(style)
			"four of three":
				_made[key] = _four_of_three(style)
			"uncheck":
				_made[key] = _uncheck(style)
			"choose trait":
				_made[key] = _choose_trait(style)
			"second succession":
				_made[key] = _second_succession(style)
	return _made[key]


## What label() says of every question of case 130.
static func every() -> Array[String]:
	return in_succession(1, TEN + GIVING_UP + [UNCHECK, CHOOSE_TRAIT]) + in_succession(2, TEN)


static func in_succession(number: int, questions: Array) -> Array[String]:
	var made: Array[String] = []
	for question: String in questions:
		made.append("succession %d: %s" % [number, question])
	return made


## The open question of a succession, or "" if none is open.
static func label(p: Line) -> String:
	var asked := p.asked()
	if asked.get("step_kind", "") != "succession":
		return ""
	return in_succession(p.screen.game.line().size() - 1, ["%s %d in step %d" % [asked["kind"],
			asked["number"], asked["succession_step"]]])[0]


## Case 94: an unpaid cost. The names and texts are those of 23.9 themselves.
static func _section_11() -> Dictionary:
	var p := Screen.before_turn_7()
	var save := p.save_file()
	var problems := p.finish()
	assert(problems == "", problems)
	return {"save": save, "lead": [ROLL, Screen.TURN_7, "project_1"], "answers": Screen.ANSWERS,
			"asks": in_succession(1, TEN)}


## The same questions after the longest HowLine, that of a choice. Three Projects of three
## entries can only be active in a game whose containers hold four.
static func _ten_questions(style: String) -> Dictionary:
	var wizard := _wizard({"ra": 3, "pa": 2, "pb": 3, "pc": 3}, 0, style)
	wizard["resources"] = []
	var g := _rules([Shared.WRITE_EXPERIMENT, CHOICE], wizard, {"MAX_ENTRIES_PER_CONTAINER": 4})
	g.checked(wizard["skills"].map(func(skill: Dictionary) -> String: return skill["id"]))
	return _saved(g, [ROLL, _text(style), "pa"], [
		_skill(style, "mundane"), _skill(style, "magical"), _skill(style, "mundane"),
		_text(style), _place(style), _text(style), _place(style), "pb", _text(style), _place(style),
	], in_succession(1, TEN))


## Case 106 with a full Archive. In step 4 there are four containers in three slots, and in
## step 5 three in two, one of them the last Relationship.
static func _giving_up(style: String) -> Dictionary:
	var is_long := style != USUAL
	var g := _to_the_experiment(style, {"ra": 1, "pa": 3 if is_long else 2}, 1, 3,
			{"MAX_ENTRIES_PER_CONTAINER": 4} if is_long else {}, 3 if is_long else 1)
	return _saved(g, [_place(style)], ["relationship_1", "encounter_1", "experiment_2", "pa", "pa1",
			"experiment_3"], in_succession(1, GIVING_UP))


## Four containers of three entries to give up, by the letter of case 133: three
## Relationships, and the kept Project with its new Experiment.
static func _four_of_three(style: String) -> Dictionary:
	var g := _to_the_experiment(style, {"ra": 1, "pa": 2}, 0, 3,
			{"MAX_ENTRIES_PER_CONTAINER": 4}, 3, 3)
	return _saved(g, ["pa"], ["relationship_1"], in_succession(1, GIVING_UP.slice(0, 1)))


## Case 105.
static func _uncheck(style: String) -> Dictionary:
	var g := _to_the_experiment(style, {"ra": 1, "pa": 2}, 2, 5)
	return _saved(g, ["pa"], ["t2"], in_succession(1, [UNCHECK]))


## Case 109.
static func _choose_trait(style: String) -> Dictionary:
	var g := _to_the_experiment(style, {"ra": 1, "pa": 1}, 2, 5)
	return _saved(g, [_place(style)], ["t2"], in_succession(1, [CHOOSE_TRAIT]))


## Case 110: the second wizard makes an Heir, and dies at the next step.
static func _second_succession(style: String) -> Dictionary:
	var g := _rules([DIE, MAKE_MAGICAL, DIE], _wizard({"ra": 1, "pa": 2}, 1, style))
	g.roll()
	g.say_all([_skill(style, "mundane"), _skill(style, "magical"), _skill(style, "mundane"),
			_text(style), _rules_place(style), _text(style), _rules_place(style), "pa", _text(style),
			_rules_place(style)])
	var orla := {"name": _name(style, "Orla Finch"), "disposition": "neutral", "is_heir": true}
	return _saved(g, [orla], [_skill(style, "magical"), _skill(style, "mundane"), _skill(style, "magical"),
			_text(style), _place(style), _text(style), _place(style), "pa", _text(style), _place(style)],
			in_succession(2, TEN))


# --- Playing them ---


## The game in the main scene, at the given size, with nothing answered yet. With
## saving_fails another program has changed the file, and the next action finds that out.
static func opened(of: Dictionary, size: Vector2, saving_fails: bool = false) -> Line:
	var disk := Shared.Folder.new()
	disk.write("game.sav", of["save"])
	var p := Line.new(Shared.RITUAL, 99, "", disk)
	p.press("ContinueButton")
	p.screen.set_anchors_preset(Control.PRESET_TOP_LEFT)
	p.screen.size = size
	if saving_fails:
		disk.write("game.sav", PackedByteArray([1, 2, 3]))
	await settled(p)
	return p


static func settled(p: Line) -> void:
	await p.frame()
	await p.frame()


## What stands before the first question that is looked at.
static func lead(p: Line, of: Dictionary) -> void:
	for value: Variant in of["lead"]:
		if value is String and value == ROLL:
			p.press("RollButton")
		else:
			send_all(p, [value])


static func send_all(p: Line, values: Array) -> void:
	for value: Variant in values:
		fill_in(p, value)
		send(p, value)


## As Line.say(), but a long text is not typed letter by letter, and what the screen shows is
## not compared with the rules. First what is typed and chosen, then what sends it.
static func fill_in(p: Line, value: Variant) -> void:
	if value is Dictionary:
		p.node("NameBox").text = value["name"]
		for field: Array in [["type", "TypeChoice"], ["disposition", "DispositionChoice"]]:
			if value.has(field[0]):
				p.choose(field[1], value[field[0]].capitalize())
		if value.get("is_heir", false):
			p.press("HeirBox")
	elif p.node("WritingBox") != null:
		p.node("WritingBox").text = value


static func send(p: Line, value: Variant) -> void:
	var before: Dictionary = p.screen.game.to_data()
	if value is Dictionary or p.node("WritingBox") != null:
		p.press("SendButton")
	else:
		p.pick(value)
	p.eq("accepted: %s" % str(value).left(40), p.screen.game.to_data() == before, false)


# --- Making them ---


static func _rules(steps: Array, wizard: Dictionary, limits: Dictionary = {}, encounters: int = 2
		) -> Lines.Line:
	var pack := Lines.pack([steps], wizard)
	for i: int in range(2, encounters):
		pack["succession"]["encounters"].append({"text": "Create one more Encounter."})
	return Lines.Line.new(pack, {}, [], limits)


## A game in which the last Experiment of the first succession is written and waits for its
## place. Each new Relationship holds so many Encounters. The Archive is full.
static func _to_the_experiment(style: String, containers: Dictionary, traditions: int, slots: int,
		limits: Dictionary = {}, encounters_each: int = 1, relationships: int = 2) -> Lines.Line:
	var g := _rules([DIE], _wizard(containers, traditions, style),
			limits.merged({"MAX_ACTIVE_CONTAINERS": slots}), encounters_each * relationships)
	if traditions > 1:
		g.checked(["t2"])
	for n: int in range(1, 5):
		g.arrange(Shared.WRITE_EXPERIMENT, [_text(style, n), _rules_place(style)])
		g.arrange(Shared.LOSE_ANY, ["project_%d" % n, "experiment_%d" % n])
	g.roll()
	g.say_all([_skill(style, "mundane"), _skill(style, "magical"), _skill(style, "mundane")])
	for relationship: int in relationships:
		for i: int in encounters_each:
			g.say(_text(style, relationship))
			g.say(_rules_place(style) if i == 0 else "relationship_%d" % (relationship + 1))
	g.say_all(["pa", _text(style)])
	return g


static func _saved(g: Lines.Line, before: Array, answers: Array, asks: Array[String]) -> Dictionary:
	var disk := Shared.Folder.new()
	var error: String = SaveFiles.new(disk.path).save(g.data())["error"]
	var problems := g.finish()
	assert(error + problems == "", error + problems)
	return {"save": disk.files()["game.sav"], "lead": before, "answers": answers, "asks": asks}


static func _wizard(containers: Dictionary, traditions: int, style: String) -> Dictionary:
	var made := Lines.wizard(containers, traditions)
	var texts := 0
	for i: int in made["projects"].size():
		made["projects"][i]["name"] = _PROJECTS[i]
	for list: String in ["relationships", "projects"]:
		for container: Dictionary in made[list]:
			for entry: Dictionary in container["entries"]:
				entry["text"] = _text(style, texts)
				texts += 1
	if traditions > 1:
		made["traditions"][1]["name"] = "Tidal Arithmetic"
	if style == USUAL:
		return made
	made["name"] = _name(style)
	for list: String in ["characters", "skills", "resources", "traditions", "relationships", "projects"]:
		for item: Dictionary in made[list]:
			item["name"] = _name(style)
	return made


static func _name(style: String, usual: String = "") -> String:
	match style:
		LONG:
			return ("A" + _LETTERS.repeat(4)).left(Balance.TRAIT_NAME_MAX_LENGTH)
		WIDE:
			return "W".repeat(Balance.TRAIT_NAME_MAX_LENGTH)
	return usual


static func _text(style: String, number: int = 3) -> String:
	if style == USUAL:
		return _TEXTS[number % _TEXTS.size()]
	return _LETTERS.repeat(20).left(Balance.ENTRY_TEXT_MAX_LENGTH)


static func _skill(style: String, type: String) -> Dictionary:
	return {"name": _name(style, "Hear Paper Breathe"), "type": type}


static func _place(style: String) -> Dictionary:
	return {"name": _name(style, "The Bookshop")}


static func _rules_place(style: String) -> Dictionary:
	return {"option": "new"}.merged(_place(style))
