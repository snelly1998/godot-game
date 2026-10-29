extends SceneTree
# Aimed throws: hold a direction as you pick a throw and it lands that way
# (8 ways). Throws that land behind you (the suplexes) turn your back to it,
# the rest turn you to face it. Nothing held: the old way. The whip and the
# catches off the ropes aren't aimed, and aimed throws can still be reversed.
# Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/throw_aim_test.gd

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0
var reversals := 0
const DIRS := ["left", "right", "up", "down"]

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action)

func place() -> void:
	for a in ["attack", "heavy", "grab", "shield", "finisher", "jump"] + DIRS:
		Input.action_release("p1_" + a); Input.action_release("p2_" + a)
	for w in [p1, p2]:
		if w._held: w._held = null
		w._holder = null
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w.carry_rotation = 0.0; w.meter = 0.0
		w._clear_buttons()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(650, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(30)

func grab_and_hold() -> void:
	await tap("p1_grab")
	for i in 30:
		if p1.state == Wrestler.State.HOLDING: break
		await wait(1)
	await wait(int(Wrestler.GRAB_REVERSAL_WINDOW * 60.0) + 2)

## Hold `dirs` and press `button` while holding P2. Returns P1's spot then.
func aimed(dirs: Array, button: String) -> Vector3:
	await grab_and_hold()
	var at := Vector3(p1.global_position.x, 0.0, p1.depth)
	for d in dirs: Input.action_press("p1_" + d)
	await tap(button)
	for d in dirs: Input.action_release("p1_" + d)
	return at

## Wait for P2 to come down from a slam. Returns where they lie (x, depth).
func landed() -> Vector2:
	for i in 120:
		if p2.state == Wrestler.State.KNOCKDOWN: break
		await wait(1)
	return Vector2(p2.global_position.x, p2.depth)

func _initialize() -> void:
	if root.get_node_or_null("GameSettings") == null:
		var gs: Node = load("res://scripts/game_settings.gd").new()
		gs.name = "GameSettings"
		root.add_child(gs)
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	p1.no_sell_chance = 0.0; p2.no_sell_chance = 0.0
	p2.reversal.connect(func(): reversals += 1)

	# Nothing held: a DDT lands in front, a German suplex behind, as before.
	await place()
	var at := await aimed([], "p1_heavy")
	check(p1.throw_aim == Vector2.ZERO and not p1.is_turning_throw(), "no direction: not aimed")
	var spot := await landed()
	check(spot.x > at.x + 20.0 and absf(spot.y - at.z) < 5.0, "DDT lands in front (dx %.0f, dz %.0f)" % [spot.x - at.x, spot.y - at.z])
	await wait(60)
	await place()
	at = await aimed([], "p1_attack")
	spot = await landed()
	check(spot.x < at.x - 20.0, "German suplex lands behind (dx %.0f)" % (spot.x - at.x))
	await wait(60)

	# Facing right, aim the suplex right: turn our back that way first, then over.
	await place()
	at = await aimed(["right"], "p1_attack")
	check(p1.is_turning_throw(), "aimed the other way: we turn round with them first")
	var swung := false
	for i in 30:
		if p1.is_turning_throw() and absf(p2.depth - p1.depth) > 20.0: swung = true
		await wait(1)
	check(swung, "...and they swing round us (past the front)")
	spot = await landed()
	check(spot.x > at.x + 20.0 and p1.facing == -1, "suplex aimed right lands right, behind us (dx %.0f, facing %d)" % [spot.x - at.x, p1.facing])
	await wait(60)

	# Aim the DDT left: face left, spike them on that side.
	await place()
	at = await aimed(["left"], "p1_heavy")
	spot = await landed()
	check(spot.x < at.x - 20.0 and p1.facing == -1, "DDT aimed left lands left (dx %.0f)" % (spot.x - at.x))
	await wait(60)

	# Up and down the ring: straight toward the camera, or away into the far side.
	await place()
	at = await aimed(["down"], "p1_heavy")
	spot = await landed()
	check(spot.y > at.z + 30.0 and absf(spot.x - at.x) < 20.0, "DDT aimed down lands toward the camera (dx %.0f, dz %.0f)" % [spot.x - at.x, spot.y - at.z])
	await wait(60)
	await place()
	at = await aimed(["up"], "p1_attack")
	spot = await landed()
	check(spot.y < at.z - 30.0, "suplex aimed up lands up the ring (dz %.0f)" % (spot.y - at.z))
	await wait(60)

	# A diagonal: both ways at once.
	await place()
	at = await aimed(["right", "down"], "p1_finisher")
	spot = await landed()
	check(spot.x > at.x + 15.0 and spot.y > at.z + 15.0, "press aimed down-right lands down-right (dx %.0f, dz %.0f)" % [spot.x - at.x, spot.y - at.z])
	await wait(80)

	# The hip toss launches: aimed up-left, they fly up-left.
	await place()
	p2.percent = 60.0
	at = await aimed(["up", "left"], "p1_shield")
	var flew := false
	for i in 60:
		if p2.state == Wrestler.State.HITSTUN and p2.velocity.x < -50.0 and p2.depth_velocity < -50.0: flew = true
		await wait(1)
	check(flew, "hip toss aimed up-left flies up-left")
	await wait(80)

	# The whip keeps its own 8 ways: right = into the ropes ahead, no turning.
	await place()
	await aimed(["right"], "p1_grab")
	check(p1.current_throw == "irish_whip" and not p1.is_turning_throw() and p1.throw_aim == Vector2.ZERO, "the whip isn't aimed like a throw")
	await wait(60)

	# Aimed throws can still be reversed (the same button).
	await place()
	reversals = 0
	await aimed(["right"], "p1_attack")
	check(p2.reversal_button() == "attack", "an aimed suplex: attack reverses it (%s)" % p2.reversal_button())
	await tap("p2_attack"); await wait(1)
	check(reversals == 1 and p2.current_throw == "german_suplex", "reversed (%s)" % p2.current_throw)
	await wait(90)

	# At the ropes: aimed into them, they land just inside.
	await place()
	p1.global_position.x = main.ring.rope_right() - 90.0; p2.global_position.x = p1.global_position.x + 46.0
	await wait(5)
	await aimed(["right"], "p1_finisher")
	spot = await landed()
	check(spot.x < main.ring.rope_right() and p2.global_position.y < 500.0, "aimed at the ropes: lands inside them (x %.0f)" % spot.x)

	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
