extends SceneTree
# Pins, submissions, springboards and turnbuckle dives. Run from this folder with:
#   godot --headless -s tests/pins_test.gd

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
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0; w.ladder = null
		w.percent = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0
	p1.global_position = a; p2.global_position = b
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(20)

## Flatten P2 (a DDT) and wait until they're down on the mat.
func floor_p2(percent: float) -> void:
	await place(Vector2(600, 470), Vector2(650, 470))
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy")  # DDT
	var n := 0
	while not (p2.state == Wrestler.State.KNOCKDOWN and p2._down_on_mat) and n < 120: await wait(1); n += 1
	p2.percent = percent
	p1.global_position.x = p2.global_position.x - 50
	p1.facing = 1
	await wait(2)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)

	# Pin: down + grab next to them, the referee counts to three.
	await floor_p2(50.0)
	p2.stocks = 3
	var stocks := p2.stocks
	var counts: Array[int] = []
	var won := [false]
	p1.pin_count.connect(func(c): counts.append(c))
	p1.pin_won.connect(func(): won[0] = true)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING and p2.state == Wrestler.State.PINNED, "down + grab on a downed opponent = pin")
	await wait(170)
	check(counts.size() == 3 and counts[2] == 3 and won[0], "1, 2, 3 (%s)" % [counts])
	check(main.message.text.contains("PINFALL"), "3! PINFALL! (%s)" % main.message.text.replace("\n", " "))
	await wait(80)
	check(p2.stocks == stocks - 1 and not main._game_over, "a 3-count takes a stock (%d -> %d)" % [stocks, p2.stocks])
	await wait(200)

	# Kick out by mashing.
	await floor_p2(10.0)
	var kicked := [false]
	p2.kicked_out.connect(func(): kicked[0] = true)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	for i in 8: await tap("p2_attack")
	await wait(4)
	check(kicked[0] and p2.state != Wrestler.State.PINNED and p1.state == Wrestler.State.HITSTUN, "mash to kick out, which throws them off")
	await wait(100)

	# Ground hold: grab a downed opponent holds them on the mat (no submission).
	await floor_p2(40.0)
	await tap("p1_grab")
	check(p1.state == Wrestler.State.GROUND_HOLD and p2.state == Wrestler.State.GROUND_HELD,
			"grab a downed opponent = ground hold, not a submission (p1 %s)" % p1.state)
	await wait(12)
	check(p1.state == Wrestler.State.GROUND_HOLD, "the hold doesn't turn into anything on its own")
	# Grab again: pull them up into a standing hold, then throw them.
	await tap("p1_grab")
	check(p1.state == Wrestler.State.HOLDING and p2.state == Wrestler.State.GRABBED and not p2.is_lying(),
			"grab again pulls them up into a standing hold (p1 %s, p2 %s)" % [p1.state, p2.state])
	await tap("p1_attack")
	await wait(4)
	check(p1.state == Wrestler.State.THROWING, "and they can be thrown from there")
	await wait(150)

	# Down + grab from the ground hold covers them.
	await floor_p2(0.0)
	await tap("p1_grab"); await wait(12)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING and p2.state == Wrestler.State.PINNED, "down + grab in a ground hold = pin")
	for i in 8: await tap("p2_attack")
	await wait(120)

	# Do nothing and they get free and stand up. Mashing frees them sooner.
	await floor_p2(0.0)
	await tap("p1_grab")
	await wait(int(Wrestler.GROUND_HOLD_TIME * 60.0) + 5)
	check(p1.state != Wrestler.State.GROUND_HOLD and p2.state in [Wrestler.State.GETUP, Wrestler.State.NORMAL],
			"hold a ground hold too long and they get up (p2 %s)" % p2.state)
	await wait(60)
	await floor_p2(0.0)
	await tap("p1_grab")
	for i in 7: await tap("p2_attack")
	await wait(2)
	check(p2.state != Wrestler.State.GROUND_HELD and p1.state != Wrestler.State.GROUND_HOLD, "mash out of a ground hold")
	await wait(80)

	# Submission: ground hold, then heavy. Don't escape and they tap.
	await floor_p2(40.0)
	var tapped := [false]
	p2.tapped_out.connect(func(): tapped[0] = true)
	await tap("p1_grab"); await wait(12)
	await tap("p1_heavy")
	check(p1.state == Wrestler.State.SUBMITTING and p2.state == Wrestler.State.SUBMITTED, "heavy in a ground hold = submission")
	var pct := p2.percent
	stocks = p2.stocks
	await wait(int(Wrestler.SUB_TIME * 60.0) + 70)
	check(tapped[0] and p2.percent > pct + 5.0, "no escape: they tap out, and it hurt (%.0f%%)" % p2.percent)
	await wait(80)
	check(p2.stocks == stocks - 1, "a tap out takes a stock (%d -> %d)" % [stocks, p2.stocks])
	await wait(200)

	# Mash out of a submission: a reversal puts the attacker on the mat.
	await floor_p2(0.0)
	var reversed := [false]
	p2.reversal.connect(func(): reversed[0] = true)
	await tap("p1_grab"); await wait(12)
	await tap("p1_heavy")
	for i in 10: await tap("p2_heavy")
	await wait(4)
	check(reversed[0] and p1.state == Wrestler.State.KNOCKDOWN and p2.state != Wrestler.State.SUBMITTED,
			"mash out of it: reversal, the attacker ends up down (p1 %s)" % p1.state)
	check(p1.percent >= 6.0, "and it hurts them (%.0f%%)" % p1.percent)
	await wait(150)

	# Higher % = harder to kick out.
	await floor_p2(0.0)
	var easy := 0.0
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	easy = p2._escape_needed
	for i in 4: await tap("p2_attack")
	await wait(200)
	await floor_p2(150.0)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	var hard := p2._escape_needed
	check(hard > easy * 3.0, "kicking out takes far more mashing at 150%% (%.0f vs %.0f presses)" % [hard, easy])
	await wait(200)

	# Springboard: jump while pushing into the ropes.
	await place(Vector2(985, 470), Vector2(300, 470))
	var sprang := [false]
	p1.springboarded.connect(func(): sprang[0] = true)
	Input.action_press("p1_right"); await wait(3)
	await tap("p1_jump")
	Input.action_release("p1_right")
	await wait(3)
	check(sprang[0] and p1.velocity.x < -200.0 and p1.velocity.y < -500.0 and p1.facing == -1, "springboard off the ropes, back into the ring (vx %.0f, vy %.0f)" % [p1.velocity.x, p1.velocity.y])
	await wait(80)

	# Turnbuckle: jump in the corner climbs it; dive off the top.
	await place(Vector2(p1.ring.rope_right() - 15, 470), Vector2(800, 470))
	p1.depth = p1.ring.rope_front() - 20.0
	await wait(2)
	await tap("p1_jump")
	check(p1.state == Wrestler.State.CLIMBING and p1.ladder.kind == Item.Kind.TURNBUCKLE, "jump in the corner climbs the turnbuckle")
	await wait(3)
	check(p1.global_position.y < 375.0 and p1.facing == -1, "on top, facing the ring (y %.0f)" % p1.global_position.y)
	p2.global_position.x = p1.global_position.x - 150
	p2.depth = p1.depth - 70.0  # The dive comes off the corner on a diagonal.
	await wait(2)
	Input.action_press("p1_left")  # Leap toward them.
	await tap("p1_jump"); await wait(20)
	Input.action_release("p1_left")
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	var flyer := [0.0]
	p1.high_flying.connect(func(b): flyer[0] = b)
	await wait(60)
	check(p2.percent > 0.0, "the dive off the top hits (%.0f%%)" % p2.percent)

	print("DONE, %d failures" % fails)
	quit(fails)
