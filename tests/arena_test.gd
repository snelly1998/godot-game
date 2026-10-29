extends SceneTree
# Checks the arena around the ring (barricades, KOs, announce tables), the
# Steel Cage and the Backstage Brawl. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/arena_test.gd
# (--fixed-fps runs the CPU matches as fast as the computer can.)

var fails := 0
var settings
var main
var p1: Wrestler
var p2: Wrestler

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)

func start_match(type: String, slots: Array) -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	for i in 4:
		settings.slots[i] = slots[i]
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1")
	p2 = main.get_node("Gameplay/Player2")
	while not main._started:
		await wait(1)

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0
		w.state = Wrestler.State.NORMAL; w.ladder = null; w.cage_wall = Vector2.ZERO; w.lose_item()
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1; p2.facing = -1
	await wait(20)

## Jump up over `w` and leg drop them (Down + Heavy in the air).
func leg_drop_onto(w: Wrestler) -> void:
	p1.state = Wrestler.State.NORMAL
	p1.global_position = w.global_position + Vector2(-10.0, -150.0)
	p1.depth = w.depth
	p1.velocity = Vector2.ZERO
	await wait(2)
	Input.action_press("p1_down"); await tap("p1_heavy"); Input.action_release("p1_down")
	await wait(60)

## Let the CPUs play until somebody wins (or time runs out). Returns seconds taken.
func play_out(max_seconds: float) -> float:
	var frames := 0
	while not main._game_over and frames < int(max_seconds * 60):
		await wait(1)
		frames += 1
	return frames / 60.0

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	_run()

func _run() -> void:
	settings.stocks = 3
	await _ringside()
	await _cage()
	await _backstage()
	print("DONE, %d failures" % fails)
	quit(1 if fails > 0 else 0)


