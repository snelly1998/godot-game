extends Control
## Title menu: pick Story, Career, Training, Vs or Tournament, set up the players,
## then on to character select.
## Works with mouse, keyboard (arrows + Enter) and gamepad (d-pad + A),
## because Godot buttons handle focus for us.

## Training and Vs both go to character select, which then starts the match.
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"
@export_file("*.tscn") var settings_scene: String = "res://scenes/settings.tscn"
@export_file("*.tscn") var creator_scene: String = "res://scenes/creator.tscn"
@export_file("*.tscn") var career_scene: String = "res://scenes/career.tscn"
@export_file("*.tscn") var highlights_scene: String = "res://scenes/highlights.tscn"
@export_file("*.tscn") var designer_scene: String = "res://scenes/designer.tscn"
## Story mode skips character select: you play the story's hero.
@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"

## What each title menu button is for (shown under the menu as the cursor moves).
const MAIN_HINTS := {
	"Story": "Road to Rasslemadness: 22 chapters, one after another.",
	"Career": "Make your name over the years: shows every month, belts, rivals.",
	"Training": "Practice your moves on a punching bag.",
	"Vs": "Up to four players, any match type, humans or CPUs.",
	"Tournament": "4 or 8 wrestlers in a bracket. Win them all to take it.",
	"Create a Wrestler": "Make your own wrestler: look, gear, moves and entrance.",
	"Ring & Belts": "Design your own ring and title belts.",
	"Highlights": "Watch the replays you saved.",
	"Settings": "Game speed, sound, display, controls and match defaults.",
	"Quit": "Back to the desktop.",
}
## Who each story chapter is against (a Roster id, or "crew" / "royale"), for its card.
const CHAPTER_FOES := ["crew", "hank", "hustle", "digger", "clover", "crew", "silas", "rex", "jacques",
		"mangler", "santos", "johnny", "clint", "hayden", "brent", "rayo", "boulder", "duke", "ronan",
		"shay", "mcmann", "royale"]
const CREW_SHEET := "res://art/thug_tank.png"
## The Vs page's match types that MatchRules.GOALS doesn't explain.
const MATCH_HINTS := {
	"standard": "One fall: pin them or make them tap. Count-outs and DQs apply.",
	"tag": "Two on two. Tag your partner on the apron to swap in. One fall wins it.",
	"rumble": "Wrestlers come out one at a time. Throw them over the top rope; the last one left wins.",
	"cash": "A briefcase hangs over the ring. Bring in a ladder, climb it and pull it down.",
	"cage": "Pin them, make them tap, or climb over the wall or out of the door to win.",
	"backstage": "Fight among the crates and road cases out the back. Weapons everywhere.",
	"shed": "A roofed cell around the ring. Get out through the door, climb the wall, fight on the roof.",
}
const ROW_SIZE := Vector2(560, 42)
const SETTINGS_HELP := "Up / Down: pick a setting     Left / Right: change it     Esc: back"
const PLAYER_COLORS := [Color(0.3, 0.6, 1.0), Color(1.0, 0.35, 0.3), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25)]

var _main_page: VBoxContainer
var _vs_page: Control
var _story_page: GridContainer
var _tournament_page: Control
var _title: Label
var _sub: Label
var _heading: Label
var _hint: Label
var _match_hint: Label
var _t_match_hint: Label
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
var _vs_order: Array[Button] = []         ## Top to bottom, for the pad cursor (left column, then right).
var _t_order: Array[Button] = []


