extends Control
## Character select: shown after the menu, before the match.
##
## The cards come in two sections, Faces on top and Heels under them (each
## wrestler's Roster.alignment). Each human player moves their cursor with
## left/right (and up/down between rows) and locks in with
## jump or strike. Heavy changes their outfit (or click their picture in your
## panel), and Taunt their manager (or click "Manager:" in the panel): their
## wrestler's own by default (scripts/managers.gd), nobody, or anyone else. Grab un-picks (or, if you haven't picked, goes back to the
## menu). The last card is Random: you get someone at random when the match
## starts. Once the first human player has picked, they pick for each CPU in
## turn (the CPU's cursor starts on Random, so just lock in to keep it random).
## In Training only Player 1 picks.
## Up to four players pick at once (players 3 and 4 on controllers 3 and 4).
## You can also click (or tap) a wrestler to pick them for Player 1.
## Once everyone has picked, the match starts (or, in a tournament, the bracket).

@export_file("*.tscn") var match_scene: String = "res://scenes/main.tscn"
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export_file("*.tscn") var bracket_scene: String = "res://scenes/bracket.tscn"

const CARD_MAX := Vector2(220, 400)
const ROW_WIDTH := 1212.0       ## Leaves room on the left for "FACES" / "HEELS" (on their side).
const CARDS_TOP := 70.0         ## The sections fit between the title and the info panels
const CARDS_BOTTOM := 394.0     ## (with room above each row for the P1 / CPU tags).
const ROW_GAP := 30.0
## The part of each sheet's first frame a card shows: just the wrestler,
## standing, cut out of the empty space around them so they're drawn big.
const PICTURE := Rect2(12, 0, 24, 48)
## Too many wrestlers for full-height cards that are big enough to see: the
## cards show them from the waist up instead, two rows at a time, and the
## rows scroll (following the cursor, or the mouse wheel, or a finger drag).
const CLOSE_PICTURE := Rect2(12, 1, 24, 24)
const MIN_CARD := 118.0         ## Narrower than this and the grid scrolls instead.
const SCROLL_GAP := 10.0
const TAG_ROOM := 28.0          ## Above the top row, for the P1 / CPU tags.
var _picture := PICTURE
var _grid: Control              ## Holds the cards; slides up and down when they scroll.
var _view: Control              ## The window the grid shows through.
var _scroll := 0.0
var _scroll_target := 0.0
var _scroll_max := 0.0
var _thumb: ColorRect           ## The scroll bar on the right (scrolling grids only).
var _press_at := Vector2.ZERO   ## Where a click or touch on the grid started...
var _dragged := false           ## ...and whether it's turned into a drag (no pick, then).
const SMALL_CARD := 150.0       ## Narrower cards than this get thinner borders and padding.
var _card := CARD_MAX           ## Shrinks to fit a big roster.
var _card_gap := 30.0
var _order: Array[int] = []     ## Card indices as they're laid out: faces, heels, then Random.
var _rows: Array = []           ## Each row of cards on screen (Array[int] of card indices), top to bottom.
const PLAYER_COLORS := [Color(1.0, 0.35, 0.3), Color(0.4, 0.65, 1.0), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25)]

## Indexed by slot (Player 1 to 4).
var _cursor: Array[int] = [0, 1, 2, 3]
var _ready_flags: Array[bool] = [false, false, false, false]
var _outfit: Array[int] = [0, 0, 0, 0]     ## The outfit each cursor's wrestler wears (Roster.outfit_sheet).
var _manager: Array[String] = ["auto", "auto", "auto", "auto"]  ## Each slot's manager pick (Managers.AUTO, "" or an id).
var _picking: Array[bool] = [true, true, true, true]   ## false for a CPU (or the training bag).
var _cpu: Array[bool] = [false, false, false, false]   ## A CPU someone picks for (not the training bag).
var _chooser := -1                         ## The human who picks for the CPUs (-1: no humans).
var _players: Array[int] = []              ## The slots on this screen, in order.
var _compact := false                      ## Three or four players: smaller info panels.
var _cards: Array[Panel] = []
var _cursor_tags: Array[Label] = []        ## Indexed by slot (null when not on screen).
var _info: Array[Dictionary] = []          ## Labels/bars for each slot's panel.
var _status: Label
var _starting := false
var _audio: Node                           ## The Audio autoload (null in some tests).
var _ids: Array = []                       ## Everyone to pick from (Roster.ids(): built-ins, then made-up ones).
var _random := 0                           ## The Random card's index (after everyone in _ids).


