extends SceneTree
# Run from this folder with:  godot --headless -s tests/items_test.gd
# Chairs, tables, ladders and high dives.

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func tap(action: String, frames := 1) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func place(a: Vector2, b: Vector2) -> void:
	for w in [p1, p2]:
		w.lose_item()
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.ladder = null
		w.depth = 0.0; w.depth_velocity = 0.0
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0
	p1.global_position = a; p2.global_position = b
	p1.facing = 1; p2.facing = -1
	await wait(20)

func clear_items() -> void:
	for it in get_nodes_in_group("items"):
		it.queue_free()
	await wait(2)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # We drop items in ourselves.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	if main.count_out:
		main.count_out.free()  # No DQs (or count-outs) while we try everything out.

	# Chairs
	await place(Vector2(560, 470), Vector2(700, 470))
	var chair: Item = main.spawn_item(Item.Kind.CHAIR, Vector2(590, 100))
	await wait(60)
	check(chair.mode == Item.Mode.RESTING and absf(chair.global_position.y - 470.0) < 1.0, "a chair drops in and lands on the mat (y %.0f)" % chair.global_position.y)
	await tap("p1_grab"); await wait(3)
	check(p1.item == chair and chair.mode == Item.Mode.CARRIED, "grab next to a chair picks it up")
	# Swing at the air first and watch where the chair (and its hitbox) goes.
	var arc: Array[Vector2] = []
	Input.action_press("p1_attack")
	for f in 45:
		await wait(1)
		if p1.state == Wrestler.State.ATTACK:
			arc.append(p1.chair_center())
	Input.action_release("p1_attack")
	var top := arc[0]
	for c in arc: top = c if c.y < top.y else top
	check(arc.size() > 20 and top.x < 10.0 and top.y < -110.0 and arc[16].x > 45.0 and arc[16].y > -70.0,
			"chair shot: wound up over the head (%s), then swung down in front (%s)" % [top.round(), arc[16].round()])
	await wait(30)
	p2.global_position = Vector2(p1.global_position.x + 55, 470)
	await wait(2)
	await tap("p1_attack"); await wait(30)
	check(p2.percent >= 13.0 * Wrestler.DAMAGE_SCALE and chair.hits_left == Item.CHAIR_HITS - 1, "chair shot hits hard (%s%%, %d hits left)" % [p2.percent, chair.hits_left])
	await place(Vector2(400, 470), Vector2(800, 470))
	chair = main.spawn_item(Item.Kind.CHAIR, Vector2(420, 400))
	await wait(30)
	await tap("p1_grab"); await wait(3)
	await tap("p1_heavy")
	var n := 0
	while p2.percent == 0.0 and n < 60: await wait(1); n += 1
	check(p1.item == null and p2.percent >= 10.0 * Wrestler.DAMAGE_SCALE - 0.01, "thrown chair flies across the ring and hits (%s%%)" % p2.percent)
	await place(Vector2(560, 470), Vector2(620, 470))
	await clear_items()
	chair = main.spawn_item(Item.Kind.CHAIR, Vector2(580, 400))
	await wait(30)
	await tap("p1_grab"); await wait(3)
	p2.facing = -1
	await tap("p2_attack"); await wait(10)
	check(p1.item == null and chair.mode != Item.Mode.CARRIED, "getting hit makes you drop the chair")
	await clear_items()

	# Tables
	await place(Vector2(600, 470), Vector2(650, 470))
	var table: Item = main.spawn_item(Item.Kind.TABLE, Vector2(690, 300))
	await wait(40)
	check(table.mode == Item.Mode.RESTING, "a table drops in and stands")
	await tap("p1_grab"); await wait(8)
	await tap("p1_finisher")  # Gorilla press... onto the table.
	n = 0
	while p2.state != Wrestler.State.KNOCKDOWN and n < 90: await wait(1); n += 1
	await wait(2)
	check(table.mode == Item.Mode.BROKEN and p2.percent >= 10.0 * Wrestler.DAMAGE_SCALE + Item.TABLE_DAMAGE,
			"slammed through the table: it breaks and hurts more (%s%%)" % p2.percent)
	await wait(120)
	await clear_items()

	# Ladders and high dives
	await place(Vector2(500, 470), Vector2(800, 470))
	var ladder: Item = main.spawn_item(Item.Kind.LADDER, Vector2(510, 200))
	await wait(40)
	await tap("p1_jump")
	check(p1.state == Wrestler.State.CLIMBING, "jump next to a ladder to climb it (state %s)" % p1.state)
	Input.action_press("p1_up"); await wait(90); Input.action_release("p1_up")
	check(p1.global_position.y <= ladder.top_y() + 2.0, "climb to the top (y %.0f, top %.0f)" % [p1.global_position.y, ladder.top_y()])
	await tap("p1_jump"); await wait(4)
	check(p1.state == Wrestler.State.NORMAL and p1.velocity.y < 0.0, "jump off the top of the ladder")
	await wait(80)
	check(p1.is_on_floor(), "lands back on the mat")
	await place(Vector2(ladder.global_position.x + 50, 470), Vector2(900, 470))
	await tap("p1_jump")
	check(p1.state == Wrestler.State.CLIMBING and p1.global_position.x > ladder.global_position.x and p1.facing == -1,
			"climb the other side too, facing the ladder")
	Input.action_press("p1_up"); await wait(90); Input.action_release("p1_up")
	check(absf(p1.global_position.x - ladder.global_position.x) < 3.0, "both legs meet at the top")
	await tap("p1_jump"); await wait(80)

	# Elbow drop from low vs from the top of the ladder
	await place(Vector2(600, 470), Vector2(640, 470))
	p2.state = Wrestler.State.NORMAL
	p1.global_position = Vector2(625, 400); p1.velocity = Vector2.ZERO
	await wait(1)
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(40)
	var low := p2.percent
	await place(Vector2(400, 470), Vector2(790, 470))
	ladder.global_position.x = 625
	await wait(2)
	p1.global_position = Vector2(625, 470)
	await wait(2)
	await tap("p1_jump")
	Input.action_press("p1_up"); await wait(90); Input.action_release("p1_up")
	Input.action_press("p1_right")  # Leap toward them.
	await tap("p1_jump"); await wait(14)
	Input.action_release("p1_right")
	var flyer := [0.0]
	p1.high_flying.connect(func(b): flyer[0] = b)
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(60)
	check(low > 0.0 and p2.percent > low * 1.8, "elbow drop off the ladder hits much harder (%s%% vs %s%%)" % [p2.percent, low])
	check(flyer[0] > 0.0 and p2.state in [Wrestler.State.KNOCKDOWN, Wrestler.State.GETUP], "a big dive flattens them (bonus %.2f)" % flyer[0])

	# Knocking the ladder over
	await clear_items()
	await place(Vector2(520, 470), Vector2(900, 470))
	ladder = main.spawn_item(Item.Kind.LADDER, Vector2(600, 300))
	await wait(40)
	await tap("p1_attack"); await wait(14)
	check(ladder.mode == Item.Mode.RESTING and ladder.shake > 0.0, "one jab just rocks the ladder")
	await tap("p1_attack"); await wait(14)
	await tap("p1_attack"); await wait(12)  # (The third is the combo kick: a little slower to come out.)
	check(ladder.mode == Item.Mode.TOPPLING and ladder.topple_dir == 1, "three strikes knock it over, away from you")
	var crashed := [false]
	ladder.toppled.connect(func(): crashed[0] = true)
	await wait(60)
	check(crashed[0], "it crashes down onto the mat")
	await clear_items()

	# Dropkick it with someone on top: they fly off and get hurt
	await place(Vector2(440, 470), Vector2(900, 470))
	ladder = main.spawn_item(Item.Kind.LADDER, Vector2(640, 300))
	await wait(40)
	p2.global_position.x = 700; p2.facing = -1
	await wait(2)
	await tap("p2_jump")
	Input.action_press("p2_up"); await wait(70); Input.action_release("p2_up")
	check(p2.state == Wrestler.State.CLIMBING and p2.global_position.y < 300, "P2 is up the ladder (y %.0f)" % p2.global_position.y)
	p1.global_position.x = 530
	await wait(2)
	Input.action_press("p1_jump"); await wait(10); Input.action_release("p1_jump")  # (Held: a full jump.)
	await tap("p1_heavy")
	n = 0
	while ladder.mode == Item.Mode.RESTING and n < 40: await wait(1); n += 1
	await wait(3)
	check(ladder.mode == Item.Mode.TOPPLING, "one dropkick knocks it over")
	check(p2.state == Wrestler.State.HITSTUN and p2.percent >= 12.0 * Wrestler.DAMAGE_SCALE and p2.velocity.x > 100.0,
			"P2 gets thrown off and hurt (%s%%, vx %.0f)" % [p2.percent, p2.velocity.x])
	await wait(90)

	print("DONE, %d failures" % fails)
	quit(fails)
