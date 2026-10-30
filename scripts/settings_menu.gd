extends Control
## Settings screen (title menu > Settings): every game-wide option in one
## place, all saved straight away. Tabs down the left (Gameplay, Audio,
## Display, Controls, Match Defaults, Names), that tab's options on the right.
## Moving onto a tab shows it; right (or picking it) goes into its options,
## left or Esc / B comes back out. Game Speed, Reversal Prompts and Hitboxes
## are in the pause menu too, and the Vs page can still change the match
## options for one session; this screen sets what they start as.

@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var controls_scene: String = "res://scenes/controls_menu.tscn"
@export_file("*.tscn") var touch_layout_scene: String = "res://scenes/touch_layout.tscn"

const MENU_MUSIC_NAMES := {"themes": "Wrestler Themes", "menu": "Menu Song", "off": "Off"}
const TABS := ["Gameplay", "Audio", "Display", "Controls", "Match Defaults", "Names"]
## Volume sliders: bus -> name shown.
const VOLUMES := {"Master": "Master Volume", "Music": "Music", "SFX": "Sound Effects",
		"Crowd": "Crowd", "Voice": "Announcer Voice"}
const ROW_W := 640.0
const ROW_H := 50.0

var _tabs: Array[Button] = []
var _pages: Array[VBoxContainer] = []
var _rows: Array = []              ## [page, value Control, refresh Callable] for every option.
var _hint: Label
var _tab := 0