func _ready() -> void:
	_ids = Roster.ids()
	_random = _ids.size()
	for i in 4:
		_manager[i] = GameSettings.managers[i]
	var training := GameSettings.mode == GameSettings.Mode.TRAINING
	if training:
		_players.assign([0, 1])
	else:
		_players = GameSettings.active_slots()
	_compact = _players.size() > 2
	for i in _players:
		if i == 1 and training:
			_picking[i] = false
		elif GameSettings.cpu_difficulty(i) != "":
			_picking[i] = false
			_cpu[i] = true
			_cursor[i] = _random
		else:
			_cursor[i] = maxi(_ids.find(GameSettings.characters[i]), 0)
			if _ids[_cursor[i]] == GameSettings.characters[i]:
				_outfit[i] = GameSettings.outfits[i]  # Wearing what they had on last time.
			if _chooser < 0:
				_chooser = i
	if _chooser < 0:
		for i in _players:  # All CPUs: nobody to pick for them, so they're random.
			_ready_flags[i] = true

	var title := _label("CHOOSE YOUR WRESTLER", 32)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 4)
	title.size = Vector2(1280, 44)
	add_child(title)
	_view = Control.new()
	_view.position = Vector2(0, CARDS_TOP - TAG_ROOM)
	_view.size = Vector2(1280, CARDS_BOTTOM - CARDS_TOP + TAG_ROOM)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_grid = Control.new()
	_grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(_grid)
	_lay_out_cards()
	_cursor_tags.resize(4)
	_info.resize(4)
	for k in _players.size():
		var i := _players[k]
		var t := _label("P%d" % (i + 1), 18)
		t.add_theme_color_override("font_color", UiStyle.INK)
		t.add_theme_constant_override("outline_size", 0)
		t.add_theme_stylebox_override("normal", _pill(PLAYER_COLORS[i]))
		t.size = Vector2(60, 26)
		_grid.add_child(t)
		_cursor_tags[i] = t
		var pos := Vector2(20 + k * 315, 422) if _compact else Vector2(70 + k * 600, 414)
		_info[i] = _add_info_panel(i, k, pos, training and i == 1)

	_status = _label("", 20)
	_status.modulate = Color(1, 1, 1, 0.7)
	_status.position = Vector2(0, 662)
	_status.size = Vector2(1280, 30)
	add_child(_status)
	_refresh()
	if _chooser >= 0:
		_follow(_target(_chooser))
	_scroll = _scroll_target
	_grid.position.y = -_scroll
	# Each wrestler's entrance music plays while you're on them.
	_audio = get_node_or_null("/root/Audio")
	if _audio:
		_audio.announce("choose")
		_play_theme(_cursor[0])
	if _chooser < 0:
		_maybe_start.call_deferred()  # All CPUs: nobody to wait for.


func _process(delta: float) -> void:
	if not is_equal_approx(_scroll, _scroll_target):
		_scroll = lerpf(_scroll, _scroll_target, minf(1.0, delta * 14.0))
		if absf(_scroll - _scroll_target) < 0.5:
			_scroll = _scroll_target
		_grid.position.y = -_scroll
		_place_thumb()
	if _starting:
		return
	for h in _players:
		if not _picking[h]:
			continue
		var p := "p%d_" % (h + 1)
		var chain := _chain(h)
		var i := _target(h)  # Whose cursor h moves: their own, or a CPU's.
		if i >= 0:
			if Input.is_action_just_pressed(p + "left"):
				_move(i, -1)
			elif Input.is_action_just_pressed(p + "right"):
				_move(i, 1)
			elif Input.is_action_just_pressed(p + "down") and _rows.size() > 1:
				_move_row(i, 1)
			elif Input.is_action_just_pressed(p + "up") and _rows.size() > 1:
				_move_row(i, -1)
			elif Input.is_action_just_pressed(p + "jump") or Input.is_action_just_pressed(p + "attack"):
				_pick(i)
			elif Input.is_action_just_pressed(p + "heavy"):
				_next_outfit(i)
			elif Input.is_action_just_pressed(p + "taunt"):
				_next_manager(i)
			elif Input.is_action_just_pressed(p + "grab"):
				if i == h:
					_back()
					return
				_unpick(chain[chain.find(i) - 1])  # Back to the one before.
		elif Input.is_action_just_pressed(p + "grab"):
			_unpick(chain[-1])


## The cursors human `h` picks with, in order: their own, then (for the
## first human) each CPU's.
func _chain(h: int) -> Array[int]:
	var chain: Array[int] = [h]
	if h == _chooser:
		for i in _players:
			if _cpu[i]:
				chain.append(i)
	return chain


## The cursor human `h` is moving now (-1 once they've picked everyone).
func _target(h: int) -> int:
	for i in _chain(h):
		if not _ready_flags[i]:
			return i
	return -1


func _card_count() -> int:
	return _ids.size() + 1


func _unhandled_input(event: InputEvent) -> void:
	# Esc on the keyboard always goes back (pad B is grab, handled above).
	if event is InputEventKey and event.is_action_pressed("ui_cancel"):
		_back()


## Left/right: the next card along, faces then heels then Random, wrapping round.
func _move(i: int, step: int) -> void:
	_cursor[i] = _order[posmod(_order.find(_cursor[i]) + step, _order.size())]
	_outfit[i] = 0
	_refresh()
	_follow(i)
	if _audio:
		_audio.play("ui_move")
		_play_theme(_cursor[i])


