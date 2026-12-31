extends RefCounted
## "Continue" at the questions that every succession asks, after both deaths: case 130 of
## hub/specs/play-screen.md, section 13.2. Everything is done with the controls.
##
## The other files named test_play_screen_succession_continue_... and ..._save use the
## class Story and the static functions here. The class Line and the words of the cases are
## explained in test_play_screen_succession.gd.

const Screen := preload("res://tests/test_play_screen_succession.gd")
const Shared := Screen.Shared
const Lines := Screen.Lines
const Line := Screen.Line
const DIE := Screen.DIE
const TEXT := Screen.TEXT
const PLACE := {"name": Screen.NEW}
const GAIN_RESOURCE := {"kind": "gain_resource"}
const COIN := {"name": "A Coin", "type": "mundane"}
const SKILLS := [
	{"name": "Mend a Spine", "type": "mundane"}, {"name": "Hear Paper Breathe", "type": "magical"},
	{"name": "Lie About the Till", "type": "mundane"},
]
## The usual answers of a succession up to keep_project, and those of "Spread".
const TOGETHER := SKILLS + [TEXT, PLACE, TEXT, "relationship_1"]
const SPREAD := SKILLS + [TEXT, PLACE, TEXT, PLACE]
## The questions of every succession in which there is a Project to keep: the kind,
## succession_step and number.
const EVERY := [
	["create_trait", 2, 1], ["create_trait", 2, 2], ["create_trait", 2, 3],
	["write_entry", 3, 1], ["place_entry", 3, 1], ["write_entry", 3, 2], ["place_entry", 3, 2],
	["keep_project", 4, 1], ["write_entry", 4, 1], ["place_entry", 4, 1],
]

var _script_errors := Shared.Errors.new()


## A game and all the answers from one question to the end of the prompt entry. It is played
## once in a scene that is never closed, and what that scene shows and holds is kept:
## shown[i] before answer i, shown[answers.size()] when all are given, and after_the_roll.
class Story extends RefCounted:
	var start: Callable  # makes a new Line, at the question of the first answer
	var answers: Array
	var questions := []  # the kind, succession_step (0 outside a succession) and number
	var shown: Array[Dictionary] = []
	var after_the_roll: Dictionary
	var problem: String

	func _init(with_start: Callable, with_answers: Array) -> void:
		start = with_start
		answers = with_answers
		var p: Line = start.call()
		for value: Variant in answers:
			var asked := p.asked()
			questions.append([asked.get("kind"), asked.get("succession_step", 0), asked.get("number", 1)])
			shown.append(reading(p))
			p.say(value)
		shown.append(reading(p))
		p.eq("the prompt entry is over", p.screen.game.state(), "ready_to_roll")
		p.roll()
		after_the_roll = reading(p)
		problem = p.finish()

	## Plays to this answer, types or chooses something, closes the scene, presses
	## "Continue", and plays on to the roll after the prompt entry. All must be as in the
	## scene that was never closed. who is the wizard now playing. look_at is called after
	## "Continue".
	func closed_at(index: int, who: String, look_at: Callable = Callable()) -> String:
		var p: Line = start.call()
		p.say_all(answers.slice(0, index))
		compare(p, shown[index], "before")
		_fill_in(p)
		compare(p, _of_the_rules(shown[index]), "with the form filled in")
		p = closed(p, "%s. Prompts answered: %d." % [who, p.screen.game.count()])
		compare(p, shown[index], "after Continue")
		if look_at.is_valid():
			look_at.call(p)
		play_on(p, index)
		var asked: Variant = questions[index] if index < questions.size() else "the end of the entry"
		var found := p.finish()
		return "" if found == "" else "\n    closed at %d, %s: %s" % [index, asked, found]

	## Gives the answers from this one on, and rolls.
	func play_on(p: Line, index: int) -> void:
		for i: int in range(index, answers.size()):
			p.say(answers[i])
			compare(p, shown[i + 1], "after answer %d" % i)
		p.roll()
		compare(p, after_the_roll, "after the next roll")

	## Something in every box and choice of the question. A question that has none gets the
	## focus on its last option, and between two prompts the list of those who may have died
	## of age is opened.
	func _fill_in(p: Line) -> void:
		var before := reading(p)
		if p.asked().is_empty():
			if p.node("AgeButton") == null:
				return
			p.press("AgeButton")
		elif p.node("SendButton") == null:
			p.options()[-1].grab_focus()
			p.eq("the focus has moved", p.focus() == p.options()[0], p.options().size() == 1)
			return
		for box: String in ["NameBox", "WritingBox"]:
			if p.node(box) != null:
				p.type(box, "Half a thou")
		for choice: Array in [["TypeChoice", "Magical"], ["DispositionChoice", "Hostile"]]:
			if p.node(choice[0]) != null:
				p.choose(choice[0], choice[1])
		for box: String in ["StationaryBox", "HeirBox"]:
			if p.node(box) != null:
				p.press(box)
				p.eq(box + " is ticked", p.node(box).button_pressed, true)
		var after := reading(p)
		p.eq("something is filled in", [after["form"] != before["form"] or p.asked().is_empty(),
				after["the whole screen"] != before["the whole screen"]], [true, true])

	# Reading and comparing.

	## What the screen shows, and what the rules, the generator and the file hold.
	static func reading(p: Line) -> Dictionary:
		var form := [p.text("NameBox"), p.text("WritingBox"), p.text("CharacterCount"), p.text("FixedType")]
		for choice: String in ["TypeChoice", "DispositionChoice"]:
			form.append([] if p.node(choice) == null else p.node(choice).get_children().map(
					func(button: Button) -> Array: return [button.text, button.button_pressed]))
		return {
			"SuccessionArea": p.standing(),
			"HappenedLines": p.happened(),
			"SuccessionText": [p.text("SuccessionText")],
			"marks": p.statuses(),
			"question": [p.text("QuestionHeading"), p.lines("QuestionNotes"), p.option_texts(), p.shown_answers()],
			"form": form,
			"ErrorLine": [p.text("ErrorLine")],
			"TopBar": p.lines("TopBar"),
			"RecordSheet": p.lines("RecordSheet"),
			"SaveLine": [p.text("SaveLine")],
			"the whole screen": p.visible(),
			"the state of the rules": p.screen.game.to_data(),
			"generator": [p.rng.seed, p.rng.state],
			"file": p.save_file(),
		}

	static func _of_the_rules(read: Dictionary) -> Dictionary:
		var kept := {}
		for part: String in ["the state of the rules", "generator", "file", "RecordSheet"]:
			kept[part] = read[part]
		return kept

	## Compares every part that want has.
	static func compare(p: Line, want: Dictionary, when: String) -> void:
		var got := reading(p)
		for part: String in want:
			if part == "file":
				p.eq("the file is the same, " + when, got[part] == want[part], true)
			else:
				p.eq("%s, %s" % [part, when], got[part], want[part])

	## The scene is closed, a new one with a generator of seed 99 is made on the same folder,
	## and "Continue" is pressed. Line.go_on() looks at the focus.
	static func closed(p: Line, continue_line: String) -> Line:
		var generator := p.rng
		p = p.closed()
		p.eq("another generator", [p.rng == generator, p.rng.seed], [false, 99])
		p.eq("ContinueLine", p.text("ContinueLine"), continue_line)
		p.go_on()
		return p


