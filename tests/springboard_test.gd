extends SceneTree
# Springboards: the ropes sag and fling you, a move pushed into them (or
# running at them) springboards into it, dives over the top onto someone
# outside, short hops, and CPUs doing it. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/springboard_test.gd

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

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func release_all() -> void:
	for a in ["p1_left", "p1_right", "p1_up", "p1_down", "p1_jump", "p1_attack", "p1_heavy", "p1_grab"]:
		Input.action_release(a)

func place(a: Vector2, b: Vector2, b_depth := 0.0) -> void:
	release_all()
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0; w.ladder = null
		w.percent = 0.0; w.carry_rotation = 0.0; w._spring_load = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0
	p1.global_position = a; p2.global_position = b
	p2.depth = b_depth
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(20)

## P2 flat on their back, lying there a good while.
func lay_down_p2() -> void:
	p2._knock_down(true, Vector2.ZERO)
	p2._down_left = 5.0
	await wait(30)

## Push P1 into the right-hand ropes and press `button` (with `extra` held too).
func spring(button: String, extra := "") -> void:
	Input.action_press("p1_right")
	if extra != "": Input.action_press(extra)
	await wait(4)
	await tap(button)
	var n := 0
	while p1.is_spring_loading() and n < 20: await wait(1); n += 1  # (Sinks into the ropes first.)
	Input.action_release("p1_right")
	if extra != "": Input.action_release(extra)
	await wait(1)

