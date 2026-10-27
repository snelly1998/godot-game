extends CanvasLayer
## On-screen controls for Player 1, shown only on an actual touchscreen
## (phone/tablet). Hidden automatically for keyboard/gamepad play, so this
## is safe to leave in every scene.
##
## Each button just carries a metadata/action string (see touch_controls.tscn)
## naming the p1_ action it drives; press/release call Input.action_press()/
## action_release(), which is exactly what a key or pad button does, so the
## rest of the game (wrestler.gd) can't tell the difference.

func _ready() -> void:
	visible = DisplayServer.is_touchscreen_available()
	if not visible:
		return
	for button in _action_buttons():
		var action: String = "p1_" + String(button.get_meta("action"))
		button.button_down.connect(func():
			Input.action_press(action)
			button.modulate.a = 0.85)
		button.button_up.connect(func():
			Input.action_release(action)
			button.modulate.a = 0.5)


func _action_buttons() -> Array[Button]:
	var found: Array[Button] = []
	_collect(self, found)
	return found


func _collect(node: Node, found: Array[Button]) -> void:
	for child in node.get_children():
		if child is Button and child.has_meta("action"):
			found.append(child)
		_collect(child, found)
