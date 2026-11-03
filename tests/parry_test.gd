extends SceneTree
# Parries: tap shield just as a strike lands and the striker reels; tap it
# early and you're off balance; hold it and it's the old block. Finishers
# can't be parried. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/parry_test.gd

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

func place() -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._clear_buttons()
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	Input.action_release("p1_attack"); Input.action_release("p2_shield")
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

	# A tap right as the jab comes out: parried.
	await place()
	var startup := int(round(float(Wrestler.MOVES["jab"]["startup"]) * 60.0))
	var did := [false]
	var f := func(): did[0] = true
	p2.parried.connect(f)
	Input.action_press("p1_attack")
	var p1_reeling := false
	for i in 30:
		if i == 1: Input.action_release("p1_attack")
		if i == maxi(startup - 2, 0): Input.action_press("p2_shield")
		if i == maxi(startup - 2, 0) + 3: Input.action_release("p2_shield")
		await wait(1)
		if did[0] and p1.state == Wrestler.State.HITSTUN: p1_reeling = true
		if did[0]: break
	p2.parried.disconnect(f)
	check(did[0], "tap shield as the jab lands: parried")
	await wait(2)
	check(p2.percent == 0.0, "no damage (%.1f%%)" % p2.percent)
	check(p1_reeling or p1.state == Wrestler.State.HITSTUN, "the striker reels (state %d)" % p1.state)
	check(p2.state == Wrestler.State.NORMAL, "the parrier is free to act (state %d)" % p2.state)
	check(p2.meter > 0.0, "and gets a little meter (%.1f)" % p2.meter)
	# Free hit while P1 reels.
	await wait(10)
	check(p1.state == Wrestler.State.HITSTUN, "still reeling a moment later")
	Input.action_press("p2_attack"); await wait(1); Input.action_release("p2_attack")
	await wait(14)
	check(p1.percent > 0.0, "the punish lands (%.1f%%)" % p1.percent)

	# Tap shield with nothing coming: off balance for a moment, and hittable.
	await place()
	p2.meter = 0.0
	Input.action_press("p2_shield"); await wait(2); Input.action_release("p2_shield")
	await wait(int(Wrestler.PARRY_WINDOW * 60.0) + 1)
	check(p2.state == Wrestler.State.PARRY_WHIFF, "a whiffed parry leaves you off balance (state %d)" % p2.state)
	await wait(int(Wrestler.PARRY_RECOVERY * 60.0) + 2)
	check(p2.state == Wrestler.State.NORMAL, "then you recover (state %d)" % p2.state)
	await place()
	Input.action_press("p2_shield"); await wait(2); Input.action_release("p2_shield")
	await wait(int(Wrestler.PARRY_WINDOW * 60.0) + 1)
	Input.action_press("p1_attack"); await wait(1); Input.action_release("p1_attack")
	await wait(14)
	check(p2.percent > 0.0, "and a strike lands while you're off balance (%.1f%%)" % p2.percent)

	# Held shield, pressed well before: the old block (no parry, no stagger).
	await place()
	Input.action_press("p2_shield"); await wait(20)
	Input.action_press("p1_attack"); await wait(1); Input.action_release("p1_attack")
	var parried_hold := [false]
	var g := func(): parried_hold[0] = true
	p2.parried.connect(g)
	await wait(14)
	p2.parried.disconnect(g)
	check(not parried_hold[0] and p2.percent == 0.0 and p2.state == Wrestler.State.SHIELD,
			"holding shield blocks, no parry (state %d, %.1f%%)" % [p2.state, p2.percent])
	Input.action_release("p2_shield"); await wait(3)
	check(p2.state == Wrestler.State.NORMAL, "letting go of a long block: no off-balance (state %d)" % p2.state)

	# Too early a tap: the window's shut by the time the jab lands.
	await place()
	var early := [false]
	var e := func(): early[0] = true
	p2.parried.connect(e)
	Input.action_press("p2_shield"); await wait(2); Input.action_release("p2_shield")
	await wait(4)
	Input.action_press("p1_attack"); await wait(1); Input.action_release("p1_attack")
	await wait(14)
	p2.parried.disconnect(e)
	check(not early[0] and p2.percent > 0.0, "tap too early: no parry, the jab lands (%.1f%%)" % p2.percent)

	# Finishers can't be parried.
	await place()
	p1.has_finisher = true
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(650, 470)
	var fin_startup := int(round(float(Wrestler.FINISHER_STRIKE["startup"]) * 60.0))
	var fin_parried := [false]
	var h := func(): fin_parried[0] = true
	p2.parried.connect(h)
	Input.action_press("p1_finisher")
	for i in 40:
		if i == 1: Input.action_release("p1_finisher")
		if i == maxi(fin_startup - 2, 0): Input.action_press("p2_shield")
		if i == maxi(fin_startup - 2, 0) + 3: Input.action_release("p2_shield")
		await wait(1)
	p2.parried.disconnect(h)
	check(not fin_parried[0], "a finisher can't be parried")
	check(p1.state != Wrestler.State.HITSTUN, "and the finisher's thrower doesn't reel (state %d)" % p1.state)
	check(p1.state == Wrestler.State.FINISHER, "it goes straight through the shield (state %d)" % p1.state)
	var fin_left := 0
	while p1.state == Wrestler.State.FINISHER and fin_left < 1200: await wait(1); fin_left += 1
	await wait(200)

	# CPUs parry now and then, more on Hard. They only see a strike coming
	# a moment after it starts (like a person), so it's a slow lariat they
	# parry, not a jab.
	var counts := {}
	for level in ["easy", "hard"]:
		await place()
		p2.brain = CpuBrain.new(level)
		var n := [0]
		var c := func(): n[0] += 1
		p2.parried.connect(c)
		for i in 40:
			await place()
			p2.brain = CpuBrain.new(level)
			p2.brain._cooldown = 999  # Just defend (don't swing back first).
			Input.action_press("p1_heavy"); await wait(1); Input.action_release("p1_heavy")
			await wait(40)
		p2.parried.disconnect(c)
		counts[level] = n[0]
		p2.brain = null
	print("CPU parries out of 40 lariats: ", counts)
	check(int(counts["hard"]) > int(counts["easy"]) and int(counts["hard"]) > 0,
			"Hard CPUs parry more than Easy ones (%s)" % str(counts))

	# A jab is in before even a Hard CPU can react: no block, no parry.
	var guarded := [0]
	for i in 30:
		await place()
		p2.brain = CpuBrain.new("hard")
		p2.brain._cooldown = 999
		Input.action_press("p1_attack"); await wait(1); Input.action_release("p1_attack")
		for k in 12:
			await wait(1)
			if p2.state == Wrestler.State.SHIELD or p2.is_parrying():
				guarded[0] += 1
				break
		await wait(20)
	p2.brain = null
	check(guarded[0] == 0, "a Hard CPU can't block a jab on reaction (%d of 30)" % guarded[0])

	print("\n%s (%d failed)" % ["ALL PASSED" if fails == 0 else "SOME FAILED", fails])
	quit(1 if fails else 0)
