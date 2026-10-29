extends SceneTree
# Record it with:
#   xvfb-run -a godot --rendering-driver opengl3 --write-movie /full/path/tables.avi --fixed-fps 60 -s tests/tables_showcase.gd
# Tables and ladders: folded, carried, set up, leaned in the corner and on the
# ropes, and everything going through them.
var settings
var main
var p1: Wrestler
var p2: Wrestler
var ring: StageBlock
var mat_y: float
var floor_y: float
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func hold(action: String, frames: int) -> void:
	Input.action_press(action); await wait(frames); Input.action_release(action)

func reset(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.lose_item(); w.ladder = null
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false
		w.percent = 30.0; w.percent_changed.emit(30.0)
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1 if b.x > a.x else -1; p2.facing = -p1.facing
	await wait(20)

func say(text: String) -> void:
	caption.text = text

func whip(dir: int, corner := 0.0) -> void:
	p2.state = Wrestler.State.NORMAL
	p2.get_whipped(Wrestler.THROWS["irish_whip"], dir, corner)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots[0] = "Human"
	settings.slots[1] = "Human"
	settings.slots[2] = "Off"
	settings.slots[3] = "Off"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 34)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 10)
	caption.position = Vector2(0, 120); caption.size = Vector2(1280, 60)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	_run()

