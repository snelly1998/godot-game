extends Node2D
## The match: sets up the mode picked in the menu (Vs or Training),
## connects the wrestlers to the HUD, runs the "3, 2, 1, GO!" countdown,
## shows KOs, and declares a winner.

## Anyone past this rectangle loses a stock. It's a bit bigger than the
## 1280x720 screen, so you see people fly off before they're gone.
@export var blast_zone := Rect2(-250, -450, 1780, 1350)
@export var respawn_position := Vector2(640, 100)
@export var bag_sprite_sheet: Texture2D   ## What the training punching bag looks like.
@export_file("*.tscn") var menu_scene: String = "res://scenes/menu.tscn"
@export var use_roster: bool = true           ## Off in scripted tests: default stats, no character picks.
@export var items_enabled: bool = true         ## Chairs, tables and ladders drop in (menu can turn this off).
@export var item_spawn_time := Vector2(7.0, 12.0)  ## Seconds between drops (random in this range).
@export var max_items: int = 2

## Every message shown in the middle of the screen ("3", "GO!", "K.O.!"...).
## MatchAudio listens to this for the announcer.
signal message_shown(text: String)

var _game_over: bool = false
var _message_id: int = 0  # Lets an old message timer know it's been replaced.
var _training: bool = false
var _combo: int = 0
var _best_combo: int = 0
var _combo_damage: float = 0.0
var _item_timer: float = 5.0

@onready var p1: Wrestler = $Gameplay/Player1
@onready var p2: Wrestler = $Gameplay/Player2
@onready var message: Label = $HUD/Message
@onready var ring: StageBlock = $Gameplay/Ring
@onready var arena: Arena = $Arena
@onready var gameplay: Node2D = $Gameplay
@onready var training_info: Label = $HUD/TrainingInfo


func _ready() -> void:
	for w in [p1, p2]:
		w.blast_zone = blast_zone
		w.respawn_position = respawn_position
		w.ring = ring
	p1.opponent = p2
	p2.opponent = p1
	_apply_settings()

	# The 2D gameplay is hidden; players see the 3D arena built from it.
	arena.setup(ring, $Gameplay/Floor, [p1, p2])
	gameplay.visible = false
	for w in [p1, p2]:
		w.got_hit.connect(func(damage: float): arena.camera.add_shake(damage * 0.035))
		w.slammed.connect(func(strength: float): arena.camera.add_shake(strength / 1200.0))
		w.high_flying.connect(func(_bonus: float):
			arena.cheer()
			_show_message("HIGH FLYER!", 0.7))
		w.table_broken.connect(func():
			arena.camera.add_shake(0.6)
			arena.cheer()
			_show_message("THROUGH THE TABLE!", 0.9))

	# Hook each wrestler's signals up to its own HUD labels. bind() adds
	# extra arguments, so one function can serve both players.
	_connect_hud(p1, $HUD/P1Percent, $HUD/P1Stocks)
	_connect_hud(p2, $HUD/P2Percent, $HUD/P2Stocks)
	_build_cinematic_overlay()
	for w in [p1, p2]:
		_connect_finisher(w)
		_connect_pins(w)
	_build_struggle_bar()
	# The ring's corners: climb the turnbuckle and dive off the top.
	for x in [ring.rope_left() + 10.0, ring.rope_right() - 10.0]:
		var t := Item.new()
		t.kind = Item.Kind.TURNBUCKLE
		t.position = Vector2(x, ring.global_position.y)
		gameplay.add_child(t)
	if _training:
		_meters[1].hide()  # The bag doesn't need one.
	p1.eliminated.connect(_on_eliminated.bind(p2))
	p2.eliminated.connect(_on_eliminated.bind(p1))

	# Sound: hits, the crowd and the announcer (see scripts/match_audio.gd).
	var match_audio := MatchAudio.new()
	match_audio.setup([p1, p2], ring, _training)
	add_child(match_audio)

	_update_controls_label()
	_countdown()


