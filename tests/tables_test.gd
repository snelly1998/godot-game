extends SceneTree
# Tables and ladders: they come in folded, you carry them and set them up
# (in the corner, against the ropes), whip someone into them, table shots,
# missing a dive through one, the wreckage that stays, and a CPU opening up a
# folded table. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/tables_test.gd

var fails := 0
var settings
var main
var p1: Wrestler
var p2: Wrestler
var ring: StageBlock
var mat_y: float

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

func start_match(level: String) -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots[0] = "Human"
	settings.slots[1] = level
	settings.slots[2] = "Off"
	settings.slots[3] = "Off"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1")
	p2 = main.get_node("Gameplay/Player2")
	ring = main.ring
	mat_y = ring.global_position.y
	while not main._started:
		await wait(1)

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0
		w.state = Wrestler.State.NORMAL; w.lose_item(); w.ladder = null
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 20.0
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1 if b.x > a.x else -1; p2.facing = -p1.facing
	await wait(10)

func clear_items() -> void:
	for it in get_nodes_in_group("items"): it.queue_free()
	await wait(2)

## Whip p2 (standing right there) toward `dir`, `corner` up (-1) / down (+1) like the real throw.
func whip(dir: int, corner := 0.0) -> void:
	p2.state = Wrestler.State.NORMAL
	p2.get_whipped(Wrestler.THROWS["irish_whip"], dir, corner)

func until(cond: Callable, limit: int) -> int:
	for i in limit:
		if cond.call():
			return i
		await wait(1)
	return limit

func view_of(it: Item) -> Node:
	for c in main.arena.get_children():
		if (c is TableView or c is LadderView) and c.item == it:
			return c
	return null

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	_run()