func _ready() -> void:
	var title := _label("SETTINGS", 42)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 16)
	title.size = Vector2(1280, 50)
	add_child(title)

	var panel := Panel.new()
	panel.position = Vector2(370, 92)
	panel.size = Vector2(ROW_W + 60, 470)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)

	var tab_box := VBoxContainer.new()
	tab_box.position = Vector2(80, 100)
	tab_box.add_theme_constant_override("separation", 10)
	add_child(tab_box)
	for i in TABS.size():
		var tab := Button.new()
		tab.text = TABS[i]
		tab.custom_minimum_size = Vector2(250, 54)
		tab.add_theme_font_size_override("font_size", 26)
		tab.focus_entered.connect(_show_tab.bind(i))
		tab.pressed.connect(_enter_tab.bind(i))
		tab_box.add_child(tab)
		_tabs.append(tab)
		var page := VBoxContainer.new()
		page.position = Vector2(400, 112)
		page.add_theme_constant_override("separation", 10)
		add_child(page)
		_pages.append(page)

	# Gameplay
	var p := _pages[0]
	_cycle(p, "Game Speed", "How fast the fights run. Slower gives you more time to react.",
		func(): return "%d%%" % roundi(GameSettings.game_speed * 100.0),
		func(): GameSettings.cycle_game_speed())
	_toggle(p, "Reversal Prompts", "Show the button to press over your head when you can reverse a grab or throw.",
		func(): return GameSettings.reversal_prompts,
		func(on): GameSettings.reversal_prompts = on; GameSettings.save_options())
	_toggle(p, "Hitboxes", "Outlines on strikes and grabs while they can hit (handy for learning the moves).",
		func(): return GameSettings.show_hitboxes,
		func(on): GameSettings.show_hitboxes = on; GameSettings.save_options())
	_toggle(p, "Controller Rumble", "Controllers shake on big hits and slams, when your finisher is ready, when you can reverse, and in pins and holds.",
		func(): return GameSettings.rumble_on,
		func(on): GameSettings.rumble_on = on; GameSettings.save_options())
	_cycle(p, "Blood", "On: big hits, finishers and weapons can bust someone open. Hardcore: only weapons, tables and barbed wire.",
		func(): return {"on": "On", "hardcore": "Hardcore Only", "off": "Off"}[GameSettings.blood],
		func():
			GameSettings.blood = GameSettings.BLOOD_MODES[(GameSettings.BLOOD_MODES.find(GameSettings.blood) + 1) % GameSettings.BLOOD_MODES.size()]
			GameSettings.save_options())
	_toggle(p, "Ring Announcer", "The announcer calls the match (introductions, big moves and the winner).",
		func(): return _audio() != null and _audio().announcer_on,
		func(on): if _audio(): _audio().set_announcer(on))

	# Audio
	p = _pages[1]
	for bus in VOLUMES:
		_slider(p, VOLUMES[bus], "Left and right to change it. 0 is silent.", bus)
	_cycle(p, "Menu Music", "What plays on the menus: a shuffle of the wrestlers' entrance themes, the menu song, or nothing.",
		func(): return MENU_MUSIC_NAMES.get(_audio().menu_music if _audio() else "themes", "Wrestler Themes"),
		func():
			if not _audio():
				return
			var modes: Array = _audio().MENU_MUSIC_MODES
			_audio().set_menu_music(modes[(modes.find(_audio().menu_music) + 1) % modes.size()])
			_audio().play_menu_music())

	# Display
	p = _pages[2]
	if not OS.has_feature("mobile") and not OS.has_feature("web"):
		_cycle(p, "Window", "Play in a window or full screen.",
			func(): return "Full Screen" if GameSettings.fullscreen else "Windowed",
			func(): GameSettings.fullscreen = not GameSettings.fullscreen; _save_display())
	_cycle(p, "Graphics", "High: everything. Medium: no depth blur or edge smoothing. Low: no shadows either, for older phones.",
		func(): return GameSettings.graphics.capitalize(),
		func():
			var levels: Array = GameSettings.GRAPHICS_LEVELS
			GameSettings.graphics = levels[(levels.find(GameSettings.graphics) + 1) % levels.size()]
			_save_display())
	_toggle(p, "V-Sync", "Keeps the picture from tearing. Off can feel a touch quicker on some screens.",
		func(): return GameSettings.vsync,
		func(on): GameSettings.vsync = on; _save_display())
	_cycle(p, "Frame Rate Cap", "30 saves battery on a phone. No cap runs as fast as the screen allows.",
		func(): return "No cap" if GameSettings.max_fps == 0 else "%d FPS" % GameSettings.max_fps,
		func():
			var steps: Array = GameSettings.MAX_FPS_STEPS
			GameSettings.max_fps = steps[(steps.find(GameSettings.max_fps) + 1) % steps.size()]
			_save_display())

	# Controls
	p = _pages[3]
	_cycle(p, "Buttons and Keys", "Rebind any key or controller button, for all four players.",
		func(): return "Change...",
		func(): get_tree().change_scene_to_file(controls_scene))
	_cycle(p, "Button Prompts", "Which button names to show. Auto goes by the controller (Xbox, PlayStation or Switch).",
		func(): return {"auto": "Auto", "xbox": "Xbox", "playstation": "PlayStation", "switch": "Switch"}[GameSettings.pad_style],
		func():
			var styles: Array = GameSettings.PAD_STYLES
			GameSettings.pad_style = styles[(styles.find(GameSettings.pad_style) + 1) % styles.size()]
			GameSettings.save_options())
	_cycle(p, "Stick Dead Zone", "How far the stick moves before you walk. Raise it if you drift on your own.",
		func(): return "%d%%" % roundi(GameSettings.stick_deadzone * 100.0),
		func():
			var steps: Array = GameSettings.DEADZONE_STEPS
			var i := steps.find(GameSettings.stick_deadzone)
			GameSettings.stick_deadzone = steps[(i + 1) % steps.size()]
			GameSettings.save_options())
	_toggle(p, "Right Stick Strikes", "Flick the right stick to strike that way (up = headbutt, down = leg sweep, side = big boot).",
		func(): return GameSettings.right_stick_strikes,
		func(on): GameSettings.right_stick_strikes = on; GameSettings.save_options())
	_cycle(p, "Touch Controls", "Auto shows them on a touchscreen until you use a controller or keys. On always shows them.",
		func(): return GameSettings.touch_mode.capitalize(),
		func(): GameSettings.cycle_touch_mode())
	_cycle(p, "Touch Layout", "Drag the on-screen stick and buttons where you want them, and size them.",
		func(): return "Edit...",
		func():
			GameSettings.touch_layout_return = scene_file_path
			get_tree().change_scene_to_file(touch_layout_scene))

	# Match Defaults (what the Vs and Tournament pages start on)
	p = _pages[4]
	_toggle(p, "Items", "Chairs, tables and ladders drop into Vs matches.",
		func(): return GameSettings.items,
		func(on): GameSettings.items = on; GameSettings.save_match_defaults())
	_toggle(p, "Entrances", "Ring entrances before a Vs match.",
		func(): return GameSettings.entrances,
		func(on): GameSettings.entrances = on; GameSettings.save_match_defaults())
	_cycle(p, "Venue", "Where Vs and Tournament matches are held.",
		func(): return Venue.display_name(GameSettings.venue),
		func():
			var ids: Array = Venue.IDS + ["random"]
			GameSettings.venue = ids[(ids.find(GameSettings.venue) + 1) % ids.size()]
			GameSettings.save_match_defaults())
	_cycle(p, "Interference", "The chance someone from the back runs in during a match.",
		func(): return "Off" if GameSettings.interference == 0 else "%d%%" % GameSettings.interference,
		func():
			var steps: Array = GameSettings.INTERFERENCE_STEPS
			GameSettings.interference = steps[(steps.find(GameSettings.interference) + 1) % steps.size()]
			GameSettings.save_match_defaults())
	_toggle(p, "Managers", "Managers walk out with their wrestlers and get involved at ringside.",
		func(): return GameSettings.managers_on,
		func(on): GameSettings.managers_on = on; GameSettings.save_match_defaults())
	_cycle(p, "Iron Man Time", "How long an Iron Man match lasts.",
		func(): return "%d min" % GameSettings.iron_minutes,
		func():
			var options: Array = GameSettings.IRON_MINUTES
			GameSettings.iron_minutes = options[(options.find(GameSettings.iron_minutes) + 1) % options.size()]
			GameSettings.save_match_defaults())

	# Names: your own names for everyone, in a spreadsheet file (CustomNames).
	p = _pages[5]
	_cycle(p, "Export Names", "Save every wrestler, finisher, team and manager name to a spreadsheet file (CSV) to change.",
		func(): return "Save a file...",
		func(): CustomNames.pick_export(self, _names_done))
	_cycle(p, "Import Names", "Load your changed file: the game uses your names from then on. A blank cell keeps the game's own name.",
		func(): return "Load a file...",
		func(): CustomNames.pick_import(self, _names_done))
	_cycle(p, "Your Names", "Go back to the game's own names (your file is kept, so you can import it again).",
		func():
			var n := CustomNames.count()
			return "None (the game's own)" if n == 0 else "%d changed: Reset" % n,
		func():
			if CustomNames.count() > 0:
				CustomNames.reset()
				_hint.text = "Back to the game's own names.")

	var reset := _button("Reset to defaults", _reset)
	reset.position = Vector2(370, 590)
	reset.size = Vector2(300, 50)
	var back := _button("Back", _back)
	back.position = Vector2(770, 590)
	back.size = Vector2(300, 50)
	_hint = _label("", 18)
	_hint.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_hint.position = Vector2(0, 652)
	_hint.size = Vector2(1280, 30)
	add_child(_hint)

	# Pad / keys: right goes from a tab into its options, left comes back.
	for i in TABS.size():
		var rows := _pages[i].get_children()
		if rows.is_empty():
			continue
		_tabs[i].focus_neighbor_right = _value_of(rows[0]).get_path()
		for row in rows:
			_value_of(row).focus_neighbor_left = _tabs[i].get_path()
	_refresh()
	_tabs[0].grab_focus()
	_show_tab(0)
	var audio := _audio()
	if audio:
		audio.play_menu_music()


