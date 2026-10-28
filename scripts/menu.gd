extends Control
## Title menu: pick Story, Training or Vs, set up the Vs slots, then on to
## character select.
## Works with mouse, keyboard (arrows + Enter) and gamepad (d-pad + A),
## because Godot buttons handle focus for us.

## Training and Vs both go to character select, which then starts the match.
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"
@export_file("*.tscn") var controls_scene: String = "res://scenes/controls_menu.tscn"
@export_file("*.tscn") var creator_scene: String = "res://scenes/creator.tscn"
## Story mode skips character select: you play the story's hero.
@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export var p1_sheet: Texture2D
@export var p2_sheet: Texture2D

var _main_page: VBoxContainer
var _vs_page: GridContainer
var _story_page: GridContainer
var _slot_buttons: Array[Button] = []
var _match_button: Button
var _entrants_button: Button
var _rumble_cpu_button: Button
var _teams_button: Button
var _portraits: Array[Control] = []
var _stocks_button: Button
var _minutes_button: Button
var _items_button: Button
var _entrances_button: Button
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
	_button(_main_page, "Story", _show_story)
	_button(_main_page, "Training", _on_training)
	_button(_main_page, "Vs", _show_vs)
	_button(_main_page, "Create a Wrestler", func(): get_tree().change_scene_to_file(creator_scene))
	_button(_main_page, "Controls", func(): get_tree().change_scene_to_file(controls_scene))
	_button(_main_page, "Quit", func(): get_tree().quit())

	# Story: pick a chapter (three columns of them, the Road to Rasslemadness).
	_story_page = GridContainer.new()
	_story_page.columns = 3
	_story_page.position = Vector2(40, 190)
	_story_page.add_theme_constant_override("h_separation", 10)
	_story_page.add_theme_constant_override("v_separation", 8)
	add_child(_story_page)
	# Chapters unlock one at a time: beat one to open the next.
	for i in StoryMode.CHAPTER_NAMES.size():
		var open := i + 1 <= GameSettings.story_unlocked
		var b := _button(_story_page, "%d. %s" % [i + 1, StoryMode.CHAPTER_NAMES[i] if open else "LOCKED"], _on_story.bind(i + 1))
		b.custom_minimum_size = Vector2(390, 46)
		b.add_theme_font_size_override("font_size", 19)
		b.disabled = not open
	var back := _button(_story_page, "Back", _show_main)
	back.custom_minimum_size = Vector2(390, 46)
	back.add_theme_font_size_override("font_size", 19)

	# Two columns of buttons. Ones that don't apply to the match type are hidden.
	_vs_page = GridContainer.new()
	_vs_page.columns = 2
	_vs_page.position = Vector2(252, 205)
	_vs_page.add_theme_constant_override("h_separation", 16)
	_vs_page.add_theme_constant_override("v_separation", 10)
	add_child(_vs_page)
	_match_button = _button(_vs_page, "", _cycle_match)
	_stocks_button = _button(_vs_page, "", _cycle_stocks)
	_entrants_button = _button(_vs_page, "", _cycle_entrants)
	_minutes_button = _button(_vs_page, "", _cycle_minutes)
	for i in 4:
		_slot_buttons.append(_button(_vs_page, "", _cycle_slot.bind(i)))
	_rumble_cpu_button = _button(_vs_page, "", _cycle_rumble_cpu)
	_teams_button = _button(_vs_page, "", _toggle_teams)
	_items_button = _button(_vs_page, "", _toggle_items)
	_entrances_button = _button(_vs_page, "", _toggle_entrances)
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
	if event.is_action_pressed("ui_cancel") and (_vs_page.visible or _story_page.visible):
		_show_main()


# --- Pages ---

func _show_main() -> void:
	_vs_page.hide()
	_story_page.hide()
	for p in _portraits:
		p.show()
	_main_page.show()
	(_main_page.get_child(0) as Button).grab_focus()


func _show_vs() -> void:
	_main_page.hide()
	for p in _portraits:
		p.hide()  # The two columns of buttons need the room.
	_vs_page.show()
	_slot_buttons[0].grab_focus()


func _show_story() -> void:
	_main_page.hide()
	for p in _portraits:
		p.hide()  # The chapter list needs the room.
	_story_page.show()
	(_story_page.get_child(0) as Button).grab_focus()


func _on_story(chapter: int) -> void:
	GameSettings.mode = GameSettings.Mode.STORY
	GameSettings.story_chapter = chapter
	GameSettings.story_retry = false
	get_tree().change_scene_to_file(match_scene)


