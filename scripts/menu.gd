extends Control
## Title menu: pick Story, Career, Training, Vs or Tournament, set up the players,
## then on to character select.
## Works with mouse, keyboard (arrows + Enter) and gamepad (d-pad + A),
## because Godot buttons handle focus for us.

## Training and Vs both go to character select, which then starts the match.
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"
@export_file("*.tscn") var controls_scene: String = "res://scenes/controls_menu.tscn"
@export_file("*.tscn") var creator_scene: String = "res://scenes/creator.tscn"
@export_file("*.tscn") var career_scene: String = "res://scenes/career.tscn"
@export_file("*.tscn") var highlights_scene: String = "res://scenes/highlights.tscn"
@export_file("*.tscn") var online_scene: String = "res://scenes/online.tscn"
## Story mode skips character select: you play the story's hero.
@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export var p1_sheet: Texture2D
@export var p2_sheet: Texture2D

var _main_page: VBoxContainer
var _vs_page: GridContainer
var _story_page: GridContainer
var _tournament_page: GridContainer
var _slot_buttons: Array[Button] = []
var _t_slot_buttons: Array[Button] = []   ## The tournament page's own Player 1-4 buttons.
var _t_size_button: Button
var _t_match_button: Button
var _t_cpu_button: Button
var _t_pads_button: Button
var _match_button: Button
var _entrants_button: Button
var _rumble_cpu_button: Button
var _teams_button: Button
var _portraits: Array[Control] = []
var _minutes_button: Button
var _items_button: Button
var _entrances_button: Button
var _venue_button: Button
var _t_venue_button: Button
var _interference_button: Button
var _title_button: Button
var _t_interference_button: Button
var _pads_button: Button
var _pads_label: Label


func _ready() -> void:
	var title := _label("WRESTLING PLATFORM FIGHTER", 64)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 34)
	title.size = Vector2(1280, 90)
	add_child(title)
	var sub := _label("SMASH-STYLE BRAWLING WITH SUPLEXES", 22)
	sub.add_theme_color_override("font_color", UiStyle.GOLD)
	sub.position = Vector2(0, 124)
	sub.size = Vector2(1280, 40)
	add_child(sub)
	_add_portrait(p1_sheet, Vector2(150, 250), false)
	_add_portrait(p2_sheet, Vector2(890, 250), true)

	_main_page = _page()
	_button(_main_page, "Story", _show_story)
	_button(_main_page, "Career", func():
		GameSettings.mode = GameSettings.Mode.CAREER
		get_tree().change_scene_to_file(career_scene))
	_button(_main_page, "Training", _on_training)
	_button(_main_page, "Vs", _show_vs)
	_button(_main_page, "Tournament", _show_tournament)
	_button(_main_page, "Online", func(): get_tree().change_scene_to_file(online_scene))
	_button(_main_page, "Create a Wrestler", func(): get_tree().change_scene_to_file(creator_scene))
	_button(_main_page, "Highlights", func(): get_tree().change_scene_to_file(highlights_scene))
	_button(_main_page, "Controls", func(): get_tree().change_scene_to_file(controls_scene))
	_button(_main_page, "Quit", func(): get_tree().quit())
	_main_page.add_theme_constant_override("separation", 6)  # Ten buttons: a bit tighter.
	for b: Button in _main_page.get_children():
		b.custom_minimum_size.y = 42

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
	_vs_page.position = Vector2(252, 180)
	_vs_page.add_theme_constant_override("h_separation", 16)
	_vs_page.add_theme_constant_override("v_separation", 8)
	add_child(_vs_page)
	_match_button = _button(_vs_page, "", _cycle_match)
	_title_button = _button(_vs_page, "", _cycle_title)
	_entrants_button = _button(_vs_page, "", _cycle_entrants)
	_minutes_button = _button(_vs_page, "", _cycle_minutes)
	for i in 4:
		_slot_buttons.append(_button(_vs_page, "", _cycle_slot.bind(i)))
	_rumble_cpu_button = _button(_vs_page, "", _cycle_rumble_cpu)
	_teams_button = _button(_vs_page, "", _toggle_teams)
	_items_button = _button(_vs_page, "", _toggle_items)
	_venue_button = _button(_vs_page, "", _cycle_venue)
	_entrances_button = _button(_vs_page, "", _toggle_entrances)
	_interference_button = _button(_vs_page, "", _cycle_interference)
	_pads_button = _button(_vs_page, "", _swap_pads)
	_button(_vs_page, "FIGHT!", _on_fight)
	_button(_vs_page, "Back", _show_main)

	# Tournament: 4 or 8 in a bracket, one-on-one, winners go through.
	_tournament_page = GridContainer.new()
	_tournament_page.columns = 2
	_tournament_page.position = Vector2(252, 205)
	_tournament_page.add_theme_constant_override("h_separation", 16)
	_tournament_page.add_theme_constant_override("v_separation", 10)
	add_child(_tournament_page)
	_t_size_button = _button(_tournament_page, "", _cycle_tournament_size)
	_t_match_button = _button(_tournament_page, "", _cycle_tournament_match)
	for i in 4:
		_t_slot_buttons.append(_button(_tournament_page, "", _cycle_slot.bind(i)))
	_t_cpu_button = _button(_tournament_page, "", _cycle_tournament_cpu)
	_t_interference_button = _button(_tournament_page, "", _cycle_interference)
	_t_venue_button = _button(_tournament_page, "", _cycle_venue)
	_t_pads_button = _button(_tournament_page, "", _swap_pads)
	_button(_tournament_page, "START!", _on_tournament)
	_button(_tournament_page, "Back", _show_main)

	_pads_label = _label("", 18)
	_pads_label.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_pads_label.position = Vector2(0, 650)
	_pads_label.size = Vector2(1280, 30)
	add_child(_pads_label)
	Input.joy_connection_changed.connect(func(_id, _connected): _refresh())

	_refresh()
	_show_main()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music("theme_menu")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_vs_page.visible or _story_page.visible or _tournament_page.visible):
		_show_main()


