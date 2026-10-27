extends SceneTree
# Record it with:  godot --write-movie /full/path/arena.avi --fixed-fps 30 -s tests/arena_showcase.gd
# The arena (barricades, a wall crash, an announce table), the Steel Cage and
# the Backstage Brawl.
var settings
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func hold(action: String, n: int) -> void:
	Input.action_press(action); await wait(n); Input.action_release(action)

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
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	main.get_node("HUD/Controls").hide()
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 10)
	caption.position = Vector2(0, 190); caption.size = Vector2(1280, 60)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	while not main._started: await wait(1)
	p2.stocks = 99

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.ladder = null
		w.cage_wall = Vector2.ZERO; w.lose_item()
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1.facing = 1; p2.facing = -1
	main.message.hide()
	await wait(20)

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _run() -> void:
	# --- Around the ring ---
	await start_match("standard", ["Human", "Human", "Off", "Off"])
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	caption.text = "Barricades all the way round: nobody falls out"
	await place(Vector2(330, floor_y), -380.0, Vector2(900, 470), 0.0)
	Input.action_press("p1_left"); await hold("p1_up", 40); Input.action_release("p1_left")
	await hold("p1_down", 60)
	await hold("p1_right", 30)
	caption.text = "Launch them into the barricade: it hurts, but only pins win"
	await place(Vector2(700, 470), 0.0, Vector2(750, 470), 0.0)
	p2.percent = 130.0; p2.percent_changed.emit(130.0)
	await tap("p1_heavy")
	await wait(110)

	caption.text = "Announce tables at ringside: stand on them..."
	var table: StageBlock = main.props[0]
	await place(Vector2(table.global_position.x - 60.0, floor_y), table.depth_center - 70.0,
			Vector2(table.global_position.x - 15.0, floor_y - 120.0), table.depth_center)
	await tap("p1_jump"); await wait(6)
	await hold("p1_down", 22); await wait(30)
	caption.text = "...and suplex someone through one!"
	p1.depth = table.depth_center; p1.facing = 1
	p2.global_position.x = p1.global_position.x + 45.0; p2.depth = p1.depth
	await wait(10)
	await tap("p1_grab"); await wait(8)
	await tap("p1_attack"); await wait(100)

	# --- Steel Cage ---
	await start_match("cage", ["Human", "Human", "Off", "Off"])
	var ring: StageBlock = p1.ring
	caption.text = "Steel Cage: the only way to win is to escape"
	await place(Vector2(760, 470), 0.0, Vector2(810, 470), 0.0)
	p2.percent = 150.0; p2.percent_changed.emit(150.0)
	await tap("p1_heavy"); await wait(60)
	caption.text = "Jump at a wall to climb it..."
	await place(Vector2(ring.rope_right() - 40.0, 470), -60.0, Vector2(760, 470), -60.0)
	Input.action_press("p1_right"); await tap("p1_jump"); Input.action_release("p1_right")
	await hold("p1_up", 30)
	caption.text = "...but grab their leg and drag them down!"
	Input.action_press("p2_right"); await wait(18); Input.action_release("p2_right")
	await tap("p2_grab"); await wait(70)
	caption.text = "Get to the top and swing a leg over..."
	await place(Vector2(600, 470), ring.rope_front() - 60.0, Vector2(420, 470), -120.0)
	p2.can_act = false
	Input.action_press("p1_down"); await wait(8); await tap("p1_jump")
	await wait(int((Wrestler.CAGE_HEIGHT / Wrestler.CAGE_CLIMB_SPEED + Wrestler.CAGE_OVER_TIME) * 60.0) + 10)
	Input.action_release("p1_down")
	caption.text = "...and drop to the floor: ESCAPED!"
	await wait(110)

	# --- Backstage Brawl ---
	await start_match("backstage", ["Human", "Human", "Off", "Off"])
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	var items := {}
	for it in get_nodes_in_group("items"):
		items[(it as Item).kind] = it
	caption.text = "Backstage Brawl: weapons everywhere"
	var pipe: Item = items[Item.Kind.PIPE]
	await place(Vector2(pipe.global_position.x - 90.0, floor_y), pipe.depth, Vector2(pipe.global_position.x + 70.0, floor_y), pipe.depth)
	await hold("p1_right", 18)
	await tap("p1_grab"); await wait(12)
	caption.text = "The lead pipe hits hardest"
	await tap("p1_attack"); await wait(60)
	var ext: Item = items[Item.Kind.EXTINGUISHER]
	caption.text = "Fire extinguisher: spray them blind..."
	await place(Vector2(ext.global_position.x - 5.0, floor_y), ext.depth, Vector2(ext.global_position.x - 110.0, floor_y), ext.depth)
	await tap("p1_grab"); await wait(10)
	p1.facing = -1
	await tap("p1_heavy"); await wait(25)
	caption.text = "...then hit them with it"
	await tap("p1_attack"); await wait(70)
	caption.text = "Slam them through the crates"
	var crate: StageBlock = main.props[4]
	await place(Vector2(crate.global_position.x - 30.0, floor_y - 150.0), crate.depth_center,
			Vector2(crate.global_position.x + 15.0, floor_y - 150.0), crate.depth_center)
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy"); await wait(90)
	caption.text = "Dive off the road cases"
	var cases: StageBlock = main.props[0]
	await place(Vector2(cases.global_position.x, floor_y - 200.0), cases.depth_center,
			Vector2(cases.global_position.x + 120.0, floor_y), cases.depth_center)
	p2.state = Wrestler.State.DIZZY; p2._stun_left = 3.0
	await wait(10)
	Input.action_press("p1_right"); await tap("p1_jump"); await wait(14); Input.action_release("p1_right")
	await tap("p1_heavy"); await wait(90)
	caption.text = "CPU vs CPU, backstage"
	await place(Vector2(500, floor_y), 0.0, Vector2(780, floor_y), 0.0)
	p1.brain = CpuBrain.new("hard"); p2.brain = CpuBrain.new("hard")
	p1.brain.match_type = "backstage"; p2.brain.match_type = "backstage"
	await wait(60 * 12)
	quit()