func _unhandled_input(event: InputEvent) -> void:
	if not event.is_action_pressed("ui_cancel"):
		return
	get_viewport().set_input_as_handled()
	if _tabs.has(get_viewport().gui_get_focus_owner()):
		_back()
	else:
		_tabs[_tab].grab_focus()


func _show_tab(i: int) -> void:
	_tab = i
	for k in _pages.size():
		_pages[k].visible = k == i
		# The open tab stays gold while you're in its options.
		if k == i:
			_tabs[k].add_theme_color_override("font_color", UiStyle.GOLD)
		else:
			_tabs[k].remove_theme_color_override("font_color")
	_hint.text = "Up and down pick a tab, right goes into it. Saved automatically."


func _enter_tab(i: int) -> void:
	_show_tab(i)
	var rows := _pages[i].get_children()
	if not rows.is_empty():
		_value_of(rows[0]).grab_focus()


## After exporting or importing names: say how it went.
func _names_done(message: String) -> void:
	_refresh()
	if message != "":
		_hint.text = message


func _back() -> void:
	get_tree().change_scene_to_file(menu_scene)


func _reset() -> void:
	GameSettings.reset_options()
	if _audio():
		_audio().reset_volumes()
	_refresh()


func _save_display() -> void:
	GameSettings.save_options()
	GameSettings.apply_display()