## Read the menu's choices (GameSettings autoload). If the scene is run on
## its own (F6), there are no settings and you get a 2-player Vs match.
func _apply_settings() -> void:
	var settings := get_node_or_null("/root/GameSettings")
	if settings == null:
		return
	settings.apply_pad_mapping()
	# Rumble a human player's controller when they get hit or slammed.
	for i in 2:
		var w: Wrestler = [p1, p2][i]
		w.got_hit.connect(func(damage: float):
			if w.brain == null: settings.rumble(i, 0.4, minf(damage / 15.0, 1.0), 0.15))
		w.slammed.connect(func(strength: float):
			if w.brain == null: settings.rumble(i, 0.2, minf(strength / 500.0, 1.0), 0.25))
	_training = settings.mode == settings.Mode.TRAINING
	items_enabled = items_enabled and settings.items
	# The wrestlers picked on character select (a mirror match gets P2 the
	# alternate colors). In Training the bag keeps its own look.
	for i in (1 if _training else 2):
		var id: String = settings.characters[i]
		if use_roster and Roster.WRESTLERS.has(id):
			Roster.apply([p1, p2][i], id, i == 1 and id == settings.characters[0])
	if _training:
		# Player 2 becomes a punching bag: never moves, never runs out of stocks.
		p2.brain = CpuBrain.new("bag")
		p2.infinite_stocks = true
		p2.tag = "BAG"
		if bag_sprite_sheet:
			p2.sprite_sheet = bag_sprite_sheet
		$HUD/P2Stocks.hide()
		$HUD/P1Stocks.hide()
		p1.infinite_stocks = true
		p2.got_hit.connect(_on_bag_hit)
		training_info.show()
		_update_training_info()
		$HUD/P1Name.text = _display_name(p1)
		return
	for i in 2:
		var w: Wrestler = [p1, p2][i]
		w.stocks = settings.stocks
		var level: String = settings.cpu_difficulty(i)
		if level != "":
			w.brain = CpuBrain.new(level)
			w.tag = "CPU%d" % (i + 1)
	$HUD/P1Name.text = _display_name(p1)
	$HUD/P2Name.text = _display_name(p2)


## "HANK (CPU1)", or just "P1" without a roster pick (scene run on its own).
func _display_name(w: Wrestler) -> String:
	if w.character == "":
		return w.tag
	var tag: String = Roster.WRESTLERS[w.character]["tag"]
	return tag if w.tag.begins_with("P") else "%s (%s)" % [tag, w.tag]


func _on_bag_hit(damage: float) -> void:
	if p2.last_hit_was_combo and _combo > 0:
		_combo += 1
		_combo_damage += damage
	else:
		_combo = 1
		_combo_damage = damage
	_best_combo = maxi(_best_combo, _combo)
	_update_training_info()


## The button reminder along the bottom. Training spells out every move,
## with the player's own buttons (controller ones if a pad is plugged in).
func _update_controls_label() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	var label: Label = $HUD/Controls
	if gs == null:
		return
	var pad := not Input.get_connected_joypads().is_empty()
	var b := func(control: String) -> String:
		return gs.pad_names(0, control) if pad else gs.key_names(0, control)
	if _training:
		label.offset_top = 616.0
		label.add_theme_font_size_override("font_size", 16)
		label.text = ("Strike [%s]: jab, side = big boot, up = headbutt, down = leg sweep      " +
				"Heavy [%s]: lariat, side = spear, up = uppercut, down = stomp\n" +
				"Jump [%s or Up]      Shield [%s]      Grab [%s], then:  Strike suplex,  Heavy DDT,  Grab whip,  " +
				"Finisher [%s] press,  Shield hip toss,  Jump to leap with them\n" +
				"In the air: Strike flying elbow, down = elbow drop      Heavy dropkick, up = rising knee, down = leg drop      " +
				"Holding a chair: Strike swings it, Heavy throws it") % [
				b.call("attack"), b.call("heavy"), b.call("jump"), b.call("shield"), b.call("grab"), b.call("finisher")]
		return
	var parts: Array[String] = []
	for slot in 2:
		var names: Array[String] = []
		for c in ["jump", "attack", "heavy", "grab", "shield", "finisher"]:
			names.append("%s %s" % [gs.CONTROLS[c], gs.key_names(slot, c)])
		parts.append("P%d: %s" % [slot + 1, ", ".join(names)])
	var pad_names: Array[String] = []
	for c in ["jump", "attack", "heavy", "grab", "shield", "finisher"]:
		pad_names.append("%s %s" % [gs.CONTROLS[c], gs.pad_names(0, c)])
	parts.append("Pad: " + ", ".join(pad_names))
	label.text = "     ".join(parts) + "     Up also jumps     Esc: menu"