func _ringside() -> void:
	await start_match("standard", ["Human", "Human", "Off", "Off"])
	p2.stocks = 99
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y

	# The barricades: walk into any of them and you stop.
	await place(Vector2(400, floor_y), -400.0, Vector2(900, 470), 0.0)
	await hold("p1_up", 60)
	check(absf(p1.depth - (Wrestler.BARRICADE_DEPTH + Wrestler.BODY_DEPTH / 2.0)) < 2.0,
			"the back barricade stops you (depth %.0f)" % p1.depth)
	await place(Vector2(400, floor_y), 380.0, Vector2(900, 470), 0.0)
	await hold("p1_down", 60)
	check(absf(p1.depth - (-Wrestler.BARRICADE_DEPTH - Wrestler.BODY_DEPTH / 2.0)) < 2.0 and p1.stocks == settings.stocks,
			"the front barricade stops you too: no falling off the front (depth %.0f)" % p1.depth)
	await place(Vector2(1100, floor_y), -400.0, Vector2(500, 470), 0.0)
	await hold("p1_right", 60)
	check(absf(p1.global_position.x - (640.0 + Wrestler.BARRICADE_X - Wrestler.BODY_SIZE.x / 2.0)) < 2.0,
			"the side barricade stops you (x %.0f)" % p1.global_position.x)

	# A big hit into the barricade hurts, but only pins and submissions take stocks.
	await place(Vector2(640, 470), 0.0, Vector2(690, 470), 0.0)
	p2.percent = 180.0
	var stocks := p2.stocks
	var crashes := []
	p2.wall_crash.connect(func(hard: bool): crashes.append(hard))
	p1._start_move("lariat")
	await wait(120)
	check(p2.stocks == stocks and crashes == [true] and p2.walls.has_point(Vector2(p2.global_position.x, p2.depth)),
			"a lariat at 180%% slams them into the barricade, no stock lost (%s)" % [crashes])
	await wait(90)
	await place(Vector2(900, 470), 0.0, Vector2(950, 470), 0.0)
	crashes.clear()
	p2.percent = 50.0
	stocks = p2.stocks
	p1._start_move("lariat")
	await wait(120)
	check(p2.stocks == stocks, "a lariat at 50% doesn't knock them out")

	# Standing on an announce table, and suplexing someone through it.
	var table: StageBlock = main.props[0]
	await place(Vector2(table.global_position.x - 40.0, floor_y - 120.0), table.depth_center,
			Vector2(table.global_position.x + 10.0, floor_y - 120.0), table.depth_center)
	check(absf(p1.global_position.y - table.global_position.y) < 2.0 and p1.is_on_floor(),
			"you can stand on the announce table (y %.0f)" % p1.global_position.y)
	await tap("p1_grab"); await wait(8)
	await tap("p1_attack"); await wait(90)
	check(table.broken and absf(p2.global_position.y - floor_y) < 3.0 and p2.percent > 14.0,
			"a suplex on the announce table goes through it (broken %s, y %.0f, %.0f%%)" % [table.broken, p2.global_position.y, p2.percent])
	check(not p1.is_on_floor() or absf(p1.global_position.y - floor_y) < 3.0, "...and nobody stands on the wreckage")
	check(main.props.filter(func(b): return b.kind == "announce_table").size() == 1, "just the one announce table (the commentators')")
	# Walking into the end of the (fresh) table from the floor stops you.
	await start_match("standard", ["Human", "Human", "Off", "Off"])
	var side: StageBlock = main.props[0]
	var end_x := side.global_position.x + side.width / 2.0
	await place(Vector2(end_x + 110.0, floor_y), side.depth_center, Vector2(1100, 470), 0.0)
	await hold("p1_left", 40)
	check(p1.global_position.x > end_x, "the announce table is solid from the floor (x %.0f)" % p1.global_position.x)
	# DDT them on the floor right beside it: onto the table and through it.
	await place(Vector2(end_x + 110.0, floor_y), side.depth_center,
			Vector2(end_x + 55.0, floor_y), side.depth_center)
	p2.percent = 30.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy"); await wait(90)
	check(side.broken and absf(p2.global_position.y - floor_y) < 3.0 and p2.percent >= 30.0 + Wrestler.PROP_DAMAGE,
			"slam them beside the announce table: through it (broken %s, %.0f%%)" % [side.broken, p2.percent])
	await wait(120)
	# Irish whip them into the front table from the floor: laid out on top of it...
	await start_match("standard", ["Human", "Human", "Off", "Off"])
	var front: StageBlock = main.props[0]
	var right_edge := front.global_position.x + front.width / 2.0
	await place(Vector2(right_edge + 150.0, floor_y), front.depth_center, Vector2(right_edge + 100.0, floor_y), front.depth_center)
	p2.percent = 0.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_grab"); await wait(60)
	check(not front.broken and p2.state == Wrestler.State.KNOCKDOWN and absf(p2.global_position.y - front.global_position.y) < 3.0,
			"Irish whip into the announce table: laid out on top of it (broken %s, y %.0f)" % [front.broken, p2.global_position.y])
	# ...then leg drop them through it.
	await leg_drop_onto(p2)
	check(front.broken and absf(p2.global_position.y - floor_y) < 3.0 and p2.percent >= Wrestler.WHIP_WALL_DAMAGE + Wrestler.PROP_DAMAGE,
			"...and a leg drop puts them through it (broken %s, y %.0f, %.0f%%)" % [front.broken, p2.global_position.y, p2.percent])
	await wait(150)
	# Same with a table (the item) standing on the floor.
	var item_table: Item = main.spawn_item(Item.Kind.TABLE, Vector2(300.0, floor_y - 5.0), 420.0)
	await wait(60)
	await place(Vector2(item_table.global_position.x + 170.0, floor_y), item_table.depth, Vector2(item_table.global_position.x + 120.0, floor_y), item_table.depth)
	await tap("p1_grab"); await wait(8)
	await tap("p1_grab"); await wait(60)
	check(item_table.is_standing() and p2.state == Wrestler.State.KNOCKDOWN and absf(p2.global_position.y - item_table.top_y()) < 3.0,
			"Irish whip into a table: laid out on it (mode %d, y %.0f)" % [item_table.mode, p2.global_position.y])
	await leg_drop_onto(p2)
	var smashed := not is_instance_valid(item_table) or item_table.mode == Item.Mode.BROKEN
	check(smashed and absf(p2.global_position.y - floor_y) < 3.0,
			"...and a leg drop puts them through the table (smashed %s, y %.0f)" % [smashed, p2.global_position.y])
	await wait(120)