func _run() -> void:
	while not main._started: await wait(1)
	ring = main.ring
	mat_y = ring.global_position.y
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	while not p1.can_act: await wait(1)
	var mid := ring.global_position.x

	# Folded table: carry it, set it up, powerbomb through it.
	await reset(Vector2(mid - 160, mat_y), 0.0, Vector2(mid + 200, mat_y), 0.0)
	say("Tables drop in folded up")
	main.spawn_item(Item.Kind.TABLE, Vector2(mid - 110, -60), 0.0, true)
	await wait(70)
	say("Grab: pick it up")
	await tap("p1_grab"); await wait(20)
	await hold("p1_right", 30); await wait(10)
	say("Grab again: set it up")
	await tap("p1_grab"); await wait(50)
	p2.global_position.x = p1.global_position.x + 45.0; p2.facing = -1
	await wait(10)
	say("...and powerbomb them through it!")
	await tap("p1_grab"); await wait(12)
	await tap("p1_jump")
	await wait(150)

	# Table shot.
	await reset(Vector2(mid - 60, mat_y), 0.0, Vector2(mid + 10, mat_y), 0.0)
	var shot: Item = main.spawn_item(Item.Kind.TABLE, Vector2(mid - 100, mat_y - 5), 0.0, true)
	await wait(20)
	say("Strike while carrying it: TABLE SHOT")
	await tap("p1_grab"); await wait(25)
	await tap("p1_attack"); await wait(60)
	await tap("p1_grab"); await wait(60)

	# In the corner.
	await reset(Vector2(ring.rope_right() - 70, mat_y), ring.rope_front() - 70.0, Vector2(mid - 100, mat_y), 0.0)
	p1.item = shot if is_instance_valid(shot) else null
	if p1.item: shot.pick_up(p1)
	say("Set it up in the corner...")
	await tap("p1_grab"); await wait(40)
	p1.global_position = Vector2(mid - 140, mat_y); p1.depth = 0.0
	p2.global_position = Vector2(mid - 100, mat_y); p2.depth = 0.0
	await wait(20)
	say("...and Irish whip them through it!")
	whip(1, 1.0)
	await wait(170)

	# Missed dive.
	await reset(Vector2(mid + 100, mat_y), 0.0, Vector2(mid - 250, mat_y), -150.0)
	main.spawn_item(Item.Kind.TABLE, Vector2(mid + 100, mat_y - 5), 0.0)
	await wait(30)
	say("Dive off the top and miss: YOU go through it")
	p1.global_position = Vector2(mid + 100, mat_y - 260.0); p1.velocity = Vector2.ZERO
	p1._air_peak_y = p1.global_position.y
	await wait(2)
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(170)

	# Knocked back through a table.
	await reset(Vector2(mid - 200, mat_y), 0.0, Vector2(mid - 150, mat_y), 0.0)
	main.spawn_item(Item.Kind.TABLE, Vector2(mid - 20, mat_y - 5), 0.0)
	await wait(30)
	p2.percent = 140.0; p2.percent_changed.emit(140.0)
	say("Knock them back into a table: through it")
	await tap("p1_heavy")
	await wait(150)

	# Laid on the table, then the leg drop.
	await reset(Vector2(mid - 150, mat_y), 0.0, Vector2(mid - 100, mat_y), 0.0)
	main.spawn_item(Item.Kind.TABLE, Vector2(mid + 10, mat_y - 5), 0.0)
	p2.state = Wrestler.State.KNOCKDOWN; p2._set_lying(true); p2._down_left = 6.0; p2._down_on_mat = true
	await wait(30)
	say("Down next to a table: grab, then Up + Grab to lay them on it")
	await tap("p1_grab"); await wait(30)
	Input.action_press("p1_up"); await tap("p1_grab"); Input.action_release("p1_up")
	await wait(30)
	say("...climb up and LEG DROP them through it")
	p1.global_position = Vector2(mid + 10, mat_y - 220.0); p1.velocity = Vector2.ZERO
	p1._air_peak_y = p1.global_position.y
	await wait(2)
	Input.action_press("p1_down"); await tap("p1_heavy"); Input.action_release("p1_down")
	await wait(160)

	# Knocked off the ladder, onto the table below.
	for it in get_nodes_in_group("items"): it.queue_free()
	await reset(Vector2(mid - 140, mat_y), 0.0, Vector2(mid + 250, mat_y), 0.0)
	var high: Item = main.spawn_item(Item.Kind.LADDER, Vector2(mid - 30, mat_y - 5), 0.0)
	main.spawn_item(Item.Kind.TABLE, Vector2(mid + 120, mat_y - 5), 0.0)
	await wait(40)
	p2.global_position = Vector2(high.global_position.x + 40, mat_y); p2.facing = -1
	await wait(5)
	await tap("p2_jump")
	await hold("p2_up", 80)
	say("Knock the ladder over: they fall through the table")
	p1.global_position.x = high.global_position.x - 110; p1.facing = 1
	await wait(10)
	await tap("p1_jump"); await wait(8)
	await tap("p1_heavy")
	await wait(170)

	# Ladders.
	for it in get_nodes_in_group("items"): it.queue_free()
	await reset(Vector2(mid - 160, mat_y), 0.0, Vector2(mid + 230, mat_y), 0.0)
	say("Ladders come in folded too")
	var ladder: Item = main.spawn_item(Item.Kind.LADDER, Vector2(mid - 110, -100), 0.0, true)
	await wait(70)
	await tap("p1_grab"); await wait(30)
	say("Grab again to open it up")
	await tap("p1_grab"); await wait(70)
	say("Lean it on the ropes...")
	await tap("p1_grab"); await wait(10)
	p1.global_position = Vector2(ring.rope_right() - 50, mat_y); p1.facing = 1
	await wait(30)
	await tap("p1_grab"); await wait(40)
	p1.global_position = Vector2(mid - 90, mat_y)
	p2.global_position = Vector2(mid - 50, mat_y); p2.depth = 0.0
	await wait(20)
	say("...whip them into the steel")
	whip(1)
	await wait(150)
	await reset(Vector2(ring.rope_left() + 70, mat_y), ring.rope_back() + 70.0, Vector2(mid + 120, mat_y), 0.0)
	ladder.global_position = Vector2(ring.rope_left() + 90, mat_y); ladder.depth = ring.rope_back() + 70.0
	ladder.folded = true; ladder.rope_lean = Vector2.ZERO; ladder.propped = null; ladder.mode = Item.Mode.RESTING
	await wait(5)
	say("Or wedge it in the corner")
	await tap("p1_grab"); await wait(10)
	p1.facing = -1
	await tap("p1_grab"); await wait(40)
	p1.global_position = Vector2(mid + 160, mat_y); p1.depth = 0.0
	p2.global_position = Vector2(mid + 120, mat_y); p2.depth = 0.0
	await wait(15)
	whip(-1, -1.0)
	await wait(150)

	# The announce table.
	var front: StageBlock = main.props[0] if not main.props.is_empty() else null
	if front:
		var x := front.global_position.x + front.width / 2.0 + 60.0
		await reset(Vector2(x + 50, floor_y), front.depth_center, Vector2(x, floor_y), front.depth_center)
		say("And the announce table")
		p1.facing = -1; p2.facing = 1
		await wait(20)
		await tap("p1_grab"); await wait(12)
		await tap("p1_jump")
		await wait(200)
	say("")
	await wait(10)
	quit()