func _on_training() -> void:
	GameSettings.mode = GameSettings.Mode.TRAINING
	GameSettings.slots[0] = "Human"
	get_tree().change_scene_to_file(select_scene)


func _on_fight() -> void:
	GameSettings.mode = GameSettings.Mode.VS
	get_tree().change_scene_to_file(select_scene)


## Each slot cycles Human -> CPU Easy -> CPU Normal -> CPU Hard -> Human.
## Players 3 and 4 cycle Off -> CPU Easy -> ... (a tag match skips Off).
func _cycle_slot(slot: int) -> void:
	var types: Array = GameSettings.SLOT_TYPES if slot < 2 else GameSettings.EXTRA_SLOT_TYPES
	var current := GameSettings.slot_type(slot)
	var next := (types.find(current) + 1) % types.size()
	if types[next] == "Off" and GameSettings.match_type == "tag":
		next = 1
	GameSettings.slots[slot] = types[next]
	_refresh()


func _cycle_match() -> void:
	var types := GameSettings.MATCH_TYPES
	GameSettings.match_type = types[(types.find(GameSettings.match_type) + 1) % types.size()]
	_refresh()


func _cycle_entrants() -> void:
	GameSettings.rumble_entrants = GameSettings.rumble_entrants + 2 if GameSettings.rumble_entrants < 8 else 4
	_refresh()


func _cycle_minutes() -> void:
	var options := [3, 5, 10]
	GameSettings.iron_minutes = options[(options.find(GameSettings.iron_minutes) + 1) % options.size()]
	_refresh()


func _cycle_rumble_cpu() -> void:
	var types: Array = GameSettings.EXTRA_SLOT_TYPES.slice(1)
	GameSettings.rumble_cpu = types[(types.find(GameSettings.rumble_cpu) + 1) % types.size()]
	_refresh()


func _toggle_teams() -> void:
	GameSettings.partners_together = not GameSettings.partners_together
	_refresh()


func _swap_pads() -> void:
	GameSettings.swap_pads()
	_refresh()


func _toggle_entrances() -> void:
	GameSettings.entrances = not GameSettings.entrances
	_refresh()


func _toggle_items() -> void:
	GameSettings.items = not GameSettings.items
	_refresh()


func _cycle_stocks() -> void:
	GameSettings.stocks = GameSettings.stocks % 5 + 1
	_refresh()


func _refresh() -> void:
	var type := GameSettings.match_type
	_match_button.text = "Match:  %s" % GameSettings.MATCH_NAMES[type]
	for i in 4:
		_slot_buttons[i].text = "Player %d:  %s" % [i + 1, GameSettings.slot_type(i)]
		_slot_buttons[i].visible = i < 2 or type not in ["rumble", "gauntlet"]
	_stocks_button.text = "Stocks:  %d" % GameSettings.stocks
	_stocks_button.visible = type in ["standard", "tag", "backstage", "shed", "tencount", "tapout"]
	_entrants_button.text = "Entrants:  %d" % GameSettings.rumble_entrants
	if type == "gauntlet":
		_entrants_button.text = "Opponents:  %d" % (GameSettings.rumble_entrants - 1)
	_entrants_button.visible = type in ["rumble", "gauntlet"]
	_minutes_button.text = "Time limit:  %d min" % GameSettings.iron_minutes
	_minutes_button.visible = type == "iron"
	_rumble_cpu_button.text = "Other entrants:  %s" % GameSettings.rumble_cpu
	if type == "gauntlet":
		_rumble_cpu_button.text = "Other opponents:  %s" % GameSettings.rumble_cpu
	_rumble_cpu_button.visible = type in ["rumble", "gauntlet"]
	_teams_button.text = "Teams:  %s" % ("P1 & P2 vs P3 & P4" if GameSettings.partners_together else "P1 & P3 vs P2 & P4")
	_teams_button.visible = type == "tag"
	_items_button.text = "Items:  %s" % ("On" if GameSettings.items else "Off")
	_entrances_button.text = "Entrances:  %s" % ("On" if GameSettings.entrances else "Off")
	_entrances_button.visible = type != "backstage"
	_pads_button.text = "Pads:  P1 = %d,  P2 = %d" % [GameSettings.pads[0] + 1, GameSettings.pads[1] + 1]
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
	b.custom_minimum_size = Vector2(380 if parent is GridContainer else 400, 52 if parent is GridContainer else 56)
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
	_portraits.append(rect)
