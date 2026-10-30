extends SceneTree
# The bag of thumbtacks: pick it up, pour it out onto the mat (heavy), and
# slam someone onto the tacks for extra damage and a jolt back up off them.
# Under standard rules (DQs) putting someone on the tacks is a DQ; CPUs use
# the bag in hardcore matches. Run with:
#   godot --headless --fixed-fps 60 -s tests/thumbtacks_test.gd
# Screenshots: xvfb-run -a godot --rendering-driver opengl3 --fixed-fps 60 -s tests/thumbtacks_test.gd
# with SHOT_DIR=/full/path set.

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(3)
	Input.action_release(action)
	await wait(2)

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func start_match(type: String, slots: Array):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.managers_on = false
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	while not main._started:
		await wait(1)
	if main.has_node("HUD/Controls"):
		main.get_node("HUD/Controls").hide()
	for it in main.get_tree().get_nodes_in_group("items"):
		it.remove_from_group("items")
		it.queue_free()
	return main

func spills(main) -> Array:
	return main.get_tree().get_nodes_in_group("tacks").filter(func(t): return (t as Item).mode != Item.Mode.BROKEN)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	check(Item.WEAPONS.has(Item.Kind.THUMBTACKS) and not Item.WEAPONS.has(Item.Kind.TACKS),
			"the bag is a weapon, the spill isn't")

	# --- Pick it up and pour it out ---
	var main = await start_match("hardcore", ["Human", "Human", "Off", "Off"])
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	var ring: StageBlock = main.ring
	p1.global_position = Vector2(520, 470)
	p2.global_position = Vector2(820, 470)
	p1.depth = 0.0
	p2.depth = 0.0
	p1.facing = 1
	await wait(10)
	var bag: Item = main.spawn_item(Item.Kind.THUMBTACKS, Vector2(525, 440), 0.0)
	await wait(40)
	await tap("p1_grab")
	check(p1.item == bag, "picked up the bag of thumbtacks")
	await shot("01_bag_in_hand")
	var poured := [false]
	p1.tacks_spilled.connect(func(_at, _z): poured[0] = true)
	await tap("p1_heavy")
	await wait(40)
	var list := spills(main)
	check(poured[0] and p1.item == null and list.size() == 1, "heavy pours them out (%d spills)" % list.size())
	var tacks: Item = list[0] if list.size() > 0 else null
	check(tacks != null and tacks.mode == Item.Mode.RESTING and absf(tacks.global_position.y - ring.global_position.y) < 2.0,
			"the tacks lie on the mat")
	check(tacks != null and tacks.global_position.x > p1.global_position.x + 40.0, "in front of us")
	check(not is_instance_valid(bag) or bag.mode == Item.Mode.BROKEN, "the empty bag's gone")
	check(not main.get_tree().get_nodes_in_group("items").has(tacks), "the spill doesn't count as a dropped item")
	await shot("02_tacks_spilled")

	# --- Knocked down onto them ---
	if tacks:
		p2.global_position = Vector2(tacks.global_position.x, 470)
		p2.depth = tacks.depth
		p2.percent = 0.0
		await wait(10)
		var tacked := [0]
		p2.tacked.connect(func(): tacked[0] += 1)
		p2._bumped_by = p1
		p2._bumped_left = 3.0
		p2._knock_down(true, Vector2(0, -150))
		await wait(4)
		check(tacked[0] == 1 and p2.percent >= Item.TACK_DAMAGE, "onto the tacks: extra damage (%.0f%%)" % p2.percent)
		check(p2.velocity.y < -200.0, "and they shoot straight back up off them")
		await wait(8)
		await shot("03_onto_the_tacks")
		await wait(60)
		check(tacked[0] == 1, "landing again from the jolt doesn't count twice (%d)" % tacked[0])
		check(tacks.tacks_left == Item.TACK_BUMPS - 1, "one bump used up (%d left)" % tacks.tacks_left)
		check(not main._game_over, "no DQ in a hardcore match")
		await wait(200)

	# --- A real throw onto them ---
	var hits := 0
	for button in ["p1_heavy", "p1_attack", "p1_shield", "p1_grab"]:
		for t in spills(main):
			t.queue_free()
		await wait(2)
		var spot: Item = main.spawn_item(Item.Kind.TACKS, Vector2(625, 460), 0.0)
		p1.state = Wrestler.State.NORMAL
		p2.state = Wrestler.State.NORMAL
		p1.global_position = Vector2(560, 470)
		p2.global_position = Vector2(600, 470)
		p1.depth = 0.0
		p2.depth = 0.0
		p1.facing = 1
		p2.facing = -1
		await wait(30)
		var got := [false]
		var cb := func(): got[0] = true
		p2.tacked.connect(cb)
		var where := []
		var cb2 := func(_s): where.append("%d,%d,%d,%s" % [p2.global_position.x, p2.global_position.y, p2.depth, p2.state])
		p2.slammed.connect(cb2)
		await tap("p1_grab")
		await wait(6)
		Input.action_press("p1_right")
		await tap(button)
		Input.action_release("p1_right")
		await wait(150)
		p2.tacked.disconnect(cb)
		p2.slammed.disconnect(cb2)
		print("  %s thrown to the right: %s (tacks %s) p1 %s state %s, landed %s" % [button, "on the tacks" if got[0] else "missed", spot.tacks_left if is_instance_valid(spot) else "-", p1.current_throw, p1.state, where])
		if got[0]:
			hits += 1
		await wait(150)
	check(hits >= 1, "an aimed throw puts them on the tacks (%d of 4)" % hits)

	# --- In the corner of the ring, they stay inside the ropes ---
	for t in spills(main):
		t.queue_free()
	p1.state = Wrestler.State.NORMAL
	p1.global_position = Vector2(ring.rope_right() - 40.0, 470)
	p1.depth = 0.0
	p1.facing = 1
	p2.global_position = Vector2(ring.rope_left() + 60.0, 470)
	await wait(20)
	bag = main.spawn_item(Item.Kind.THUMBTACKS, Vector2(p1.global_position.x, 440), 0.0)
	await wait(40)
	await tap("p1_grab")
	await tap("p1_heavy")
	await wait(40)
	list = spills(main)
	check(list.size() == 1 and (list[0] as Item).global_position.x < ring.rope_right() and absf((list[0] as Item).global_position.y - ring.global_position.y) < 2.0,
			"poured by the ropes: they stay in the ring")

	# --- Standard rules: putting them on the tacks is a DQ ---
	main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	p1.global_position = Vector2(520, 470)
	p2.global_position = Vector2(700, 470)
	p1.depth = 0.0
	p2.depth = 0.0
	await wait(10)
	tacks = main.spawn_item(Item.Kind.TACKS, Vector2(700, 460), 0.0)
	await wait(30)
	p2._bumped_by = p1
	p2._bumped_left = 3.0
	p2._knock_down(true, Vector2(0, -150))
	await wait(150)
	check(main._game_over and main._last_fall == "DISQUALIFICATION", "standard match: a DQ for the tacks (%s)" % main._last_fall)

	# --- A CPU pours them out and puts you on them ---
	main = await start_match("hardcore", ["CPU", "Human", "Off", "Off"])
	var cpu: Wrestler = main.wrestlers[0]
	p2 = main.wrestlers[1]
	main.max_items = 0
	p2.percent = 0.0
	cpu.global_position = Vector2(560, 470)
	p2.global_position = Vector2(700, 470)
	await wait(5)
	bag = main.spawn_item(Item.Kind.THUMBTACKS, Vector2(560, 440), 0.0)
	await wait(30)
	if cpu.item != bag and bag.can_pick_up():
		bag.pick_up(cpu)
		cpu.item = bag
	cpu.pins_allowed = false  # (Keep throwing: no covers or holds to end it first.)
	var cpu_tacked := [false]
	p2.tacked.connect(func(): cpu_tacked[0] = true)
	var frames := 0
	while spills(main).is_empty() and frames < 60 * 30 and not main._game_over:
		await wait(1)
		frames += 1
		p2.percent = minf(p2.percent, 30.0)  # (Don't get pinned first.)
	check(not spills(main).is_empty(), "the CPU pours the tacks out (%.1f s, bag %s)" % [frames / 60.0,
			"held" if cpu.item == bag else ("gone" if not is_instance_valid(bag) or bag.mode == Item.Mode.BROKEN else "dropped")])
	frames = 0
	while not cpu_tacked[0] and frames < 60 * 60 and not main._game_over:
		await wait(1)
		frames += 1
		p2.percent = minf(p2.percent, 30.0)  # (Don't get pinned first: we're waiting for the tacks.)
		if OS.get_environment("DEBUG") != "" and frames % 20 == 0 and not spills(main).is_empty():
			var sp: Item = spills(main)[0]
			print("  %d cpu %s at %d,%d foe %s at %d,%d tacks %d,%d plan %s" % [frames, cpu.state, cpu.global_position.x, cpu.depth, p2.state, p2.global_position.x, p2.depth, sp.global_position.x, sp.depth, cpu.brain._tacks_target != null])
	check(cpu_tacked[0], "and puts you on them (%.1f s, %s)" % [frames / 60.0, main._last_fall if main._game_over else "still going"])

	print("DONE fails=%d" % fails)
	quit(1 if fails > 0 else 0)