## Wait until P1 lands from it (or `frames` go by); returns the highest point (smallest y).
func flight(frames := 120) -> float:
	var top := p1.global_position.y
	var left_floor := false
	for i in frames:
		await wait(1)
		top = minf(top, p1.global_position.y)
		if not p1.is_on_floor(): left_floor = true
		elif left_floor: break
	return top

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
	var by_ropes := Vector2(ring.rope_right() - 30.0, 470)

	# Jump into the ropes: they stretch out under you, then twang back.
	await place(by_ropes, Vector2(300, 470))
	var sprang := [0]
	p1.springboarded.connect(func(): sprang[0] += 1)
	Input.action_press("p1_right"); await wait(4)
	Input.action_press("p1_jump")
	await wait(1)
	var loading := p1.is_spring_loading()
	var sag := 0.0
	var k := 0
	while sprang[0] == 0 and k < 20:
		await wait(1); k += 1
		sag = maxf(sag, ring.rope_sag[StageBlock.rope_index(Vector2(1, 0))])
		loading = loading or p1.is_spring_loading()
	Input.action_release("p1_right")
	await wait(1)
	check(loading and sag > 20.0, "jumping into the ropes sinks you into them first (sag %.0f px)" % sag)
	check(sprang[0] == 1 and p1.velocity.x < -200.0 and p1.facing == -1, "then they fling you back into the ring (vx %.0f)" % p1.velocity.x)
	var back := 0.0
	for i in 20:
		await wait(1)
		back = minf(back, ring.rope_sag[0])
	Input.action_release("p1_jump")
	check(back < -3.0, "and the ropes snap back in past straight (%.0f px)" % back)
	var full := await flight()
	await wait(40)
	check(absf(ring.rope_sag[0]) < 0.5, "and settle down again (%.1f)" % ring.rope_sag[0])

	# Tap jump instead: a lower springboard, like a short hop.
	await place(by_ropes, Vector2(300, 470))
	Input.action_press("p1_right"); await wait(4)
	await tap("p1_jump")
	await wait(12)
	Input.action_release("p1_right")
	var short := await flight()
	check(sprang[0] == 2 and short > full + 40.0, "tap jump for a lower springboard (top %.0f vs %.0f held)" % [short, full])

	# Leaning on the ropes stretches them a little.
	await place(by_ropes, Vector2(300, 470))
	Input.action_press("p1_right"); await wait(12)
	check(ring.rope_sag[0] > 4.0, "walking into the ropes, they give a little (%.0f px)" % ring.rope_sag[0])
	Input.action_release("p1_right")

	# Strike pushed into the ropes: a springboard crossbody onto them.
	var landed := []
	p1.springboard_hit.connect(func(m): landed.append(m))
	await place(by_ropes, Vector2(by_ropes.x - 260.0, 470))
	await spring("p1_attack")
	check(p1.springboard_move == "springboard_crossbody", "strike into the ropes springboards into a crossbody (%s)" % p1.springboard_move)
	await flight()
	check(landed.has("springboard_crossbody") and p2.state == Wrestler.State.KNOCKDOWN and p2.down_face_up,
			"it lands on them and takes them down (%s, %s)" % [landed, Wrestler.State.keys()[p2.state]])

	# Heavy: a springboard moonsault, flipping backward.
	await place(by_ropes, Vector2(by_ropes.x - 220.0, 470))
	await spring("p1_heavy")
	check(p1.springboard_move == "springboard_moonsault", "heavy into the ropes is a moonsault (%s)" % p1.springboard_move)
	var turned := 0.0
	for i in 30:
		await wait(1)
		turned = maxf(turned, absf(p1.carry_rotation))
	await flight()
	check(turned > PI and landed.has("springboard_moonsault"), "flips over and lands on them (%.1f turns)" % (turned / TAU))
	await wait(30)
	check(p1.carry_rotation == 0.0, "the right way up afterwards")

	# Heavy with them lying down: a 450 splash.
	await place(by_ropes, Vector2(by_ropes.x - 200.0, 470))
	await lay_down_p2()
	await spring("p1_heavy")
	check(p1.springboard_move == "springboard_450", "heavy with them down is a 450 splash (%s)" % p1.springboard_move)
	await flight()
	check(landed.has("springboard_450"), "and it lands on them (%s)" % [landed])

	# Grab: a springboard cutter, face first into the mat.
	await place(by_ropes, Vector2(by_ropes.x - 230.0, 470))
	await spring("p1_grab")
	check(p1.springboard_move == "springboard_cutter", "grab into the ropes is a cutter (%s)" % p1.springboard_move)
	await flight()
	check(landed.has("springboard_cutter") and p2.state == Wrestler.State.KNOCKDOWN and not p2.down_face_up,
			"they're driven face first into the mat (%s)" % Wrestler.State.keys()[p2.state])

	# The front ropes work too, aiming at them across the ring.
	await place(Vector2(700, 470), Vector2(760, 470), ring.rope_back() + 60.0)
	p1.depth = ring.rope_front() - 30.0
	Input.action_press("p1_down"); await wait(4)
	await tap("p1_attack"); await wait(10)
	Input.action_release("p1_down")
	check(p1.springboard_move == "springboard_crossbody" and p1.depth_velocity < -200.0, "off the front ropes too (depth speed %.0f)" % p1.depth_velocity)
	await flight()
	check(p2.state == Wrestler.State.KNOCKDOWN, "and it gets them at the back of the ring")

	# Them right there against the ropes: a move at them, not a springboard.
	await place(Vector2(ring.rope_right() - 90.0, 470), Vector2(ring.rope_right() - 30.0, 470))
	Input.action_press("p1_right"); await wait(3)
	await tap("p1_attack"); await wait(2)
	Input.action_release("p1_right")
	check(p1.springboard_move == "" and not p1.is_spring_loading() and p1.current_move == "big_boot", "with them in the way it's just a move at them (%s)" % p1.current_move)

	# Running at the ropes away from them: a move bounces you off them into it.
	await place(Vector2(ring.rope_right() - 300.0, 470), Vector2(ring.rope_right() - 520.0, 470))
	p1._start_running(1, false)
	var n := 0
	while ring.rope_right() - p1.global_position.x > 80.0 and n < 60: await wait(1); n += 1
	await tap("p1_attack"); await wait(14)
	check(p1.springboard_move == "springboard_crossbody" and p1.velocity.x < 0.0, "running at the ropes, strike springboards back at them (%s)" % p1.springboard_move)
	await flight()

	# Them down on the floor outside: over the top rope onto them.
	var outside := Vector2(ring.rope_right() + 120.0, 0)
	await place(by_ropes, Vector2(outside.x, 560))
	n = 0
	while not p2.is_on_floor() and n < 60: await wait(1); n += 1
	check(p2.global_position.y > ring.global_position.y + 20.0, "(they're down on the floor, y %.0f)" % p2.global_position.y)
	await spring("p1_attack")
	check(p1.springboard_move == "springboard_plancha" and p1.velocity.x > 0.0, "strike at the ropes with them outside dives out over the top (%s)" % p1.springboard_move)
	await flight(150)
	check(p1.global_position.x > ring.rope_right() and landed.has("springboard_plancha") and p2.state == Wrestler.State.KNOCKDOWN,
			"onto them on the floor (x %.0f, %s)" % [p1.global_position.x, landed])

	# Run into the ropes yourself: they sling you back faster, and a running
	# lariat off that hits harder than one off a plain run.
	await place(Vector2(ring.rope_right() - 300.0, 470), Vector2(ring.rope_right() - 600.0, 470))
	var rebounds := [0]
	p1.rebounded.connect(func(): rebounds[0] += 1)
	p1._start_running(1, false)
	n = 0
	while rebounds[0] == 0 and n < 90: await wait(1); n += 1
	await wait(2)
	check(rebounds[0] == 1 and p1.rebounding and p1.velocity.x < -Wrestler.ROPE_RUN_SPEED - 50.0,
			"running into the ropes slings you back faster (vx %.0f)" % p1.velocity.x)
	var hits := {}
	var on_land := func(m: String, d: float): hits[m] = d
	p1.move_landed.connect(on_land)
	n = 0
	while p1.global_position.x - p2.global_position.x > 150.0 and n < 90: await wait(1); n += 1
	await tap("p1_heavy"); await wait(30)
	var rebound_hit: float = hits.get("running_lariat", 0.0)
	hits.clear()
	await place(Vector2(ring.rope_right() - 150.0, 470), Vector2(ring.rope_right() - 450.0, 470))
	p1._start_running(-1, false)
	n = 0
	while p1.global_position.x - p2.global_position.x > 150.0 and n < 90: await wait(1); n += 1
	await tap("p1_heavy"); await wait(30)
	var plain_hit: float = hits.get("running_lariat", 0.0)
	p1.move_landed.disconnect(on_land)
	check(plain_hit > 0.0 and rebound_hit > plain_hit * 1.2, "a lariat off the rebound hits harder (%.1f vs %.1f)" % [rebound_hit, plain_hit])

	# CPUs springboard too.
	await place(Vector2(ring.rope_left() + 120.0, 470), Vector2(ring.rope_left() + 420.0, 470))
	p1.brain = CpuBrain.new("hard")
	p2.brain = CpuBrain.new("bag")
	var cpu_moves := {}
	var on_hit := func(m): cpu_moves[m] = true
	p1.springboard_hit.connect(on_hit)
	var on_spring := func(): cpu_moves[p1.springboard_move if p1.springboard_move != "" else "jump"] = true
	p1.springboarded.connect(on_spring)
	for i in 60 * 60:
		await wait(1)
		if cpu_moves.size() >= 2: break
		if i % 240 == 239:
			# Back to a starting spot a little way off them.
			p1.brain = null; p2.brain = null
			await place(Vector2(ring.rope_left() + 120.0, 470), Vector2(ring.rope_left() + 420.0, 470))
			p1.brain = CpuBrain.new("hard"); p2.brain = CpuBrain.new("bag")
	check(not cpu_moves.is_empty(), "a CPU springboards off the ropes (%s)" % [cpu_moves.keys()])
	p1.brain = null; p2.brain = null

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