func _ready() -> void:
	_title = _label("WRESTLING PLATFORM FIGHTER", 64)
	_title.theme_type_variation = &"Title"
	_title.position = Vector2(0, 34)
	_title.size = Vector2(1280, 90)
	add_child(_title)
	_sub = _label("SMASH-STYLE BRAWLING WITH SUPLEXES", 22)
	_sub.add_theme_color_override("font_color", UiStyle.GOLD)
	_sub.position = Vector2(0, 124)
	_sub.size = Vector2(1280, 40)
	add_child(_sub)
	_heading = _label("", 56)
	_heading.theme_type_variation = &"Title"
	_heading.position = Vector2(0, 26)
	_heading.size = Vector2(1280, 80)
	add_child(_heading)
	_add_poster_wrestlers()

	_main_page = _page()
	_button(_main_page, "Story", _show_story)
	_button(_main_page, "Career", func():
		GameSettings.mode = GameSettings.Mode.CAREER
		LoadingScreen.go(self, career_scene))
	_button(_main_page, "Training", _on_training)
	_button(_main_page, "Vs", _show_vs)
	_button(_main_page, "Tournament", _show_tournament)
	_button(_main_page, "Create a Wrestler", func(): LoadingScreen.go(self, creator_scene))
	_button(_main_page, "Ring & Belts", func(): get_tree().change_scene_to_file(designer_scene))
	_button(_main_page, "Highlights", func(): get_tree().change_scene_to_file(highlights_scene))
	_button(_main_page, "Settings", func(): get_tree().change_scene_to_file(settings_scene))
	_button(_main_page, "Quit", func(): get_tree().quit())
	_main_page.add_theme_constant_override("separation", 5)  # Ten buttons: a bit tighter, and higher up,
	_main_page.position.y = 160                            # clear of the hint underneath.
	for b: Button in _main_page.get_children():
		b.custom_minimum_size.y = 38
		b.focus_entered.connect(func(): _hint.text = MAIN_HINTS.get(b.text, ""))
		b.mouse_entered.connect(func(): _hint.text = MAIN_HINTS.get(b.text, ""))
	_hint = _label("", 20)
	_hint.add_theme_color_override("font_color", UiStyle.GOLD.lerp(UiStyle.TEXT, 0.5))
	_hint.position = Vector2(0, 612)
	_hint.size = Vector2(1280, 30)
	add_child(_hint)

	# Story: a card for each chapter (three columns of them), with who it's against.
	_story_page = GridContainer.new()
	_story_page.columns = 3
	_story_page.position = Vector2(28, 118)
	_story_page.add_theme_constant_override("h_separation", 12)
	_story_page.add_theme_constant_override("v_separation", 6)
	add_child(_story_page)
	# Chapters unlock one at a time: beat one to open the next.
	for i in StoryMode.CHAPTER_NAMES.size():
		_chapter_card(i)
	var back := _button(_story_page, "Back", _show_main)
	back.custom_minimum_size = Vector2(400, 58)
	back.add_theme_font_size_override("font_size", 22)

	# Vs: the match on the left, the players on the right. Each row shows its
	# setting; Left / Right (or a click) changes it. Rows that don't apply to
	# the match type are hidden.
	_vs_page = Control.new()
	add_child(_vs_page)
	var left := _column(_vs_page, Vector2(70, 124))
	var right := _column(_vs_page, Vector2(650, 124))
	_match_button = _row(left, "Match", _cycle_match)
	_match_hint = _match_text(left)
	_title_button = _row(left, "Title", _cycle_title)
	_entrants_button = _row(left, "Entrants", _cycle_entrants)
	_minutes_button = _row(left, "Time limit", _cycle_minutes)
	_rumble_cpu_button = _row(left, "Other entrants", _cycle_rumble_cpu)
	_teams_button = _row(left, "Teams", _toggle_teams)
	_venue_button = _row(left, "Venue", _cycle_venue)
	_items_button = _row(left, "Items", _toggle_items)
	_entrances_button = _row(left, "Entrances", _toggle_entrances)
	_interference_button = _row(left, "Interference", _cycle_interference)
	for i in 4:
		_slot_buttons.append(_row(right, "Player %d" % (i + 1), _cycle_slot.bind(i), PLAYER_COLORS[i]))
	_pads_button = _row(right, "Pads", _swap_pads)
	_big_button(right, "FIGHT!", _on_fight)
	var vs_back := _button(right, "Back", _show_main)
	vs_back.custom_minimum_size = ROW_SIZE
	_vs_order.assign(left.get_children().filter(func(c): return c is Button) + right.get_children().filter(func(c): return c is Button))

	# Tournament: 4 or 8 in a bracket, one-on-one, winners go through.
	_tournament_page = Control.new()
	add_child(_tournament_page)
	var t_left := _column(_tournament_page, Vector2(70, 124))
	var t_right := _column(_tournament_page, Vector2(650, 124))
	_t_size_button = _row(t_left, "Entrants", _cycle_tournament_size)
	_t_match_button = _row(t_left, "Match", _cycle_tournament_match)
	_t_match_hint = _match_text(t_left)
	_t_cpu_button = _row(t_left, "Other entrants", _cycle_tournament_cpu)
	_t_venue_button = _row(t_left, "Venue", _cycle_venue)
	_t_interference_button = _row(t_left, "Interference", _cycle_interference)
	for i in 4:
		_t_slot_buttons.append(_row(t_right, "Player %d" % (i + 1), _cycle_slot.bind(i), PLAYER_COLORS[i]))
	_t_pads_button = _row(t_right, "Pads", _swap_pads)
	_big_button(t_right, "START!", _on_tournament)
	var t_back := _button(t_right, "Back", _show_main)
	t_back.custom_minimum_size = ROW_SIZE
	_t_order.assign(t_left.get_children().filter(func(c): return c is Button) + t_right.get_children().filter(func(c): return c is Button))

	_pads_label = _label("", 18)
	_pads_label.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	_pads_label.position = Vector2(0, 652)
	_pads_label.size = Vector2(1280, 30)
	add_child(_pads_label)
	Input.joy_connection_changed.connect(func(_id, _connected): _refresh())

	_refresh()
	_show_main()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_menu_music()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and (_vs_page.visible or _story_page.visible or _tournament_page.visible):
		_show_main()


