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
	var count_frames: Array[int] = []
	var waited := 0
	var clock := [0]  # (Lambdas copy plain locals: count off this.)
	p1.pin_count.connect(func(c): counts.append(c); count_frames.append(clock[0]))
	p1.pin_won.connect(func(): won[0] = true)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING and p2.state == Wrestler.State.PINNED, "down + grab on a downed opponent = pin")
	while not won[0] and waited < 400: await wait(1); waited += 1; clock[0] = waited
	check(p1.referee != null, "there's a ref")
	check(counts.size() == 3 and counts[2] == 3 and won[0], "1, 2, 3 (%s)" % [counts])
	check(count_frames.size() == 3 and absi(count_frames[1] - count_frames[0] - 60) <= 1 and absi(count_frames[2] - count_frames[1] - 60) <= 1,
			"a steady count: a second between each (frames %s)" % [count_frames])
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
	await wait(int(p1.sub_time() * 60.0) + 70)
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

	# Ground strikes: strike in a ground hold punches them.
	p2.stocks = 5
	await floor_p2(0.0)
	await tap("p1_grab"); await wait(12)
	await tap("p1_attack"); await wait(2)
	check(p2.percent > 1.0 and p1.state == Wrestler.State.GROUND_HOLD, "strike in a ground hold: a punch (%.1f%%, p1 %s p2 %s)" % [p2.percent, p1.state, p2.state])
	await wait(int(Wrestler.GROUND_PUNCH_TIME * 60.0) + 2)
	var one := p2.percent
	await tap("p1_attack"); await wait(2)
	check(p2.percent > one, "and another")
	await wait(150)

	# Side + heavy in a ground hold: the figure four.
	await floor_p2(0.0)
	await tap("p1_grab"); await wait(12)
	Input.action_press("p1_right"); await tap("p1_heavy"); Input.action_release("p1_right")
	check(p1.state == Wrestler.State.SUBMITTING and p1.current_hold == "figure_four", "side + heavy = figure four (%s)" % p1.current_hold)
	for i in 14: await tap("p2_attack")
	await wait(150)

	# Rope breaks: pin them with a foot on the ropes and the ref stops the count.
	check(p1.rope_breaks, "rope breaks are on in a standard match")
	await floor_p2(0.0)
	var broke := [false]
	p2.rope_break.connect(func(): broke[0] = true)
	p2.global_position.x = p1.ring.rope_right() - 25.0
	p1.global_position.x = p2.global_position.x - 50.0
	await wait(2)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	await wait(20)
	check(not broke[0] and p1.referee.breaking(p1) and p1._hold_count == 0, "foot on the ropes: no count, the ref comes over")
	var rn := 0
	while not broke[0] and rn < 120: await wait(1); rn += 1
	check(broke[0] and p1.state != Wrestler.State.PINNING and p2.state != Wrestler.State.PINNED, "and he breaks up the pin (%d frames)" % rn)
	await wait(150)

	# In a submission, crawl to the ropes to break it.
	await floor_p2(0.0)
	broke[0] = false
	p2.global_position.x = p1.ring.rope_right() - 100.0
	p1.global_position.x = p2.global_position.x - 50.0
	await wait(2)
	await tap("p1_grab"); await wait(12)
	await tap("p1_heavy")
	check(p1.state == Wrestler.State.SUBMITTING and not broke[0], "submission away from the ropes holds")
	Input.action_press("p2_right")
	var n := 0
	var crawl_frames := {}
	while not broke[0] and n < 220:
		await wait(1); n += 1
		if p2.state == Wrestler.State.SUBMITTED: crawl_frames[p2.pose_override] = true
	Input.action_release("p2_right")
	check(broke[0] and p1.state != Wrestler.State.SUBMITTING, "crawl to the ropes: rope break (%d frames)" % n)
	check(n > 90, "the crawl is slow: 50 px takes over 1.5 s (%d frames)" % n)
	check(crawl_frames.has("crawl_reach") and crawl_frames.has("crawl_pull"), "crawling shows the crawl frames (%s)" % ", ".join(crawl_frames.keys()))
	await wait(150)

	# Whip them into the corner (a diagonal on the whip), then superplex them.
	await place(Vector2(640, 470), Vector2(690, 470))
	await tap("p1_grab"); await wait(8)
	Input.action_press("p1_down"); Input.action_press("p1_right"); await tap("p1_grab")
	Input.action_release("p1_down"); Input.action_release("p1_right")
	n = 0
	while not p2.in_corner() and n < 150: await wait(1); n += 1
	check(p2.in_corner() and p2.depth > p1.ring.rope_front() - Wrestler.CORNER_REACH, "whipped into the front corner (depth %.0f)" % p2.depth)
	p1.depth = p2.depth
	p1.global_position.x = p2.global_position.x - 45.0
	p1.facing = 1
	await wait(1)
	await tap("p1_grab"); await wait(8)
	check(p1.state == Wrestler.State.HOLDING and p1._corner_hold, "grab them out of the corner")
	var before := p2.percent
	await tap("p1_attack"); await wait(2)
	check(p1.current_throw == "superplex", "strike: superplex (%s)" % p1.current_throw)
	await wait(90)
	check(p2.state == Wrestler.State.KNOCKDOWN and p2.percent >= before + 15.0 * Wrestler.DAMAGE_SCALE, "off the top and down (%.0f%%)" % p2.percent)
	await wait(200)

	# Corner splash: run into someone slumped in the corner.
	await place(Vector2(640, 470), Vector2(690, 470))
	await tap("p1_grab"); await wait(8)
	Input.action_press("p1_up"); Input.action_press("p1_right"); await tap("p1_grab")
	Input.action_release("p1_up"); Input.action_release("p1_right")
	n = 0
	while not p2.in_corner() and n < 150: await wait(1); n += 1
	check(p2.in_corner() and p2.depth < p1.ring.rope_back() + Wrestler.CORNER_REACH, "hold up on the whip: the back corner")
	var splashed := [false]
	p1.corner_splash.connect(func(): splashed[0] = true)
	p1.depth = p2.depth
	p1.global_position.x = p2.global_position.x - 200.0
	p1.facing = 1
	p1._start_running(1, false)
	await wait(6)
	await tap("p1_heavy")
	await wait(30)
	check(splashed[0] and p2.state == Wrestler.State.KNOCKDOWN, "running lariat into the corner: splash, and they crumple")
	await wait(200)

	# Catch them coming off the ropes after a whip: back body drop.
	await place(Vector2(640, 470), Vector2(690, 470))
	await tap("p1_grab"); await wait(8)
	await tap("p1_grab")
	n = 0
	while n < 150:
		if p2.state == Wrestler.State.RUNNING and p2.facing == -1 and absf(p2.global_position.x - p1.global_position.x) < 110.0:
			break
		await wait(1); n += 1
	await tap("p1_grab"); await wait(6)
	check(p1.current_throw == "back_body_drop" and p1.state == Wrestler.State.THROWING, "grab them coming back: back body drop (%s)" % p1.current_throw)
	await wait(150)

	# Drag them: walk while holding someone and they come along.
	await place(Vector2(500, 470), Vector2(550, 470))
	await tap("p1_grab"); await wait(8)
	var x0 := p1.global_position.x
	var fresh := p1._hold_total
	Input.action_press("p1_right"); await wait(30); Input.action_release("p1_right")
	check(p1.state == Wrestler.State.HOLDING and p1.global_position.x > x0 + 30.0
			and absf(p2.global_position.x - p1.global_position.x - Wrestler.HOLD_DISTANCE) < 8.0,
			"walk while holding: drag them along (%.0f px)" % (p1.global_position.x - x0))
	Input.action_press("p1_down"); await wait(20); Input.action_release("p1_down")
	check(p1.depth > 20.0 and absf(p2.depth - p1.depth) < 8.0, "and toward the camera (depth %.0f)" % p1.depth)
	await wait(120)
	# Hurt or dizzy: you can hang on longer.
	await place(Vector2(500, 470), Vector2(550, 470))
	p2.percent = 120.0
	await tap("p1_grab"); await wait(8)
	var hurt := p1._hold_total
	await wait(200)
	await place(Vector2(500, 470), Vector2(550, 470))
	p2.state = Wrestler.State.DIZZY; p2._stun_left = 2.0
	await tap("p1_grab"); await wait(8)
	var dizzy := p1._hold_total
	check(hurt > fresh + 0.8 and dizzy > fresh + 1.0, "longer holds on hurt (%.1fs) and dizzy (%.1fs) foes than fresh (%.1fs)" % [hurt, dizzy, fresh])
	await wait(200)
	# Can't drag them through the ropes.
	await place(Vector2(p1.ring.rope_right() - 120.0, 470), Vector2(p1.ring.rope_right() - 70.0, 470))
	await tap("p1_grab"); await wait(4)
	Input.action_press("p1_right"); await wait(40); Input.action_release("p1_right")
	check(p2.global_position.x < p1.ring.rope_right() - 15.0, "they stop at the ropes (%.0f, rope %.0f)" % [p2.global_position.x, p1.ring.rope_right()])
	await wait(200)

	# Whip straight up the ring: into the back ropes and back again.
	await place(Vector2(640, 470), Vector2(690, 470))
	await tap("p1_grab"); await wait(8)
	Input.action_press("p1_up"); await tap("p1_grab"); Input.action_release("p1_up")
	var deepest := 0.0
	var came_back := false
	for i in 150:
		await wait(1)
		deepest = minf(deepest, p2.depth)
		if deepest < p1.ring.rope_back() + 40.0 and p2.depth > -60.0:
			came_back = true
			break
	check(deepest < p1.ring.rope_back() + 40.0 and came_back, "whip up: off the back ropes and back (deepest %.0f)" % deepest)
	check(absf(p2.global_position.x - 690.0) < 60.0, "straight up and down the ring (x %.0f)" % p2.global_position.x)
	await wait(120)
	# Whip backwards: the stick away from them.
	await place(Vector2(640, 470), Vector2(690, 470))
	await tap("p1_grab"); await wait(8)
	Input.action_press("p1_left"); await wait(1); await tap("p1_grab"); Input.action_release("p1_left")
	await wait(14)
	check(p2.state == Wrestler.State.RUNNING and p2.facing == -1, "whip back the other way (state %s, facing %d, p1 %s)" % [p2.state, p2.facing, p1.state])
	await wait(150)

	# Ground hold by the head or the legs, depending on which end you're at.
	await floor_p2(0.0)
	var head_side := p2.global_position.x + p2.facing * 50.0
	p1.global_position.x = head_side
	p1.facing = -p2.facing
	await wait(1)
	await tap("p1_grab"); await wait(2)
	check(p1.state == Wrestler.State.GROUND_HOLD and p1.ground_grip == "head", "at their head: grab the head (%s)" % p1.ground_grip)
	await wait(140)
	await floor_p2(0.0)
	p1.global_position.x = p2.global_position.x - p2.facing * 50.0
	p1.facing = p2.facing
	await wait(1)
	await tap("p1_grab"); await wait(2)
	check(p1.state == Wrestler.State.GROUND_HOLD and p1.ground_grip == "legs", "at their feet: grab the legs (%s)" % p1.ground_grip)
	var bx := p2.global_position.x
	var away := "p1_left" if p1.facing == 1 else "p1_right"
	Input.action_press(away); await wait(25); Input.action_release(away)
	check(absf(p2.global_position.x - bx) > 20.0 and p1.state == Wrestler.State.GROUND_HOLD, "walk back: drag them by the legs (%.0f px)" % absf(p2.global_position.x - bx))
	await wait(140)

	# Grab again to let go of a pin or a submission.
	await floor_p2(0.0)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	await wait(20)
	await tap("p1_grab"); await wait(2)
	check(p1.state == Wrestler.State.NORMAL and p2.state == Wrestler.State.KNOCKDOWN, "grab during a pin lets them go")
	await wait(100)
	await floor_p2(0.0)
	await tap("p1_grab"); await wait(12)
	await tap("p1_heavy"); await wait(10)
	check(p2.escape_meter() >= 0.0, "a submission shows the escape bar")
	await tap("p1_grab"); await wait(2)
	check(p1.state == Wrestler.State.NORMAL and p2.state == Wrestler.State.KNOCKDOWN and p2.escape_meter() < 0.0,
			"grab during a submission lets go, and the bar goes")
	await wait(100)
	# Grabbed standing: the bar fills as the hold runs out.
	await place(Vector2(500, 470), Vector2(550, 470))
	await tap("p1_grab"); await wait(10)
	var m0 := p2.escape_meter()
	for i in 3: await tap("p2_attack")
	check(m0 >= 0.0 and p2.escape_meter() > m0, "grabbed: an escape bar that mashing fills (%.2f -> %.2f)" % [m0, p2.escape_meter()])
	await wait(150)

	# Wear and comebacks: hurt wrestlers slow down; a late kick-out fires you up.
	await floor_p2(130.0)
	check(p2.wear_speed() < 0.9, "at 130%% they're slower (%.2f)" % p2.wear_speed())
	var fired := [false]
	p2.comeback.connect(func(): fired[0] = true)
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	for i in 40: await tap("p2_attack")
	await wait(4)
	check(fired[0] and p2.is_fired_up() and p2.wear_speed() > 1.0, "kick out at 130%%: fired up, and faster (%.2f)" % p2.wear_speed())
	await wait(int(Wrestler.COMEBACK_TIME * 60.0) + 10)
	check(not p2.is_fired_up(), "and it wears off")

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
	check(hard > easy * 2.0, "kicking out takes a lot more mashing at 150%% (%.0f vs %.0f presses)" % [hard, easy])
	await wait(200)

	# Players kick out harder than CPUs, and far harder right after a finisher.
	var human := p1.pin_escape_needed(p2)
	p2.brain = CpuBrain.new("normal")
	var cpu := p1.pin_escape_needed(p2)
	p2.brain = null
	check(human > cpu * 1.8, "a player needs much more than a CPU at 150%% (%.0f vs %.0f presses)" % [human, cpu])
	p2._finished_left = Wrestler.FINISHER_PIN_WINDOW
	var finished := p1.pin_escape_needed(p2)
	check(finished >= human * Wrestler.FINISHER_PIN_ESCAPE - 0.01, "and more again just after a finisher (%.0f presses)" % finished)
	p1.brain = CpuBrain.new("easy")
	check(is_equal_approx(p1.pin_escape_needed(p2), cpu), "but an Easy CPU's pins are as kickable as ever (early story)")
	p1.brain = null
	p2._finished_left = 0.0

	# Springboard: jump while pushing into the ropes.
	await place(Vector2(985, 470), Vector2(300, 470))
	var sprang := [false]
	p1.springboarded.connect(func(): sprang[0] = true)
	Input.action_press("p1_right"); await wait(3)
	await tap("p1_jump")
	n = 0
	while not sprang[0] and n < 20: await wait(1); n += 1  # (Sinks into the ropes first.)
	Input.action_release("p1_right")
	await wait(2)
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
