extends SceneTree
# Run from this folder with:  godot --headless -s tests/sim_test.gd
# Headless gameplay test: presses actions frame by frame and checks results.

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

func settle_p1() -> void:
	for i in 60:
		if p1.state == Wrestler.State.NORMAL: return
		await physics_frame

## Slam P2 with a DDT at a given percent and time how long until they're up.
func time_down(start_percent: float, mash: bool) -> float:
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = start_percent
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy")  # DDT
	var n := 0
	while p2.state != Wrestler.State.KNOCKDOWN and n < 60:
		await wait(1); n += 1
	var frames := 0
	while p2.state == Wrestler.State.KNOCKDOWN and frames < 400:
		if mash and frames % 6 == 0: await tap("p2_attack"); frames += 2
		else: await wait(1); frames += 1
	return frames / 60.0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func place(a: Vector2, b: Vector2) -> void:
	p1.global_position = a; p2.global_position = b
	p1.velocity = Vector2.ZERO; p2.velocity = Vector2.ZERO
	p1.depth = 0.0; p2.depth = 0.0; p1.depth_velocity = 0.0; p2.depth_velocity = 0.0
	p1.state = Wrestler.State.NORMAL; p2.state = Wrestler.State.NORMAL
	for w in [p1, p2]:
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
	p1.facing = 1; p2.facing = -1
	await wait(20)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	main.use_roster = false     # Default stats, so the damage numbers are exact.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	await wait(10)
	check(not p1.can_act, "players frozen during countdown")
	await wait(130)
	check(p1.can_act, "players free after GO")
	check(p1.is_on_floor(), "P1 standing on ring")

	# Walk
	var x0 := p1.global_position.x
	Input.action_press("p1_right"); await wait(20); Input.action_release("p1_right")
	check(p1.global_position.x > x0 + 50, "P1 walks right (%.0f -> %.0f)" % [x0, p1.global_position.x])

	# Jump + double jump (hold jump for the full jump)
	await place(Vector2(460, 470), Vector2(820, 470))
	Input.action_press("p1_jump"); await wait(11); Input.action_release("p1_jump"); await wait(1)
	var y1 := p1.global_position.y
	await tap("p1_jump"); await wait(8)
	check(p1.global_position.y < y1 - 30, "double jump goes higher (%.0f -> %.0f)" % [y1, p1.global_position.y])
	await tap("p1_jump"); 
	check(p1._jumps_left == 0, "no third jump")
	await wait(90)
	check(p1.is_on_floor(), "landed")

	# Tap jump: short hop. Hold it: full jump.
	var hop_peak := 1000.0
	await tap("p1_jump")
	for i in 40:
		hop_peak = minf(hop_peak, p1.global_position.y); await wait(1)
	await wait(30)
	var full_peak := 1000.0
	Input.action_press("p1_jump")
	for i in 40:
		full_peak = minf(full_peak, p1.global_position.y); await wait(1)
	Input.action_release("p1_jump")
	await wait(30)
	var hop_h := 470.0 - hop_peak
	var full_h := 470.0 - full_peak
	check(hop_h > 30.0 and hop_h < full_h * 0.6, "tap jump = short hop (%.0f px vs %.0f px held)" % [hop_h, full_h])
	check(p1.is_on_floor() and p1._jumps_left == p1.max_jumps, "landed from the hops")

	# Jab
	await place(Vector2(600, 470), Vector2(650, 470))
	await tap("p1_attack"); await wait(15)
	check(is_equal_approx(p2.percent, 3.0 * Wrestler.DAMAGE_SCALE), "jab adds 3 x %.2f%% (got %s)" % [Wrestler.DAMAGE_SCALE, p2.percent])

	# Shield blocks lariat
	await place(Vector2(600, 470), Vector2(660, 470))
	p2.percent = 0.0
	Input.action_press("p2_shield"); await wait(3)
	check(p2.state == Wrestler.State.SHIELD, "P2 shielding")
	await tap("p1_heavy"); await wait(25)
	check(p2.percent == 0.0, "shield blocks lariat (got %s%%)" % p2.percent)
	# Grab beats shield
	await place(Vector2(600, 470), Vector2(650, 470))
	await wait(2)
	await tap("p1_grab"); await wait(8)
	check(p1.state == Wrestler.State.HOLDING and p2.state == Wrestler.State.GRABBED, "grab beats shield (p1=%s p2=%s)" % [p1.state, p2.state])
	Input.action_release("p2_shield")
	# Suplex: strike while holding them
	await tap("p1_attack"); await wait(5)
	check(p1.state == Wrestler.State.THROWING, "suplex started")
	var peak := 1000.0
	for i in 30:
		peak = min(peak, p2.global_position.y); await wait(1)
	check(peak < 410, "opponent carried overhead (peak y %.0f)" % peak)
	check(is_equal_approx(p2.percent, 11.0 * Wrestler.DAMAGE_SCALE), "suplex adds 11 x %.2f%% (got %s)" % [Wrestler.DAMAGE_SCALE, p2.percent])
	check(p2.global_position.x < p1.global_position.x, "suplexed behind P1")

	# Suplex leaves them lying face up
	await wait(5)
	check(p2.state == Wrestler.State.KNOCKDOWN and p2.down_face_up, "suplex knocks P2 down face up (state %s)" % p2.state)
	check(p2.is_lying(), "downed wrestler has a low hurtbox")

	# Gorilla press slam: bounce off the canvas, face down
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_finisher")
	peak = 1000.0
	var bounced := false
	for i in 70:
		peak = min(peak, p2.global_position.y)
		if p2.is_bouncing() and p2.velocity.y < 0: bounced = true
		await wait(1)
	check(peak < 400, "press lifts P2 overhead (peak y %.0f)" % peak)
	check(bounced, "P2 bounces off the canvas")
	check(p2.state == Wrestler.State.KNOCKDOWN and not p2.down_face_up, "press slam leaves P2 face down (state %s)" % p2.state)

	# Jab whiffs over a downed wrestler, elbow drop hits
	p1.facing = 1 if p2.global_position.x > p1.global_position.x else -1
	p1.global_position.x = p2.global_position.x - 45 * p1.facing
	await wait(2)
	var before := p2.percent
	await tap("p1_attack"); await wait(12)
	check(p2.percent == before, "jab goes over a downed wrestler")
	await settle_p1()
	p1.global_position = Vector2(p2.global_position.x - 10, 380); p1.velocity = Vector2.ZERO
	await wait(2)
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(30)
	check(p2.percent > before, "elbow drop hits a downed wrestler (%s%% -> %s%%)" % [before, p2.percent])

	# Time down grows with percent; mashing gets you up sooner
	var t_low := await time_down(0.0, false)
	var t_high := await time_down(180.0, false)
	var t_mash := await time_down(180.0, true)
	check(t_high > t_low + 0.8, "longer knockdown at 180%% (%.2fs vs %.2fs)" % [t_high, t_low])
	check(t_mash < t_high - 0.3, "mashing gets you up faster (%.2fs vs %.2fs)" % [t_mash, t_high])
	await wait(70)
	check(p2.state == Wrestler.State.DIZZY or p2.percent < 150.0, "groggy after getting up at high %% (state %s)" % p2.state)

	# Big launch, no recovery: land in a knockdown
	await place(Vector2(500, 470), Vector2(550, 470))
	p2.percent = 70.0
	Input.action_press("p1_up"); await tap("p1_heavy"); Input.action_release("p1_up")
	var downed := false
	for i in 120:
		if p2.state == Wrestler.State.KNOCKDOWN: downed = true
		await wait(1)
	check(downed, "uppercut at 70% lands P2 in a knockdown")

	# Mash out
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	await tap("p1_grab"); await wait(3)
	for i in 8: await tap("p2_attack")
	await wait(10)
	check(p2.state != Wrestler.State.GRABBED, "P2 mashed out (state %s)" % p2.state)

	# A huge hit at high percent: into the barricade, but no stock lost
	# (only pins and submissions take stocks)
	await place(Vector2(900, 470), Vector2(950, 470))
	p2.percent = 180.0
	var stocks := p2.stocks
	await tap("p1_heavy")
	await wait(150)
	check(p2.stocks == stocks and p2.percent > 180.0, "lariat at 180%% crashes them into the barricade, no stock lost (%d -> %d)" % [stocks, p2.stocks])
	await wait(60)
	check(p2.is_in_play() and p2.global_position.x < 1240.0, "P2 is still in the arena")

	# Walking into the ropes just stops you
	await place(Vector2(900, 470), Vector2(300, 470))
	Input.action_press("p1_right"); await wait(15); Input.action_release("p1_right"); await wait(3)
	check(p1.state == Wrestler.State.NORMAL and p1.global_position.x < 1000, "walking into the ropes stops you there (state %s)" % p1.state)
	# Double-tap to run into the ropes and bounce off
	await place(Vector2(800, 470), Vector2(300, 470))
	await tap("p1_right", 2); Input.action_press("p1_right"); await wait(26)
	check(p1.state == Wrestler.State.RUNNING and p1.velocity.x < 0, "P1 bounces off the right ropes (state %s, vx %.0f)" % [p1.state, p1.velocity.x])
	Input.action_release("p1_right")
	check(p1.global_position.x < 1010, "ropes keep P1 in the ring (x %.0f)" % p1.global_position.x)
	await tap("p1_heavy"); await wait(2)
	check(p1._move == Wrestler.MOVES["running_lariat"], "heavy while running = running lariat")
	await wait(40)

	# Irish whip: P2 hits the ropes and comes back
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_grab"); await wait(14)
	check(p2.state == Wrestler.State.RUNNING and p2.velocity.x > 0, "grab again = Irish whip, sends P2 running at the ropes")
	await wait(40)
	check(p2.state == Wrestler.State.RUNNING and p2.velocity.x < 0, "P2 rebounds off the ropes (vx %.0f)" % p2.velocity.x)
	var hit := false
	for i in 40:
		if absf(p2.global_position.x - p1.global_position.x) < 110 and not hit:
			hit = true
			await tap("p1_heavy")
		await wait(1)
	await wait(20)
	check(p2.percent > 2.0, "lariat catches P2 off the rebound (%s%%)" % p2.percent)

	# Knocked into the ropes at low percent: bounce back in
	await place(Vector2(940, 470), Vector2(990, 470))
	p2.percent = 0.0
	await tap("p1_attack"); await wait(30)
	check(p2.global_position.x < 1010, "jab into the ropes keeps P2 in (x %.0f)" % p2.global_position.x)

	# Roll under the ropes to ringside, then jump back in
	await wait(30)
	await place(Vector2(950, 470), Vector2(300, 470))
	Input.action_press("p1_right"); await wait(40)
	Input.action_release("p1_right"); await wait(40)
	check(p1.global_position.x > 1020 and absf(p1.global_position.y - 620) < 3, "rolled out to the ringside floor (%.0f, %.0f)" % [p1.global_position.x, p1.global_position.y])
	Input.action_press("p1_left"); Input.action_press("p1_jump"); await wait(13); Input.action_release("p1_jump"); await wait(1)
	await tap("p1_jump"); await wait(50); Input.action_release("p1_left")
	await wait(20)
	check(p1.global_position.x < 1000 and absf(p1.global_position.y - 470) < 3, "jumped back into the ring (%.0f, %.0f)" % [p1.global_position.x, p1.global_position.y])

	# Thrown out of the ring over the ropes
	await place(Vector2(900, 470), Vector2(950, 470))
	p2.percent = 90.0
	await tap("p1_heavy"); await wait(60)
	check(p2.global_position.x > 1010, "lariat at 90%% sends P2 over the ropes (x %.0f, y %.0f)" % [p2.global_position.x, p2.global_position.y])

	# Directional moves: holding a direction changes the move
	for c in [["", "p1_attack", "jab"], ["p1_right", "p1_attack", "big_boot"], ["p1_up", "p1_attack", "headbutt"],
			["p1_down", "p1_attack", "leg_sweep"], ["", "p1_heavy", "lariat"], ["p1_right", "p1_heavy", "spear"],
			["p1_up", "p1_heavy", "uppercut"], ["p1_down", "p1_heavy", "stomp"]]:
		await place(Vector2(500, 470), Vector2(800, 470))
		if c[0] != "": Input.action_press(c[0])
		await tap(c[1])
		if c[0] != "": Input.action_release(c[0])
		check(p1.current_move == c[2], "%s + %s = %s (got %s)" % [c[0] if c[0] != "" else "neutral", c[1], c[2], p1.current_move])
		await wait(40)
	await place(Vector2(500, 470), Vector2(800, 470))
	var spear_x := p1.global_position.x
	Input.action_press("p1_right"); await tap("p1_heavy"); Input.action_release("p1_right")
	await wait(25)
	check(p1.global_position.x - spear_x > 120.0, "the spear charges forward (%.0f px)" % (p1.global_position.x - spear_x))
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(12)
	check(p2.state == Wrestler.State.KNOCKDOWN and p2.down_face_up, "leg sweep trips them onto their back (state %s)" % p2.state)
	await wait(60)
	await place(Vector2(500, 300), Vector2(800, 470))
	Input.action_press("p1_down"); await tap("p1_heavy"); Input.action_release("p1_down")
	check(p1.current_move == "leg_drop", "down + heavy in the air = leg drop (got %s)" % p1.current_move)
	await wait(60)

	# Throws are on buttons now: holding a direction after a grab does nothing
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	Input.action_press("p1_right")
	await tap("p1_grab"); await wait(30)
	Input.action_release("p1_right")
	check(p1.state == Wrestler.State.HOLDING, "holding a direction through the grab doesn't throw (state %s)" % p1.state)
	await tap("p1_shield"); await wait(4)
	check(p1.current_throw == "hip_toss", "shield while holding = hip toss (%s)" % p1.current_throw)
	await wait(150)

	# Up and down walk around the ring in depth (no tap-jump); up + strike is still an up attack
	await place(Vector2(400, 470), Vector2(800, 470))
	Input.action_press("p1_up"); await wait(20); Input.action_release("p1_up")
	check(p1.depth < -40.0 and p1.is_on_floor(), "up walks away from the camera, without jumping (depth %.0f)" % p1.depth)
	Input.action_press("p1_down"); await wait(40); Input.action_release("p1_down")
	check(p1.depth > 40.0, "down walks toward the camera (depth %.0f)" % p1.depth)
	await place(Vector2(400, 470), Vector2(800, 470))
	Input.action_press("p1_up"); await tap("p1_attack"); await wait(4); Input.action_release("p1_up")
	check(p1.current_move == "headbutt" and p1.is_on_floor(), "up + strike is still the headbutt, no jump (%s)" % p1.current_move)
	await wait(40)

	# Input buffer: press strike just before the jab ends and it still comes out
	await place(Vector2(400, 470), Vector2(800, 470))
	await tap("p1_attack")
	var jab_len := Wrestler.MOVES["jab"]["startup"] + Wrestler.MOVES["jab"]["active"] + Wrestler.MOVES["jab"]["recovery"]
	await wait(int(jab_len * 60.0) - 6)
	check(p1.state == Wrestler.State.ATTACK, "still in the jab")
	await tap("p1_heavy")
	var buffered := false
	for i in 12:
		await wait(1)
		if p1.current_move == "lariat": buffered = true
	check(buffered, "heavy pressed during the jab's recovery comes out right after (input buffer)")
	await wait(40)

	# Air throws: jump while holding, then throw in the air
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 0.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_jump"); await wait(10)
	check(p1.state == Wrestler.State.HOLDING and not p1.is_on_floor() and p2.global_position.y < 440,
			"jumping with a grabbed opponent carries them up (y %.0f)" % p2.global_position.y)
	var n := 0
	while p1.state == Wrestler.State.HOLDING and n < 120: await wait(1); n += 1
	check(p1.current_throw == "falling_powerbomb", "landing without picking a throw = powerbomb (%s)" % p1.current_throw)
	n = 0
	while p2.state != Wrestler.State.KNOCKDOWN and n < 60: await wait(1); n += 1
	check(p2.state == Wrestler.State.KNOCKDOWN and p2.percent >= 14.0 * Wrestler.DAMAGE_SCALE, "powerbomb slams them into the canvas (%s%%)" % p2.percent)
	await wait(150)
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 50.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_jump"); await wait(6)
	await tap("p1_finisher"); await wait(20)
	check(p1.current_throw == "sky_toss" and p2.velocity.y < -200.0 and p2.global_position.y < 380,
			"finisher button in the air = sky toss, launches them up (y %.0f, vy %.0f)" % [p2.global_position.y, p2.velocity.y])
	await wait(120)
	await place(Vector2(500, 470), Vector2(550, 470))
	p2.percent = 50.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_jump"); await wait(6)
	await tap("p1_grab"); await wait(20)
	check(p1.current_throw == "air_toss" and p2.velocity.x > 200.0, "grab in the air = air toss (vx %.0f)" % p2.velocity.x)
	await wait(120)
	await place(Vector2(600, 470), Vector2(650, 470))
	p2.percent = 30.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_jump"); await wait(6)
	await tap("p1_attack")
	n = 0
	while p2.state != Wrestler.State.KNOCKDOWN and n < 120: await wait(1); n += 1
	check(p1.current_throw == "air_suplex" and p2.state == Wrestler.State.KNOCKDOWN and p2.global_position.x < p1.global_position.x,
			"strike in the air = air suplex, spikes them down behind (state %s)" % p2.state)
	await wait(150)

	# Elimination: pinned on the last stock
	p2.stocks = 1
	p1.last_victim = p2
	p1.pin_won.emit()
	await wait(90)
	check(p2.stocks == 0 and main._game_over, "game over when the last stock goes to a pin")
	print("Message: ", main.get_node("HUD/Message").text.replace("\n", " | "))
	print("DONE, %d failures" % fails)
	quit(fails)