# --- Pages ---

## Hide every page (and the title, for the inner pages), ready to show one.
func _clear_pages(inner: bool) -> void:
	_main_page.hide()
	_vs_page.hide()
	_story_page.hide()
	_tournament_page.hide()
	_title.visible = not inner
	_sub.visible = not inner
	_heading.visible = inner
	_hint.text = ""
	for p in _portraits:
		p.visible = not inner  # The inner pages need the room.
	if is_inside_tree() and get_node_or_null("/root/UiFx"):
		get_node("/root/UiFx").fade_in(0.14)


func _show_main() -> void:
	_clear_pages(false)
	_main_page.show()
	(_main_page.get_child(0) as Button).grab_focus()


func _show_vs() -> void:
	GameSettings.mode = GameSettings.Mode.VS
	if GameSettings.slots[1] == "Off":
		GameSettings.slots[1] = "CPU Normal"  # (Only a tournament can leave Player 2 out.)
	_refresh()
	_clear_pages(true)
	_heading.text = "VS"
	_hint.text = SETTINGS_HELP
	_vs_page.show()
	_slot_buttons[0].grab_focus()


func _show_tournament() -> void:
	GameSettings.mode = GameSettings.Mode.TOURNAMENT
	_refresh()
	_clear_pages(true)
	_heading.text = "TOURNAMENT"
	_hint.text = SETTINGS_HELP
	_tournament_page.show()
	_t_size_button.grab_focus()


func _show_story() -> void:
	_clear_pages(true)
	_heading.text = "ROAD TO RASSLEMADNESS"
	_story_page.show()
	(_story_page.get_child(0) as Button).grab_focus()


func _on_story(chapter: int) -> void:
	GameSettings.mode = GameSettings.Mode.STORY
	GameSettings.story_chapter = chapter
	GameSettings.story_retry = false
	LoadingScreen.go(self, match_scene)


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


func _cycle_tournament_size(_step := 1) -> void:
	GameSettings.tournament_size = 4 if GameSettings.tournament_size == 8 else 8
	_refresh()


