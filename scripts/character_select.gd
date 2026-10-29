extends Control
## Character select: shown after the menu, before the match.
##
## Each human player moves their cursor with left/right (and up/down between
## rows, once the roster needs two) and locks in with
## jump or strike. Heavy changes their outfit (or click their picture in your
## panel). Grab un-picks (or, if you haven't picked, goes back to the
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

const CARD_MAX := Vector2(220, 260)
const ROW_WIDTH := 1240.0
const MAX_PER_ROW := 10
const MAX_PER_ROW_WIDE := 16    ## With lots of made-up wrestlers.
const CARDS_HEIGHT := 324.0     ## The rows of cards fit in this, above the info panels.
var _card := CARD_MAX           ## Shrinks to fit a big roster.
var _card_gap := 30.0
var _per_row := 1               ## Cards in each row (up/down jumps this many).
var _cards_y := 110.0
const PLAYER_COLORS := [Color(1.0, 0.35, 0.3), Color(0.4, 0.65, 1.0), Color(0.35, 0.9, 0.4), Color(1.0, 0.85, 0.25)]

## Indexed by slot (Player 1 to 4).
var _cursor: Array[int] = [0, 1, 2, 3]
var _ready_flags: Array[bool] = [false, false, false, false]
var _outfit: Array[int] = [0, 0, 0, 0]     ## The outfit each cursor's wrestler wears (Roster.outfit_sheet).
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

	var count := _ids.size() + 1  # And the Random card.
	# Made-up wrestlers make the rows longer (two rows fit up to 32), then
	# a third row comes in, with smaller cards.
	_per_row = mini(count, maxi(MAX_PER_ROW, mini(ceili(count / 2.0), MAX_PER_ROW_WIDE)))
	var rows := ceili(float(count) / _per_row)
	if _per_row * CARD_MAX.x + (_per_row - 1) * _card_gap > ROW_WIDTH:
		_card_gap = 10.0 if rows > 1 else 12.0
		var w := floorf((ROW_WIDTH - (_per_row - 1) * _card_gap) / _per_row)
		w = minf(w, floorf(CARDS_HEIGHT / rows - _card_gap - 20.0 - 22.0))  # Room for every row.
		_card = Vector2(w, w + (22.0 if rows > 1 else 40.0))
	if rows > 1:
		_cards_y = 76.0

	var title := _label("CHOOSE YOUR WRESTLER", 38 if rows > 1 else 46)
	title.theme_type_variation = &"Title"
	title.position = Vector2(0, 16 if rows > 1 else 30)
	title.size = Vector2(1280, 50 if rows > 1 else 60)
	add_child(title)

	for n in count:  # The last one is Random.
		var row := n / _per_row
		var in_row := mini(count - row * _per_row, _per_row)
		var total := in_row * _card.x + (in_row - 1) * _card_gap
		_add_card(n, Vector2((1280 - total) / 2.0 + (n % _per_row) * (_card.x + _card_gap),
				_cards_y + row * (_card.y + _card_gap + 20.0)))
	_cursor_tags.resize(4)
	_info.resize(4)
	for k in _players.size():
		var i := _players[k]
		var t := _label("P%d" % (i + 1), 18)
		t.add_theme_color_override("font_color", UiStyle.INK)
		t.add_theme_constant_override("outline_size", 0)
		t.add_theme_stylebox_override("normal", _pill(PLAYER_COLORS[i]))
		t.size = Vector2(60, 26)
		add_child(t)
		_cursor_tags[i] = t
		var pos := Vector2(20 + k * 315, 396) if _compact else Vector2(70 + k * 600, 392)
		_info[i] = _add_info_panel(i, k, pos, training and i == 1)

	_status = _label("", 20)
	_status.modulate = Color(1, 1, 1, 0.7)
	_status.position = Vector2(0, 662)
	_status.size = Vector2(1280, 30)
	add_child(_status)
	_refresh()
	# Each wrestler's entrance music plays while you're on them.
	_audio = get_node_or_null("/root/Audio")
	if _audio:
		_audio.announce("choose")
		_play_theme(_cursor[0])
	if _chooser < 0:
		_maybe_start.call_deferred()  # All CPUs: nobody to wait for.


func _process(_delta: float) -> void:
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
			elif Input.is_action_just_pressed(p + "down") and _per_row < _card_count():
				_move_row(i, 1)
			elif Input.is_action_just_pressed(p + "up") and _per_row < _card_count():
				_move_row(i, -1)
			elif Input.is_action_just_pressed(p + "jump") or Input.is_action_just_pressed(p + "attack"):
				_pick(i)
			elif Input.is_action_just_pressed(p + "heavy"):
				_next_outfit(i)
			elif Input.is_action_just_pressed(p + "grab"):
				if i == h:
					var online := get_node_or_null("/root/Online")
					if online and h == online.remote_slot():
						continue  # A friend playing online can't send the host back to the menu.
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


