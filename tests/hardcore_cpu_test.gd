extends SceneTree
# CPUs play No Holds Barred, the Casket Match, the Chamber, the Staple Gun
# match and the Barbed Wire match to a finish. Run with:
#   godot --headless --fixed-fps 60 -s tests/hardcore_cpu_test.gd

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

func _run() -> void:
	settings.stocks = 1
	settings.interference = 0
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)
	settings.rumble_entrants = 6
	settings.rumble_cpu = "CPU Normal"
	var only: String = OS.get_environment("ONLY")
	for type in ["nhb", "casket", "chamber", "staple", "barbed"]:
		if only != "" and only != type:
			continue
		settings.stocks = 2 if type == "nhb" else 1  # (Long enough for a trip out the back.)
		var main = await start_match(type, ["CPU Hard", "CPU Normal", "Off", "Off"], true)
		await wait_for_go(main)
		var trips := [0]
		var cut := [0]
		var stapled := [0]
		for w in main.wrestlers:
			if type == "nhb" and w.brain:
				# Think about a trip out the back sooner: a quick match (a reversal or
				# two can swing it) could otherwise end before the first one.
				w.brain._trip_in = randi_range(300, 600)
			w.barbed_wire.connect(func(): cut[0] += 1)
			w.stapled.connect(func(): stapled[0] += 1)
		var was_back := false
		var frames := 0
		var limit := 600 * 60
		while not main._game_over and frames < limit:
			await wait(1)
			frames += 1
			if main.rules.backstage != was_back:
				was_back = main.rules.backstage
				trips[0] += 1
		var t := frames / 60.0
		check(main._game_over, "CPU %s finishes (%.0fs): %s" % [type, t, main.message.text.split("\n")[0]])
		print("   %s: %d trips through the gate, %d barbed wire cuts, %d staples" % [type, trips[0], cut[0], stapled[0]])
		if type == "casket":
			check("CASKET" in main.message.text, "...by shutting the casket")
		if type == "nhb":
			check(trips[0] > 0, "...and they took it backstage at some point")

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