# --- Meter, signatures and finishers ---

var _meters: Array[Control] = []
var _bars_top: ColorRect
var _bars_bottom: ColorRect
var _banner: Label


## A meter bar under each player's stocks, and a "FINISHER!" prompt when
## their finisher is ready.
func _connect_finisher(w: Wrestler) -> void:
	var slot := 0 if w == p1 else 1
	var box := Control.new()
	box.position = Vector2(240.0 + slot * 640.0, 154.0)
	$HUD.add_child(box)
	_meters.append(box)
	var back := ColorRect.new()
	back.color = Color(0, 0, 0, 0.6)
	back.size = Vector2(160, 12)
	box.add_child(back)
	var fill := ColorRect.new()
	fill.position = Vector2(2, 2)
	fill.size = Vector2(0, 8)
	fill.color = Color(1.0, 0.75, 0.2)
	box.add_child(fill)
	var prompt := Label.new()
	prompt.position = Vector2(-40, 14)
	prompt.size = Vector2(240, 24)
	prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt.add_theme_font_size_override("font_size", 16)
	prompt.add_theme_color_override("font_outline_color", Color.BLACK)
	prompt.add_theme_constant_override("outline_size", 6)
	box.add_child(prompt)
	var finisher_button := func() -> String:
		var gs := get_node_or_null("/root/GameSettings")
		if gs == null or w.brain != null:
			return ""
		var pad := not Input.get_connected_joypads().is_empty()
		return " [%s]" % (gs.pad_names(slot, "finisher") if pad else gs.key_names(slot, "finisher"))
	var refresh := func(_x = null) -> void:
		fill.size.x = 156.0 * w.meter / Wrestler.METER_MAX
		if w.finisher_ready():
			fill.color = Color(1.0, 0.3, 0.2)
			prompt.text = "FINISHER!" + finisher_button.call()
		elif w.meter >= Wrestler.METER_MAX:
			fill.color = Color(1.0, 0.95, 0.4)
			prompt.text = "SIGNATURE: Heavy"
		else:
			fill.color = Color(1.0, 0.75, 0.2)
			prompt.text = ""
	w.meter_changed.connect(refresh)
	w.finisher_ready_changed.connect(refresh)
	refresh.call()
	w.signature_landed.connect(func(move_name: String):
		arena.cheer()
		_show_message(move_name + "!", 0.8))
	w.finisher_started.connect(func(move_name: String):
		_play_cinematic(move_name, float(Finishers.TIMELINES[w.finisher]["duration"])))
	w.finisher_impact.connect(func(_move_name: String):
		arena.camera.add_shake(1.0)
		arena.cheer()
		# A split second of slow motion on the impact.
		Engine.time_scale = 0.3
		await get_tree().create_timer(0.3, true, false, true).timeout
		Engine.time_scale = 1.0)


func _build_cinematic_overlay() -> void:
	_bars_top = ColorRect.new()
	_bars_bottom = ColorRect.new()
	for bar in [_bars_top, _bars_bottom]:
		bar.color = Color.BLACK
		bar.size = Vector2(1280, 0)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		$HUD.add_child(bar)
	_banner = Label.new()
	_banner.position = Vector2(0, 600)
	_banner.size = Vector2(1280, 80)
	_banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_banner.add_theme_font_size_override("font_size", 46)
	_banner.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_banner.add_theme_color_override("font_outline_color", Color.BLACK)
	_banner.add_theme_constant_override("outline_size", 12)
	_banner.hide()
	$HUD.add_child(_banner)


## Letterbox bars, the move's name and a close camera for the finisher.
func _play_cinematic(move_name: String, duration: float) -> void:
	arena.camera.cinematic = true
	_banner.text = move_name + "!"
	_banner.show()
	message.hide()
	var tween := create_tween().set_parallel()
	tween.tween_property(_bars_top, "size:y", 90.0, 0.25)
	tween.tween_property(_bars_bottom, "size:y", 90.0, 0.25)
	tween.tween_property(_bars_bottom, "position:y", 630.0, 0.25).from(720.0)
	for node in [$HUD/P1Percent, $HUD/P2Percent, $HUD/Controls]:
		node.modulate.a = 0.3
	await get_tree().create_timer(duration).timeout
	arena.camera.cinematic = false
	_banner.hide()
	tween = create_tween().set_parallel()
	tween.tween_property(_bars_top, "size:y", 0.0, 0.3)
	tween.tween_property(_bars_bottom, "position:y", 720.0, 0.3)
	for node in [$HUD/P1Percent, $HUD/P2Percent]:
		node.modulate.a = 1.0
	$HUD/Controls.modulate.a = 0.6