func _cage() -> void:
	await start_match("cage", ["Human", "Human", "Off", "Off"])
	var ring: StageBlock = p1.ring
	check(main.match_type == "cage" and p1.cage and not p1.pins_allowed, "Steel Cage: no pins, the cage is up")

	# Walking into the wall doesn't roll you out; a big hit doesn't send you over.
	await place(Vector2(900, 470), 0.0, Vector2(500, 470), 0.0)
	await hold("p1_right", 80)
	check(ring.inside_ropes(p1.global_position.x, p1.depth) and absf(p1.global_position.y - 470.0) < 2.0,
			"walking into the cage doesn't roll you out under the ropes")
	await place(Vector2(760, 470), 0.0, Vector2(810, 470), 0.0)
	p2.percent = 200.0
	p1._start_move("lariat")
	await wait(120)
	check(ring.covers(p2.global_position.x, p2.depth) and p2.percent > 215.0,
			"a huge lariat smashes them into the steel instead of over the ropes (%.0f%%)" % p2.percent)

	# Climb: jump at the wall, hold up, swing over, drop: escape.
	await place(Vector2(975, 470), -100.0, Vector2(500, 470), 0.0)
	Input.action_press("p1_right"); await tap("p1_jump"); Input.action_release("p1_right")
	await wait(2)
	check(p1.state == Wrestler.State.CLIMBING and p1.cage_wall == Vector2(1, 0), "jump at the right-hand wall: climbing it")
	await hold("p1_up", 60)
	check(p1.global_position.y < 470.0 - 80.0, "hold up to climb (y %.0f)" % p1.global_position.y)
	# A hit knocks you off.
	p2.global_position = Vector2(900, p1.global_position.y + 30.0); p2.depth = p1.depth; p2.facing = 1
	p2.velocity = Vector2(0, -400)
	p2._start_move("dropkick")
	await wait(25)
	check(p1.state != Wrestler.State.CLIMBING and p1.cage_wall == Vector2.ZERO, "a dropkick knocks a climber off the cage (state %d)" % p1.state)
	await wait(90)

	# Dragged down from below.
	await place(Vector2(975, 470), -100.0, Vector2(800, 470), -100.0)
	Input.action_press("p1_right"); await tap("p1_jump"); Input.action_release("p1_right")
	await hold("p1_up", 40)
	p2.global_position.x = p1.global_position.x - 20.0
	await wait(2)
	await tap("p2_grab")
	await wait(3)
	check(p1.state == Wrestler.State.KNOCKDOWN and p1.cage_wall == Vector2.ZERO, "grab a climber from below: drag them down (state %d)" % p1.state)
	await wait(150)

	# All the way out.
	await place(Vector2(975, 470), -100.0, Vector2(400, 470), 0.0)
	Input.action_press("p1_right"); await tap("p1_jump"); Input.action_release("p1_right")
	await hold("p1_up", int((Wrestler.CAGE_HEIGHT / Wrestler.CAGE_CLIMB_SPEED + Wrestler.CAGE_OVER_TIME) * 60.0) + 20)
	await wait(90)
	check(main._game_over and p1.global_position.x > ring.global_position.x + ring.width / 2.0 and p1.global_position.y > 600.0,
			"climb over the top and drop to the floor: you escape and win (x %.0f, y %.0f)" % [p1.global_position.x, p1.global_position.y])

	# The door.
	await start_match("cage", ["Human", "Human", "Off", "Off"])
	await place(Vector2(980, 470), 0.0, Vector2(400, 470), 0.0)
	Input.action_press("p1_right"); Input.action_press("p1_grab")
	await wait(int(Wrestler.DOOR_TIME * 60.0) - 30)
	check(not main._game_over and p1.door_time > 1.0, "holding grab at the door starts crawling out")
	await wait(130)
	Input.action_release("p1_right"); Input.action_release("p1_grab")
	check(main._game_over and p1.global_position.y > 600.0, "...and out the door wins")

	# The CPUs can finish one.
	await start_match("cage", ["CPU Hard", "CPU Normal", "Off", "Off"])
	var secs := await play_out(240.0)
	check(main._game_over, "CPU vs CPU Steel Cage: someone escapes (%.0fs)" % secs)


