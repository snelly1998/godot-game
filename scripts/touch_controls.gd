extends CanvasLayer
## On-screen controls for Player 1, shown only on an actual touchscreen
## (phone/tablet). Hidden automatically for keyboard/gamepad play, so this
## is safe to leave in every scene.
##
## Each button just carries a metadata/action string (see touch_controls.tscn)
## naming the p1_ action it drives; press/release call Input.action_press()/
## action_release(), which is exactly what a key or pad button does, so the
## rest of the game (wrestler.gd) can't tell the difference.
##
## Fingers are tracked straight from the touch events rather than through
## Button signals: a Button only ever sees the first finger (the emulated
## mouse), which made holding a direction while pressing Strike impossible.
## Sliding a finger from one button to the next also switches the action.

var _buttons: Array[Button] = []
var _finger_on: Dictionary = {}  # touch index -> Button under that finger


func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	if not visible:
		return
	_collect(self, _buttons)
	for button in _buttons:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		_move_finger(event.index, _button_at(event.position) if event.pressed else null)
	elif event is InputEventScreenDrag:
		_move_finger(event.index, _button_at(event.position))


func _move_finger(index: int, button: Button) -> void:
	var old: Button = _finger_on.get(index)
	if old == button:
		return
	if button:
		_finger_on[index] = button
	else:
		_finger_on.erase(index)
	if old and not _finger_on.values().has(old):
		Input.action_release(_action(old))
		old.modulate.a = 0.5
	if button:
		Input.action_press(_action(button))
		button.modulate.a = 0.85


func _button_at(pos: Vector2) -> Button:
	for button in _buttons:
		if button.is_visible_in_tree() and button.get_global_rect().has_point(pos):
			return button
	return null


func _action(button: Button) -> String:
	return "p1_" + String(button.get_meta("action"))


func _exit_tree() -> void:
	# Don't leave an action stuck down when the match scene goes away.
	for button in _finger_on.values():
		Input.action_release(_action(button))
	_finger_on.clear()


func _collect(node: Node, found: Array[Button]) -> void:
	for child in node.get_children():
		if child is Button and child.has_meta("action"):
			found.append(child)
		_collect(child, found)
