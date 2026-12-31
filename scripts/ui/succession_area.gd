class_name SuccessionArea
extends PanelContainer
## Who died, how, who the player is now and which step of the succession this is: four
## texts in a border, for the top of the left column. hub/specs/play-screen.md, 23.3. It
## decides nothing, and the words are those of SuccessionWording.standing_lines().
##
## It is as tall as its text and never scrolls, and nothing in it takes the focus. In a
## column give it no share of the height, and the areas below it get what is left.
##
## What the screen of play must do, each time it shows an open request with the step_kind
## "succession": after an accepted answer, and after "Continue".
##   1. show_succession(line, request), with the line of wizards and that request
##   2. see that this area is visible
##   3. show the question, as the top of request_area.gd says. Its scrolling comes last,
##      because the height of this area decides how much RequestArea has
## After a refused answer nothing has changed, and nothing need be called. For any other
## request, for none and at the end, hide the area or take it away. It keeps nothing of
## what it is given.

## By the names of the texts, from the top: SuccessionWording.standing_lines() has them in
## the same order.
const _NAMES: Array[String] = ["WhoLine", "HowLine", "NowLine", "StepLine"]

var _lines: Array[Label] = []


func _init() -> void:
	# The border of the step marked "Now".
	var box := StyleBoxFlat.new()
	box.draw_center = false
	box.border_color = PromptArea.BORDER_COLOR
	box.set_border_width_all(PromptArea.BORDER)
	box.set_content_margin_all(PromptArea.BORDER * 2)
	add_theme_stylebox_override("panel", box)
	focus_mode = Control.FOCUS_NONE

	var column := UiParts.column()
	column.add_theme_constant_override("separation", 0)
	add_child(column)
	for node_name: String in _NAMES:
		var made := UiParts.heading("") if _lines.is_empty() else UiParts.line("")
		made.name = node_name
		made.focus_mode = Control.FOCUS_NONE
		column.add_child(made)
		_lines.append(made)


## line is the line of wizards, whose last but one has died, and request the open request
## of the succession. Everything shown before is replaced.
func show_succession(line: Array, request: Dictionary) -> void:
	var texts := SuccessionWording.standing_lines(line, request)
	for i: int in _lines.size():
		_lines[i].text = texts[i]
