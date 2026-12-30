class_name LeaveQuestion
extends VBoxContainer
## The left column in place of the end, when "Start over" was pressed and the end of
## the game could not be saved. hub/specs/play-screen.md, section 19.4.

signal went_back
signal left

var _go_back := UiParts.button(StartWording.GO_BACK, went_back.emit)
var _leave := UiParts.button(StartWording.LEAVE, left.emit)


func _init() -> void:
	add_theme_constant_override("separation", UiParts.GAP)
	var text := UiParts.line(StartWording.LEAVE_TEXT)
	text.name = "QuestionText"
	_go_back.name = "GoBackButton"
	_leave.name = "LeaveButton"
	for part: Control in [text, _go_back, _leave]:
		add_child(part)
	UiParts.link_arrows(controls())


## The controls in the order Tab goes through them. "Go back" comes first, so that a
## stray key press does not throw the ending away.
func controls() -> Array[Control]:
	return [_go_back, _leave]
