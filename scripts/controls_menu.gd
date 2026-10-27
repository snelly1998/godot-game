extends Control
## Controls screen: rebind any key or controller button, for either player.
## Pick a box, then press the new key (keyboard column) or controller button
## (controller column). Esc cancels. Changes are saved straight away.

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"

const ROW_H := 44.0

var _buttons := {}          ## [slot, control, is_key] -> Button
var _waiting: Array = []    ## The [slot, control, is_key] being rebound, or empty.
var _hint: Label


func _ready() -> void:
	var title := _label("CONTROLS", 40)
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 50)
	add_child(title)
	var first: Button
	for slot in 2:
		var x := 60.0 + slot * 600.0
		var head := _label("Player %d" % (slot + 1), 24)
		head.position = Vector2(x, 70)
		head.size = Vector2(560, 30)
		add_child(head)
		for col in 2:
			var sub := _label("Keyboard" if col == 0 else "Controller", 16)
			sub.modulate = Color(1, 1, 1, 0.6)
			sub.position = Vector2(x + 170 + col * 200, 100)
			sub.size = Vector2(190, 24)
			add_child(sub)
		var y := 128.0
		for control in GameSettings.CONTROLS:
			var name_label := _label(GameSettings.CONTROLS[control], 18)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			name_label.position = Vector2(x, y + 6)
			name_label.size = Vector2(155, 30)
			add_child(name_label)
			for col in 2:
				var key := [slot, control, col == 0]
				var b := _button("", _start_rebind.bind(key))
				b.position = Vector2(x + 170 + col * 200, y)
				b.size = Vector2(190, ROW_H - 6)
				_buttons[key] = b
				if first == null:
					first = b
			y += ROW_H
	var reset := _button("Reset to defaults", _reset)
	reset.position = Vector2(360, 590)
	reset.size = Vector2(270, 50)
	var back := _button("Back", _back)
	back.position = Vector2(650, 590)
	back.size = Vector2(270, 50)
	_hint = _label("", 18)
	_hint.modulate = Color(1, 1, 1, 0.7)
	_hint.position = Vector2(0, 650)
	_hint.size = Vector2(1280, 30)
	add_child(_hint)
	_refresh()
	first.grab_focus()


func _input(event: InputEvent) -> void:
	if _waiting.is_empty():
		if event.is_action_pressed("ui_cancel") and not event is InputEventJoypadButton:
			_back()  # (Pad B is a heavy-attack button, so only Esc leaves from here.)
		return
	if not event.is_pressed() or event.is_echo():
		return
	var key := event as InputEventKey
	if key and key.physical_keycode == KEY_ESCAPE:
		_finish()  # Cancel.
	elif (_waiting[2] and key) or (not _waiting[2] and event is InputEventJoypadButton):
		GameSettings.rebind(_waiting[0], _waiting[1], event)
		_finish()
	else:
		return
	get_viewport().set_input_as_handled()


func _start_rebind(key: Array) -> void:
	_waiting = key
	_buttons[key].text = "Press a key..." if key[2] else "Press a button..."
	_hint.text = "Esc to cancel"


func _finish() -> void:
	var b: Button = _buttons[_waiting]
	_waiting = []
	_refresh()
	b.grab_focus()


func _reset() -> void:
	GameSettings.reset_controls()
	_refresh()


func _back() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _refresh() -> void:
	for key in _buttons:
		var slot: int = key[0]
		var control: String = key[1]
		_buttons[key].text = GameSettings.key_names(slot, control) if key[2] else GameSettings.pad_names(slot, control)
	_hint.text = "Pick a box, then press the new key or button. Up and down walk around the ring. Saved automatically."


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