## The next (or, with step -1, the last) of `list` after `current`.
static func _stepped(list: Array, current: Variant, step: int) -> Variant:
	return list[posmod(list.find(current) + step, list.size())]


## Every one-on-one match type, then "mixed" (a different one each round).
func _cycle_tournament_match(step := 1) -> void:
	var types: Array = Tournament.one_on_one_types()
	types.append("mixed")
	GameSettings.tournament_match = _stepped(types, GameSettings.tournament_match, step)
	_refresh()


func _cycle_tournament_cpu(step := 1) -> void:
	GameSettings.tournament_cpu = _stepped(GameSettings.CPU_TYPES, GameSettings.tournament_cpu, step)
	_refresh()


## Each slot cycles Human -> CPU Easy -> CPU Normal -> CPU Hard -> Human.
## Players 3 and 4 cycle Off -> Human -> CPU Easy -> ... (a tag match,
## Triple Threat (Player 3) and Four Corners skip Off; Over the Top only has Off and Human, the rest come from "Other entrants").
## In a tournament Player 2 can be Off too.
func _cycle_slot(slot: int, step := 1) -> void:
	var tournament := GameSettings.mode == GameSettings.Mode.TOURNAMENT
	var types: Array = GameSettings.EXTRA_SLOT_TYPES if slot >= 2 or (tournament and slot == 1) else GameSettings.SLOT_TYPES
	if not tournament and slot >= 2 and GameSettings.match_type == "rumble":
		types = ["Off", "Human"]
	var next := posmod(types.find(_slot_text(slot)) + step, types.size())
	if types[next] == "Off" and slot < GameSettings.players_needed() and not tournament:
		next = posmod(next + step, types.size())  # A tag match, Tornado Tag, Triple Threat or Four Corners can't leave them out.
	GameSettings.slots[slot] = types[next]
	_refresh()


func _cycle_match(step := 1) -> void:
	GameSettings.match_type = _stepped(GameSettings.MATCH_TYPES, GameSettings.match_type, step)
	_refresh()


func _cycle_entrants(step := 1) -> void:
	GameSettings.rumble_entrants = _stepped([4, 6, 8], GameSettings.rumble_entrants, step)
	_refresh()


func _cycle_minutes(step := 1) -> void:
	GameSettings.iron_minutes = _stepped(GameSettings.IRON_MINUTES, GameSettings.iron_minutes, step)
	_refresh()


func _cycle_rumble_cpu(step := 1) -> void:
	GameSettings.rumble_cpu = _stepped(GameSettings.CPU_TYPES, GameSettings.rumble_cpu, step)
	_refresh()


func _toggle_teams(_step := 1) -> void:
	GameSettings.partners_together = not GameSettings.partners_together
	_refresh()


func _swap_pads(_step := 1) -> void:
	GameSettings.swap_pads()
	_refresh()


func _cycle_venue(step := 1) -> void:
	GameSettings.venue = _stepped(Venue.IDS + ["random"], GameSettings.venue, step)
	_refresh()


func _toggle_entrances(_step := 1) -> void:
	GameSettings.entrances = not GameSettings.entrances
	_refresh()


func _toggle_items(_step := 1) -> void:
	GameSettings.items = not GameSettings.items
	_refresh()


func _cycle_interference(step := 1) -> void:
	GameSettings.interference = _stepped(GameSettings.INTERFERENCE_STEPS, GameSettings.interference, step)
	_refresh()


## Vs title matches: none, or one of the belts that fits the match type.
func _cycle_title(step := 1) -> void:
	GameSettings.title_match = _stepped(Titles.choices(GameSettings.match_type), GameSettings.title_match, step)
	_refresh()


