class_name CreationForm
extends VBoxContainer
## The form of one question of creation: the pack's guidance and the controls of
## hub/specs/play-screen.md, section 18.3, with the names given there. It is filled
## from the accepted answer, if the question has one.
##
## It checks nothing. answer() is what the form holds now, and what was not chosen is
## left out of it. A new question needs a new form.

## Enter in the name box, or Ctrl+Enter in the writing box.
signal send_pressed
## Another kind was chosen. controls() may be others now, and so may the words that
## depend on chosen_kind().
signal kind_changed

var _question: Dictionary
var _limits: Dictionary
## Everything that can take the focus, from top to bottom.
var _controls: Array[Control] = []
## The kind that the form shows now, or "".
var _kind := ""

var _name_box: LineEdit = null
var _writing_box: TextEdit = null
var _kinds: ButtonGroup = null
var _types: ButtonGroup = null
var _dispositions: ButtonGroup = null
var _stationary: CheckBox = null
var _writing_heading: Label = null
var _name_heading: Label = null
## What is only there for the kind of linked trait that is chosen.
var _kind_part: VBoxContainer = null


## question is the open one, as from Creation.current_question(), but not the review.
## limits are those the creation was made with.
func _init(question: Dictionary, limits: Dictionary) -> void:
	_question = question
	_limits = limits
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation", UiParts.GAP)
	if question["text"] != "":
		_add_named(UiParts.line(question["text"]), "Guidance")
	match question["kind"]:
		"name":
			_add_name_box()
		"concept":
			_add_writing_box("CONCEPT_MAX_LENGTH")
		"character":
			_add_name_box()
			_add_type()
			_add_disposition(self)
		"skill":
			_add_name_box()
			_add_type()
		"resource":
			_add_name_box()
			_add_type()
			_add_stationary(self)
		"tradition":
			_add_name_box()
			_add_named(UiParts.line(CreationWording.TRADITION_NOTE), "KindNote")
		"linked":
			_add_kinds(HFlowContainer.new())
			_add_named(UiParts.line(CreationWording.LINKED_NOTE), "KindNote")
		"entry":
			_add_entry()
	_fill(question["answer"])


## The controls in the order Tab goes through them.
func controls() -> Array[Control]:
	return _controls


## The kind chosen so far, or "" for none.
func chosen_kind() -> String:
	return "" if _kinds == null else UiParts.chosen(_kinds)


## The form in the shape Creation.answer() takes.
func answer() -> Dictionary:
	var given := {}
	var choices := {"kind": _kinds, "type": _types, "disposition": _dispositions}
	for field: String in choices:
		if choices[field] != null and UiParts.chosen(choices[field]) != "":
			given[field] = UiParts.chosen(choices[field])
	if _writing_box != null:
		given["text"] = _writing_box.text
	if _name_box != null:
		given[_name_field()] = _name_box.text
	if _stationary != null:
		given["stationary"] = _stationary.button_pressed
	return given


## What must be in view when a control of this form has the focus: the control, and
## for the writing box the count under it as well.
func part_to_show(control: Control) -> Control:
	return _writing_box.get_parent() if control == _writing_box else control


# --- Building ---


func _name_field() -> String:
	return "container_name" if _question["kind"] == "entry" else "name"


func _add_named(made: Control, node_name: String, holder: Container = self) -> void:
	made.name = node_name
	holder.add_child(made)


func _add_name_box(holder: Container = self) -> void:
	_name_box = _made_name_box()
	holder.add_child(UiParts.labelled(CreationWording.NAME, _name_box))


func _made_name_box() -> LineEdit:
	var box := UiParts.name_box()
	UiParts.send_from_name_box(box, send_pressed.emit)
	_controls.append(box)
	return box


func _add_writing_box(limit: String, hint: String = "") -> void:
	_writing_box = UiParts.writing_box()
	UiParts.send_from_writing_box(_writing_box, send_pressed.emit)
	_controls.append(_writing_box)
	var part := UiParts.column()
	part.add_child(_writing_box)
	part.add_child(UiParts.count_row(_writing_box, _limits[limit], hint))
	add_child(part)


func _add_type() -> void:
	if _question["fixed"].has("type"):
		var fixed := UiParts.line(CreationWording.TYPES[_question["fixed"]["type"]])
		fixed.name = "FixedType"
		add_child(UiParts.labelled(CreationWording.TYPE, fixed))
	else:
		_types = _add_choice(self, HFlowContainer.new(), "TypeChoice", CreationWording.TYPE,
				CreationWording.TYPES)


