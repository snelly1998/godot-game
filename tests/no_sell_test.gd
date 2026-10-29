extends SceneTree
# No-sells: fired-up wrestlers and fresh giants shrug off a strike, and the
# Night Warden sits up. Run from this folder with:
#   godot --headless -s tests/no_sell_test.gd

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

func place() -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	await wait(20)

## P1 jabs P2. Returns true if P2 no-sold it.
func jab() -> bool:
	var sold := [false]
	var f := func(): sold[0] = true
	p2.no_sold.connect(f)
	await tap("p1_attack")
	await wait(12)
	p2.no_sold.disconnect(f)
	return sold[0]

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	p2.can_act = false  # Stand there and take it.

	# Nobody special: never no-sells.
	var count := 0
	for i in 20:
		await place()
		if await jab(): count += 1
	check(count == 0, "a normal wrestler never no-sells (%d)" % count)

	# A giant (always, for the test): shrugs it off, the striker reels.
	p2.no_sell_chance = 1.0
	await place()
	var sold := await jab()
	check(sold and p2.state == Wrestler.State.GETUP and p2.pose_override == "hulk",
			"giant no-sells: stands tall (%s)" % p2.pose_override)
	check(p1.state == Wrestler.State.HITSTUN, "and the striker staggers")
	check(p2.percent < 3.0 and absf(p2.velocity.x) < 1.0, "barely hurt, not moved (%.1f%%)" % p2.percent)
	await wait(30)
	check(p2.state == Wrestler.State.NORMAL and p1.state == Wrestler.State.HITSTUN,
			"back to normal while the striker is still reeling: a free hit")
	# Free hit: P2 jabs P1 while P1 reels.
	p2.can_act = true
	p2.facing = 1 if p1.global_position.x > p2.global_position.x else -1
	p2.global_position.x = p1.global_position.x - p2.facing * 55.0
	await tap("p2_attack")
	await wait(12)
	check(p1.percent > 0.0, "the free hit lands (%.1f%%)" % p1.percent)
	p2.can_act = false
	# Cooldown: no second no-sell straight away.
	await wait(60)
	p1.state = Wrestler.State.NORMAL; p1.velocity = Vector2.ZERO
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470); p2.state = Wrestler.State.NORMAL
	p1.facing = 1
	await wait(5)
	sold = await jab()
	check(not sold and p2.percent > 0.0, "then not again for a while")
	# Worn-down giants don't.
	await place()
	p2.percent = 120.0
	sold = await jab()
	check(not sold, "a beaten-up giant can't no-sell")
	p2.no_sell_chance = 0.0

	# Fired up: about a third of the time, once per comeback.
	count = 0
	for i in 40:
		await place()
		p2._fired_up_left = 6.0
		if await jab(): count += 1
	check(count >= 6 and count <= 24, "fired up: no-sells some of the time (%d/40)" % count)
	await place()
	p2._fired_up_left = 6.0
	p2._no_sell_cooldown = 0.0
	var n := 0
	sold = await jab()
	while not sold and n < 40:
		await place(); p2._fired_up_left = 6.0; n += 1
		sold = await jab()
	check(p2._no_sell_cooldown >= 5.0, "and not again in the same comeback")

	# The Night Warden: sits straight up after a knockdown now and then.
	p2.sits_up = true
	count = 0
	for i in 30:
		await place()
		p2._knock_down(true, Vector2(0, -150))
		var k := 0
		while p2.state == Wrestler.State.KNOCKDOWN and not p2._down_on_mat and k < 60: await wait(1); k += 1
		await wait(1)
		if p2.state == Wrestler.State.GETUP and p2.pose_override == "sit_up":
			count += 1
	check(count >= 1 and count <= 15, "the Night Warden sits up now and then (%d/30)" % count)
	await place()
	p2._knock_down(true, Vector2(0, -150))
	while not p2._down_on_mat: await wait(1)
	if p2.state == Wrestler.State.KNOCKDOWN:
		p2.state = Wrestler.State.GETUP  # Didn't sit up this time: force it for the rest of the check.
		p2._start_no_sell(Wrestler.SIT_UP_NO_SELL_TIME + Wrestler.GETUP_TIME, "sit_up", Wrestler.SIT_UP_NO_SELL_TIME)
	check(not p2.is_lying() and p2._invincible_left > 0.0, "sat up: off the mat, can't be hit")
	await wait(int((Wrestler.SIT_UP_NO_SELL_TIME + Wrestler.GETUP_TIME) * 60.0) + 5)
	check(p2.state == Wrestler.State.NORMAL and p2.pose_override == "", "then on his feet")
	p2.sits_up = false

	# Roster: the giants and the Night Warden get it, nobody else does.
	var w := Wrestler.new()
	Roster.apply(w, "colossus", false)
	var cj := w.no_sell_chance
	Roster.apply(w, "jacques", false)
	var jj := w.no_sell_chance
	Roster.apply(w, "digger", false)
	var dd := w.sits_up
	Roster.apply(w, "hank", false)
	check(cj > 0.0 and jj > 0.0 and dd and w.no_sell_chance == 0.0 and not w.sits_up,
			"roster: Colossus %.2f, Magnus %.2f, Warden sits up" % [cj, jj])
	w.free()

	print("DONE, %d failed" % fails)
	quit(1 if fails else 0)