func _refresh() -> void:
	var type := GameSettings.match_type
	_set_row(_match_button, GameSettings.MATCH_NAMES[type])
	_match_hint.text = _match_help(type)
	for i in 4:
		_set_row(_slot_buttons[i], _slot_text(i))
		_slot_buttons[i].visible = i < 2 or not (type == "gauntlet" or (type == "triple" and i == 3))
		_set_row(_t_slot_buttons[i], GameSettings.slots[i])
	_set_row(_t_size_button, str(GameSettings.tournament_size))
	var t_match := GameSettings.tournament_match
	_set_row(_t_match_button, "Mixed" if t_match == "mixed" else GameSettings.MATCH_NAMES.get(t_match, t_match))
	_t_match_hint.text = "A different match type every round." if t_match == "mixed" else _match_help(t_match)
	_set_row(_t_cpu_button, GameSettings.tournament_cpu)
	if not Titles.choices(type).has(GameSettings.title_match):
		GameSettings.title_match = ""
	var belt := GameSettings.title_match
	_set_row(_title_button, "None" if belt == "" else Titles.SHORT[belt])
	_title_button.visible = Titles.choices(type).size() > 1
	_set_row(_entrants_button, str(GameSettings.rumble_entrants), "Entrants")
	if type == "gauntlet":
		_set_row(_entrants_button, str(GameSettings.rumble_entrants - 1), "Opponents")
	if type == "chamber":
		_set_row(_entrants_button, str(mini(GameSettings.rumble_entrants, MatchRules.CHAMBER_PODS + 2)))
	_entrants_button.visible = type in ["rumble", "gauntlet", "chamber"]
	_set_row(_minutes_button, "%d min" % GameSettings.iron_minutes)
	_minutes_button.visible = type == "iron"
	_set_row(_rumble_cpu_button, GameSettings.rumble_cpu, "Other opponents" if type == "gauntlet" else "Other entrants")
	_rumble_cpu_button.visible = type in ["rumble", "gauntlet", "chamber"]
	_set_row(_teams_button, "P1 & P2 vs P3 & P4" if GameSettings.partners_together else "P1 & P3 vs P2 & P4")
	_teams_button.visible = type in ["tag", "tornado"]
	_set_row(_items_button, "On" if GameSettings.items else "Off")
	_set_row(_entrances_button, "On" if GameSettings.entrances else "Off")
	_entrances_button.visible = type != "backstage"
	_set_row(_venue_button, Venue.display_name(GameSettings.venue))
	_venue_button.visible = type != "backstage"
	_set_row(_t_venue_button, Venue.display_name(GameSettings.venue))
	var run_ins := "Off" if GameSettings.interference == 0 else "%d%%" % GameSettings.interference
	_set_row(_interference_button, run_ins)
	_interference_button.visible = Interference.ALLOWED.has(type)
	_set_row(_t_interference_button, run_ins)
	_set_row(_pads_button, _pads_text())
	_set_row(_t_pads_button, _pads_text())
	_chain(_vs_order)
	_chain(_t_order)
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


## "P1 = 1,  P3 = 2": which controller each human player is on.
func _pads_text() -> String:
	var humans := GameSettings.human_slots()
	if humans.size() <= 1:
		return "Any controller"
	var parts: Array[String] = []
	for slot in humans:
		parts.append("P%d = %d" % [slot + 1, GameSettings.pad_index(slot) + 1])
	return ",  ".join(parts)


# --- Building the UI in code (so it's all in one readable place) ---

func _page() -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = Vector2(440, 176)
	box.size = Vector2(400, 0)
	box.add_theme_constant_override("separation", 8)  # Room for eight buttons.
	add_child(box)
	return box


func _column(parent: Control, at: Vector2) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.position = at
	box.size = Vector2(ROW_SIZE.x, 0)
	box.add_theme_constant_override("separation", 6)
	parent.add_child(box)
	return box