func _update_training_info() -> void:
	training_info.text = "TRAINING     Combo: %d hits, %d%%     Best: %d     R: reset bag     Esc: menu" \
			% [_combo, int(_combo_damage), _best_combo]


func _connect_hud(w: Wrestler, percent_label: Label, stocks_label: Label) -> void:
	w.percent_changed.connect(_on_percent_changed.bind(percent_label))
	w.stocks_changed.connect(_on_stocks_changed.bind(stocks_label))
	w.stock_lost.connect(_on_stock_lost)
	_on_percent_changed(w.percent, percent_label)
	_on_stocks_changed(w.stocks, stocks_label)


func _countdown() -> void:
	for text in ["3", "2", "1"]:
		_show_message(text)
		await get_tree().create_timer(0.6).timeout
	p1.can_act = true
	p2.can_act = true
	_show_message("GO!", 0.6)
	if _training:
		$HUD/P2Name.text = "BAG"


func _process(delta: float) -> void:
	_update_item_spawns(delta)
	if _struggle:
		_update_struggle_bar()
	if Input.is_action_just_pressed("menu"):
		get_tree().change_scene_to_file(menu_scene)
		return
	if _training and Input.is_action_just_pressed("restart"):
		_reset_bag()
	elif _game_over and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
	# F1 swaps to the flat 2D view, handy for checking hitboxes.
	if Input.is_action_just_pressed("toggle_view"):
		gameplay.visible = not gameplay.visible
		arena.visible = not gameplay.visible


## Every so often, drop a chair, table or ladder in from above.
func _update_item_spawns(delta: float) -> void:
	if not items_enabled or _game_over or not p1.can_act:
		return
	_item_timer -= delta
	if _item_timer > 0.0:
		return
	_item_timer = randf_range(item_spawn_time.x, item_spawn_time.y)
	var items := get_tree().get_nodes_in_group("items")
	if items.size() >= max_items:
		return
	# Chairs are the most common. Only one table and one ladder at a time.
	var kinds := [Item.Kind.CHAIR, Item.Kind.CHAIR, Item.Kind.TABLE, Item.Kind.LADDER]
	for it in items:
		if (it as Item).kind != Item.Kind.CHAIR:
			kinds.erase((it as Item).kind)
	var x := randf_range(ring.global_position.x - ring.width / 2.0 + 60.0, ring.global_position.x + ring.width / 2.0 - 60.0)
	if randf() < 0.25:  # Sometimes it lands out on the ringside floor instead.
		x = [randf_range(120.0, 260.0), randf_range(1020.0, 1160.0)].pick_random()
	spawn_item(kinds.pick_random(), Vector2(x, -80.0))


## Drop an item into the match at `where` (it falls until it lands).
func spawn_item(kind: Item.Kind, where: Vector2) -> Item:
	var it := Item.new()
	it.kind = kind
	it.stages = [ring, $Gameplay/Floor]
	it.position = where
	gameplay.add_child(it)
	arena.add_item_view(it)
	it.toppled.connect(func():
		arena.camera.add_shake(0.5)
		arena.cheer()
		_show_message("TIMBER!", 0.7))
	return it


func _reset_bag() -> void:
	p2.percent = 0.0
	p2.percent_changed.emit(0.0)
	p2.global_position = Vector2(820, 470)
	p2.velocity = Vector2.ZERO
	_combo = 0
	_combo_damage = 0.0
	_update_training_info()


func _on_percent_changed(percent: float, label: Label) -> void:
	label.text = "%d%%" % int(percent)
	# White at 0%, turning red as it climbs, like Smash.
	label.modulate = Color.WHITE.lerp(Color(1.0, 0.15, 0.1), clampf(percent / 150.0, 0.0, 1.0))


func _on_stocks_changed(stocks: int, label: Label) -> void:
	label.text = "● ".repeat(maxi(stocks, 0)).strip_edges()