func _backstage() -> void:
	await start_match("backstage", ["Human", "Human", "Off", "Off"])
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	check(absf(p1.global_position.y - floor_y) < 2.0 and not p1.ring.covers(p1.global_position.x, p1.depth),
			"Backstage: no ring, everyone starts on the floor")
	var kinds := []
	for it in get_nodes_in_group("items"):
		kinds.append((it as Item).kind)
	check(Item.Kind.PIPE in kinds and Item.Kind.KENDO in kinds and Item.Kind.EXTINGUISHER in kinds and Item.Kind.TRASH_CAN in kinds,
			"weapons lying around: pipe, kendo stick, extinguisher, trash can")
	p2.stocks = 99

	# Pick up the lead pipe and hit them with it.
	var pipe: Item = null
	for it in get_nodes_in_group("items"):
		if (it as Item).kind == Item.Kind.PIPE: pipe = it
	await place(Vector2(pipe.global_position.x - 10.0, floor_y), pipe.depth, Vector2(pipe.global_position.x + 60.0, floor_y), pipe.depth)
	await tap("p1_grab"); await wait(5)
	check(p1.item == pipe, "grab next to the lead pipe picks it up")
	await tap("p1_attack"); await wait(40)
	check(absf(p2.percent - 16.0 * Wrestler.DAMAGE_SCALE) < 0.5, "a pipe shot does 16 x %.2f%% (%.1f%%)" % [Wrestler.DAMAGE_SCALE, p2.percent])

	# The extinguisher: heavy sprays, and leaves them dazed.
	var ext: Item = null
	for it in get_nodes_in_group("items"):
		if (it as Item).kind == Item.Kind.EXTINGUISHER: ext = it
	await tap("p1_grab"); await wait(5)  # (Drop the pipe.)
	await place(Vector2(ext.global_position.x - 10.0, floor_y), ext.depth, Vector2(ext.global_position.x - 120.0, floor_y), ext.depth)
	await tap("p1_grab"); await wait(5)
	p1.facing = -1
	await tap("p1_heavy"); await wait(3)
	check(p1.item == ext and p2.state == Wrestler.State.DIZZY, "spray the extinguisher in their face: dazed (state %d)" % p2.state)
	await wait(120)

	# Up on the road cases, and suplexed through a crate.
	var cases: StageBlock = main.props[0]
	await place(Vector2(cases.global_position.x, floor_y - 200.0), cases.depth_center, Vector2(800, floor_y), 0.0)
	check(absf(p1.global_position.y - cases.global_position.y) < 2.0, "you can stand on top of the road cases")
	var crate: StageBlock = main.props[2]
	await place(Vector2(crate.global_position.x - 30.0, floor_y - 150.0), crate.depth_center,
			Vector2(crate.global_position.x + 15.0, floor_y - 150.0), crate.depth_center)
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy"); await wait(90)  # DDT, right where we stand.
	check(crate.broken and absf(p2.global_position.y - floor_y) < 3.0, "DDT on top of a crate: through it (broken %s, x %.0f, y %.0f)" % [crate.broken, p2.global_position.x, p2.global_position.y])

	# Irish whip them into the wall: it hurts, and they go down.
	await place(Vector2(1000, floor_y), 0.0, Vector2(1045, floor_y), 0.0)
	await tap("p1_grab"); await wait(8)
	await tap("p1_grab"); await wait(60)  # (Grab while holding: Irish whip, toward the right-hand wall.)
	check(p2.percent >= Wrestler.WHIP_WALL_DAMAGE and p2.state == Wrestler.State.KNOCKDOWN,
			"Irish whip into the wall: it hurts and knocks them down (%.0f%%, state %d)" % [p2.percent, p2.state])
	await wait(120)

	await start_match("backstage", ["CPU Normal", "CPU Normal", "Off", "Off"])
	check(main.match_type == "backstage" and p1.pins_allowed, "Backstage Brawl: pins count")
	var secs := await play_out(420.0)
	check(main._game_over, "CPU vs CPU Backstage Brawl finishes (%.0fs)" % secs)
