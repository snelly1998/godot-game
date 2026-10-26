extends Node2D
## The match: connects the wrestlers to the HUD, runs the "3, 2, 1, GO!"
## countdown, shows KOs, and declares a winner.

## Anyone past this rectangle loses a stock. It's a bit bigger than the
## 1280x720 screen, so you see people fly off before they're gone.
@export var blast_zone := Rect2(-250, -450, 1780, 1350)
@export var respawn_position := Vector2(640, 100)

var _game_over: bool = false
var _message_id: int = 0  # Lets an old message timer know it's been replaced.

@onready var p1: Wrestler = $Gameplay/Player1
@onready var p2: Wrestler = $Gameplay/Player2
@onready var message: Label = $HUD/Message
@onready var ring: StageBlock = $Gameplay/Ring
@onready var arena: Arena = $Arena
@onready var gameplay: Node2D = $Gameplay


func _ready() -> void:
	for w in [p1, p2]:
		w.blast_zone = blast_zone
		w.respawn_position = respawn_position
		w.ring = ring
	p1.opponent = p2
	p2.opponent = p1

	# The 2D gameplay is hidden; players see the 3D arena built from it.
	arena.setup(ring, $Gameplay/Floor, [p1, p2])
	gameplay.visible = false
	for w in [p1, p2]:
		w.got_hit.connect(func(damage: float): arena.camera.add_shake(damage * 0.035))
		w.slammed.connect(func(strength: float): arena.camera.add_shake(strength / 1200.0))

	# Hook each wrestler's signals up to its own HUD labels. bind() adds
	# extra arguments, so one function can serve both players.
	_connect_hud(p1, $HUD/P1Percent, $HUD/P1Stocks)
	_connect_hud(p2, $HUD/P2Percent, $HUD/P2Stocks)
	p1.eliminated.connect(_on_eliminated.bind(p2))
	p2.eliminated.connect(_on_eliminated.bind(p1))

	_countdown()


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


func _process(_delta: float) -> void:
	if _game_over and Input.is_action_just_pressed("restart"):
		get_tree().reload_current_scene()
	# F1 swaps to the flat 2D view, handy for checking hitboxes.
	if Input.is_action_just_pressed("toggle_view"):
		gameplay.visible = not gameplay.visible
		arena.visible = not gameplay.visible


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
	if _game_over:
		return
	_game_over = true
	_show_message("%s WINS!\nPress R to play again" % winner.tag)


## Show text in the middle of the screen. With a duration, it hides itself.
func _show_message(text: String, duration: float = 0.0) -> void:
	_message_id += 1
	var my_id := _message_id
	message.text = text
	message.show()
	if duration > 0.0:
		await get_tree().create_timer(duration).timeout
		if my_id == _message_id:
			message.hide()