func _refresh() -> void:
	for row in _rows:
		row[2].call()


func _audio() -> Node:
	return get_node_or_null("/root/Audio")


# --- Rows: a name on the left, the setting on the right ---

func _row(page: VBoxContainer, name_text: String, hint: String, value: Control) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var name_label := _label(name_text, 24)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_label.custom_minimum_size = Vector2(260, ROW_H)
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(name_label)
	value.custom_minimum_size = Vector2(ROW_W - 280, ROW_H)
	value.focus_entered.connect(func(): _hint.text = hint)
	row.add_child(value)
	page.add_child(row)


## The control a row's setting is changed with (a button, or a slider's box).
func _value_of(row: Node) -> Control:
	var value: Control = row.get_child(1)
	return value.get_child(0) if value is HBoxContainer else value


## A button that steps through choices: `text` says the current one, `next` moves on.
func _cycle(page: VBoxContainer, name_text: String, hint: String, text: Callable, next: Callable) -> void:
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 24)
	var refresh := func(): b.text = str(text.call())
	b.pressed.connect(func():
		next.call()
		refresh.call())
	_row(page, name_text, hint, b)
	_rows.append([page, b, refresh])


func _toggle(page: VBoxContainer, name_text: String, hint: String, get_on: Callable, set_on: Callable) -> void:
	_cycle(page, name_text, hint, func(): return "On" if get_on.call() else "Off",
		func(): set_on.call(not get_on.call()))


## A 0-100 volume slider for an audio bus, with the number beside it.
func _slider(page: VBoxContainer, name_text: String, hint: String, bus: String) -> void:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.step = 5
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	s.custom_minimum_size.y = 28
	# A thicker track than the replay timeline's, with a gold edge when picked.
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.15)
	track.set_corner_radius_all(4)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", track)
	var fill := track.duplicate() as StyleBoxFlat
	fill.bg_color = UiStyle.GOLD.darkened(0.15)
	s.add_theme_stylebox_override("grabber_area", fill)
	s.add_theme_stylebox_override("grabber_area_highlight", fill)
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = UiStyle.GOLD
	focus.set_border_width_all(2)
	focus.set_corner_radius_all(6)
	focus.expand_margin_left = 8
	focus.expand_margin_right = 8
	focus.expand_margin_top = 6
	focus.expand_margin_bottom = 6
	s.add_theme_stylebox_override("focus", focus)
	var number := _label("", 24)
	number.custom_minimum_size = Vector2(60, ROW_H)
	number.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(s)
	box.add_child(number)
	var refresh := func():
		var v: float = _audio().get_volume(bus) if _audio() else 1.0
		s.set_value_no_signal(roundf(v * 100.0))
		number.text = "%d" % roundi(s.value)
	s.value_changed.connect(func(v: float):
		if _audio():
			_audio().set_volume(bus, v / 100.0)
		number.text = "%d" % roundi(v))
	_row(page, name_text, hint, box)
	# The slider takes the focus (and left/right), not the box around it.
	box.focus_mode = Control.FOCUS_NONE
	s.focus_entered.connect(func(): _hint.text = hint)
	_rows.append([page, s, refresh])


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", 24)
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