func _add_disposition(holder: Container) -> void:
	_dispositions = _add_choice(holder, HFlowContainer.new(), "DispositionChoice",
			CreationWording.DISPOSITION, CreationWording.DISPOSITIONS)


func _add_stationary(holder: Container) -> void:
	_stationary = UiParts.tick_box(CreationWording.STATIONARY)
	_stationary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	UiParts.link_arrows([_stationary])
	_controls.append(_stationary)
	_add_named(_stationary, "StationaryBox", holder)


func _add_kinds(buttons: Container) -> void:
	var choices := {}
	for kind: String in _question["kinds"]:
		choices[kind] = CreationWording.KINDS[kind]
	_kinds = _add_choice(self, buttons, "KindChoice", CreationWording.KIND, choices)
	for button: CheckBox in buttons.get_children():
		button.toggled.connect(_on_kind_toggled.unbind(1))


func _add_choice(holder: Container, buttons: Container, node_name: String, label: String,
		choices: Dictionary) -> ButtonGroup:
	buttons.name = node_name
	var group := UiParts.add_radio_buttons(buttons, choices)
	_controls.append_array(buttons.get_children())
	holder.add_child(UiParts.labelled(label, buttons))
	return group


func _add_entry() -> void:
	if _question["fixed"].has("kind"):
		var fixed := UiParts.line(CreationWording.KINDS[_question["fixed"]["kind"]])
		fixed.name = "FixedKind"
		add_child(UiParts.labelled(CreationWording.KIND, fixed))
	else:
		# Each on a line of its own, which wraps if it has to.
		var buttons := VBoxContainer.new()
		buttons.add_theme_constant_override("separation", 0)
		_add_kinds(buttons)
		for button: CheckBox in buttons.get_children():
			button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_writing_heading = UiParts.heading(CreationWording.writing_heading(_question))
	_add_named(_writing_heading, "WritingHeading")
	_add_writing_box("ENTRY_TEXT_MAX_LENGTH", CreationWording.ONE_SENTENCE)
	_name_heading = UiParts.heading(CreationWording.name_heading(_question))
	_add_named(_name_heading, "NameHeading")
	_name_box = _made_name_box()
	add_child(_name_box)


# --- Choosing a kind ---


## Also called for the button that is no longer chosen, so it may change nothing.
func _on_kind_toggled() -> void:
	var kind := chosen_kind()
	if kind == "" or kind == _kind:
		return
	_kind = kind
	if _question["kind"] == "linked":
		_show_linked_kind()
	else:
		_writing_heading.text = CreationWording.writing_heading(_question, kind)
		_name_heading.text = CreationWording.name_heading(_question, kind)
	kind_changed.emit()


## The name box stays, with what is typed in it. The rest belongs to one kind.
func _show_linked_kind() -> void:
	if _name_box == null:
		_add_name_box()
		_kind_part = UiParts.column()
		add_child(_kind_part)
	UiParts.clear(_kind_part)
	_controls.resize(_controls.find(_name_box) + 1)
	_dispositions = null
	_stationary = null
	match _kind:
		"character":
			_add_disposition(_kind_part)
			_add_named(UiParts.line(CreationWording.NOT_HEIR_NOTE), "HeirNote", _kind_part)
		"resource":
			_add_stationary(_kind_part)
	# An empty part would still leave a gap under the name.
	_kind_part.visible = _kind_part.get_child_count() > 0


# --- Filling ---


func _fill(accepted: Dictionary) -> void:
	if accepted.is_empty():
		return
	# The kind comes first, because it decides which controls there are.
	_choose(_kinds, accepted.get("kind"))
	_choose(_types, accepted.get("type"))
	_choose(_dispositions, accepted.get("disposition"))
	if _stationary != null:
		_stationary.button_pressed = accepted["stationary"]
	if _writing_box != null:
		_writing_box.text = accepted["text"]
		var last := _writing_box.get_line_count() - 1
		_writing_box.set_caret_line(last)
		_writing_box.set_caret_column(_writing_box.get_line(last).length())
	if _name_box != null:
		_name_box.text = accepted[_name_field()]
		_name_box.caret_column = _name_box.text.length()


func _choose(group: ButtonGroup, value: Variant) -> void:
	if group == null:
		return
	for button: BaseButton in group.get_buttons():
		if button.get_meta("answer") == value:
			button.button_pressed = true
