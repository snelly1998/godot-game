extends Control
## Tournament mode's bracket: who's fighting who, who's gone through, and
## the bout that's up next. "Fight!" plays it (main.tscn comes back here
## when it's over). A bout with no humans in it can be watched or skipped.
## Once the final's won, the champion takes the screen.

@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var select_scene: String = "res://scenes/character_select.tscn"

const BOX := Vector2(250, 40)
const TOP := 120.0
const HEIGHT := 470.0
## The same colors as character select: Players 1 to 4.
const PLAYER_COLORS := [Color(1.0, 0.35, 0.3), Color(0.4, 0.65, 1.0), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25)]
const GOLD := Color(1.0, 0.8, 0.25)

var tournament: Tournament
## Where each box sits: _spots[r][p] is the middle of round r's p-th name
## (bout p / 2, top or bottom); the last entry is the champion's box.
var _spots: Array = []
var _status: Label
var _buttons: HBoxContainer
var _audio: Node


func _ready() -> void:
	tournament = GameSettings.tournament
	_audio = get_node_or_null("/root/Audio")
	if tournament == null:
		get_tree().change_scene_to_file.call_deferred(menu_scene)
		return
	var title := _label("TOURNAMENT", 42)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 8)
	title.size = Vector2(1280, 56)
	add_child(title)
	var sub := _label(_match_line(), 20)
	sub.add_theme_color_override("font_color", GOLD)
	sub.position = Vector2(0, 74)
	sub.size = Vector2(1280, 30)
	add_child(sub)
	_layout()
	_build_boxes()
	_status = _label("", 22)
	_status.position = Vector2(0, 600)
	_status.size = Vector2(1280, 34)
	add_child(_status)
	_buttons = HBoxContainer.new()
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.position = Vector2(0, 645)
	_buttons.size = Vector2(1280, 52)
	_buttons.add_theme_constant_override("separation", 20)
	add_child(_buttons)
	if tournament.is_over():
		_show_champion()
	else:
		_show_next()
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		_quit()


# --- The bracket ---

## Round headings along the top: "Quarter-finals: Steel Cage".
func _match_line() -> String:
	if tournament.match_type != "mixed":
		return "%d wrestlers   ·   %s" % [tournament.entrants.size(), GameSettings.MATCH_NAMES.get(tournament.match_type, tournament.match_type)]
	return "%d wrestlers   ·   a different match every round" % tournament.entrants.size()


func _layout() -> void:
	var rounds := tournament.rounds.size()
	var gap := (1280.0 - 80.0 - BOX.x * (rounds + 1)) / rounds
	var first: Array = []
	var n := tournament.entrants.size()
	for p in n:
		first.append(Vector2(40.0 + BOX.x / 2.0, TOP + HEIGHT * (p + 0.5) / n))
	_spots = [first]
	for r in range(1, rounds + 1):
		var x := 40.0 + BOX.x / 2.0 + r * (BOX.x + gap)
		var prev: Array = _spots[r - 1]
		var row: Array = []
		for p in prev.size() / 2:
			row.append(Vector2(x, (prev[p * 2].y + prev[p * 2 + 1].y) / 2.0))
		_spots.append(row)
	for r in rounds:
		var head := _label(tournament.round_name(r), 18)
		head.modulate = Color(1, 1, 1, 0.55)
		head.position = Vector2(_spots[r][0].x - BOX.x / 2.0, TOP - 30.0)
		head.size = Vector2(BOX.x, 24)
		if tournament.match_type == "mixed":
			head.text += ":  " + GameSettings.MATCH_NAMES.get(tournament.round_types[r], "")
		add_child(head)
	var crown := _label("Champion", 18)
	crown.add_theme_color_override("font_color", GOLD)
	crown.position = Vector2(_spots[rounds][0].x - BOX.x / 2.0, _spots[rounds][0].y - 54.0)
	crown.size = Vector2(BOX.x, 24)
	add_child(crown)


## One box per name: round r's p-th name is bout p / 2's top (even p) or bottom.
func _build_boxes() -> void:
	var now := tournament.current()
	for r in _spots.size():
		for p in _spots[r].size():
			var e := _entrant_at(r, p)
			var box := Panel.new()
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.1, 0.07, 0.16, 0.92)
			style.set_border_width_all(3)
			style.set_corner_radius_all(5)
			style.border_color = Color(1, 1, 1, 0.15)
			var playing_now: bool = r == tournament.stage and p / 2 == tournament.bout and not tournament.is_over() and r < tournament.rounds.size()
			var champ := r == tournament.rounds.size() and e >= 0
			if playing_now:
				style.border_color = GOLD
				style.set_border_width_all(4)
			elif champ:
				style.border_color = GOLD
				style.bg_color = Color(0.3, 0.22, 0.08)
			box.add_theme_stylebox_override("panel", style)
			box.size = BOX
			box.position = _spots[r][p] - BOX / 2.0
			add_child(box)
			var text := _label(_box_text(e), 18)
			text.size = BOX
			text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			if e >= 0 and tournament.is_human(e):
				text.add_theme_color_override("font_color", PLAYER_COLORS[int(tournament.entrants[e]["slot"]) % 4])
			if e >= 0 and r < tournament.rounds.size():
				var lost: bool = tournament.winners[r][p / 2] >= 0 and tournament.winners[r][p / 2] != e
				if lost:
					text.modulate = Color(1, 1, 1, 0.3)
			elif e < 0:
				text.modulate = Color(1, 1, 1, 0.3)
			box.add_child(text)
			if playing_now and e == now[p % 2]:
				_pulse(box)


