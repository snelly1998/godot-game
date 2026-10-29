extends SceneTree
# Checks No Holds Barred, the Casket Match, the Chamber, the Staple Gun
# match and the Barbed Wire match (scripts/match_rules.gd). Run with:
#   godot --headless --fixed-fps 60 -s tests/hardcore_types_test.gd
# (tests/hardcore_cpu_test.gd has CPUs play each one to a finish.)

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

func start_match(type: String, slots: Array, items := false):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = items
	root.add_child(main)
	await wait(1)
	return main

func wait_for_go(main) -> void:
	while not main._started:
		await wait(1)

func play_out(main, max_seconds: float) -> float:
	var frames := 0
	while not main._game_over and frames < int(max_seconds * 60):
		await wait(1)
		frames += 1
	return frames / 60.0

## Put both wrestlers side by side in the middle of the ring, standing still.
func line_up(p1: Wrestler, p2: Wrestler) -> void:
	p1.global_position = Vector2(560, 470)
	p2.global_position = Vector2(600, 470)
	p1.depth = 0.0
	p2.depth = 0.0
	p1.facing = 1
	await wait(5)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(2)

func floor_y(main) -> float:
	return main.get_node("Gameplay/Floor").global_position.y

func _run() -> void:
	settings.stocks = 1
	settings.interference = 0
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)

	# --- No Holds Barred ---
	var main = await start_match("nhb", ["Human", "Human", "Off", "Off"], true)
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	check(main.rules != null and p1.pins_allowed and not p1.rope_breaks, "No Holds Barred: pins count, no rope breaks")
	check(main.get_tree().get_nodes_in_group("items").size() >= 8, "weapons by the ring and out the back (%d)" % main.get_tree().get_nodes_in_group("items").size())
	check(p1.get_meta("exit", Vector2.INF) == Vector2(640.0, main.walls.position.y), "the way out is the gate behind the ring")
	await wait_for_go(main)
	p1.global_position = Vector2(640.0, floor_y(main) - 1.0)
	p1.depth = main.walls.position.y + 40.0
	p2.global_position = Vector2(400.0, floor_y(main) - 1.0)
	p2.depth = 400.0
	await wait(5)
	await hold("p1_up", 40)
	check(main.rules.backstage, "walking into the gate takes the fight backstage")
	check(p1.global_position.x > MatchRules.BACKSTAGE_SHIFT and p2.global_position.x > MatchRules.BACKSTAGE_SHIFT,
			"both of them are out the back (%.0f, %.0f)" % [p1.global_position.x, p2.global_position.x])
	check(p2.walls == MatchRules.BACKSTAGE_WALLS and main.walls == MatchRules.BACKSTAGE_WALLS, "the corridor's walls keep them in")
	check(main.arena.camera.x_center > 30.0, "the camera goes with them (%.1f)" % main.arena.camera.x_center)
	await wait(60)
	check(p2.is_on_floor() and absf(p2.global_position.y - floor_y(main)) < 3.0, "standing on the corridor floor")
	# Pin them back there.
	p2.global_position = Vector2(p1.global_position.x + 50.0, floor_y(main) - 1.0)
	p2.depth = p1.depth
	p1.facing = 1
	p2.percent = 260.0
	p2._knock_down(true, Vector2.ZERO)
	p2._down_left = 8.0
	await wait(40)
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING, "a cover backstage")
	await wait(8 * 60)
	check(main._game_over and "PINFALL" in main.message.text, "falls count anywhere: %s" % main.message.text.split("\n")[0])

	main = await start_match("nhb", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	await wait_for_go(main)
	main.rules.go_through(p1)
	await wait(int(MatchRules.TRAVEL_COOLDOWN * 60) + 10)
	p1.global_position = Vector2(MatchRules.BACKSTAGE_DOOR_X, floor_y(main) - 1.0)
	p1.depth = MatchRules.BACKSTAGE_WALLS.position.y + 30.0
	await wait(5)
	await hold("p1_up", 40)
	check(not main.rules.backstage and p1.global_position.x < 1300.0 and p2.global_position.x < 1300.0,
			"the ARENA door brings them back to ringside")
	check(absf(main.arena.camera.x_center) < 0.1, "camera back on the ring")

	# --- Casket Match ---
	main = await start_match("casket", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	var casket: StageBlock = main.rules.casket
	check(casket != null and not p1.pins_allowed and p1.infinite_stocks, "Casket Match: a casket, no pins, no stocks")
	check(main.referee == null, "no referee needed")
	await wait_for_go(main)
	# Low damage: they get up and out before the lid shuts.
	p2.global_position = Vector2(casket.global_position.x, casket.global_position.y)
	p2.depth = casket.depth_center
	p2.percent = 0.0
	p2._knock_down(true, Vector2.ZERO)
	p1.global_position = Vector2(casket.global_position.x - casket.width / 2.0 - 40.0, floor_y(main) - 1.0)
	p1.depth = casket.depth_center
	await wait(30)
	check(main.rules._in_casket == p2, "lying in the casket")
	await wait(int(MatchRules.LID_TIME * 60) + 30)
	check(not main._game_over and main.rules._in_casket == null, "fresh: sits up and climbs out before the lid shuts")
	# Beaten up: the lid shuts on them.
	p2.global_position = Vector2(casket.global_position.x, casket.global_position.y)
	p2.depth = casket.depth_center
	p2.percent = 160.0
	p2._knock_down(true, Vector2.ZERO)
	p1.global_position = Vector2(casket.global_position.x - casket.width / 2.0 - 40.0, floor_y(main) - 1.0)
	p1.depth = casket.depth_center
	p1.state = Wrestler.State.NORMAL
	await wait(int(MatchRules.LID_TIME * 60) + 40)
	check(main._game_over and "CASKET" in main.message.text, "beaten up: the lid shuts: %s" % main.message.text.split("\n")[0])
	check(main.message.text.begins_with(main._display_name(p1)), "whoever shut it wins")

	# Whipped into the casket: laid out in it.
	main = await start_match("casket", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	casket = main.rules.casket
	await wait_for_go(main)
	p1.global_position = Vector2(830.0, floor_y(main) - 1.0)
	p2.global_position = Vector2(870.0, floor_y(main) - 1.0)
	p1.depth = casket.depth_center
	p2.depth = casket.depth_center
	p1.facing = 1
	await wait(10)
	await tap("p1_grab")
	await wait(10)
	check(p1.state == Wrestler.State.HOLDING, "grabbed them by the casket")
	Input.action_press("p1_right")
	await tap("p1_grab")
	Input.action_release("p1_right")
	await wait(60)
	check(main.rules.in_casket(p2) and p2.state == Wrestler.State.KNOCKDOWN, "whipped into the casket: laid out in it")
	check(not casket.broken, "the casket doesn't break")

	# --- The Chamber ---
	settings.rumble_entrants = 6
	settings.rumble_cpu = "CPU Normal"
	main = await start_match("chamber", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	var pods: Array = main.props.filter(func(b): return b.kind == "pod")
	check(main.wrestlers.size() == 2 and main._rumble_queue.size() == 4 and pods.size() == 4, "the Chamber: 2 start, 4 in pods")
	check(p1.pins_allowed and p1.stocks == 1 and p1.wall_name == "STEEL", "one fall and you're out, steel walls")
	check(main.props.filter(func(b): return b.kind == "announce_table").is_empty(), "no announce tables in there")
	await wait_for_go(main)
	await wait(int(MatchRules.CHAMBER_INTERVAL * 60) + 30)
	check(main.wrestlers.size() == 3, "a pod opens after %d s" % int(MatchRules.CHAMBER_INTERVAL))
	var third: Wrestler = main.wrestlers[2]
	var pod: StageBlock = pods[0]
	check(absf(third.depth - pod.depth_center) < 120.0 and absf(third.global_position.x - pod.global_position.x) < 200.0,
			"...and they come out of it (%.0f, %.0f)" % [third.global_position.x, third.depth])
	main.wrestlers[1]._lose_stock()
	await wait(30)
	check(main.wrestlers[1].state == Wrestler.State.OUT and not main._game_over, "eliminated, but more to come")
	for i in 3:
		main.rules._pod_timer = 0.1
		await wait(10)
	check(main.wrestlers.size() == 6 and main._rumble_queue.is_empty(), "everyone's out of their pods")
	for i in range(1, 6):
		if main.wrestlers[i].state != Wrestler.State.OUT:
			main.wrestlers[i]._lose_stock()
	await wait(30)
	check(main._game_over and main.message.text.begins_with(main._display_name(p1)), "last one left wins: %s" % main.message.text.split("\n")[0])

	# --- Staple Gun ---
	main = await start_match("staple", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	var guns: Array = main.get_tree().get_nodes_in_group("items").filter(func(it): return it.kind == Item.Kind.STAPLE_GUN)
	check(guns.size() >= 2 and not p1.rope_breaks and p1.pins_allowed, "Staple Gun: staple guns at the bell, no rope breaks")
	await wait_for_go(main)
	for it in main.get_tree().get_nodes_in_group("items"):
		it.queue_free()
	await line_up(p1, p2)
	var gun: Item = main.spawn_item(Item.Kind.STAPLE_GUN, Vector2(560, 465), 0.0)
	await wait(30)
	await tap("p1_grab")
	check(p1.item == gun, "picked up the staple gun")
	var stapled := [false]
	p2.stapled.connect(func(): stapled[0] = true)
	var before := p2.percent
	await tap("p1_attack")
	await wait(20)
	check(stapled[0] and p2.percent > before, "stapled! (%.0f%%)" % p2.percent)
	check(p2.state == Wrestler.State.HITSTUN and absf(p2.global_position.x - p1.global_position.x) < 120.0,
			"frozen in pain, right there")

	# --- Barbed Wire ---
	main = await start_match("barbed", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	var ring: StageBlock = main.ring
	var kinds := {}
	for it in main.get_tree().get_nodes_in_group("items"):
		kinds[it.kind] = true
	check(ring.barbed and kinds.has(Item.Kind.BARBED_BAT) and kinds.has(Item.Kind.BARBED_BOARD), "Barbed Wire: wired ropes, bat and board")
	await wait_for_go(main)
	var cut := [0]
	p2.barbed_wire.connect(func(): cut[0] += 1)
	p1.global_position = Vector2(ring.rope_left() + 60.0, ring.global_position.y)  # (Out of the way: they'd get shoved along.)
	p2.global_position = Vector2(ring.rope_right() - 40.0, ring.global_position.y)
	p2.depth = 0.0
	p2.percent = 0.0
	p2._stun(0.6, Vector2(500.0, 0.0))
	await wait(30)
	check(cut[0] == 1 and p2.percent >= Wrestler.BARBED_ROPE_DAMAGE - 0.1, "knocked into the wire: cut (%.0f%%)" % p2.percent)
	check(p2.global_position.x < ring.rope_right(), "...and still in the ring")
	await wait(60)
	p2.state = Wrestler.State.NORMAL
	p1.global_position = Vector2(ring.rope_right() - 60.0, ring.global_position.y)
	p2.global_position = Vector2(ring.rope_left() + 200.0, ring.global_position.y)
	p2._start_running(-1, true)
	await wait(60)
	check(cut[0] == 2 and p2.state in [Wrestler.State.KNOCKDOWN, Wrestler.State.GETUP], "whipped into the wire: down they go")
	p1.global_position = Vector2(ring.rope_right() - 200.0, ring.global_position.y)
	p1.state = Wrestler.State.NORMAL
	var p1_before := p1.percent
	await hold("p1_right", 60)
	check(p1.percent == p1_before, "walking into it doesn't hurt")

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