## Up/down: the same column in the next row (or the last card, if that
## row is shorter), wrapping round. Faces and heels are rows like any other.
func _move_row(i: int, step: int) -> void:
	var row := 0
	for r in _rows.size():
		if _cursor[i] in _rows[r]:
			row = r
	var col: int = _rows[row].find(_cursor[i])
	var next: Array = _rows[posmod(row + step, _rows.size())]
	_cursor[i] = next[mini(col, next.size() - 1)]
	_outfit[i] = 0
	_refresh()
	_follow(i)
	if _audio:
		_audio.play("ui_move")
		_play_theme(_cursor[i])


## Their next outfit (round to the first again).
func _next_outfit(i: int) -> void:
	if _cursor[i] == _random:
		return
	_outfit[i] = posmod(_outfit[i] + 1, Roster.outfit_count(_ids[_cursor[i]]))
	_refresh()
	if _audio:
		_audio.play("ui_move")


## Their next manager: their wrestler's own, nobody, then each one in turn.
func _next_manager(i: int, step := 1) -> void:
	_manager[i] = Managers.next_pick(_manager[i], step)
	_refresh()
	if _audio:
		_audio.play("ui_move")


func _pick(i: int) -> void:
	_ready_flags[i] = true
	GameSettings.rumble(_chooser if _cpu[i] else i, 0.3, 0.3, 0.1)
	_refresh()
	if _audio:
		# Lock-in hit, and the announcer calls their name.
		_audio.play("ui_lock")
		if _cursor[i] != _random:
			_audio.announce(Roster.voice(_ids[_cursor[i]]), 1)
		_play_theme(_cursor[i])
	if _chooser >= 0 and _target(_chooser) >= 0:
		_follow(_target(_chooser))  # On to picking for a CPU.
	_maybe_start()


func _unpick(i: int) -> void:
	_ready_flags[i] = false
	_refresh()
	_follow(i)
	if _audio:
		_audio.play("ui_back")


func _back() -> void:
	if _audio:
		_audio.play("ui_back")
	get_tree().change_scene_to_file(menu_scene)


func _play_theme(n: int) -> void:
	if _audio and n != _random:  # Random keeps whatever was playing.
		_audio.play_music(Roster.theme(_ids[n]), 0.4)


func _maybe_start() -> void:
	for i in _players:
		if (_picking[i] or _cpu[i]) and not _ready_flags[i]:
			return
	_starting = true
	GameSettings.entrance_pending = true
	for i in GameSettings.characters.size():
		# Random, and anyone not on screen (Player 3 and 4 when they're off),
		# gets someone random.
		var on_random := not (i in _players) or _cursor[i] == _random
		GameSettings.characters[i] = _ids.pick_random() if on_random else _ids[_cursor[i]]
		# Random wears anything.
		GameSettings.outfits[i] = randi() % Roster.outfit_count(GameSettings.characters[i]) if on_random else _outfit[i]
		GameSettings.managers[i] = _manager[i] if i in _players else Managers.AUTO
	var tournament := GameSettings.mode == GameSettings.Mode.TOURNAMENT
	if tournament:
		GameSettings.tournament = Tournament.create(GameSettings)
	_status.text = "LET THE TOURNAMENT BEGIN!" if tournament else "FIGHT!"
	await get_tree().create_timer(0.7).timeout
	var next := bracket_scene if tournament else match_scene
	if next != "":  # Empty in tests.
		get_tree().change_scene_to_file(next)


## Scroll the grid (if it scrolls) so slot `i`'s card is in view.
func _follow(i: int) -> void:
	if i < 0 or _scroll_max <= 0.0:
		return
	var card := _cards[_cursor[i]]
	var top := card.position.y - TAG_ROOM
	var bottom := card.position.y + card.size.y + 2.0
	if top < _scroll_target:
		_scroll_target = top
	elif bottom > _scroll_target + _view.size.y:
		_scroll_target = bottom - _view.size.y
	_scroll_target = clampf(_scroll_target, 0.0, _scroll_max)


func _place_thumb() -> void:
	if _thumb == null:
		return
	var track := _view.size.y - TAG_ROOM
	var full := track + _scroll_max
	_thumb.size.y = track * track / full
	_thumb.position.y = CARDS_TOP + (track - _thumb.size.y) * (_scroll / _scroll_max)


## The mouse wheel, or dragging the grid with a finger (or the mouse), scrolls it.
func _input(event: InputEvent) -> void:
	if _scroll_max <= 0.0 or _starting:
		return
	if event is InputEventMouseButton and _view.get_global_rect().has_point(event.position):
		if event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var step := -60.0 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 60.0
			_scroll_target = clampf(_scroll_target + step, 0.0, _scroll_max)
		elif event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_press_at = event.position
			_dragged = false
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not _dragged and event.position.distance_to(_press_at) > 12.0 and _view.get_global_rect().has_point(_press_at):
			_dragged = true
		if _dragged:
			_scroll_target = clampf(_scroll_target - event.relative.y, 0.0, _scroll_max)
			_scroll = _scroll_target
			_grid.position.y = -_scroll
			_place_thumb()