func _button(parent: Control, text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(380 if parent is GridContainer else 400, 52 if parent is GridContainer else 50)
	b.add_theme_font_size_override("font_size", 28)
	b.pressed.connect(action)
	parent.add_child(b)
	return b


## A setting: its name on the left, "<  value  >" on the right. A press (or
## Right) steps it on, Left steps it back. `action` takes the step (+1 / -1).
func _row(parent: Control, name: String, action: Callable, color := UiStyle.TEXT_DIM) -> Button:
	var b := Button.new()
	b.custom_minimum_size = ROW_SIZE
	b.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(func(): action.call(1))
	b.gui_input.connect(func(event: InputEvent):
		for dir in [["ui_right", 1], ["ui_left", -1]]:
			if event.is_action_pressed(dir[0], true):
				action.call(dir[1])
				b.accept_event())
	var label := Label.new()
	label.name = "Name"
	label.text = name
	label.position = Vector2(20, 0)
	label.size = Vector2(ROW_SIZE.x * 0.45, ROW_SIZE.y)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 0)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(label)
	b.focus_entered.connect(func(): label.add_theme_color_override("font_color", UiStyle.INK))
	b.focus_exited.connect(func(): label.add_theme_color_override("font_color", color))
	parent.add_child(b)
	return b


## A line or two under the Match row saying how that match is won.
func _match_text(parent: Control) -> Label:
	var l := _label("", 18)
	l.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	l.add_theme_constant_override("outline_size", 4)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.custom_minimum_size = Vector2(ROW_SIZE.x, 50)
	parent.add_child(l)
	return l


static func _match_help(type: String) -> String:
	return MATCH_HINTS.get(type, String(MatchRules.GOALS.get(type, "")).get_slice(": ", 1))


## Show a row's value (and, if given, rename the row).
func _set_row(row: Button, value: String, name := "") -> void:
	row.text = "<   %s   >" % value
	if name != "":
		(row.get_node("Name") as Label).text = name


## FIGHT! / START!: a tall gold-edged button under the players.
func _big_button(parent: Control, text: String, action: Callable) -> Button:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0, 14)
	parent.add_child(gap)
	var b := _button(parent, text, action)
	b.custom_minimum_size = Vector2(ROW_SIZE.x, 64)
	b.add_theme_font_size_override("font_size", 36)
	b.add_theme_font_override("font", UiStyle.TITLE_FONT)
	return b


## Up and Down walk the visible rows in order, both columns as one list;
## Left and Right are kept for changing a row.
func _chain(order: Array[Button]) -> void:
	var shown := order.filter(func(b: Button): return b.visible)
	for i in shown.size():
		var b: Button = shown[i]
		b.focus_neighbor_top = b.get_path_to(shown[posmod(i - 1, shown.size())])
		b.focus_neighbor_bottom = b.get_path_to(shown[(i + 1) % shown.size()])
		b.focus_neighbor_left = b.get_path()
		b.focus_neighbor_right = b.get_path()