# --- Pages ---

func _show_main() -> void:
	_vs_page.hide()
	_story_page.hide()
	_tournament_page.hide()
	for p in _portraits:
		p.show()
	_main_page.show()
	(_main_page.get_child(0) as Button).grab_focus()


func _show_vs() -> void:
	GameSettings.mode = GameSettings.Mode.VS
	if GameSettings.slots[1] == "Off":
		GameSettings.slots[1] = "CPU Normal"  # (Only a tournament can leave Player 2 out.)
	_refresh()
	_main_page.hide()
	for p in _portraits:
		p.hide()  # The two columns of buttons need the room.
	_vs_page.show()
	_slot_buttons[0].grab_focus()


func _show_tournament() -> void:
	GameSettings.mode = GameSettings.Mode.TOURNAMENT
	_refresh()
	_main_page.hide()
	for p in _portraits:
		p.hide()
	_tournament_page.show()
	_t_size_button.grab_focus()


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


func _on_tournament() -> void:
	GameSettings.mode = GameSettings.Mode.TOURNAMENT
	GameSettings.tournament = null  # Character select makes a new bracket.
	get_tree().change_scene_to_file(select_scene)


func _cycle_tournament_size() -> void:
	GameSettings.tournament_size = 4 if GameSettings.tournament_size == 8 else 8
	_refresh()


## Every one-on-one match type, then "mixed" (a different one each round).
func _cycle_tournament_match() -> void:
	var types: Array = Tournament.one_on_one_types()
	types.append("mixed")
	GameSettings.tournament_match = types[(types.find(GameSettings.tournament_match) + 1) % types.size()]
	_refresh()


func _cycle_tournament_cpu() -> void:
	var types: Array = GameSettings.CPU_TYPES
	GameSettings.tournament_cpu = types[(types.find(GameSettings.tournament_cpu) + 1) % types.size()]
	_refresh()


## Each slot cycles Human -> CPU Easy -> CPU Normal -> CPU Hard -> Human.
## Players 3 and 4 cycle Off -> Human -> CPU Easy -> ... (a tag match,
## Triple Threat (Player 3) and Fatal 4-Way skip Off; Over the Top only has Off and Human, the rest come from "Other entrants").
## In a tournament Player 2 can be Off too.
func _cycle_slot(slot: int) -> void:
	var tournament := GameSettings.mode == GameSettings.Mode.TOURNAMENT
	var types: Array = GameSettings.EXTRA_SLOT_TYPES if slot >= 2 or (tournament and slot == 1) else GameSettings.SLOT_TYPES
	if not tournament and slot >= 2 and GameSettings.match_type == "rumble":
		types = ["Off", "Human"]
	var current := _slot_text(slot)
	var next := (types.find(current) + 1) % types.size()
	if types[next] == "Off" and slot < GameSettings.players_needed() and not tournament:
		next = 1  # A tag match, Tornado Tag, Triple Threat or Fatal 4-Way can't leave them out.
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
	var options: Array = GameSettings.IRON_MINUTES
	GameSettings.iron_minutes = options[(options.find(GameSettings.iron_minutes) + 1) % options.size()]
	_refresh()


func _cycle_rumble_cpu() -> void:
	var types: Array = GameSettings.CPU_TYPES
	GameSettings.rumble_cpu = types[(types.find(GameSettings.rumble_cpu) + 1) % types.size()]
	_refresh()


func _toggle_teams() -> void:
	GameSettings.partners_together = not GameSettings.partners_together
	_refresh()


func _swap_pads() -> void:
	GameSettings.swap_pads()
	_refresh()


func _cycle_venue() -> void:
	var ids: Array = Venue.IDS + ["random"]
	GameSettings.venue = ids[(ids.find(GameSettings.venue) + 1) % ids.size()]
	_refresh()


func _toggle_entrances() -> void:
	GameSettings.entrances = not GameSettings.entrances
	_refresh()


func _toggle_items() -> void:
	GameSettings.items = not GameSettings.items
	_refresh()


