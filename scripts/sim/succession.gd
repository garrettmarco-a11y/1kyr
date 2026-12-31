class_name Succession
extends RefCounted
## The five steps in which an Heir takes over: their order, what each asks for, and the
## price (hub/specs/succession.md, sections 5 and 6).
##
## This script only says what comes next. game.gd does it: it keeps the state of the
## succession, changes the traits and the containers, opens the requests and gives the
## events. All calls are static, and the only thing changed here is the state that is
## handed in.
##
## The state is `game.succession` in a save (section 9.1), and {} outside a succession:
##   stage              what is being done, one of the stages below
##   number             which Skill or Encounter, from 1; 1 in every other stage
##   traditions_held    by the previous wizard at the death
##   margin_at_death    Relationships less Experiments at the death
##   goes_on            whether the prompt entry goes on afterwards
##   project_completed  the new Experiment completed a Project. The game sets it
##
## At a death the game asks begun() for the state and makes the Heir the wizard, which is
## step 1. Then, each time nothing is being asked, it asks next() and does the task. next()
## moves the state on to that task, so it is asked once for each. Tasks:
##   STEP                with "step", which is carried out like a step of a prompt
##   LOSE_SKILLS, LOSE_RELATIONSHIPS, LOSE_SLOT
##   KEEP_PROJECT        asks nothing if there is no active Project
##   GIVE_UP             one container, because there are too many
##   END_LINE            the price is a slot, and the line cannot pay it
##   OVER                with "price": "tradition", "slot" or "none"
## The first is always LOSE_SKILLS, and the last END_LINE or OVER.
##
## asked_for is the field "succession" of a loaded pack (4.3).

const STEP := "step"
const LOSE_SKILLS := "lose_skills"
const LOSE_RELATIONSHIPS := "lose_relationships"
const KEEP_PROJECT := "keep_project"
const GIVE_UP := "give_up"
const LOSE_SLOT := "lose_slot"
const END_LINE := "end_line"
const OVER := "over"

## The step_kind of every request in a succession.
const STEP_KIND := "succession"

# The stages, in order. The Heir's own stage is over before anything is asked, so it is
# never in a save.
const _HEIR := "heir"
const _SKILLS := "skills"
const _ENCOUNTERS := "encounters"
const _KEEP_PROJECT := "keep_project"
const _EXPERIMENT := "experiment"
const _FIT_BEFORE_PRICE := "fit_before_price"
const _PRICE := "price"
const _FIT_AFTER_PRICE := "fit_after_price"

## Which of the five steps each stage belongs to.
const _STEP_NUMBERS := {
	_HEIR: 1, _SKILLS: 2, _ENCOUNTERS: 3, _KEEP_PROJECT: 4, _EXPERIMENT: 4,
	_FIT_BEFORE_PRICE: 4, _PRICE: 5, _FIT_AFTER_PRICE: 5,
}
## With this many Traditions at the death, the price is one of them and not a slot.
const _TRADITIONS_THAT_SPARE_A_SLOT := 2


## The state at a death.
static func begun(traditions_held: int, margin_at_death: int, goes_on: bool) -> Dictionary:
	return {
		"stage": _HEIR,
		"number": 1,
		"traditions_held": traditions_held,
		"margin_at_death": margin_at_death,
		"goes_on": goes_on,
		"project_completed": false,
	}


## Moves the state on and returns what is to be done now, as {"task": ...}. containers is
## only read.
static func next(state: Dictionary, asked_for: Dictionary, containers: Containers,
		min_line_slots: int) -> Dictionary:
	match state["stage"]:
		_HEIR:
			_enter(state, _SKILLS, 0)
			return {"task": LOSE_SKILLS}
		_SKILLS:
			if state["number"] < _total(state, asked_for):
				state["number"] += 1
				return _step(_skill_step(state["number"], asked_for))
			_enter(state, _ENCOUNTERS, 0)
			return {"task": LOSE_RELATIONSHIPS}
		_ENCOUNTERS:
			if state["number"] < _total(state, asked_for):
				state["number"] += 1
				return _step({"kind": "create_entry", "entry_kind": Containers.ENCOUNTER})
			_enter(state, _KEEP_PROJECT)
			return {"task": KEEP_PROJECT}
		_KEEP_PROJECT:
			_enter(state, _EXPERIMENT)
			return _step({"kind": "create_entry", "entry_kind": Containers.EXPERIMENT})
		_EXPERIMENT, _FIT_BEFORE_PRICE:
			_enter(state, _FIT_BEFORE_PRICE)
			if containers.too_many() > 0:
				return {"task": GIVE_UP}
			_enter(state, _PRICE)
			return _price(state, containers, min_line_slots)
		_PRICE:
			return _over("tradition")  # only its question leaves the state here
		_FIT_AFTER_PRICE:
			return {"task": GIVE_UP} if containers.too_many() > 0 else _over("slot")
	assert(false, "no such stage: " + state["stage"])
	return {}


## What every request of a succession holds besides its own fields (5.1).
static func request_fields(state: Dictionary, asked_for: Dictionary) -> Dictionary:
	return {
		"step_kind": STEP_KIND,
		"succession_step": _STEP_NUMBERS[state["stage"]],
		"number": state["number"],
		"total": _total(state, asked_for),
	}


## The first row of 5.6 that applies.
static func _price(state: Dictionary, containers: Containers, min_line_slots: int) -> Dictionary:
	if state["project_completed"]:
		return _over("none")
	if state["traditions_held"] >= _TRADITIONS_THAT_SPARE_A_SLOT:
		return _step({"kind": "lose_tradition"})
	if containers.record()["slots"] <= min_line_slots:
		return {"task": END_LINE}
	_enter(state, _FIT_AFTER_PRICE)
	return {"task": LOSE_SLOT}


## number is 0 for a stage that counts and has not begun to.
static func _enter(state: Dictionary, stage: String, number: int = 1) -> void:
	state["stage"] = stage
	state["number"] = number


static func _step(step: Dictionary) -> Dictionary:
	return {"task": STEP, "step": step}


static func _over(price: String) -> Dictionary:
	return {"task": OVER, "price": price}


## How many Skills or Encounters are asked for; 1 in every other stage.
static func _total(state: Dictionary, asked_for: Dictionary) -> int:
	match state["stage"]:
		_SKILLS:
			var skills := 0
			for group: Dictionary in asked_for["skills"]["ask"]:
				skills += group["count"]
			return skills
		_ENCOUNTERS:
			return asked_for["encounters"].size()
	return 1


## The step that gains the Skill with this number, with the type if its group fixes one.
static func _skill_step(number: int, asked_for: Dictionary) -> Dictionary:
	var step := {"kind": "gain_skill"}
	for group: Dictionary in asked_for["skills"]["ask"]:
		number -= group["count"]
		if number <= 0:
			if group.has("type"):
				step["type"] = group["type"]
			break
	return step