## A story chapter's card: number and name, who it's against (their face),
## or a padlock until the chapter before is beaten.
func _chapter_card(i: int) -> void:
	var open := i + 1 <= GameSettings.story_unlocked
	var b := _button(_story_page, "%d. %s" % [i + 1, StoryMode.CHAPTER_NAMES[i] if open else "LOCKED"], _on_story.bind(i + 1))
	b.custom_minimum_size = Vector2(400, 58)
	b.add_theme_font_size_override("font_size", 22)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not open
	b.expand_icon = open
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.add_theme_constant_override("h_separation", 12)
	var foe: String = CHAPTER_FOES[i] if i < CHAPTER_FOES.size() else ""
	var vs := Label.new()
	vs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vs.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vs.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	vs.position = Vector2(180, 4)
	vs.size = Vector2(206, 50)
	vs.add_theme_font_size_override("font_size", 15)
	vs.add_theme_constant_override("outline_size", 0)
	b.add_child(vs)
	if not open:
		b.icon = _padlock()
		vs.text = "Beat chapter %d" % i
		vs.add_theme_color_override("font_color", Color(1, 1, 1, 0.3))
		return
	if foe == "crew":
		b.icon = UiStyle.portrait(load(CREW_SHEET), UiStyle.HEAD)
		vs.text = "vs THE CREW"
	elif foe == "royale":
		b.icon = UiStyle.portrait(load(StoryMode.HERO["sheet"]), UiStyle.HEAD)
		vs.text = "vs EVERYONE"
	elif Roster.has(foe):
		b.icon = UiStyle.portrait(Roster.sheet(foe), UiStyle.HEAD)
		vs.text = "vs " + String(Roster.info(foe).get("tag", foe)).to_upper()
	if i + 1 == GameSettings.story_unlocked and i + 1 < StoryMode.CHAPTER_NAMES.size():
		vs.text = "NEXT  ·  " + vs.text
		vs.add_theme_color_override("font_color", UiStyle.GOLD)
	else:
		vs.add_theme_color_override("font_color", UiStyle.TEXT_DIM)
	b.focus_entered.connect(func(): vs.add_theme_color_override("font_color", UiStyle.INK))
	b.focus_exited.connect(func():
		var next := i + 1 == GameSettings.story_unlocked
		vs.add_theme_color_override("font_color", UiStyle.GOLD if next else UiStyle.TEXT_DIM))


## A little pixel padlock for locked chapters.
static func _padlock() -> Texture2D:
	var img := Image.create(12, 12, false, Image.FORMAT_RGBA8)
	var c := Color(1, 1, 1, 0.35)
	img.fill_rect(Rect2i(3, 0, 6, 1), c)
	img.fill_rect(Rect2i(2, 1, 1, 4), c)
	img.fill_rect(Rect2i(9, 1, 1, 4), c)
	img.fill_rect(Rect2i(1, 5, 10, 7), c)
	img.fill_rect(Rect2i(5, 7, 2, 3), Color(0, 0, 0, 0))
	img.resize(24, 24, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 10)
	return l


## A face on the left and a heel on the right of the title menu, picked at
## random from the roster each time, each over their name.
func _add_poster_wrestlers() -> void:
	var faces: Array = []
	var heels: Array = []
	for id in Roster.ORDER:
		(heels if Roster.alignment(id) == "heel" else faces).append(id)
	var picks := [faces.pick_random() if not faces.is_empty() else "", heels.pick_random() if not heels.is_empty() else ""]
	for side in 2:
		var id: String = picks[side]
		if id == "":
			continue
		var holder := Control.new()
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.position = Vector2(110 if side == 0 else 930, 190)
		holder.size = Vector2(240, 420)
		add_child(holder)
		var glow := _Spot.new()
		glow.size = holder.size
		glow.color = Color(0.45, 0.75, 1.0) if side == 0 else Color(1.0, 0.4, 0.35)
		holder.add_child(glow)
		var pic := UiStyle.picture(UiStyle.portrait(Roster.sheet(id)), Vector2(180, 360))
		pic.position = Vector2(30, 0)
		pic.flip_h = side == 1
		holder.add_child(pic)
		var name := _label(String(Roster.info(id)["name"]).to_upper(), 24)
		name.position = Vector2(-20, 360)
		name.size = Vector2(280, 32)
		holder.add_child(name)
		var align := _label("FACE" if side == 0 else "HEEL", 16)
		align.add_theme_color_override("font_color", glow.color)
		align.position = Vector2(-20, 388)
		align.size = Vector2(280, 24)
		holder.add_child(align)
		_portraits.append(holder)


## A soft pool of light on the floor under a poster wrestler.
class _Spot extends Control:
	var color := Color.WHITE

	func _draw() -> void:
		var center := Vector2(size.x / 2.0, 350)
		for k in 6:
			var r := 110.0 - k * 16.0
			draw_set_transform(center, 0.0, Vector2(1.0, 0.22))
			draw_circle(Vector2.ZERO, r, Color(color, 0.05 + k * 0.025))
		draw_set_transform(Vector2.ZERO)
