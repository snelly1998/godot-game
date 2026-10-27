extends Control
## Title menu: pick Training or Vs, set up the Vs slots, then on to
## character select.
## Works with mouse, keyboard (arrows + Enter) and gamepad (d-pad + A),
## because Godot buttons handle focus for us.

## Training and Vs both go to character select, which then starts the match.
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"
@export_file("*.tscn") var controls_scene: String = "res://scenes/controls_menu.tscn"
@export var p1_sheet: Texture2D
@export var p2_sheet: Texture2D

var _main_page: VBoxContainer
var _vs_page: VBoxContainer
var _slot_buttons: Array[Button] = []
var _stocks_button: Button
var _items_button: Button
var _pads_button: Button
var _pads_label: Label


func _ready() -> void:
	var title := _label("WRESTLING PLATFORM FIGHTER", 56)
	title.position = Vector2(0, 70)
	title.size = Vector2(1280, 80)
	add_child(title)
	var sub := _label("Smash-style brawling with suplexes", 22)
	sub.modulate = Color(1, 1, 1, 0.6)
	sub.position = Vector2(0, 145)
	sub.size = Vector2(1280, 40)
	add_child(sub)
	_add_portrait(p1_sheet, Vector2(170, 260), false)
	_add_portrait(p2_sheet, Vector2(870, 260), true)

	_main_page = _page()
	_button(_main_page, "Training", _on_training)
	_button(_main_page, "Vs", _show_vs)
	_button(_main_page, "Controls", func(): get_tree().change_scene_to_file(controls_scene))
	_button(_main_page, "Quit", func(): get_tree().quit())

	_vs_page = _page()
	_vs_page.position.y = 205
	_vs_page.add_theme_constant_override("separation", 8)  # Seven buttons: pack them tighter.
	for i in 2:
		_slot_buttons.append(_button(_vs_page, "", _cycle_slot.bind(i)))
	_stocks_button = _button(_vs_page, "", _cycle_stocks)
	_items_button = _button(_vs_page, "", _toggle_items)
	_pads_button = _button(_vs_page, "", _swap_pads)
	_button(_vs_page, "FIGHT!", _on_fight)
	_button(_vs_page, "Back", _show_main)

	_pads_label = _label("", 18)
	_pads_label.modulate = Color(1, 1, 1, 0.6)
	_pads_label.position = Vector2(0, 660)
	_pads_label.size = Vector2(1280, 30)
	add_child(_pads_label)
	Input.joy_connection_changed.connect(func(_id, _connected): _refresh())

	_refresh()
	_show_main()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music("theme_menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and _vs_page.visible:
		_show_main()


# --- Pages ---

func _show_main() -> void:
	_vs_page.hide()
	_main_page.show()
	(_main_page.get_child(0) as Button).grab_focus()


func _show_vs() -> void:
	_main_page.hide()
	_vs_page.show()
	_slot_buttons[0].grab_focus()


func _on_training() -> void:
	GameSettings.mode = GameSettings.Mode.TRAINING
	GameSettings.slots[0] = "Human"
	get_tree().change_scene_to_file(select_scene)


func _on_fight() -> void:
	GameSettings.mode = GameSettings.Mode.VS
	get_tree().change_scene_to_file(select_scene)


## Each slot cycles Human -> CPU Easy -> CPU Normal -> CPU Hard -> Human.
func _cycle_slot(slot: int) -> void:
	var types := GameSettings.SLOT_TYPES
	var next := (types.find(GameSettings.slots[slot]) + 1) % types.size()
	GameSettings.slots[slot] = types[next]
	_refresh()


func _swap_pads() -> void:
	GameSettings.swap_pads()
	_refresh()


func _toggle_items() -> void:
	GameSettings.items = not GameSettings.items
	_refresh()


func _cycle_stocks() -> void:
	GameSettings.stocks = GameSettings.stocks % 5 + 1
	_refresh()


func _refresh() -> void:
	for i in 2:
		_slot_buttons[i].text = "Player %d:  %s" % [i + 1, GameSettings.slots[i]]
	_stocks_button.text = "Stocks:  %d" % GameSettings.stocks
	_items_button.text = "Items:  %s" % ("On" if GameSettings.items else "Off")
	_pads_button.text = "Controllers:  P1 = Pad %d,  P2 = Pad %d" % [GameSettings.pads[0] + 1, GameSettings.pads[1] + 1]
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		_pads_label.text = "No controllers connected. Keyboard works for both players."
	else:
		var names: Array[String] = []
		for i in pads.size():
			names.append("Pad %d: %s" % [i + 1, Input.get_joy_name(pads[i])])
		_pads_label.text = "   ".join(names)


# --- Building the UI in code (so it's all in one readable place) ---

func _page() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(440, 260)
	box.size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 14)
	add_child(box)
	return box


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(400, 56)
	b.add_theme_font_size_override("font_size", 26)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l


## A big pixel-art wrestler (frame 0 of the sheet) on each side.
func _add_portrait(sheet: Texture2D, pos: Vector2, flip: bool) -> void:
	if sheet == null:
		return
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(0, 0, 48, 48)
	var rect := TextureRect.new()
	rect.texture = frame
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rect.size = Vector2(240, 240)
	rect.position = pos
	rect.flip_h = flip
	add_child(rect)
