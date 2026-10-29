extends SceneTree
# Reversals: press grab right as you're grabbed and you're the one holding
# them; press the same button as their throw right as it starts and you
# throw them instead. One guess, no mashing, finishers can't be reversed.
# Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/reversal_test.gd

var main
var p1: Wrestler
var p2: Wrestler
var fails := 0
var reversals := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action)

func place() -> void:
	for a in ["attack", "heavy", "grab", "shield", "finisher", "jump"]:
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

## P1 grabs P2 and waits until it's held (and past the grab reversal window).
func grab_and_hold() -> void:
	await tap("p1_grab")
	for i in 30:
		if p1.state == Wrestler.State.HOLDING: break
		await wait(1)
	await wait(int(Wrestler.GRAB_REVERSAL_WINDOW * 60.0) + 2)

func _initialize() -> void:
	if root.get_node_or_null("GameSettings") == null:
		var gs: Node = load("res://scripts/game_settings.gd").new()
		gs.name = "GameSettings"
		root.add_child(gs)
	root.get_node("GameSettings").reversal_prompts = true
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

	# Grabbed: press grab right away and it's turned around.
	await place()
	await tap("p1_grab")
	for i in 30:
		if p2.state == Wrestler.State.GRABBED: break
		await wait(1)
	check(p2.reversal_button() == "grab", "just grabbed: grab reverses it (%s)" % p2.reversal_button())
	await tap("p2_grab"); await wait(1)
	check(reversals == 1 and p2.state == Wrestler.State.HOLDING and p1.state == Wrestler.State.GRABBED,
			"press grab: now P2 holds P1 (P2 state %d, P1 state %d)" % [p2.state, p1.state])
	check(p2.meter > 0.0, "a reversal gives meter (%.1f)" % p2.meter)
	check(p1.reversal_button() == "", "...and P1 can't reverse it back")
	await wait(4)
	check(p2.state == Wrestler.State.HOLDING, "the reversing press didn't pick a throw as well (state %d)" % p2.state)

	# Too slow to the grab: just held.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p2_grab"); await wait(1)
	check(reversals == 0 and p1.state == Wrestler.State.HOLDING, "grab pressed too late: still held")

	# Suplex: press attack (the same button) as it starts. P2 suplexes P1.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p1_attack"); await wait(1)
	check(p1.state == Wrestler.State.THROWING and p2.reversal_button() == "attack",
			"German suplex starting: attack reverses it (%s)" % p2.reversal_button())
	var view: WrestlerView = null
	for v in main.arena.get_children():
		if v is WrestlerView and v.wrestler == p2: view = v
	await process_frame
	check(view != null and view._reversal_label.visible and view._reversal_label.text != "",
			"Reversal Prompts on: the button shows over P2 (%s)" % (view._reversal_label.text if view else "no view"))
	var p1_view: WrestlerView = null
	for v in main.arena.get_children():
		if v is WrestlerView and v.wrestler == p1: p1_view = v
	check(p1_view != null and not p1_view._reversal_label.visible, "...and not over P1")
	await tap("p2_attack"); await wait(1)
	check(reversals == 1 and p2.state == Wrestler.State.THROWING and p2.current_throw == "german_suplex"
			and p1.state == Wrestler.State.GRABBED, "reversed: P2 suplexes P1 (P2 %d %s)" % [p2.state, p2.current_throw])
	check(p1.reversal_button() == "", "a counter can't be reversed")
	await wait(90)
	check(p1.percent > 0.0 and p2.percent == 0.0, "P1 takes the suplex, P2 doesn't (P1 %.0f%%, P2 %.0f%%)" % [p1.percent, p2.percent])

	# Irish whip, the quickest throw: grab reverses it into our own whip.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p1_grab"); await wait(1)
	check(p2.reversal_button() == "grab", "Irish whip: grab reverses it (%s)" % p2.reversal_button())
	await tap("p2_grab"); await wait(1)
	check(reversals == 1 and p2.current_throw == "irish_whip", "whip reversed: P2 whips P1 (%s)" % p2.current_throw)
	await wait(40)
	check(p1.state == Wrestler.State.RUNNING or p1._whipped, "P1 goes into the ropes (state %d)" % p1.state)

	# Wrong button: no reversal, and no second guess.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p1_heavy"); await wait(1)
	check(p2.reversal_button() == "heavy", "DDT: heavy reverses it")
	await tap("p2_attack"); await wait(1)
	check(p2.reversal_button() == "", "wrong button: that was the one guess")
	await tap("p2_heavy"); await wait(60)
	check(reversals == 0 and p2.percent > 0.0, "...so the DDT lands (%.0f%%)" % p2.percent)

	# Mashing: a press just before the throw locks the next one out.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p2_attack"); await wait(3)
	await tap("p1_attack"); await wait(1)
	await tap("p2_attack"); await wait(60)
	check(reversals == 0 and p2.percent > 0.0, "mashing doesn't reverse (%.0f%%)" % p2.percent)

	# Too late into the throw.
	await place()
	reversals = 0
	await grab_and_hold()
	await tap("p1_attack")
	await wait(int(Wrestler.REVERSAL_WINDOW * 60.0) + 2)
	await tap("p2_attack"); await wait(60)
	check(reversals == 0 and p2.percent > 0.0, "too late: the suplex lands (%.0f%%)" % p2.percent)
	check(not view._reversal_label.visible, "no prompt when there's nothing to reverse")

	# Finishers can't be reversed.
	await place()
	reversals = 0
	await grab_and_hold()
	p1.has_finisher = true
	await wait(1)
	if p1.finisher_ready():
		await tap("p1_finisher"); await wait(1)
		check(p2.reversal_button() == "", "a finisher: nothing to reverse")
		await tap("p2_finisher"); await wait(1)
		check(reversals == 0 and p1.state == Wrestler.State.FINISHER, "the finisher goes on (state %d)" % p1.state)
		await wait(400)
	else:
		check(false, "couldn't ready P1's finisher for the test")

	# CPUs: a sure-fire reverser always does it, one with no chance never does.
	await place()
	reversals = 0
	var brain := CpuBrain.new("hard")
	brain._cfg = brain._cfg.duplicate()
	brain._cfg["reversal"] = 1.0
	brain._cfg["mash"] = 0.0
	brain._cfg["think"] = 9999  # Stands still: only the reversal is up to it.
	brain._cooldown = 9999
	p2.brain = brain
	p2.can_act = true
	await tap("p1_grab")
	await wait(int(Wrestler.GRAB_REVERSAL_WINDOW * 60.0) + 8)
	if reversals == 0 and p1.state == Wrestler.State.HOLDING:
		await tap("p1_attack")  # It's saving the reversal for the throw.
		await wait(20)
	check(reversals == 1 and p1.state == Wrestler.State.GRABBED,
			"a CPU reverses the grab or the throw (P1 state %d, P2 state %d, %d reversals)" % [p1.state, p2.state, reversals])
	await place()
	reversals = 0
	brain._cfg["reversal"] = 0.0
	await grab_and_hold()
	await tap("p1_attack"); await wait(1)
	var threw := p1.state == Wrestler.State.THROWING
	await wait(60)
	check(threw and reversals == 0 and p2.percent > 0.0, "a CPU with no chance doesn't (%.0f%%)" % p2.percent)
	p2.brain = null

	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
