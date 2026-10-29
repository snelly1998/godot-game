extends SceneTree
# Checks Ten Count, Iron Clock, Tap Out, Tables Ladders & Chairs and the
# Gauntlet (scripts/match_rules.gd): their rules, and that CPUs can play
# them to a finish. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/new_match_types_test.gd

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

	# --- Ten Count ---
	var main = await start_match("tencount", ["Human", "Human", "Off", "Off"])
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	check(main.rules != null and main.rules.match_type == "tencount", "Ten Count has its rules")
	check(not p1.pins_allowed and not p1.submissions_only and p1.long_count, "Ten Count: no pins or submissions, long count on")
	await wait_for_go(main)
	await line_up(p1, p2)
	p2.percent = 30.0
	p2._knock_down(true, Vector2.ZERO)
	check(p2._down_left < 2.0, "fresh: down for a normal time (%.1fs)" % p2._down_left)
	await wait(200)
	check(p2.state != Wrestler.State.KNOCKDOWN and main.rules.count_of(p2) == 0, "got up, count gone")
	p2.percent = 200.0
	p2._knock_down(true, Vector2.ZERO)
	check(p2._down_left > 9.0, "beaten up: down a long time (%.1fs)" % p2._down_left)
	await wait(int(4.0 * 60))
	check(main.rules.count_of(p2) >= 4, "the referee is counting (%d)" % main.rules.count_of(p2))
	await wait(int(5.0 * 60))
	check(main._game_over and p2.state == Wrestler.State.OUT, "10 count: out of stocks, match over")
	check("TEN COUNT" in main.message.text, "won by ten count: %s" % main.message.text.split("\n")[0])

	main = await start_match("tencount", ["CPU Hard", "CPU Hard", "Off", "Off"], true)
	await wait_for_go(main)
	var t := await play_out(main, 600.0)
	check(main._game_over, "CPU Ten Count finishes (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	# --- Tap Out ---
	main = await start_match("tapout", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	check(not p1.pins_allowed and p1.submissions_only and p1.rope_breaks, "Tap Out: submissions only, rope breaks on")
	await wait_for_go(main)
	await line_up(p1, p2)
	p2._knock_down(true, Vector2.ZERO)
	p2._down_left = 5.0
	await wait(40)
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")
	check(p1.state == Wrestler.State.GROUND_HOLD, "down + grab on a downed foe is a ground hold, not a pin")
	await wait(30)
	await tap("p1_heavy")
	check(p1.state == Wrestler.State.SUBMITTING, "...and Heavy cranks a submission")

	main = await start_match("tapout", ["CPU Hard", "CPU Normal", "Off", "Off"], true)
	await wait_for_go(main)
	t = await play_out(main, 600.0)
	check(main._game_over and "SUBMISSION" in main.message.text, "CPU Tap Out finishes by submission (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	# --- Iron Clock ---
	settings.iron_minutes = 3
	main = await start_match("iron", ["CPU Hard", "CPU Hard", "Off", "Off"])
	p1 = main.wrestlers[0]
	check(main.rules._time_left == 180.0, "Iron Clock: 3 minutes on the clock")
	check(p1.infinite_stocks and p1.pins_allowed, "Iron Clock: pins count, nobody runs out")
	await wait_for_go(main)
	main.rules._falls[p1.team] = 1
	main.rules._time_left = 1.0
	await wait(90)
	check(main._game_over and "1 FALLS TO 0" in main.message.text, "time up: the leader wins: %s" % main.message.text.split("\n")[0])

	main = await start_match("iron", ["CPU Hard", "CPU Hard", "Off", "Off"])
	await wait_for_go(main)
	main.rules._time_left = 1.0
	await wait(90)
	check(main.rules._sudden_death and not main._game_over, "level at time up: sudden death")
	t = await play_out(main, 400.0)
	check(main._game_over, "sudden death ends on the next fall (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	# --- Wood & Steel ---
	main = await start_match("tlc", ["CPU Hard", "CPU Hard", "Off", "Off"], true)
	await wait(30)
	var kinds := {}
	for it in main.get_tree().get_nodes_in_group("items"):
		kinds[it.kind] = kinds.get(it.kind, 0) + 1
	check(main.briefcase != null, "Wood & Steel: the briefcase hangs over the ring")
	check(kinds.get(Item.Kind.TABLE, 0) >= 2 and kinds.get(Item.Kind.CHAIR, 0) >= 2, "Wood & Steel: tables and chairs set up (%s)" % str(kinds))
	await wait_for_go(main)
	await wait(int(4.0 * 60))
	var ladders := 0
	for it in main.get_tree().get_nodes_in_group("items"):
		if it.kind == Item.Kind.LADDER:
			ladders += 1
	check(ladders >= 2, "Wood & Steel: a ladder under the briefcase as well as the spare (%d)" % ladders)
	t = await play_out(main, 600.0)
	check(main._game_over and "BRIEFCASE" in main.message.text, "CPU Wood & Steel finishes (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	# --- Gauntlet ---
	settings.rumble_entrants = 4
	settings.rumble_cpu = "CPU Easy"
	main = await start_match("gauntlet", ["Human", "CPU Easy", "CPU Hard", "Off"])
	p1 = main.wrestlers[0]
	check(main.wrestlers.size() == 2 and main._rumble_queue.size() == 2, "Gauntlet: P1 and the first opponent, 2 more waiting")
	check(main.wrestlers[1].team == 1 and main._rumble_queue.all(func(e): return e["team"] == 1), "every opponent is on the other team")
	await wait_for_go(main)
	p1.percent = 80.0
	main.wrestlers[1]._lose_stock()
	await wait(int(3.5 * 60))
	check(main.wrestlers.size() == 3 and not main._game_over, "the next opponent comes out (%d)" % main.wrestlers.size())
	check(p1.percent < 80.0 and p1.percent > 0.0, "the runner gets a little back (%.0f%%)" % p1.percent)
	main.wrestlers[2]._lose_stock()
	await wait(int(3.5 * 60))
	main.wrestlers[3]._lose_stock()
	await wait(30)
	check(main._game_over and main.message.text.begins_with(main._display_name(p1)), "beat them all: P1 wins: %s" % main.message.text.split("\n")[0])

	main = await start_match("gauntlet", ["Human", "CPU Easy", "Off", "Off"])
	await wait_for_go(main)
	main.wrestlers[0]._lose_stock()
	await wait(30)
	check(main._game_over, "the runner's beaten: match over even with opponents to come")

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
