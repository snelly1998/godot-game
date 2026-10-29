extends SceneTree
# Checks that computer players use the tables and weapons: grab someone near
# an announce table and they go through it, lay them out on one and leg drop
# them through it, and go and fetch a chair. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/cpu_tables_test.gd

var fails := 0
var settings
var main
var p1: Wrestler
var p2: Wrestler
var floor_y: float

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(level: String, type := "standard") -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.slots[0] = level
	settings.slots[1] = "Human"
	settings.slots[2] = "Off"
	settings.slots[3] = "Off"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1")
	p2 = main.get_node("Gameplay/Player2")
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	while not main._started:
		await wait(1)

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0
		w.state = Wrestler.State.NORMAL; w.lose_item()
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 20.0
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1 if b.x > a.x else -1; p2.facing = -p1.facing
	await wait(10)

## Frames until `cond` is true (or `limit` runs out).
func until(cond: Callable, limit: int) -> int:
	for i in limit:
		if cond.call():
			return i
		await wait(1)
	return limit

## Grab them out on the floor and let the CPU decide. Returns whether the table broke.
func grab_near(table: StageBlock, a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> bool:
	p1.brain._cfg = p1.brain._cfg.duplicate()
	p1.brain._cfg["tables"] = 1.0
	await place(a, a_depth, b, b_depth)
	# The CPU may have grabbed them itself while we waited; make this a fresh grab.
	p1.state = Wrestler.State.NORMAL
	p1.brain._was_holding = false
	p1.brain._queue.clear()
	p1.brain._held.clear()
	p1._start_holding(p2)
	for i in 900:
		if table.broken: break
		if OS.has_environment("DBG") and i % 10 == 0:
			print(i, " p1 ", Wrestler.State.keys()[p1.state], " ", p1.global_position, " d", int(p1.depth), " p2 ", Wrestler.State.keys()[p2.state], " ", p2.global_position, " d", int(p2.depth), " laid ", p2._laid_on, " tbl ", p1.brain._table)
		await wait(1)
	return table.broken

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	_run()

func _run() -> void:
	await wait(5)
	for level in ["CPU Normal", "CPU Hard", "CPU Easy"]:
		await start_match(level)
		# The announce table, grabbed off to its right: dragged over to it and through it.
		var front: StageBlock = main.props[0]
		var broke := await grab_near(front, Vector2(front.global_position.x + front.width / 2.0 + 180.0, floor_y), front.depth_center - 30.0,
				Vector2(front.global_position.x + front.width / 2.0 + 226.0, floor_y), front.depth_center - 30.0)
		check(broke, "%s: ...and the front one (%.0f%%)" % [level, p2.percent])
		await wait(150)

	# Laid out on a table: the CPU jumps up and leg drops them through it.
	await start_match("CPU Normal")
	var front: StageBlock = main.props[0]
	var right_edge := front.global_position.x + front.width / 2.0
	await place(Vector2(right_edge + 150.0, floor_y), front.depth_center, Vector2(right_edge + 100.0, floor_y), front.depth_center)
	p2._whipped = true
	p2.state = Wrestler.State.RUNNING
	p2.facing = -1
	p2._lay_on_table(front)
	check(p2._laid_on == front, "set up: laid out on the front table")
	await until(func(): return front.broken, 600)
	check(front.broken, "the CPU leg drops them through the table they're laid out on (%.0f%%)" % p2.percent)

	# A chair lying about while they're away: in a standard match it's a DQ,
	# so leave it...
	await start_match("CPU Hard")
	await place(Vector2(400, 470), 0.0, Vector2(950, 470), 200.0)
	main.spawn_item(Item.Kind.CHAIR, Vector2(620.0, 400.0), 60.0)
	await wait(40)
	p1.brain._cfg = p1.brain._cfg.duplicate()
	p1.brain._cfg["weapons"] = 1.0
	p1.brain._fetch_think = 0
	await wait(400)
	check(p1.item == null, "standard rules: the CPU leaves the chair alone (a weapon shot's a DQ)")
	# ...but with no DQs, go and get it.
	await start_match("CPU Hard", "fca")
	await place(Vector2(400, 470), 0.0, Vector2(950, 470), 200.0)
	var chair: Item = main.spawn_item(Item.Kind.CHAIR, Vector2(620.0, 400.0), 60.0)
	await wait(40)
	p1.brain._cfg = p1.brain._cfg.duplicate()
	p1.brain._cfg["weapons"] = 1.0
	p1.brain._fetch_think = 0
	await until(func(): return p1.item != null, 400)
	check(p1.item == chair, "the CPU walks over and picks up a chair (holding %s)" % p1.item)

	# Early story chapters (calm 2) and Easy foes go for tables much less.
	var easy := CpuBrain.new("easy")
	easy.calm = 2.0
	check(float(easy._cfg["tables"]) / easy.calm < 0.2, "an Easy CPU in chapter 1 rarely heads for a table")

	print("\n%d failure(s)" % fails)
	quit(1 if fails else 0)