## Who's in round r's p-th box (-1 = not decided yet).
func _entrant_at(r: int, p: int) -> int:
	if r == tournament.rounds.size():
		return tournament.champion
	return tournament.rounds[r][p / 2][p % 2]


func _box_text(e: int) -> String:
	if e < 0:
		return "?"
	var who := tournament.controller(e)
	return "%s   (%s)" % [tournament.entrant_name(e), who]


func _pulse(box: Control) -> void:
	var tween := create_tween().set_loops()
	tween.tween_property(box, "modulate", Color(1.25, 1.15, 0.9), 0.5)
	tween.tween_property(box, "modulate", Color.WHITE, 0.5)


## The lines joining each bout to the next round.
func _draw() -> void:
	if _spots.is_empty():
		return
	var line := Color(1, 1, 1, 0.25)
	for r in _spots.size() - 1:
		for b in _spots[r].size() / 2:
			var top: Vector2 = _spots[r][b * 2] + Vector2(BOX.x / 2.0, 0)
			var bottom: Vector2 = _spots[r][b * 2 + 1] + Vector2(BOX.x / 2.0, 0)
			var next: Vector2 = _spots[r + 1][b] - Vector2(BOX.x / 2.0, 0)
			var mid_x := (top.x + next.x) / 2.0
			var won: int = tournament.winners[r][b] if r < tournament.winners.size() else -1
			var lit := GOLD if won >= 0 else line
			draw_line(top, Vector2(mid_x, top.y), lit if won == _entrant_at(r, b * 2) else line, 2.0)
			draw_line(bottom, Vector2(mid_x, bottom.y), lit if won == _entrant_at(r, b * 2 + 1) else line, 2.0)
			draw_line(Vector2(mid_x, top.y), Vector2(mid_x, bottom.y), line, 2.0)
			draw_line(Vector2(mid_x, next.y), next, lit, 2.0)


# --- What's next ---

func _show_next() -> void:
	var pair := tournament.current()
	var round_name := tournament.round_name(tournament.stage)
	if not tournament.is_final():
		round_name += ", bout %d of %d" % [tournament.bout + 1, tournament.rounds[tournament.stage].size()]
	_status.text = "%s:   %s  vs  %s   ·   %s" % [round_name, _box_text(pair[0]), _box_text(pair[1]),
			GameSettings.MATCH_NAMES.get(tournament.bout_match_type(), tournament.bout_match_type())]
	var first: Button
	if tournament.has_human():
		first = _button("FIGHT!", _fight)
	else:
		first = _button("Watch", _fight)
		_button("Skip", _skip)
		if not _humans_left():
			_button("Skip to the end", _skip_all)
	_button("Quit tournament", _quit)
	first.grab_focus()
	if _audio:
		_audio.play_music("theme_menu")


func _humans_left() -> bool:
	for e in tournament.entrants.size():
		if tournament.is_human(e) and tournament.alive(e):
			return true
	return false


func _fight() -> void:
	GameSettings.mode = GameSettings.Mode.TOURNAMENT
	GameSettings.entrance_pending = true
	if _audio:
		_audio.play("ui_lock")
	if match_scene != "":  # Empty in tests.
		get_tree().change_scene_to_file(match_scene)


## A computer-only bout: toss a coin and move on.
func _skip() -> void:
	tournament.simulate()
	if _audio:
		_audio.play("ui_move")
	get_tree().reload_current_scene()


func _skip_all() -> void:
	while not tournament.is_over():
		tournament.simulate()
	get_tree().reload_current_scene()


func _quit() -> void:
	GameSettings.tournament = null
	GameSettings.mode = GameSettings.Mode.VS
	if _audio:
		_audio.play("ui_back")
	get_tree().change_scene_to_file(menu_scene)


# --- The champion ---

func _show_champion() -> void:
	var e := tournament.champion
	var id: String = tournament.entrants[e]["character"]
	_status.hide()
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.72)
	shade.size = Vector2(1280, 720)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	move_child(shade, _buttons.get_index())  # Under the buttons.
	var crown := _label("TOURNAMENT CHAMPION", 58)
	crown.theme_type_variation = &"Title"
	crown.add_theme_color_override("font_color", GOLD)
	crown.position = Vector2(0, 110)
	crown.size = Vector2(1280, 70)
	shade.add_child(crown)
	if Roster.has(id):
		var frame := AtlasTexture.new()
		frame.atlas = Roster.sheet(id)
		frame.region = WrestlerView.frame_region(frame.atlas, 0)
		var portrait := TextureRect.new()
		portrait.texture = frame
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		portrait.size = Vector2(260, 260)
		portrait.position = Vector2(510, 190)
		shade.add_child(portrait)
	var name_label := _label(_box_text(e), 40)
	name_label.position = Vector2(0, 460)
	name_label.size = Vector2(1280, 56)
	shade.add_child(name_label)
	var again := _button("Run it back", _run_it_back)
	_button("Main menu", _quit)
	again.grab_focus()
	if _audio:
		_audio.play_music(Roster.theme(id), 0.4)
		_audio.crowd("cheer")


## A fresh bracket with the same players and settings (pick again first).
func _run_it_back() -> void:
	GameSettings.tournament = null
	GameSettings.mode = GameSettings.Mode.TOURNAMENT
	get_tree().change_scene_to_file(select_scene)


# --- Building the UI in code (like the menu) ---

func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(240, 50)
	b.add_theme_font_size_override("font_size", 24)
	b.pressed.connect(action)
	_buttons.add_child(b)
	return b


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l