func _on_card_clicked(event: InputEvent, n: int) -> void:
	# On letting go, so dragging to scroll doesn't pick whoever you touched first.
	var tapped: bool = event is InputEventMouseButton and not event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not _dragged
	if not tapped or _starting or _chooser < 0:
		return
	var i := _target(_chooser)  # Player 1, or the CPU they're picking for.
	if i < 0:
		return
	if _cursor[i] != n:
		_outfit[i] = 0
	_cursor[i] = n
	_pick(i)


func _refresh() -> void:
	var backwards := _players.duplicate()
	backwards.reverse()
	for n in _cards.size():
		var style: StyleBoxFlat = _cards[n].get_theme_stylebox("panel")
		style.border_color = Color(1, 1, 1, 0.12)
		style.shadow_size = 0
		for i in backwards:  # Player 1's color wins when several are on the same card.
			if _shows_cursor(i) and _cursor[i] == n:
				style.border_color = PLAYER_COLORS[i]
				style.shadow_color = Color(PLAYER_COLORS[i], 0.45)
				style.shadow_size = 12
	for i in _players:
		var tag := _cursor_tags[i]
		tag.visible = _shows_cursor(i)
		var card := _cards[_cursor[i]]
		# Everyone on the same card: spread their tags out along the top.
		var here: Array[int] = []
		for j in _players:
			if _shows_cursor(j) and _cursor[j] == _cursor[i]:
				here.append(j)
		var spread := (here.find(i) - (here.size() - 1) / 2.0) * 50.0
		tag.position = card.position + Vector2(_card.x / 2.0 - 30 + spread, -24)
		tag.text = "P%d" % (i + 1) if _picking[i] else "CPU"
		_fill_info(i)
	var waiting: Array[String] = []
	for i in _players:
		if _picking[i] and not _ready_flags[i]:
			waiting.append("P%d" % (i + 1))
	var cpu := _target(_chooser) if _chooser >= 0 else -1
	if waiting.is_empty() and cpu >= 0 and _cpu[cpu]:
		waiting.append("P%d to pick for CPU %d" % [_chooser + 1, cpu + 1])
	if not waiting.is_empty():
		_status.text = ("Arrows" if _rows.size() > 1 else "Left / Right") + " to choose,  Heavy for outfits,  Taunt for managers,  Jump or Strike to pick,  Grab to go back   (waiting on %s)" % ", ".join(waiting)


func _shows_cursor(i: int) -> bool:
	return GameSettings.mode != GameSettings.Mode.TRAINING or i == 0


func _fill_info(i: int) -> void:
	var ui := _info[i]
	if ui.is_empty():
		return
	var who := "P%d" % (i + 1) if _picking[i] else ("CPU %d" % (i + 1) if _compact else "CPU")
	if _cpu[i] and not _ready_flags[i] and _target(_chooser) == i:
		who += "   (P%d picks)" % (_chooser + 1)
	ui["who"].text = who + ("   READY!" if _ready_flags[i] and _chooser >= 0 else "")
	var random := _cursor[i] == _random
	ui["portrait"].visible = not random
	ui["question"].visible = random
	ui["belt"].visible = false
	ui["best"].visible = not random
	ui["align"].visible = not random
	ui["team"].visible = not random
	ui["outfit"].visible = not random
	ui["manager"].text = Managers.pick_label(_manager[i], "" if random else _ids[_cursor[i]]) \
			+ (" (their own)" if _manager[i] == Managers.AUTO and not random and Managers.default_for(_ids[_cursor[i]]) != "" else "")
	if random and _manager[i] == Managers.AUTO:
		ui["manager"].text = "Manager: their own"
	ui["manager"].tooltip_text = ui["manager"].text
	for stat in ui["bars"]:
		ui["bars"][stat].visible = not random
	if random:
		ui["align"].visible = false
		ui["name"].text = "Random"
		ui["bio"].text = "Anyone on the roster. You find out when the bell rings."
		return
	var id: String = _ids[_cursor[i]]
	var d := Roster.info(id)
	var align: Label = ui["align"]
	align.visible = true
	align.text = Roster.alignment(id).to_upper()
	var arch := Archetypes.of(Roster.info(id))
	align.text += "  ·  " + Archetypes.display_name(arch).to_upper()  # FACE · HIGH FLYER
	align.add_theme_color_override("font_color", ALIGN_COLORS[Roster.alignment(id)])
	align.position.x = ui["who"].position.x + ui["who"].get_minimum_size().x + 14.0
	_fill_team(ui, id, align.position.x + align.get_minimum_size().x + 12.0)
	ui["name"].text = d["name"]
	var belt := _belt_of(id)
	var icon: TextureRect = ui["belt"]
	icon.visible = belt != ""
	if belt != "":  # A champion: the belt after their name.
		icon.texture = Titles.held_texture(belt)
		icon.position = Vector2(ui["name"].position.x + ui["name"].get_minimum_size().x + 10.0, ui["name"].position.y + 6.0)
		icon.tooltip_text = Titles.NAMES[belt]
	ui["bio"].text = d["bio"]
	ui["best"].text = "Best at: %s\nFinisher: %s" % [d["best"], Finishers.TIMELINES[d["finisher"]]["name"].capitalize()]
	var bars := Roster.stat_bars(id)
	for stat in bars:
		ui["bars"][stat].size.x = float(ui["bar_width"]) * bars[stat]
	var portrait: TextureRect = ui["portrait"]
	var outfit := _worn(i)
	(portrait.texture as AtlasTexture).atlas = Roster.outfit_portrait(id, outfit)
	ui["outfit"].text = "Outfit %d/%d: %s" % [outfit + 1, Roster.outfit_count(id), Roster.outfit_name(id, outfit)]