func _cycle_interference() -> void:
	var steps: Array = GameSettings.INTERFERENCE_STEPS
	var i := steps.find(GameSettings.interference)
	GameSettings.interference = steps[(i + 1) % steps.size()]
	_refresh()


## Vs title matches: none, or one of the belts that fits the match type.
func _cycle_title() -> void:
	var choices := Titles.choices(GameSettings.match_type)
	var i := choices.find(GameSettings.title_match)
	GameSettings.title_match = choices[(i + 1) % choices.size()]
	_refresh()


func _refresh() -> void:
	var type := GameSettings.match_type
	_match_button.text = "Match:  %s" % GameSettings.MATCH_NAMES[type]
	for i in 4:
		_slot_buttons[i].text = "Player %d:  %s" % [i + 1, _slot_text(i)]
		_slot_buttons[i].visible = i < 2 or not (type == "gauntlet" or (type == "triple" and i == 3))
		_t_slot_buttons[i].text = "Player %d:  %s" % [i + 1, GameSettings.slots[i]]
	_t_size_button.text = "Entrants:  %d" % GameSettings.tournament_size
	var t_match := GameSettings.tournament_match
	_t_match_button.text = "Match:  %s" % ("Mixed" if t_match == "mixed" else GameSettings.MATCH_NAMES.get(t_match, t_match))
	_t_cpu_button.text = "Other entrants:  %s" % GameSettings.tournament_cpu
	if not Titles.choices(type).has(GameSettings.title_match):
		GameSettings.title_match = ""
	var belt := GameSettings.title_match
	_title_button.text = "Title:  %s" % ("None" if belt == "" else Titles.SHORT[belt])
	_title_button.visible = Titles.choices(type).size() > 1
	_entrants_button.text = "Entrants:  %d" % GameSettings.rumble_entrants
	if type == "gauntlet":
		_entrants_button.text = "Opponents:  %d" % (GameSettings.rumble_entrants - 1)
	if type == "chamber":
		_entrants_button.text = "Entrants:  %d" % mini(GameSettings.rumble_entrants, MatchRules.CHAMBER_PODS + 2)
	_entrants_button.visible = type in ["rumble", "gauntlet", "chamber"]
	_minutes_button.text = "Time limit:  %d min" % GameSettings.iron_minutes
	_minutes_button.visible = type == "iron"
	_rumble_cpu_button.text = "Other entrants:  %s" % GameSettings.rumble_cpu
	if type == "gauntlet":
		_rumble_cpu_button.text = "Other opponents:  %s" % GameSettings.rumble_cpu
	_rumble_cpu_button.visible = type in ["rumble", "gauntlet", "chamber"]
	_teams_button.text = "Teams:  %s" % ("P1 & P2 vs P3 & P4" if GameSettings.partners_together else "P1 & P3 vs P2 & P4")
	_teams_button.visible = type in ["tag", "tornado"]
	_items_button.text = "Items:  %s" % ("On" if GameSettings.items else "Off")
	_entrances_button.text = "Entrances:  %s" % ("On" if GameSettings.entrances else "Off")
	_entrances_button.visible = type != "backstage"
	_venue_button.text = "Venue:  %s" % Venue.display_name(GameSettings.venue)
	_venue_button.visible = type != "backstage"
	_t_venue_button.text = _venue_button.text
	var run_ins := "Interference:  " + ("Off" if GameSettings.interference == 0 else "%d%%" % GameSettings.interference)
	_interference_button.text = run_ins
	_interference_button.visible = Interference.ALLOWED.has(type)
	_t_interference_button.text = run_ins
	_pads_button.text = _pads_text()
	_t_pads_button.text = _pads_text()
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		_pads_label.text = "No controllers connected. The keyboard has room for Players 1 and 2 (3 and 4 need controllers)."
	else:
		var names: Array[String] = []
		for i in pads.size():
			names.append("Pad %d: %s" % [i + 1, Input.get_joy_name(pads[i])])
		_pads_label.text = "   ".join(names)


## What a slot's button says. Over the Top's Players 3 and 4 are Off or Human.
func _slot_text(slot: int) -> String:
	if GameSettings.mode == GameSettings.Mode.TOURNAMENT:
		return GameSettings.slots[slot]
	if slot >= 2 and GameSettings.match_type == "rumble" and GameSettings.slots[slot] != "Human":
		return "Off"
	return GameSettings.slot_type(slot)


## "Pads:  P1 = 1,  P3 = 2": which controller each human player is on.
func _pads_text() -> String:
	var humans := GameSettings.human_slots()
	if humans.size() <= 1:
		return "Pads:  any controller"
	var parts: Array[String] = []
	for slot in humans:
		parts.append("P%d = %d" % [slot + 1, GameSettings.pad_index(slot) + 1])
	return "Pads:  " + ",  ".join(parts)


# --- Building the UI in code (so it's all in one readable place) ---

func _page() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(440, 186)
	box.size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 8)  # Room for eight buttons.
	add_child(box)
	return box


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380 if parent is GridContainer else 400, 52 if parent is GridContainer else 50)
	b.add_theme_font_size_override("font_size", 28)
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