func _move(i: int, step: int) -> void:
	_cursor[i] = posmod(_cursor[i] + step, _card_count())
	_outfit[i] = 0
	_refresh()
	if _audio:
		_audio.play("ui_move")
		_play_theme(_cursor[i])


## Up/down: the same column in the next row (or the nearest card, if that
## row is shorter), wrapping round.
func _move_row(i: int, step: int) -> void:
	var count := _card_count()
	var rows := ceili(float(count) / _per_row)
	var row := posmod(_cursor[i] / _per_row + step, rows)
	_cursor[i] = mini(row * _per_row + _cursor[i] % _per_row, count - 1)
	_outfit[i] = 0
	_refresh()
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
	_maybe_start()


func _unpick(i: int) -> void:
	_ready_flags[i] = false
	_refresh()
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
	var tournament := GameSettings.mode == GameSettings.Mode.TOURNAMENT
	if tournament:
		GameSettings.tournament = Tournament.create(GameSettings)
	_status.text = "LET THE TOURNAMENT BEGIN!" if tournament else "FIGHT!"
	await get_tree().create_timer(0.7).timeout
	var next := bracket_scene if tournament else match_scene
	if next != "":  # Empty in tests.
		get_tree().change_scene_to_file(next)


func _on_card_clicked(event: InputEvent, n: int) -> void:
	var tapped: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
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
		_status.text = ("Arrows" if _per_row < _card_count() else "Left / Right") + " to choose,  Heavy for outfits,  Jump or Strike to pick,  Grab to go back   (waiting on %s)" % ", ".join(waiting)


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
	ui["outfit"].visible = not random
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
	align.add_theme_color_override("font_color", ALIGN_COLORS[Roster.alignment(id)])
	align.position.x = ui["who"].position.x + ui["who"].get_minimum_size().x + 14.0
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