## Their affiliations, after FACE / HEEL: tag teams (with who) then stables,
## in the first one's color. Tag teams and stables are scripts/tag_teams.gd.
func _fill_team(ui: Dictionary, id: String, x: float) -> void:
	var label: Label = ui["team"]
	var parts: Array[String] = []
	var keys: Array[String] = TagTeams.teams_with(id)
	for key in keys:
		var with: Array[String] = []
		for m in TagTeams.TEAMS[key]["members"]:
			if m != id and Roster.has(m):
				with.append(_card_name(m))
		parts.append("%s (w/ %s)" % [TagTeams.TEAMS[key]["short"], " & ".join(with)])
	for key in TagTeams.stables_with(id):
		if not TagTeams.TEAMS.has(key) or not keys.has(key):  # (Tomorrow is both: once is enough.)
			parts.append(String(TagTeams.STABLES[key]["short"]))
			keys.append(key)
	label.visible = not parts.is_empty()
	if parts.is_empty():
		return
	label.text = "  ".join(parts)
	label.tooltip_text = label.text
	label.add_theme_color_override("font_color", TagTeams.group_color(keys[0]).lerp(Color.WHITE, 0.25))
	label.position.x = x
	label.size.x = maxf(float(ui["team_right"]) - x, 40.0)


## The outfit slot `i` will wear. Mirror matches: if someone before them has
## the same one on, they get the next one nobody has (as in the match).
func _worn(i: int) -> int:
	var used := {}
	for j in _players:
		if _cursor[j] == _random:
			continue
		var id: String = _ids[_cursor[j]]
		var count := Roster.outfit_count(id)
		var o := posmod(_outfit[j], count)
		if used.get("%s:%d" % [id, o], 0) > 0:
			var fewest := o
			for k in count:
				var next := (o + 1 + k) % count
				if used.get("%s:%d" % [id, next], 0) < used.get("%s:%d" % [id, fewest], 0):
					fewest = next
			o = fewest
		if j == i:
			return o
		used["%s:%d" % [id, o]] = used.get("%s:%d" % [id, o], 0) + 1
	return 0


# --- Building the UI in code (like the menu) ---

