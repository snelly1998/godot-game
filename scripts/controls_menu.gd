extends Control
## Controls screen: rebind any key or controller button, for any player.
## Players 1 and 2 are on the first page, 3 and 4 on the second.
## Pick a box, then press the new key (keyboard column) or controller button
## or trigger (controller column). Esc cancels. Changes are saved straight
## away. Each player's Layout button swaps their whole controller layout
## (GameSettings.PAD_LAYOUTS).

## Back goes to Settings (where the title menu's Controls moved to).
@export_file("*.tscn") var menu_scene: String = "res://scenes/settings.tscn"

const ROW_H := 37.0
## The same colors as character select: Players 1 to 4.
const PLAYER_COLORS := [Color(1.0, 0.35, 0.3), Color(0.4, 0.65, 1.0), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25)]

var _buttons := {}          ## [slot, control, is_key] -> Button
var _waiting: Array = []    ## The [slot, control, is_key] being rebound, or empty.
var _hint: Label
var _pages: Array[Control] = []   ## Players 1 & 2, then Players 3 & 4.
var _firsts: Array[Button] = []   ## Each page's first box (for focus).
var _page_button: Button
var _layout_buttons: Array[Button] = []  ## Each player's Layout button.
var _touch_button: Button


func _ready() -> void:
	var title := _label("CONTROLS", 42)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 50)
	add_child(title)
	for page in 2:
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(holder)
		_pages.append(holder)
	for slot in GameSettings.PLAYERS:
		var page := _pages[slot / 2]
		var x := 60.0 + (slot % 2) * 600.0
		# A panel behind each player's column, with a stripe of their color.
		var back := Panel.new()
		var back_style := StyleBoxFlat.new()
		back_style.bg_color = Color(0.07, 0.05, 0.12, 0.85)
		back_style.border_color = PLAYER_COLORS[slot]
		back_style.border_width_top = 4
		back_style.set_corner_radius_all(6)
		back.add_theme_stylebox_override("panel", back_style)
		back.position = Vector2(x - 14, 64)
		back.size = Vector2(588, 70 + ROW_H * GameSettings.CONTROLS.size())
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		page.add_child(back)
		var head := _label("PLAYER %d" % (slot + 1), 24)
		head.add_theme_color_override("font_color", PLAYER_COLORS[slot])
		head.position = Vector2(x, 70)
		head.size = Vector2(300, 30)
		head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		page.add_child(head)
		var layout_button := _button("", _next_layout.bind(slot), page)
		layout_button.position = Vector2(x + 290, 68)
		layout_button.size = Vector2(270, 32)
		_layout_buttons.append(layout_button)
		for col in 2:
			var sub := _label("Keyboard" if col == 0 else "Controller", 16)
			sub.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
			sub.position = Vector2(x + 170 + col * 200, 100)
			sub.size = Vector2(190, 24)
			page.add_child(sub)
		var y := 128.0
		for control in GameSettings.CONTROLS:
			var name_label := _label(GameSettings.CONTROLS[control], 18)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			name_label.position = Vector2(x, y + 3)
			name_label.size = Vector2(155, 30)
			page.add_child(name_label)
			for col in 2:
				var key := [slot, control, col == 0]
				var b := _button("", _start_rebind.bind(key), page)
				b.position = Vector2(x + 170 + col * 200, y)
				b.size = Vector2(190, ROW_H - 6)
				_buttons[key] = b
				if _firsts.size() <= slot / 2:
					_firsts.append(b)
			y += ROW_H
	_page_button = _button("Players 3 & 4", _flip_page)
	_page_button.position = Vector2(220, 594)
	_page_button.size = Vector2(270, 50)
	var reset := _button("Reset to defaults", _reset)
	reset.position = Vector2(505, 594)
	reset.size = Vector2(270, 50)
	var back := _button("Back", _back)
	back.position = Vector2(790, 594)
	back.size = Vector2(270, 50)
	# Phones and tablets: the on-screen controls (scripts/touch_controls.gd).
	_touch_button = _button("", func():
		GameSettings.cycle_touch_mode()
		_refresh())
	_touch_button.position = Vector2(40, 18)
	_touch_button.size = Vector2(230, 40)
	var layout := _button("Touch Layout", func():
		get_tree().change_scene_to_file("res://scenes/touch_layout.tscn"))
	layout.position = Vector2(1010, 18)
	layout.size = Vector2(230, 40)
	_hint = _label("", 18)
	_hint.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_hint.position = Vector2(0, 654)
	_hint.size = Vector2(1280, 30)
	add_child(_hint)
	_refresh()
	_show_page(0)


func _show_page(n: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == n
	_page_button.text = "Players 3 & 4" if n == 0 else "Players 1 & 2"
	_refresh()
	_firsts[n].grab_focus()


func _flip_page() -> void:
	_show_page(1 if _pages[0].visible else 0)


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
	elif (_waiting[2] and key) or (not _waiting[2] and GameSettings.is_bindable_pad_input(event)):
		GameSettings.rebind(_waiting[0], _waiting[1], event)
		_finish()
	else:
		return
	get_viewport().set_input_as_handled()


func _start_rebind(key: Array) -> void:
	_waiting = key
	_buttons[key].text = "Press a key..." if key[2] else "Press a button or trigger..."
	_hint.text = "Esc to cancel"


func _finish() -> void:
	var b: Button = _buttons[_waiting]
	_waiting = []
	_refresh()
	b.grab_focus()


## Swap player `slot`'s controller to the next whole layout.
func _next_layout(slot: int) -> void:
	var names: Array = GameSettings.PAD_LAYOUTS.keys()
	var now := names.find(GameSettings.layout_of(slot))  # -1 (Custom) goes to the first.
	GameSettings.apply_layout(slot, names[(now + 1) % names.size()])
	_refresh()


func _reset() -> void:
	GameSettings.reset_controls()
	_refresh()


func _back() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _refresh() -> void:
	_touch_button.text = "Touch Controls: " + GameSettings.touch_mode.capitalize()
	for slot in _layout_buttons.size():
		_layout_buttons[slot].text = "Pad Layout: " + GameSettings.layout_of(slot)
	for key in _buttons:
		var slot: int = key[0]
		var control: String = key[1]
		_buttons[key].text = GameSettings.key_names(slot, control) if key[2] else GameSettings.pad_names(slot, control)
	_hint.text = "Pick a box, then press the new key or button. Up and down walk around the ring. Saved automatically." \
			if _pages.is_empty() or _pages[0].visible else "Players 3 and 4 play on controllers 3 and 4 (no keys unless you set some). Saved automatically."


func _button(text: String, action: Callable, parent: Node = null) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 18)
	b.pressed.connect(action)
	(parent if parent else self).add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