func _run() -> void:
	await start_match("Human")
	while not p1.can_act: await wait(1)

	# --- A table drops in folded: pick it up, set it up.
	await place(Vector2(560, mat_y), 0.0, Vector2(900, mat_y), 0.0)
	var table: Item = main.spawn_item(Item.Kind.TABLE, Vector2(600, mat_y - 100), 0.0, true)
	await wait(40)
	check(table.mode == Item.Mode.RESTING and table.folded and not table.is_standing(), "a table drops in folded up, lying flat")
	check(view_of(table) is TableView, "tables are 3D models (TableView)")
	await tap("p1_grab"); await wait(3)
	check(p1.item == table and table.mode == Item.Mode.CARRIED, "grab next to it: carrying the table")
	await tap("p1_grab"); await wait(40)
	check(p1.item == null and table.is_standing() and absf(table.global_position.x - (p1.global_position.x + Item.TABLE_SET_OUT)) < 5.0,
			"grab again: it's set up, standing in front (x %.0f)" % table.global_position.x)
	# Pick a standing one up too, and swing it: a table shot.
	await tap("p1_grab"); await wait(3)
	check(p1.item == table and table.folded, "a standing table folds up when you pick it up")
	await place(Vector2(560, mat_y), 0.0, Vector2(610, mat_y), 0.0)
	p1.item = table; table.pick_up(p1)
	var before := p2.percent
	await tap("p1_attack"); await wait(30)
	check(p2.percent - before >= Item.TABLE_SWING["damage"] * Wrestler.DAMAGE_SCALE * 0.6, "table shot hits hard (+%.0f%%)" % (p2.percent - before))
	check(table.hits_left == Item.TABLE_SHOTS - 1, "a table takes a few shots (%d left)" % table.hits_left)

	# --- Stood up in the corner: whip them into it.
	var corner_x := ring.rope_right() - 60.0
	var corner_z := ring.rope_front() - 60.0
	await place(Vector2(corner_x, mat_y), corner_z, Vector2(ring.global_position.x, mat_y), 0.0)
	p1.item = table; table.pick_up(p1)
	await tap("p1_grab"); await wait(10)
	check(table.propped != null and table.mode == Item.Mode.RESTING, "set up in the corner: it stands up against the turnbuckle")
	await place(Vector2(ring.global_position.x - 40.0, mat_y), 0.0, Vector2(ring.global_position.x, mat_y), 0.0)
	var broke := [false]
	table.broke.connect(func(): broke[0] = true)
	before = p2.percent
	whip(1, 1.0)
	await until(func(): return broke[0], 240)
	check(broke[0] and p2.state == Wrestler.State.KNOCKDOWN and not p2.down_face_up,
			"Irish whip into the corner: through the table, face first (+%.0f%%)" % (p2.percent - before))
	await wait(30)
	var tv := view_of(table)
	var splinters := 0
	for c in main.arena.get_children():
		if c is Splinters: splinters += 1
	check(splinters >= 1, "splinters fly and stay on the floor")
	await wait(60)
	check(is_instance_valid(tv) and tv.visible and not is_instance_valid(table), "the broken table's wreckage stays after the table's gone")

	# --- Missed dive off the top rope through a table.
	await clear_items()
	await place(Vector2(ring.global_position.x, mat_y), 0.0, Vector2(ring.rope_left() + 60.0, mat_y), ring.rope_back() + 60.0)
	var t2: Item = main.spawn_item(Item.Kind.TABLE, Vector2(ring.global_position.x + 60.0, mat_y - 5.0), 0.0)
	await wait(30)
	check(t2.is_standing(), "a table spawned standing (set up at the bell) stands")
	p1.global_position = Vector2(ring.global_position.x + 60.0, mat_y - 260.0)
	p1.velocity = Vector2.ZERO
	p1._air_peak_y = p1.global_position.y
	await wait(1)
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await until(func(): return t2.mode == Item.Mode.BROKEN, 120)
	check(t2.mode == Item.Mode.BROKEN and p1.state == Wrestler.State.KNOCKDOWN, "elbow drop off the top onto nobody: you go through the table")
	await wait(120)

	# --- Knocked flying into a table: through it.
	await clear_items()
	await place(Vector2(ring.global_position.x - 120.0, mat_y), 0.0, Vector2(ring.global_position.x - 70.0, mat_y), 0.0)
	var t3: Item = main.spawn_item(Item.Kind.TABLE, Vector2(ring.global_position.x + 60.0, mat_y - 5.0), 0.0)
	await wait(30)
	p2.percent = 140.0
	p1._start_move("lariat")
	await until(func(): return t3.mode == Item.Mode.BROKEN, 120)
	check(t3.mode == Item.Mode.BROKEN, "a big lariat knocks them back through the table")
	await wait(90)
	# Knocked off up high (a ladder, the top rope), down onto a table.
	var t4: Item = main.spawn_item(Item.Kind.TABLE, Vector2(ring.global_position.x - 150.0, mat_y - 5.0), 0.0)
	await wait(30)
	await place(Vector2(ring.global_position.x + 200.0, mat_y), 0.0, Vector2(ring.global_position.x - 150.0, mat_y - 230.0), 0.0)
	p2.state = Wrestler.State.HITSTUN; p2._stun_left = 2.0; p2.velocity = Vector2(0, 50)
	await until(func(): return t4.mode == Item.Mode.BROKEN, 120)
	check(t4.mode == Item.Mode.BROKEN, "knocked off up high, falling onto a table: through it")
	await wait(90)
	# Down beside a table: Up + Grab in a ground hold lays them on it, then leg drop them through it.
	var t5: Item = main.spawn_item(Item.Kind.TABLE, Vector2(ring.global_position.x, mat_y - 5.0), 0.0)
	await wait(30)
	await place(Vector2(ring.global_position.x - 150.0, mat_y), 0.0, Vector2(ring.global_position.x - 110.0, mat_y), 0.0)
	p2.state = Wrestler.State.KNOCKDOWN; p2._set_lying(true); p2._down_left = 5.0; p2._down_on_mat = true
	await wait(5)
	await tap("p1_grab"); await wait(30)
	check(p1.state == Wrestler.State.GROUND_HOLD, "grab them while they're down")
	Input.action_press("p1_up"); await tap("p1_grab"); Input.action_release("p1_up")
	await wait(20)
	check(p2._laid_on == t5, "Up + Grab beside a table: laid out on top of it")
	p1.global_position = Vector2(t5.global_position.x, mat_y - 200.0); p1.velocity = Vector2.ZERO; p1.depth = t5.depth
	p1._air_peak_y = p1.global_position.y
	await wait(1)
	Input.action_press("p1_down"); await tap("p1_heavy"); Input.action_release("p1_down")
	await until(func(): return t5.mode == Item.Mode.BROKEN, 120)
	check(t5.mode == Item.Mode.BROKEN, "leg drop them through it")
	await wait(90)

	# --- Ladders: folded, open it up, lean it in the corner and on the ropes.
	await clear_items()
	await place(Vector2(560, mat_y), 0.0, Vector2(900, mat_y), 0.0)
	var ladder: Item = main.spawn_item(Item.Kind.LADDER, Vector2(610, mat_y - 100), 0.0, true)
	await wait(40)
	check(ladder.folded and not ladder.is_standing() and view_of(ladder) is LadderView, "a ladder drops in folded (3D LadderView)")
	await tap("p1_jump"); await wait(10)
	check(p1.state != Wrestler.State.CLIMBING, "you can't climb a folded ladder")
	await place(Vector2(560, mat_y), 0.0, Vector2(900, mat_y), 0.0)
	await tap("p1_grab"); await wait(3)
	check(p1.item == ladder, "grab: carrying the ladder")
	await tap("p1_grab"); await wait(40)
	check(ladder.is_standing(), "grab again: it opens up into an A-frame")
	p1.global_position.x = ladder.global_position.x - 50.0
	await wait(5)
	await tap("p1_jump"); await wait(5)
	check(p1.state == Wrestler.State.CLIMBING, "and now you can climb it")
	await wait(5)
	# Against the ropes.
	await place(Vector2(ring.rope_right() - 50.0, mat_y), 0.0, Vector2(ring.global_position.x, mat_y), 0.0)
	p1.item = ladder; ladder.pick_up(p1)
	await tap("p1_grab"); await wait(5)
	check(ladder.rope_lean == Vector2(1, 0), "set up by the ropes: it leans on them (%s)" % ladder.rope_lean)
	await place(Vector2(ring.global_position.x - 40.0, mat_y), 0.0, Vector2(ring.global_position.x, mat_y), 0.0)
	before = p2.percent
	whip(1)
	await until(func(): return p2.state == Wrestler.State.KNOCKDOWN, 240)
	check(p2.state == Wrestler.State.KNOCKDOWN and p2.percent - before >= Wrestler.LADDER_WHIP_DAMAGE,
			"Irish whip into the ropes: smack into the ladder (+%.0f%%)" % (p2.percent - before))
	await wait(40)
	check(ladder.folded and ladder.rope_lean == Vector2.ZERO and ladder.mode == Item.Mode.RESTING, "the ladder falls flat after")
	# In the corner.
	await place(Vector2(ring.rope_left() + 60.0, mat_y), ring.rope_back() + 60.0, Vector2(ring.global_position.x, mat_y), 0.0)
	p1.item = ladder; ladder.pick_up(p1)
	await tap("p1_grab"); await wait(5)
	check(ladder.propped != null, "set up in the corner: it leans in the corner")
	await place(Vector2(ring.global_position.x + 40.0, mat_y), 0.0, Vector2(ring.global_position.x, mat_y), 0.0)
	before = p2.percent
	whip(-1, -1.0)
	await until(func(): return p2.state == Wrestler.State.KNOCKDOWN, 240)
	check(p2.state == Wrestler.State.KNOCKDOWN and ladder.propped == null, "whipped into the corner: into the ladder (+%.0f%%)" % (p2.percent - before))
	await wait(60)

	# --- A CPU sees a folded table and sets it up.
	await start_match("CPU Hard")
	await clear_items()
	await place(Vector2(400, mat_y), 0.0, Vector2(950, mat_y), 200.0)
	p2.brain._cfg = p2.brain._cfg.duplicate()
	p2.brain._cfg["tables"] = 1.0
	p2.brain._cfg["weapons"] = 0.0
	p2.brain.calm = 1.0
	var folded: Item = main.spawn_item(Item.Kind.TABLE, Vector2(820, mat_y - 5.0), 150.0, true)
	await wait(30)
	p2.brain._set_up = folded  # (Picked: it rolls for it every couple of seconds.)
	for i in 600:
		if folded.is_standing(): break
		if OS.has_environment("DBG") and i % 20 == 0:
			print(i, " p2 ", Wrestler.State.keys()[p2.state], " ", p2.global_position, " d", int(p2.depth), " item ", p2.item, " plan ", p2.brain._set_up, " t ", folded.global_position, " ", folded.mode)
		await wait(1)
	check(folded.is_standing(), "a CPU opens up a folded table it finds")

	print("\n%d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