## The two sections: "FACES" with the good guys, then "HEELS" with the bad
## guys and the Random card at the end. All the rows share one grid, so the
## columns line up and up/down goes straight between them. A big roster gets
## smaller cards, and sections wrap onto more rows when that makes them bigger.
func _lay_out_cards() -> void:
	var faces: Array[int] = []
	var heels: Array[int] = []
	for n in _ids.size():
		(heels if Roster.alignment(_ids[n]) == "heel" else faces).append(n)
	heels.append(_random)
	var sections := [["face", faces], ["heel", heels]]
	if faces.is_empty():
		sections.pop_front()
	# How many cards to a row: whichever gives the biggest cards, but fewer
	# rows if that costs only a little (one card left alone on a row looks odd).
	var longest := 1
	for s in sections:
		longest = maxi(longest, s[1].size())
	var fits: Array = []  # [cards to a row, rows, card size]
	var best := 0.0
	for n in range(1, longest + 1):
		var lines := 0
		for s in sections:
			lines += ceili(float(s[1].size()) / n)
		var gap := 30.0 if n * CARD_MAX.x + (n - 1) * 30.0 <= ROW_WIDTH else 6.0
		var tall := (CARDS_BOTTOM - CARDS_TOP - (lines - 1) * ROW_GAP) / lines
		var fit := minf(minf(CARD_MAX.x, (ROW_WIDTH - (n - 1) * gap) / n), _card_width(tall))
		fits.append([n, lines, fit])
		best = maxf(best, fit)
	var per_row := longest
	var fewest := 999
	for f in fits:
		if f[2] >= best * 0.9 - 0.5 and f[1] < fewest:
			fewest = f[1]
			per_row = f[0]
	# Too small to see: waist-up cards, as many to a row as fit at MIN_CARD,
	# two rows in view at a time.
	var scrolls := best < MIN_CARD
	if scrolls:
		_picture = CLOSE_PICTURE
		per_row = maxi(1, floori((ROW_WIDTH + SCROLL_GAP) / (MIN_CARD + SCROLL_GAP)))
		# One fewer to a row (bigger cards) if that leaves fewer gaps at the
		# ends of the sections (no one left alone on a row).
		var gaps := func(n: int) -> int:
			var g := 0
			for sec in sections:
				g += posmod(-sec[1].size(), n)
			return g
		if per_row > 2 and gaps.call(per_row - 1) < gaps.call(per_row):
			per_row -= 1
	# A section that needs more than one row shares its cards out evenly.
	_rows.clear()
	for s in sections:
		var cards: Array = s[1]
		var lines := ceili(float(cards.size()) / per_row)
		var each := per_row if scrolls else ceili(float(cards.size()) / lines)  # (Scrolling: full rows, so the columns line up.)
		for start in range(0, cards.size(), each):
			_rows.append(cards.slice(start, start + each))
	_card_gap = 30.0
	if per_row * CARD_MAX.x + (per_row - 1) * _card_gap > ROW_WIDTH:
		_card_gap = 6.0
	var shown := mini(_rows.size(), 2) if scrolls else _rows.size()
	if scrolls:
		_card_gap = SCROLL_GAP
	var room := CARDS_BOTTOM - CARDS_TOP - (shown - 1) * ROW_GAP
	var w := floorf(minf(minf(CARD_MAX.x, (ROW_WIDTH - (per_row - 1) * _card_gap) / per_row),
			_card_width(minf(CARD_MAX.y, room / shown))))
	_card = Vector2(w, _card_height(w))
	var grid := per_row * _card.x + (per_row - 1) * _card_gap
	var x0 := (1280.0 - grid) / 2.0 + 16.0
	var used := _rows.size() * _card.y + (_rows.size() - 1) * ROW_GAP
	var view := CARDS_BOTTOM - CARDS_TOP
	# (In the grid, y = 0 is the top of the view, above the tags.)
	var y := TAG_ROOM + maxf(0.0, (view - used) / 2.0)
	_scroll_max = maxf(0.0, used - view)
	if _scroll_max > 0.0:
		var track := ColorRect.new()
		track.color = Color(1, 1, 1, 0.08)
		track.position = Vector2(1268, CARDS_TOP)
		track.size = Vector2(6, view)
		track.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(track)
		_thumb = ColorRect.new()
		_thumb.color = Color(1, 1, 1, 0.45)
		_thumb.position = Vector2(1268, CARDS_TOP)
		_thumb.size = Vector2(6, view)
		_thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_thumb)
		_place_thumb()
	_order.clear()
	_cards.resize(_card_count())
	var row := 0
	for s in sections:
		var cards: Array = s[1]
		var lines := ceili(float(cards.size()) / per_row)
		# The section's name runs up its left side, in blue or red.
		var header := _label("FACES" if s[0] == "face" else "HEELS", 20)
		header.add_theme_font_override("font", UiStyle.BOLD_FONT)
		header.add_theme_color_override("font_color", ALIGN_COLORS[s[0]])
		header.add_theme_constant_override("outline_size", 6)
		header.size = Vector2(lines * _card.y + (lines - 1) * ROW_GAP, 26)
		header.position = Vector2(x0 - 32.0, y + header.size.x)
		header.rotation = -PI / 2.0
		_grid.add_child(header)
		if scrolls:  # Only two rows show at a time: name every row.
			header.size.x = _card.y
			header.position.y = y + _card.y
			for k in range(1, lines):
				var again: Label = header.duplicate()
				again.position.y += k * (_card.y + ROW_GAP)
				_grid.add_child(again)
		for _r in lines:
			for c in _rows[row].size():
				var n: int = _rows[row][c]
				_add_card(n, Vector2(x0 + c * (_card.x + _card_gap), y))
				_order.append(n)
			y += _card.y + ROW_GAP
			row += 1


## How tall a card `w` wide is: the picture (as tall as PICTURE is, for
## its width), with padding round it and the name strip under it.
func _card_height(w: float) -> float:
	var pad := _pad(w)
	return floorf((w - pad * 2.0) * _picture.size.y / _picture.size.x + pad * 1.5 + _name_strip(w))


## The widest a card can be and still fit `h` tall.
func _card_width(h: float) -> float:
	var w := floorf(h * _picture.size.x / _picture.size.y) + 20.0
	while w > 1.0 and _card_height(w) > h:
		w -= 1.0
	return w


func _pad(w: float) -> float:
	return 6.0 if w < SMALL_CARD else 10.0


func _name_strip(w: float) -> float:
	return 30.0 if w < SMALL_CARD else 40.0


