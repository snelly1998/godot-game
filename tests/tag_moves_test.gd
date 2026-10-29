extends SceneTree
# Tag team extras: calling for the tag from the apron, the partner on the
# apron holding a foe in their corner (till the ref's count of five), and the
# partners coming down to brawl when the fight spills outside. Run with:
#   godot --headless --fixed-fps 60 -s tests/tag_moves_test.gd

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

func start_match(slots: Array):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = "tag"
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	while not main._started:
		await wait(1)
	return main

## Stand them still (no brain, no buttons) at x / depth on the mat.
func freeze(main, w: Wrestler, x: float, z: float) -> void:
	w.can_act = false
	w.brain = null
	w.global_position = Vector2(x, main.ring.global_position.y)
	w.depth = z
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.interference = 0
	settings.stocks = 1
	settings.partners_together = false

	# --- Calling for the tag ---
	var main = await start_match(["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	var p1: Wrestler = main.wrestlers[0]
	var foe: Wrestler = main.wrestlers[1]
	var p3: Wrestler = main.wrestlers[2]
	var p4: Wrestler = main.wrestlers[3]
	freeze(main, foe, 900, 0)
	p1.global_position = Vector2(p1.apron_spot().x + 40.0, main.ring.global_position.y)
	p1.depth = Wrestler.APRON_DEPTH + 10.0
	await wait(5)
	await tap("p1_grab")
	check(p1.state == Wrestler.State.APRON and p3.is_in_play(), "P1 tags out, the CPU partner's in")
	await wait(30)
	check(not p1.calling_for_tag(), "not calling for the tag yet")
	await tap("p1_taunt")
	check(p1.calling_for_tag(), "taunt on the apron calls for the tag")
	var frames := 0
	while p1.state == Wrestler.State.APRON and frames < 600:
		if not p1.calling_for_tag():
			await tap("p1_grab")  # Keep calling.
		await wait(1)
		frames += 5 if not p1.calling_for_tag() else 1
	check(p1.is_in_play() and p3.state == Wrestler.State.APRON,
			"the CPU partner came over and tagged us back in (%.1fs)" % (frames / 60.0))

	# --- Held in the corner ---
	freeze(main, p4, p4.global_position.x, p4.depth)
	p4.state = Wrestler.State.APRON
	await wait(5)
	p1.global_position = Vector2(p1.corner_grip_spot().x + 70.0, main.ring.global_position.y)
	p1.depth = p1.corner_grip_spot().y
	freeze(main, foe, p1.corner_grip_spot().x + 5.0, p1.corner_grip_spot().y)
	await wait(5)
	check(foe.corner_held_by == p3 and p3.is_gripping_in_corner(), "the CPU partner on the apron holds a foe in our corner")
	var spot := foe.global_position
	p1.facing = -1
	var before := foe.percent
	for i in 4:
		await tap("p1_attack")
		await wait(10)
	check(foe.percent > before, "we can hit them while they're held (%.0f%% -> %.0f%%)" % [before, foe.percent])
	check(foe.corner_held_by == p3 and foe.global_position.distance_to(spot) < 2.0, "they stay put in the corner while held")
	var shown: Array[String] = []
	main.message_shown.connect(func(t: String): shown.append(t))
	frames = 0
	while foe.corner_held_by and frames < 480:
		await wait(1)
		frames += 1
	check(foe.corner_held_by == null and not p3.is_gripping_in_corner(), "the hold is broken up (%.1fs)" % (frames / 60.0))
	check(shown.has("5!"), "the ref counted to five (%s)" % [shown])
	await wait(20)
	check(foe.corner_held_by == null, "no grabbing them straight back")

	# A player on the apron holds with grab.
	main = await start_match(["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	p1 = main.wrestlers[0]
	foe = main.wrestlers[1]
	p3 = main.wrestlers[2]
	p4 = main.wrestlers[3]
	freeze(main, p4, p4.global_position.x, p4.depth)
	p4.state = Wrestler.State.APRON
	p1.global_position = Vector2(p1.apron_spot().x + 40.0, main.ring.global_position.y)
	p1.depth = Wrestler.APRON_DEPTH + 10.0
	freeze(main, foe, 900, 0)
	await wait(5)
	await tap("p1_grab")
	check(p1.state == Wrestler.State.APRON, "P1 on the apron")
	freeze(main, p3, p1.corner_grip_spot().x + 90.0, p1.corner_grip_spot().y)
	freeze(main, foe, p1.corner_grip_spot().x + 5.0, p1.corner_grip_spot().y)
	await wait(5)
	check(foe.corner_held_by == null, "a player doesn't hold them without pressing grab")
	await tap("p1_grab")
	check(foe.corner_held_by == p1, "grab on the apron holds them in the corner")

	# --- Whipped into our corner ---
	main = await start_match(["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	p1 = main.wrestlers[0]
	foe = main.wrestlers[1]
	p3 = main.wrestlers[2]
	p4 = main.wrestlers[3]
	freeze(main, p4, p4.global_position.x, p4.depth)
	p4.state = Wrestler.State.APRON
	freeze(main, p1, main.ring.global_position.x - 40.0, -60.0)
	p1.can_act = true
	freeze(main, foe, main.ring.global_position.x - 90.0, -60.0)
	p1.facing = -1
	foe.facing = 1
	await wait(5)
	await tap("p1_grab")
	await wait(6)
	check(p1.state == Wrestler.State.HOLDING, "grab them (state %s)" % Wrestler.State.keys()[p1.state])
	Input.action_press("p1_left")
	Input.action_press("p1_up")
	await tap("p1_grab")
	Input.action_release("p1_left")
	Input.action_release("p1_up")
	frames = 0
	while foe.corner_held_by == null and frames < 240:
		await wait(1)
		frames += 1
	check(foe.corner_held_by == p3, "whipped into our corner: our partner holds them (%.1fs)" % (frames / 60.0))

	# --- Brawling outside ---
	main = await start_match(["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	p1 = main.wrestlers[0]
	foe = main.wrestlers[1]
	p3 = main.wrestlers[2]
	p4 = main.wrestlers[3]
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	var ring: StageBlock = main.ring
	freeze(main, foe, ring.rope_left() - 180.0, 60.0)
	foe.global_position.y = floor_y
	foe.can_act = true
	foe.brain = CpuBrain.new("normal")
	foe.brain.match_type = "tag"
	p1.global_position = Vector2(ring.rope_left() - 120.0, floor_y)
	p1.depth = 60.0
	frames = 0
	while not (p3.brawling and p4.brawling) and frames < 180:
		await wait(1)
		frames += 1
	check(p3.brawling and p4.brawling, "it spilled outside: both partners come down to brawl (%.1fs)" % (frames / 60.0))
	await wait(60)
	check(p3.is_in_play() and p4.is_in_play() and not p3.pins_allowed, "the partners are in play, but can't pin")
	var outside := 0
	await wait(180)  # (The far corner's partner may cut across the ring to get there.)
	for i in 120:
		await wait(1)
		for w in [p3, p4]:
			if not ring.covers(w.global_position.x, w.depth) or w.global_position.y > ring.global_position.y + 20.0:
				outside += 1
	check(outside > 200, "the CPU brawlers fight outside the ring (%d/240)" % outside)
	check(main.wrestlers.all(func(w): return not w.brawling or w.opponent != null), "the brawlers have someone to fight")
	# Back in the ring: the brawl's over and they go back to the apron.
	freeze(main, foe, ring.global_position.x + 60.0, 0)
	freeze(main, p1, ring.global_position.x - 60.0, 0)
	frames = 0
	while (p3.state != Wrestler.State.APRON or p4.state != Wrestler.State.APRON) and frames < 900:
		await wait(1)
		frames += 1
		if frames % 60 == 0:
			freeze(main, foe, ring.global_position.x + 60.0, 0)
			freeze(main, p1, ring.global_position.x - 60.0, 0)
	check(p3.state == Wrestler.State.APRON and p4.state == Wrestler.State.APRON and not p3.brawling and p3.pins_allowed,
			"back in the ring: the partners go back to the apron (%.1fs)" % (frames / 60.0))

	# --- CPU tag match still plays to a finish ---
	main = await start_match(["CPU Hard", "CPU Hard", "CPU Normal", "CPU Normal"])
	var holds := [0]
	var brawls := [0]
	for w: Wrestler in main.wrestlers:
		w.corner_grip_started.connect(func(_f): holds[0] += 1)
		w.brawl_joined.connect(func(): brawls[0] += 1)
	frames = 0
	while not main._game_over and frames < 720 * 60:
		await wait(1)
		frames += 1
	check(main._game_over, "CPU tag match finishes (%.0fs, %d corner holds, %d brawlers)" % [frames / 60.0, holds[0], brawls[0]])

	print("\n%s (%d failed)" % ["ALL PASSED" if fails == 0 else "SOME FAILED", fails])
	quit(1 if fails > 0 else 0)
