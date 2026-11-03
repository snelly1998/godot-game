extends SceneTree
# Body part damage, wake-up choices, roll-ups, lock-ups and smooth drawing.
# Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/body_wakeup_test.gd

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func release_all() -> void:
	for a in ["p1_down", "p1_grab", "p1_shield", "p1_left", "p1_right", "p2_down", "p2_grab", "p2_shield",
			"p2_left", "p2_right", "p2_heavy", "p2_attack", "p1_attack"]:
		Input.action_release(a)

func place() -> void:
	release_all()
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._held = null; w._holder = null; w._hold_target = null; w._lock_with = null
		w._heal_parts()
		w._clear_buttons()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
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
	p1.no_sell_chance = 0.0; p2.no_sell_chance = 0.0

	# ---- Body parts
	await place()
	check(BodyParts.part_of("leg_sweep") == "legs" and BodyParts.part_of("ddt") == "head"
			and BodyParts.part_of("german_suplex") == "body" and BodyParts.part_of("figure_four") == "legs",
			"moves sort into head, body and legs")
	check(BodyParts.part_of("drop_toe_hold") == "legs", "an archetype's version goes where its move does")
	p1.current_move = "leg_sweep"
	p2.receive_hit(Wrestler.MOVES["leg_sweep"], p1)
	check(p2.hurt["legs"] > 0.0 and p2.hurt["head"] == 0.0, "a leg sweep wears the legs (%.1f)" % p2.hurt["legs"])
	await place()
	p1.current_move = "jab"
	p2.receive_hit(Wrestler.MOVES["jab"], p1)
	var fresh := p2.percent
	await place()
	p2.hurt["head"] = BodyParts.WORN
	p1.current_move = "jab"
	p2.receive_hit(Wrestler.MOVES["jab"], p1)
	check(p2.percent > fresh * 1.25, "a worn head takes more from a jab (%.2f vs %.2f)" % [p2.percent, fresh])
	await place()
	var speed := p2.wear_speed()
	p2.hurt["legs"] = BodyParts.WORN
	check(p2.wear_speed() < speed * 0.8, "worn legs limp: slower (%.2f vs %.2f)" % [p2.wear_speed(), speed])
	p2._knock_down(true, Vector2(0, -50))
	var down := p2._down_left
	p2.hurt["body"] = BodyParts.WORN
	p2._knock_down(true, Vector2(0, -50))
	check(p2._down_left > down + 0.5, "a worn body stays down longer (%.2f vs %.2f)" % [p2._down_left, down])
	await place()
	p2.percent = 100.0 * Wrestler.TOUGHNESS - 20.0 * Wrestler.TOUGHNESS  # Just under groggy...
	p2.hurt["head"] = BodyParts.WORN
	p2.state = Wrestler.State.GETUP; p2._getup_left = 0.01
	await wait(2)
	check(p2.state == Wrestler.State.DIZZY, "...but a worn head gets up groggy (state %d)" % p2.state)
	# A hold on the worn part.
	await place()
	p2._knock_down(true, Vector2.ZERO); p2._down_on_mat = true
	p1._start_submission(p2, "figure_four")
	var plain: float = p2._escape_needed
	var plain_time: float = p1.sub_time()
	p1._release_hold()
	await place()
	p2.hurt["legs"] = BodyParts.WORN
	p2._knock_down(true, Vector2.ZERO); p2._down_on_mat = true
	p1._start_submission(p2, "figure_four")
	check(p2._escape_needed > plain * 1.4 and p1.sub_time() < plain_time, "a figure four on worn legs is harder to escape and taps sooner")
	p1._release_hold()
	await place()
	var icons: Array = main.get_node("HUD").get_children().filter(func(c): return c is HudBody)
	check(icons.size() >= 2, "a body figure by each percent on the HUD (%d)" % icons.size())
	p2.hurt["legs"] = 5.0
	p2._heal_parts()
	check(p2.hurt["legs"] == 0.0, "a fresh fall heals every part")

	# ---- Wake-up choices
	await place()
	p2._knock_down(true, Vector2(0, -60))
	var n := 0
	while p2.state != Wrestler.State.GETUP and n < 300: await wait(1); n += 1
	await tap("p2_heavy")
	n = 0
	while p2.state == Wrestler.State.GETUP and n < 60: await wait(1); n += 1
	check(p2.state == Wrestler.State.ATTACK and p2.current_move == "getup_kick", "Heavy getting up: a get-up kick (%s)" % p2.current_move)
	await place()
	p2._knock_down(true, Vector2(0, -60))
	n = 0
	while p2.state != Wrestler.State.GETUP and n < 300: await wait(1); n += 1
	Input.action_press("p2_shield"); Input.action_press("p2_right")
	n = 0
	while p2.state == Wrestler.State.GETUP and n < 60: await wait(1); n += 1
	check(p2.state == Wrestler.State.DODGE and p2.dodge_dir() == 1, "Shield + a side getting up: roll away (state %d)" % p2.state)
	release_all()
	await place()
	p2._knock_down(true, Vector2(0, -60))
	Input.action_press("p2_shield")
	await wait(int((p2._down_left + 0.6) * 60.0))
	check(p2.state == Wrestler.State.KNOCKDOWN, "holding Shield while down: stays down (state %d)" % p2.state)
	Input.action_release("p2_shield")
	await wait(60)
	check(p2.state != Wrestler.State.KNOCKDOWN, "let go: gets up")
	# A press while getting up isn't lost.
	await place()
	p2._knock_down(true, Vector2(0, -60))
	n = 0
	while p2.state != Wrestler.State.GETUP and n < 300: await wait(1); n += 1
	await tap("p2_attack")
	n = 0
	while p2.state == Wrestler.State.GETUP and n < 60: await wait(1); n += 1
	await wait(1)
	check(p2.state == Wrestler.State.ATTACK and p2.current_move == "jab", "Strike pressed while rising comes out on our feet (%s, state %d)" % [p2.current_move, p2.state])

	# ---- Roll-ups
	await place()
	p2.state = Wrestler.State.DIZZY; p2._stun_left = 2.0
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING and p2.state == Wrestler.State.PINNED, "Down + Grab on a dizzy foe: a roll-up (P1 %d, P2 %d)" % [p1.state, p2.state])
	check(p2._escape_needed < p1.pin_escape_needed(p2), "easier to kick out of than a cover")
	p1._let_go(p2)
	await place()
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")
	check(p1.state != Wrestler.State.PINNING, "not on someone squared up and ready (state %d)" % p1.state)
	await place()
	p2.facing = 1  # Back to us.
	check(p1.roll_up_target() == p2, "back turned: open for a roll-up")

	# ---- Lock-ups
	await place()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(680, 470)
	await wait(2)
	Input.action_press("p1_grab"); Input.action_press("p2_grab")
	await wait(3)
	Input.action_release("p1_grab"); Input.action_release("p2_grab")
	n = 0
	while p1.state != Wrestler.State.LOCKUP and n < 20: await wait(1); n += 1
	check(p1.state == Wrestler.State.LOCKUP and p2.state == Wrestler.State.LOCKUP, "both grab at once: a lock-up (%d, %d)" % [p1.state, p2.state])
	n = 0
	while p1.state == Wrestler.State.LOCKUP and n < 200:
		await tap("p1_attack", 1)
		n += 1
	check(p1.state in [Wrestler.State.HOLDING, Wrestler.State.THROWING] and p2.state == Wrestler.State.GRABBED,
			"P1 mashes and wins it: holding P2 (%d, %d)" % [p1.state, p2.state])

	# ---- Smooth drawing
	await place()
	p1._prev_pos = Vector2(600, 470)
	p1.global_position = Vector2(610, 470)
	var s := p1.smooth_position()
	check(s.x >= 600.0 and s.x <= 610.0, "drawn between the last two ticks (%.1f)" % s.x)
	p1.global_position = Vector2(900, 470)
	check(p1.smooth_position() == Vector2(900, 470), "a big jump isn't smoothed")

	release_all()
	print("body_wakeup_test: %d failed" % fails)
	quit(1 if fails else 0)
