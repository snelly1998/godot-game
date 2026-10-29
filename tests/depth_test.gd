extends SceneTree
# Run from this folder with:  godot --headless -s tests/depth_test.gd
# Moving around the whole ring: walking in depth, the front and back ropes,
# the apron and the barricade, lining up hits, ring-outs off the front and
# back, and the four turnbuckles.

var main
var p1: Wrestler
var p2: Wrestler
var ring: StageBlock
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func tap(action: String, frames := 1) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0
		w.state = Wrestler.State.NORMAL; w.ladder = null
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1; p2.facing = -1
	await wait(20)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	ring = p1.ring
	p2.stocks = 99

	# Walking in depth
	await place(Vector2(500, 470), 0.0, Vector2(800, 470), 0.0)
	await hold("p1_up", 20)
	check(p1.depth < -60.0 and p1.is_on_floor() and absf(p1.global_position.x - 500.0) < 2.0,
			"up walks straight back, away from the camera (depth %.0f)" % p1.depth)
	await place(Vector2(500, 470), 0.0, Vector2(800, 470), 0.0)
	Input.action_press("p1_down"); Input.action_press("p1_right"); await wait(20)
	var diagonal := Vector2(p1.velocity.x, p1.depth_velocity).length()
	Input.action_release("p1_down"); Input.action_release("p1_right")
	check(diagonal <= p1.run_speed + 1.0 and p1.depth > 20.0 and p1.global_position.x > 520.0,
			"diagonals move both ways, no faster than walking (%.0f px/s)" % diagonal)

	# Squared up: walking only in depth, you keep facing them
	await place(Vector2(600, 470), 0.0, Vector2(350, 470), 0.0)
	await hold("p1_down", 10)
	check(p1.facing == -1, "walking in depth turns you to face your opponent")

	# The back ropes stop you, keep walking and you roll out under them
	await place(Vector2(640, 470), 0.0, Vector2(900, 470), 0.0)
	await hold("p1_up", 75)
	check(absf(p1.depth - (ring.rope_back() + Wrestler.BODY_DEPTH / 2.0)) < 3.0 and p1.global_position.y < 471.0,
			"the back ropes stop you (depth %.0f)" % p1.depth)
	await hold("p1_up", 40)
	await wait(40)
	check(p1.depth < -ring.depth / 2.0 and absf(p1.global_position.y - 620.0) < 3.0,
			"keep walking into them: roll out to the floor behind the ring (depth %.0f, y %.0f)" % [p1.depth, p1.global_position.y])
	await hold("p1_up", 120)
	check(absf(p1.depth - (Wrestler.BARRICADE_DEPTH + Wrestler.BODY_DEPTH / 2.0)) < 2.0, "the crowd barricade stops you (depth %.0f)" % p1.depth)
	# Back toward the ring: the apron is a wall from the floor...
	await hold("p1_down", 90)
	check(p1.depth < -ring.depth / 2.0 and absf(p1.global_position.y - 620.0) < 3.0,
			"the ring apron blocks you on the floor (depth %.0f)" % p1.depth)
	# ...so jump up onto it, and over the ropes.
	Input.action_press("p1_down"); Input.action_press("p1_jump"); await wait(13); Input.action_release("p1_jump"); await wait(1)
	await tap("p1_jump"); await wait(45)
	Input.action_release("p1_down"); await wait(30)
	check(absf(p1.global_position.y - 470.0) < 3.0 and ring.inside_ropes(p1.global_position.x, p1.depth),
			"jump back in over the back ropes (depth %.0f, y %.0f)" % [p1.depth, p1.global_position.y])

	# The front barricade stops you too: no walking off the front any more
	await place(Vector2(400, 620), ring.depth / 2.0 + 80.0, Vector2(900, 470), 0.0)
	var stocks := p1.stocks
	p1.stocks = 99
	await hold("p1_down", 120)
	await wait(60)
	check(p1.stocks == 99 and p1.is_on_floor() and p1.depth > ring.depth / 2.0,
			"walk toward the camera on the floor: the front barricade stops you (depth %.0f)" % p1.depth)

	# Hits only land on someone lined up with you
	await place(Vector2(600, 470), 0.0, Vector2(645, 470), 130.0)
	await tap("p1_attack"); await wait(20)
	check(p2.percent == 0.0, "a jab misses someone well in front of you (%.0f%%)" % p2.percent)
	await place(Vector2(600, 470), 0.0, Vector2(645, 470), 30.0)
	await tap("p1_attack"); await wait(20)
	check(p2.percent > 0.0, "a jab hits someone a little in front (%.0f%%)" % p2.percent)
	await place(Vector2(600, 470), 0.0, Vector2(680, 470), 75.0)
	await tap("p1_heavy"); await wait(30)
	check(p2.percent > 0.0, "the lariat slides over to line up and hits (%.0f%%)" % p2.percent)

	# Hold down as a big hit lands: it sends them toward the camera, over the front ropes
	await place(Vector2(600, 470), 200.0, Vector2(680, 470), 210.0)
	p2.percent = 120.0
	await tap("p1_heavy"); Input.action_press("p1_down"); await wait(20); Input.action_release("p1_down")
	var furthest := 0.0
	for i in 70:
		await wait(1)
		furthest = maxf(furthest, p2.depth)
	check(furthest > ring.depth / 2.0,
			"a big hit leaning toward the front sends them over the front ropes (depth %.0f)" % furthest)
	while p2.state != Wrestler.State.NORMAL: await wait(1)  # Into the front barricade: wait till they're back up.
	await wait(30)

	# Grabbing lines them up
	await place(Vector2(600, 470), 0.0, Vector2(645, 470), 25.0)
	await tap("p1_grab"); await wait(10)
	check(p1.state == Wrestler.State.HOLDING and absf(p2.depth - p1.depth) < 0.5,
			"grabbing pulls them onto your line (state %d, %.0f vs %.0f)" % [p1.state, p1.depth, p2.depth])
	await wait(100)

	# Double-tap to run off the ropes
	await place(Vector2(700, 470), 0.0, Vector2(300, 470), 0.0)
	await tap("p1_right", 2); Input.action_press("p1_right"); await wait(3)  # (Keep holding it: a sprint.)
	check(p1.state == Wrestler.State.RUNNING, "double-tap to run")
	await wait(60)
	Input.action_release("p1_right")

	# All four corners have a turnbuckle; jump in one to climb it
	var corners := get_nodes_in_group("turnbuckles")
	var depths := {}
	for t in corners:
		depths[signf((t as Item).depth)] = true
	check(corners.size() == 4 and depths.size() == 2, "four turnbuckles, front and back (%d)" % corners.size())
	await place(Vector2(ring.rope_left() + 20.0, 470), ring.rope_back() + 18.0, Vector2(900, 470), 0.0)
	await tap("p1_jump"); await wait(3)
	check(p1.state == Wrestler.State.CLIMBING and p1.ladder.kind == Item.Kind.TURNBUCKLE and p1.global_position.y < 400.0 \
			and p1.facing == 1, "jump in the back corner: straight up on the turnbuckle, facing in")
	Input.action_press("p1_jump"); await wait(3); Input.action_release("p1_jump")
	check(p1.depth_velocity > 50.0, "diving off the corner heads into the ring (depth speed %.0f)" % p1.depth_velocity)
	await wait(80)
	await place(Vector2(ring.rope_right() - 50.0, 470), ring.rope_front() - 18.0, Vector2(400, 470), 0.0)
	await hold("p1_right", 8)
	check(p1.state != Wrestler.State.CLIMBING, "brushing the corner doesn't climb it")
	await wait(30)  # (Not a double tap: that would be a run.)
	await hold("p1_right", int(Wrestler.CLIMB_PUSH_TIME * 60.0) + 4)
	check(p1.state == Wrestler.State.CLIMBING and p1.ladder.kind == Item.Kind.TURNBUCKLE,
			"keep walking into the front corner: up the turnbuckle, no jump needed (state %d)" % p1.state)
	await wait(60)
	p1.stocks = stocks

	print("DONE, %d failures" % fails)
	quit(fails)