# --- Helpers ---


## "Continue" at each of these answers.
static func closed_at_each(story: Story, indexes: Array, who: String) -> String:
	var problems := story.problem
	for index: int in indexes:
		problems += story.closed_at(index, who)
	return problems


static func differs(what: String, got: Variant, want: Variant) -> String:
	return "" if got == want else "\n    %s: expected %s, got %s" % [what, want, got]


# --- The two deaths ---


## Cases 95 and 96: an unpaid cost, and a step after it that is not carried out. Bare has
## one Project.
static func unpaid_cost() -> Story:
	return Story.new(func() -> Line:
		var p := Screen.rolled([Shared.WRITE_EXPERIMENT, Shared.CHECK, GAIN_RESOURCE], Lines.bare())
		p.say_all([TEXT, "prove_it_was_real"])
		return p,
	TOGETHER + ["prove_it_was_real", TEXT, PLACE])


## Case 98: "you die", and a step for the new wizard. There are three Projects to choose
## from.
static func you_die() -> Story:
	return Story.new(func() -> Line:
		return Screen.rolled([DIE, GAIN_RESOURCE], Lines.wizard({"ra": 1, "pa": 2, "pb": 1, "pc": 0})),
	TOGETHER + ["pc", TEXT, PLACE, COIN])


func test_case_130_every_question_after_an_unpaid_cost() -> String:
	var story := unpaid_cost()
	return differs("questions", story.questions, EVERY) \
			+ differs("death", story.shown[0]["the state of the rules"]["line"][0]["death"]["reason"],
					"unpaid_cost") \
			+ differs("marks", story.shown[0]["marks"],
					["Done", "Not paid: the wizard died", "Not carried out"]) \
			+ differs("SuccessionText", story.shown[0]["SuccessionText"], [Screen.OPENING]) \
			+ closed_at_each(story, range(EVERY.size()), "Wren")


func test_case_130_every_question_after_you_die() -> String:
	var story := you_die()
	return differs("questions", story.questions, EVERY + [["create_trait", 0, 1]]) \
			+ differs("death", story.shown[0]["the state of the rules"]["line"][0]["death"]["reason"],
					"prompt_death") \
			+ differs("marks", story.shown[0]["marks"], ["Now", "Waiting"]) \
			+ differs("SuccessionText", story.shown[0]["SuccessionText"], [Screen.OPENING]) \
			+ closed_at_each(story, range(EVERY.size()), "Wren")


## This must stay the last test in the file.
func test_no_test_above_stopped_at_a_script_error() -> String:
	return _script_errors.finish()