func _add_card(n: int, pos: Vector2) -> void:
	var card := Panel.new()
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.12, 0.09, 0.18)
	style.set_border_width_all(4 if _card.x < CARD_MAX.x else 6)
	style.set_corner_radius_all(6)
	style.shadow_size = 0
	card.add_theme_stylebox_override("panel", style)
	card.position = pos
	card.size = _card
	card.gui_input.connect(_on_card_clicked.bind(n))
	add_child(card)
	_cards.append(card)
	var small := _card.x < CARD_MAX.x
	var pad := 8.0 if small else 10.0
	var side := _card.x - pad * 2.0
	var random := n == _random
	# A lit square behind the wrestler, tinted blue for faces and red for heels,
	# and a dark strip along the bottom for the name.
	var tint: Color = Color(1.0, 0.85, 0.35) if random else ALIGN_COLORS[Roster.alignment(_ids[n])]
	var spot := Panel.new()
	var spot_style := StyleBoxFlat.new()
	spot_style.bg_color = Color(tint, 0.16)
	spot_style.set_corner_radius_all(3)
	spot.add_theme_stylebox_override("panel", spot_style)
	spot.position = Vector2(pad, 4.0 if small else 6.0)
	spot.size = Vector2(side, side)
	spot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(spot)
	var strip := ColorRect.new()
	strip.color = Color(0, 0, 0, 0.45)
	strip.position = Vector2(style.border_width_left, side + (6.0 if small else 10.0))
	strip.size = Vector2(_card.x - style.border_width_left * 2, _card.y - strip.position.y - style.border_width_bottom)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(strip)
	if random:
		var mark := _question(side)
		mark.position = Vector2(pad, 4.0 if small else 6.0)
		card.add_child(mark)
	else:
		var portrait := _portrait(Roster.sheet(_ids[n]), Vector2(side, side))
		portrait.position = Vector2(pad, 4.0 if small else 6.0)
		card.add_child(portrait)
	var card_name: String = "Random" if random else Roster.info(_ids[n])["name"]
	# Shrink long names until they fit across the card.
	var name_size := 14 if small else 24
	while name_size > 10 and UiStyle.TEXT_FONT.get_string_size(card_name, HORIZONTAL_ALIGNMENT_LEFT, -1, name_size).x > _card.x - 18.0:
		name_size -= 1
	var title := _label(card_name, name_size)
	title.add_theme_constant_override("outline_size", 5 if small else 8)
	title.position = Vector2(0, side + 2.0 if small else side + 12.0)
	title.size = Vector2(_card.x, 40.0 if small else _card.y - side - 4.0)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_child(title)
	# FACE or HEEL in the top corner.
	if not random:
		var align := _alignment_label(_ids[n], 10 if small else 13)
		align.position = Vector2(pad + 2.0, (4.0 if small else 6.0) + 2.0)
		card.add_child(align)
	# A champion's belt along the bottom of the picture.
	var belt := "" if random else _belt_of(_ids[n])
	if belt != "":
		var icon := _belt_rect(belt, Vector2(side * 0.6, side * 0.6 * 15.0 / 38.0))
		icon.position = Vector2(pad + side * 0.4 - 2.0, (4.0 if small else 6.0) + side - icon.size.y)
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
	back_panel.size = Vector2(305, 226) if _compact else Vector2(580, 272)
	back_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(back_panel)
	var ui := {}
	var right := k == 1 and not _compact  # Player 2's big panel is mirrored.
	var portrait := _portrait(Roster.sheet(_ids[0]), Vector2(100, 100) if _compact else Vector2(170, 170))
	portrait.position = Vector2(0, 60) if _compact else (Vector2(370, 50) if right else Vector2(0, 50))
	portrait.flip_h = right
	portrait.mouse_filter = Control.MOUSE_FILTER_STOP  # Click (or tap) it for their next outfit.
	portrait.gui_input.connect(_on_portrait_clicked.bind(i))
	box.add_child(portrait)
	ui["portrait"] = portrait
	var mark := _question(portrait.size.x)  # In the portrait's place when on Random.
	mark.position = portrait.position
	mark.visible = false
	box.add_child(mark)
	ui["question"] = mark
	var x := 0.0 if _compact or right else 180.0
	ui["who"] = _left_label(box, Vector2(x, 0), 20 if _compact else 22)
	ui["who"].add_theme_color_override("font_color", PLAYER_COLORS[i])
	ui["align"] = _left_label(box, Vector2(x, 2), 16 if _compact else 18)  # FACE / HEEL, after "P1".
	ui["name"] = _left_label(box, Vector2(x, 24 if _compact else 28), 24 if _compact else 32)
	ui["bio"] = _left_label(box, Vector2(x, 72), 16)
	ui["bio"].autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ui["bio"].size = Vector2(360, 44)
	ui["bio"].visible = not _compact  # No room for it.
	ui["bars"] = {}
	ui["bar_width"] = 120.0 if _compact else 260.0
	if _compact:
		x = 108.0  # Stats beside the portrait.
	var y := 66.0 if _compact else 118.0
	for stat in ["Power", "Speed", "Weight", "Air"]:
		var l := _left_label(box, Vector2(x, y - 4), 14 if _compact else 16)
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
		y += 24.0 if _compact else 22.0
	if _compact:
		x = 0.0  # Under the portrait, across the panel.
		y = 166.0
	ui["belt"] = _belt_rect("world", Vector2(57, 22) if _compact else Vector2(76, 30))
	ui["belt"].visible = false
	box.add_child(ui["belt"])
	ui["best"] = _left_label(box, Vector2(x, y + 2), 15 if _compact else 18)
	ui["best"].add_theme_color_override("font_color", UiStyle.GOLD)
	# Under the portrait: which outfit they've got on.
	ui["outfit"] = _label("", 13 if _compact else 15)
	ui["outfit"].position = portrait.position + Vector2(-20, portrait.size.y - 16 if _compact else portrait.size.y + 2)
	ui["outfit"].size = Vector2(portrait.size.x + 40, 20)
	ui["outfit"].add_theme_constant_override("outline_size", 5)
	box.add_child(ui["outfit"])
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


## "FACE" in blue or "HEEL" in red.
func _alignment_label(id: String, font_size: int) -> Label:
	var side := Roster.alignment(id)
	var l := Label.new()
	l.text = side.to_upper()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", UiStyle.BOLD_FONT)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", UiStyle.INK)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_stylebox_override("normal", _pill(ALIGN_COLORS[side]))
	return l


## A small rounded tag behind a label (P1, CPU, FACE, HEEL).
func _pill(color: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(4)
	s.content_margin_left = 5
	s.content_margin_right = 5
	return s


func _portrait(sheet: Texture2D, dims: Vector2) -> TextureRect:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	frame.region = Rect2(0, 0, 48, 48)
	var rect := TextureRect.new()
	rect.texture = frame
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = dims
	return rect


## A big question mark, `side` pixels square (the Random card's picture).
func _question(side: float) -> Label:
	var mark := _label("?", int(side * 0.7))
	mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mark.add_theme_color_override("font_color", Color(1, 0.85, 0.35))
	mark.size = Vector2(side, side)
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
