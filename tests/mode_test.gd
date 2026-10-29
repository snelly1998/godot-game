extends SceneTree
# Checks the menu, Vs with CPUs, and Training. Run from this folder with:
#   godot --headless -s tests/mode_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func pad_jumps(device: int, w: Wrestler) -> bool:
	var e := InputEventJoypadButton.new()
	e.device = device; e.button_index = JOY_BUTTON_X; e.pressed = true  # X jumps.
	Input.parse_input_event(e)
	await wait(4)
	var jumped := w.velocity.y < -100.0
	e = e.duplicate(); e.pressed = false
	Input.parse_input_event(e)
	await wait(2)
	return jumped

func start_match():
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	root.add_child(main)
	await wait(1)
	return main

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	# Menu
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	menu._cycle_slot(1)
	check(settings.slots[1] == "CPU Easy", "menu cycles Player 2 to CPU Easy")
	menu._cycle_slot(1); menu._cycle_slot(1)
	check(settings.slots[1] == "CPU Hard", "...then CPU Hard (%s)" % settings.slots[1])
	check(not menu.has_method("_cycle_stocks"), "no Stocks setting on the menu (one fall, or Iron Man)")

	# CPU vs CPU on Hard
	settings.mode = settings.Mode.VS
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)
	settings.slots[0] = "CPU Hard"; settings.slots[1] = "CPU Hard"; settings.stocks = 2
	var main = await start_match()
	var p1: Wrestler = main.get_node("Gameplay/Player1")
	var p2: Wrestler = main.get_node("Gameplay/Player2")
	check(p1.brain != null and p2.brain != null and p1.brain.difficulty == "hard", "both slots are Hard CPUs")
	check(p1.stocks == 2, "stock setting applied")
	var throws := 0
	var shields := 0
	var frames := 0
	var throwing_last := false
	while not main._game_over and frames < 60 * 450:  # (Signatures, finishers and archetype moves make CPU matches run long.)
		await wait(1); frames += 1
		var t := p1.state == Wrestler.State.THROWING or p2.state == Wrestler.State.THROWING
		if t and not throwing_last: throws += 1
		throwing_last = t
		if p1.state == Wrestler.State.SHIELD or p2.state == Wrestler.State.SHIELD: shields += 1
	print("   CPU vs CPU: %.1fs, P1 %d%% (%d stocks), P2 %d%% (%d stocks), %d throws, %d shield frames" % [frames / 60.0, p1.percent, p1.stocks, p2.percent, p2.stocks, throws, shields])
	check(p1.stocks < 2 or p2.stocks < 2, "CPUs pin or submit each other for stocks")
	check(throws >= 2, "CPUs use throws (%d)" % throws)
	check(shields > 0, "Hard CPUs shield")

	# Recovery: drop a CPU next to the pit and see it make it back
	settings.slots[0] = "Human"; settings.slots[1] = "CPU Normal"; settings.stocks = 3
	main = await start_match()
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	while not p2.can_act: await wait(1)
	var saved := 0
	for side in [-1, 1]:
		p2.global_position = Vector2(640 + side * 620, 560); p2.velocity = Vector2(side * 200, -100)
		p2.state = Wrestler.State.NORMAL
		await wait(150)
		if p2.stocks == 3: saved += 1
		print("   recovery side %d: x %.0f y %.0f stocks %d" % [side, p2.global_position.x, p2.global_position.y, p2.stocks])
	check(saved == 2, "Normal CPU recovers from both pits (%d/2)" % saved)

	# CPU climbs back into the ring from the floor
	while not p2.can_act: await wait(1)
	p2.state = Wrestler.State.NORMAL; p2._set_lying(false); p2._tumbling = false
	p2.global_position = Vector2(1150, 620); p2.velocity = Vector2.ZERO
	p2.brain._held.clear(); p2.brain._queue.clear()
	p1.global_position = Vector2(640, 470); p1.velocity = Vector2.ZERO
	await wait(240)
	check(p2.global_position.y < 480 and absf(p2.global_position.x - 640) < 380, "CPU climbs back into the ring (%.0f, %.0f)" % [p2.global_position.x, p2.global_position.y])

	# Controllers: pad 2 drives Player 2, and "swap" flips that
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "Human"; settings.pads.assign([0, 1])
	main = await start_match()
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	while not p2.can_act: await wait(1)
	await wait(5)
	check(await pad_jumps(1, p2) and not p1.velocity.y < -100, "pad 2's jump button makes Player 2 jump")
	settings.swap_pads()
	settings.apply_pad_mapping()
	await wait(60)
	check(await pad_jumps(0, p2), "after swapping, pad 1 controls Player 2")
	settings.pads.assign([0, 1]); settings.apply_pad_mapping()
	var accept := InputEventJoypadButton.new(); accept.device = 0; accept.button_index = JOY_BUTTON_A; accept.pressed = true
	check(accept.is_action("ui_accept"), "pad A button presses menu buttons")

	# Training: the bag
	settings.mode = settings.Mode.TRAINING
	main = await start_match()
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	check(p2.tag == "BAG" and p2.infinite_stocks and p2.brain.difficulty == "bag", "training swaps in the bag")
	while not p1.can_act: await wait(1)
	check(await pad_jumps(3, p1), "one player: any controller works (pad 4 makes Player 1 jump)")
	await wait(60)
	var x0 := p2.global_position.x
	await wait(60)
	check(absf(p2.global_position.x - x0) < 1.0, "bag stands still")
	p1.brain = CpuBrain.new("hard")  # Let a CPU beat on it.
	var most := 0.0  # The bag can get thrown out and reset to 0%, so keep the high mark.
	for k in 6:
		for f in 120:
			await wait(1)
			most = maxf(most, p2.percent)
		print("   bag: p1 ", p1.global_position.round(), " st ", p1.state, " ", p1.current_move, " | bag ", p2.global_position.round(), " ", p2.percent, "% st ", p2.state)
	check(most > 20.0, "bag takes damage (up to %d%%)" % most)
	check(main._best_combo >= 1, "combo counter counts (best %d)" % main._best_combo)
	p2.global_position = Vector2(640, 1200)
	await wait(120)
	check(p2.stocks == 3 and p2.is_in_play(), "bag comes back after a KO, stocks unchanged")
	check(not main._game_over, "training never ends")
	print("DONE, %d failures" % fails)
	quit(fails)
