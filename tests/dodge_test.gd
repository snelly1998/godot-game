extends SceneTree
# Ground dodges and the right-stick pin: shielding, push a side to roll that
# way or down to spot dodge (untouchable at first, open at the end), and right
# stick down next to someone on the mat pins them. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/dodge_test.gd

var main
var settings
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

func place() -> void:
	settings.fake_sticks.clear()
	for a in ["attack", "heavy", "grab", "shield", "finisher", "jump", "run", "left", "right", "up", "down"]:
		Input.action_release("p1_" + a)
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._shield_hp = w.max_shield
		w._clear_buttons()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(680, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(20)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	settings.reset_controls()
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	p1.no_sell_chance = 0.0; p2.no_sell_chance = 0.0
	var dodged := [0]
	p1.dodged.connect(func(): dodged[0] += 1)

	# Shield + left: roll away.
	await place()
	Input.action_press("p1_shield")
	await wait(4)
	check(p1.state == Wrestler.State.SHIELD, "shield up (state %d)" % p1.state)
	var x := p1.global_position.x
	Input.action_press("p1_left")
	await wait(2)
	check(dodged[0] == 1 and p1.state == Wrestler.State.DODGE and p1.dodge_dir() == -1, "shield + left: a roll (state %d)" % p1.state)
	check(p1._invincible_left > 0.0, "untouchable at the start of it")
	var percent := p1.percent
	check(not p1.receive_hit(Wrestler.MOVES["jab"], p2) and p1.percent == percent, "a jab goes right through the roll")
	Input.action_release("p1_left")
	var n := 0
	while p1.state == Wrestler.State.DODGE and n < 60: await wait(1); n += 1
	check(p1.global_position.x < x - 80.0, "rolled a good way left (%.0f px)" % (x - p1.global_position.x))
	check(n > 15 and n < 40, "it takes about %.2f s (%d frames)" % [Wrestler.ROLL_TIME, n])
	await wait(2)
	check(p1.state == Wrestler.State.SHIELD, "still holding shield: back to blocking (state %d)" % p1.state)
	Input.action_release("p1_shield")
	await wait(4)

	# The end of a roll is open.
	await place()
	p1._start_dodge(1)
	await wait(int((Wrestler.DODGE_INVINCIBLE + 0.05) * 60))
	check(p1.state == Wrestler.State.DODGE and p1._invincible_left <= 0.0, "late in the roll: no longer untouchable")
	await wait(30)

	# Shield + down: a spot dodge, staying put.
	await place()
	dodged[0] = 0
	Input.action_press("p1_shield")
	await wait(4)
	x = p1.global_position.x
	Input.action_press("p1_down")
	await wait(2)
	check(dodged[0] == 1 and p1.state == Wrestler.State.DODGE and p1.dodge_dir() == 0, "shield + down: a spot dodge (state %d)" % p1.state)
	check(not p1.receive_hit(Wrestler.MOVES["jab"], p2), "a jab misses it")
	Input.action_release("p1_down")
	Input.action_release("p1_shield")
	n = 0
	while p1.state == Wrestler.State.DODGE and n < 60: await wait(1); n += 1
	check(absf(p1.global_position.x - x) < 5.0, "and didn't move (%.0f px)" % absf(p1.global_position.x - x))
	check(absf(p1.depth) < 5.0, "not even into the ring (%.0f)" % p1.depth)

	# Holding a direction, then putting shield up, is just a block (like Smash).
	await place()
	dodged[0] = 0
	Input.action_press("p1_right")
	await wait(3)
	Input.action_press("p1_shield")
	await wait(6)
	check(dodged[0] == 0 and p1.state == Wrestler.State.SHIELD, "held right, then shield: a block, no roll (state %d)" % p1.state)
	Input.action_release("p1_right")
	Input.action_release("p1_shield")
	await wait(4)

	# Right stick down next to someone on the mat: the pin.
	await place()
	p2.state = Wrestler.State.KNOCKDOWN; p2._set_lying(true); p2._down_left = 5.0; p2._down_on_mat = true
	p2.global_position = Vector2(650, 470)
	await wait(2)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(0.0, 1.0)]
	await wait(3)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
	await wait(3)
	check(p1.state == Wrestler.State.PINNING and p2.state == Wrestler.State.PINNED, "right stick down by them: a pin (states %d, %d)" % [p1.state, p2.state])

	# Nobody down: right stick down is still the leg sweep.
	await place()
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(0.0, 1.0)]
	await wait(3)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
	await wait(1)
	check(p1.state == Wrestler.State.ATTACK and p1.current_move == "leg_sweep", "nobody down: right stick down sweeps (%s)" % p1.current_move)

	settings.fake_sticks.clear()
	print("DONE, %d failures" % fails)
	quit(fails)
