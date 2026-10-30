extends SceneTree
# Checks Satan's Shed: the walls, the door, climbing onto the roof, getting
# thrown off it and slammed through it, and a CPU match. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/shed_test.gd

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

func tap(action: String, frames := 2) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)
	await wait(1)

func hold(action: String, frames: int) -> void:
	Input.action_press(action)
	await wait(frames)
	Input.action_release(action)

func start_match(slots: Array) -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = "shed"
	for i in 4:
		settings.slots[i] = slots[i]
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1")
	p2 = main.get_node("Gameplay/Player2")
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	while not main._started:
		await wait(1)

## Put them somewhere. `inside`: which side of the shed walls they're on.
func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float, a_inside := true, b_inside := true) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0
		w.state = Wrestler.State.NORMAL; w.ladder = null; w.shed_wall = Vector2.ZERO; w.lose_item()
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1._shed_inside = a_inside; p2._shed_inside = b_inside
	p1._air_peak_y = a.y; p2._air_peak_y = b.y
	p1.facing = 1; p2.facing = -1
	await wait(20)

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
	await start_match(["Human", "Human", "Off", "Off"])
	p2.stocks = 99
	var shed: Rect2 = main.shed
	var roofs: Array = main.props.filter(func(b): return b.kind == "roof")
	check(p1.in_shed() and p1.pins_allowed and roofs.size() == 12 and main.walls.encloses(shed),
			"Satan's Shed: a roof of 12 panels, pins on, barricades outside the walls")
	var in_ring: Array = get_nodes_in_group("items").filter(func(it): return main.ring.covers(it.global_position.x, it.depth) \
			and absf(it.global_position.y - 470.0) < 15.0 and it.is_weapon())
	check(in_ring.size() >= 3, "weapons waiting in the ring (%d)" % in_ring.size())
	var before: int = get_nodes_in_group("items").size()
	main.items_enabled = true
	main._item_timer = 0.0
	main._update_item_spawns(0.0)
	main.items_enabled = false
	var dropped: Array = get_nodes_in_group("items")
	check(dropped.size() == before + 1 and main.ring.covers(dropped[-1].global_position.x, dropped[-1].depth),
			"more get thrown into the ring during the match (%d -> %d)" % [before, dropped.size()])
	dropped[-1].queue_free()

	# Inside, the shed's walls are the walls.
	await place(Vector2(1000, floor_y), -400.0, Vector2(500, 470), 0.0)
	await hold("p1_right", 60)
	check(absf(p1.global_position.x - (shed.end.x - Wrestler.BODY_SIZE.x / 2.0)) < 2.0 and p1.inside_shed(),
			"the side wall stops you inside (x %.0f)" % p1.global_position.x)

	# Out the door: just walk into it, no grab needed.
	var doors := []
	p1.through_shed_door.connect(func(): doors.append(p1.inside_shed()))
	await place(Vector2(main.SHED_DOOR_X, floor_y), shed.end.y - 30.0, Vector2(500, 470), 0.0)
	await hold("p1_down", 40)
	await wait(10)
	check(doors == [false] and p1.outside_shed() and p1.depth > shed.end.y, "walk into the door: out you go (depth %.0f)" % p1.depth)
	await hold("p1_up", 40)
	await wait(10)
	check(doors == [false, true] and p1.inside_shed(), "...and walk back in (%s)" % [doors])
	await hold("p1_down", 40)
	check(doors == [false, true, false] and p1.outside_shed(), "...and out again (%s)" % [doors])
	p1.global_position.x = main.SHED_DOOR_X - 250.0
	p1.depth = shed.end.y + Wrestler.BODY_DEPTH / 2.0 + 6.0
	p1.depth_velocity = 0.0
	await hold("p1_up", 10)
	check(p1.state == Wrestler.State.NORMAL and p1.outside_shed() and p1.depth >= shed.end.y + Wrestler.BODY_DEPTH / 2.0 - 1.0,
			"away from the door, the wall keeps you out (depth %.0f)" % p1.depth)

	# Up the outside and onto the roof.
	var climbs := [0, 0]
	p1.shed_climb_started.connect(func(): climbs[0] += 1)
	p1.reached_shed_roof.connect(func(): climbs[1] += 1)
	Input.action_press("p1_up"); await wait(int(Wrestler.CLIMB_PUSH_TIME * 60.0) + 4)
	check(p1.state == Wrestler.State.CLIMBING and p1.shed_wall == Vector2(0, -1), "keep walking into the wall: you climb it, no jump needed")
	await wait(int((floor_y - main.SHED_TOP) / Wrestler.SHED_CLIMB_SPEED * 60.0 + Wrestler.SHED_OVER_TIME * 60.0) + 40)
	Input.action_release("p1_up")
	await wait(30)
	check(climbs == [1, 1] and p1.on_shed_roof() and p1.is_on_floor() and absf(p1.global_position.y - main.SHED_TOP) < 2.0,
			"keep pushing: up and onto the roof (y %.0f)" % p1.global_position.y)

	# Thrown off the roof: a long way down, and it hurts.
	var falls := []
	p2.fell_from_shed.connect(func(thrown: bool, through: bool): falls.append([thrown, through]))
	await place(Vector2(1135, main.SHED_TOP), 0.0, Vector2(1180, main.SHED_TOP), 0.0)
	p2.percent = 60.0
	p1._start_move("lariat")
	await wait(150)
	check(falls == [[true, false]] and p2.outside_shed() and p2.global_position.y > floor_y - 2.0 and p2.percent >= 60.0 + Wrestler.SHED_FALL_DAMAGE,
			"lariat them off the roof: down to the floor outside (%s, %.0f%%)" % [falls, p2.percent])

	# Slammed through the roof once they're beaten up enough.
	falls.clear()
	await place(Vector2(600, main.SHED_TOP), 0.0, Vector2(650, main.SHED_TOP), 0.0)
	p2.percent = 30.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy")  # DDT
	await wait(100)
	check(falls.is_empty() and p2.on_shed_roof(), "at 30%% the roof holds (%s)" % [falls])
	await wait(120)
	await place(Vector2(600, main.SHED_TOP), 0.0, Vector2(650, main.SHED_TOP), 0.0)
	p2.percent = 140.0
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy")
	await wait(120)
	var holes: int = roofs.filter(func(b): return b.broken).size()
	check(holes == 1 and falls == [[true, true]] and p2.inside_shed() and p2.global_position.y > 400.0,
			"at 140%%, a DDT puts them through the roof into the ring (%s, y %.0f)" % [falls, p2.global_position.y])

	# Jumping off on purpose hurts a little.
	falls.clear()
	var p1_falls := []
	p1.fell_from_shed.connect(func(thrown: bool, through: bool): p1_falls.append([thrown, through]))
	await place(Vector2(400, main.SHED_TOP), shed.end.y - 40.0, Vector2(700, 470), 0.0)
	await hold("p1_down", 90)
	await wait(60)
	check(p1_falls == [[false, false]] and p1.outside_shed() and p1.percent >= Wrestler.SHED_DROP_DAMAGE and p1.state == Wrestler.State.NORMAL,
			"walk off the edge yourself: a smaller ouch (%s, %.0f%%)" % [p1_falls, p1.percent])

	# Pins count up there too.
	await place(Vector2(900, main.SHED_TOP), -200.0, Vector2(950, main.SHED_TOP), -200.0)
	var stocks := p2.stocks
	p2._knock_down(true, Vector2.ZERO)
	p2._down_left = 5.0
	await wait(40)
	p1.global_position.x = p2.global_position.x - 50.0
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	p2.can_act = false
	await wait(400)  # The ref gets there, then a steady 3-second count.
	p2.can_act = true
	check(p2.stocks == stocks - 1, "a pin on the roof takes a stock (%d -> %d)" % [stocks, p2.stocks])

	# CPU vs CPU to a finish. Somebody should get up on the roof.
	settings.stocks = 2
	await start_match(["CPU Hard", "CPU Normal", "Off", "Off"])
	var roof_trips := [0]
	for w in [p1, p2]:
		w.reached_shed_roof.connect(func(): roof_trips[0] += 1)
	var t := await play_out(480.0)
	check(main._game_over, "CPU vs CPU in the shed finishes (%.0fs, %d trips to the roof): %s" % [t, roof_trips[0], main.message.text.split("\n")[0]])

	print("DONE, %d failures" % fails)
	quit(1 if fails > 0 else 0)