func _add_card(n: int, pos: Vector2) -> void:
	var card := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.09, 0.18)
	style.set_border_width_all(4 if _card.x < SMALL_CARD else 6)
	style.set_corner_radius_all(6)
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	card.position = pos
	card.size = _card
	card.gui_input.connect(_on_card_clicked.bind(n))
	_grid.add_child(card)
	_cards[n] = card
	var small := _card.x < SMALL_CARD
	var pad := _pad(_card.x)
	var pic := Vector2(_card.x - pad * 2.0, _card.y - pad * 1.5 - _name_strip(_card.x))
	var top := pad
	var random := n == _random
	# A lit square behind the wrestler, tinted blue for faces and red for heels,
	# and a dark strip along the bottom for the name.
	var tint: Color = Color(1.0, 0.85, 0.35) if random else ALIGN_COLORS[Roster.alignment(_ids[n])]
	var spot := Panel.new()
	var spot_style := StyleBoxFlat.new()
	spot_style.bg_color = Color(tint, 0.16)
	spot_style.set_corner_radius_all(3)
	spot.add_theme_stylebox_override("panel", spot_style)
	spot.position = Vector2(pad, top)
	spot.size = pic
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(spot)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.45)
	strip.position = Vector2(style.border_width_left, top + pic.y + pad * 0.5)
	strip.size = Vector2(_card.x - style.border_width_left * 2, _card.y - strip.position.y - style.border_width_bottom)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	if random:
		var mark := _question(pic)
		mark.position = Vector2(pad, top)
		card.add_child(mark)
	else:
		var portrait := _portrait(Roster.sheet(_ids[n]), pic, _picture)
		portrait.position = Vector2(pad, top)
		card.add_child(portrait)
	# Their short name (HANK, BIGSBY) on the card, the full one in the panel
	# below. Shrunk to fit across the card on one line, and cut off with "..."
	# if it still doesn't (a made-up wrestler with a long name and no short one).
	var card_name: String = "Random" if random else _card_name(_ids[n])
	var name_size := 18 if small else 26
	while name_size > 11 and UiStyle.TEXT_FONT.get_string_size(card_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > _card.x - 12.0:
		name_size -= 1
	var title := _label(card_name, name_size)
	title.add_theme_constant_override("outline_size", 5 if small else 8)
	title.clip_text = true  # Before the size, or it grows to fit the name.
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.position = Vector2(4.0, strip.position.y)
	title.size = Vector2(_card.x - 8.0, strip.size.y)
	card.add_child(title)
	# A champion's belt along the bottom of the picture.
	var belt := "" if random else _belt_of(_ids[n])
	if belt != "":
		var icon := _belt_rect(belt, Vector2(pic.x * 0.8, pic.x * 0.8 * 15.0 / 38.0))
		icon.position = Vector2(pad + pic.x * 0.2 - 2.0, top + pic.y - icon.size.y)
		card.add_child(icon)


## Slot `i`'s panel, `k`th along the bottom. Two players get big panels
## facing each other; three or four get smaller ones side by side.
func _add_info_panel(i: int, k: int, pos: Vector2, is_bag: bool) -> Dictionary:
	var box := Control.new()
	box.position = pos
	add_child(box)
	if is_bag:
		var bag := _label("P2: Training bag", 26)
		bag.modulate = Color(1, 1, 1, 0.5)
		bag.size = Vector2(540, 40)
		box.add_child(bag)
		return {}
	# The panel behind it all, with a stripe of the player's color on top.
	var back_panel := Panel.new()
	var back_style := StyleBoxFlat.new()
	back_style.bg_color = Color(0.07, 0.05, 0.12, 0.86)
	back_style.border_color = PLAYER_COLORS[i]
	back_style.border_width_top = 4
	back_style.set_corner_radius_all(6)
	back_panel.add_theme_stylebox_override("panel", back_style)
	back_panel.position = Vector2(-10, -10) if _compact else Vector2(-20, -14)
	back_panel.size = Vector2(305, 238) if _compact else Vector2(580, 258)
	back_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(back_panel)
	var ui := {}
	var right := k == 1 and not _compact  # Player 2's big panel is mirrored.
	var portrait := _portrait(Roster.sheet(_ids[0]), Vector2(100, 100) if _compact else Vector2(150, 150))
	portrait.position = Vector2(0, 60) if _compact else (Vector2(390, 40) if right else Vector2(10, 40))
	portrait.flip_h = right
	portrait.mouse_filter = Control.MOUSE_FILTER_STOP  # Click (or tap) it for their next outfit.
	portrait.gui_input.connect(_on_portrait_clicked.bind(i))
	box.add_child(portrait)
	ui["portrait"] = portrait
	var mark := _question(portrait.size)  # In the portrait's place when on Random.
	mark.position = portrait.position
	mark.visible = false
	box.add_child(mark)
	ui["question"] = mark
	var x := 0.0 if _compact or right else 180.0
	ui["who"] = _left_label(box, Vector2(x, 0), 20 if _compact else 22)
	ui["who"].add_theme_color_override("font_color", PLAYER_COLORS[i])
	ui["align"] = _left_label(box, Vector2(x, 2), 16 if _compact else 18)  # FACE / HEEL, after "P1".
	ui["team"] = _left_label(box, Vector2(x, 2), 14 if _compact else 16)  # Their tag teams and stables, after that.
	ui["team"].clip_text = true
	ui["team"].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui["team_right"] = (back_panel.position.x + back_panel.size.x - 12.0)
	ui["name"] = _left_label(box, Vector2(x, 24 if _compact else 28), 24 if _compact else 32)
	ui["bio"] = _left_label(box, Vector2(x, 68), 18)
	ui["bio"].add_theme_constant_override("line_spacing", -4)
	ui["bio"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui["bio"].size = Vector2(360, 44)
	ui["bio"].visible = not _compact  # No room for it.
	ui["bars"] = {}
	ui["bar_width"] = 120.0 if _compact else 260.0
	if _compact:
		x = 108.0  # Stats beside the portrait.
	var y := 66.0 if _compact else 114.0
	for stat in ["Power", "Speed", "Weight", "Air"]:
		var l := _left_label(box, Vector2(x, y - 4), 15 if _compact else 17)
		l.text = stat
		var back := ColorRect.new()
		back.color = Color(1, 1, 1, 0.1)
		back.position = Vector2(x + (60 if _compact else 80), y)
		back.size = Vector2(ui["bar_width"], 14)
		box.add_child(back)
		var bar := ColorRect.new()
		bar.color = PLAYER_COLORS[i]
		bar.position = back.position
		bar.size = Vector2(0, 14)
		box.add_child(bar)
		ui["bars"][stat] = bar
		y += 24.0 if _compact else 20.0
	if _compact:
		x = 0.0  # Under the portrait, across the panel.
		y = 166.0
	ui["belt"] = _belt_rect("world", Vector2(57, 22) if _compact else Vector2(76, 30))
	ui["belt"].visible = false
	box.add_child(ui["belt"])
	ui["best"] = _left_label(box, Vector2(x, y + 2), 15 if _compact else 18)
	ui["best"].add_theme_color_override("font_color", UiStyle.GOLD)
	# Under the portrait: which outfit they've got on.
	ui["outfit"] = _label("", 13 if _compact else 16)
	ui["outfit"].position = portrait.position + Vector2(-20, portrait.size.y - 16 if _compact else portrait.size.y + 2)
	ui["outfit"].size = Vector2(portrait.size.x + 40, 20)
	ui["outfit"].add_theme_constant_override("outline_size", 5)
	box.add_child(ui["outfit"])
	# Who walks out with them (Taunt, or click it, for the next one).
	# (Under the outfit on the big panels: the top line is full with FACE,
	# their archetype and their teams.)
	ui["manager"] = _left_label(box, Vector2(0, 212) if _compact else ui["outfit"].position + Vector2(-10, 19), 13 if _compact else 16)
	ui["manager"].size = Vector2(285, 20) if _compact else ui["outfit"].size + Vector2(20, 0)
	ui["manager"].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if _compact else HORIZONTAL_ALIGNMENT_CENTER
	ui["manager"].clip_text = true
	ui["manager"].text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	ui["manager"].add_theme_color_override("font_color", Color(0.85, 0.8, 1.0))
	ui["manager"].mouse_filter = Control.MOUSE_FILTER_STOP
	ui["manager"].gui_input.connect(func(event: InputEvent):
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			_next_manager(i))
	return ui


## The belt `id` holds in Vs (and tournaments), or "".
func _belt_of(id: String) -> String:
	if GameSettings.mode == GameSettings.Mode.TRAINING:
		return ""
	return Titles.belt_of(id, Titles.vs_belts())


func _belt_rect(belt: String, dims: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Titles.held_texture(belt)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rect.size = dims
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


func _on_portrait_clicked(event: InputEvent, i: int) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if tapped and not _starting and not _ready_flags[i] and (_picking[i] or _cpu[i]):
		_next_outfit(i)


const ALIGN_COLORS := {"face": Color(0.45, 0.75, 1.0), "heel": Color(1.0, 0.4, 0.35)}


## The name on `id`'s card: their short name, or their full one if they have none.
func _card_name(id: String) -> String:
	var d := Roster.info(id)
	var tag := str(d.get("tag", "")).strip_edges()
	return tag if tag != "" else str(d["name"])


## A small rounded tag behind a label (P1, CPU, FACE, HEEL).
func _pill(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(4)
	s.content_margin_left = 5
	s.content_margin_right = 5
	return s


func _portrait(sheet: Texture2D, dims: Vector2, region := Rect2(0, 0, 48, 48)) -> TextureRect:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	var full := WrestlerView.frame_region(frame.atlas, 0)
	var scale := full.size.x / 48.0  # Crop rects are in 48 px frame units.
	frame.region = Rect2(full.position + region.position * scale, region.size * scale)
	var rect := TextureRect.new()
	rect.texture = frame
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = dims
	return rect


## A big question mark filling `dims` (the Random card's picture).
func _question(dims: Vector2) -> Label:
	var mark := _label("?", int(minf(dims.x, dims.y) * 0.9))
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	mark.size = dims
	return mark


func _label(text: String, font_size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _left_label(parent: Control, pos: Vector2, font_size: int) -> Label:
	var l := _label("", font_size)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.position = pos
	parent.add_child(l)
	return l