func _on_stock_lost() -> void:
	arena.camera.add_shake(0.8)
	arena.cheer()
	if not _game_over:
		_show_message("K.O.!", 0.8)


func _on_eliminated(winner: Wrestler) -> void:
	_end_match(winner, "")


## `how` is "" for running them out of stocks, or "PINFALL" / "SUBMISSION".
func _end_match(winner: Wrestler, how: String) -> void:
	if _game_over:
		return
	_game_over = true
	var wins := "WINS" if how == "" else "WINS BY " + how
	_show_message("%s %s!\nR: play again     Esc: menu" % [_display_name(winner), wins])


# --- Pins and submissions ---

var _struggle: Control
var _struggle_label: Label
var _struggle_escape: ColorRect
var _struggle_hold: ColorRect


func _connect_pins(w: Wrestler) -> void:
	w.pin_started.connect(func(): _show_message("COVER!", 0.6))
	w.pin_count.connect(func(count: int):
		arena.camera.add_shake(0.15)
		_show_message("%d!" % count, 0.7 if count < 3 else 0.0))
	w.kicked_out.connect(func():
		arena.cheer()
		_show_message("KICK OUT!", 0.8))
	w.submission_started.connect(func(): _show_message("SUBMISSION!", 0.8))
	w.reversal.connect(func():
		arena.cheer()
		arena.camera.add_shake(0.4)
		_show_message("REVERSAL!", 0.9))
	w.pin_won.connect(_on_hold_won.bind(w, "PINFALL"))
	w.submission_won.connect(_on_hold_won.bind(w, "SUBMISSION"))


func _on_hold_won(w: Wrestler, how: String) -> void:
	arena.cheer()
	if _training:
		_show_message("3! PINFALL!" if how == "PINFALL" else "TAP OUT!", 1.2)
		await get_tree().create_timer(1.2).timeout
		_reset_bag()
		return
	if how == "SUBMISSION":
		_show_message("TAP OUT!", 0.8)
		await get_tree().create_timer(0.8).timeout
	_end_match(w, how)


## "MASH TO KICK OUT!": how close the one on the bottom is to escaping, and
## how close the count (or the hold) is to finishing them.
func _build_struggle_bar() -> void:
	_struggle = Control.new()
	_struggle.position = Vector2(440, 470)
	_struggle.hide()
	$HUD.add_child(_struggle)
	_struggle_label = Label.new()
	_struggle_label.size = Vector2(400, 30)
	_struggle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_struggle_label.add_theme_font_size_override("font_size", 22)
	_struggle_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_struggle_label.add_theme_constant_override("outline_size", 8)
	_struggle.add_child(_struggle_label)
	for i in 2:
		var back := ColorRect.new()
		back.color = Color(0, 0, 0, 0.6)
		back.position = Vector2(40, 34 + i * 18)
		back.size = Vector2(320, 14)
		_struggle.add_child(back)
		var fill := ColorRect.new()
		fill.position = back.position + Vector2(2, 2)
		fill.size = Vector2(0, 10)
		fill.color = Color(0.4, 0.9, 0.4) if i == 0 else Color(1.0, 0.35, 0.3)
		_struggle.add_child(fill)
		if i == 0:
			_struggle_escape = fill
		else:
			_struggle_hold = fill


func _update_struggle_bar() -> void:
	for pair in [[p1, p2], [p2, p1]]:
		var top: Wrestler = pair[0]
		var bottom: Wrestler = pair[1]
		if top.state == Wrestler.State.PINNING or top.state == Wrestler.State.SUBMITTING:
			_struggle.show()
			var pin := top.state == Wrestler.State.PINNING
			_struggle_label.text = "%s: MASH TO %s!" % [_display_name(bottom), "KICK OUT" if pin else "ESCAPE"]
			_struggle_escape.size.x = 316.0 * bottom.escape_ratio()
			_struggle_hold.size.x = 316.0 * top.hold_progress()
			return
	_struggle.hide()


## Show text in the middle of the screen. With a duration, it hides itself.
func _show_message(text: String, duration: float = 0.0) -> void:
	_message_id += 1
	var my_id := _message_id
	message.text = text
	message_shown.emit(text)
	message.show()
	if duration > 0.0:
		await get_tree().create_timer(duration).timeout
		if my_id == _message_id:
			message.hide()
