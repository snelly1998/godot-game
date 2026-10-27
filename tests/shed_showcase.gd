extends SceneTree
# Record it with:  godot --write-movie /full/path/shed.avi --fixed-fps 30 -s tests/shed_showcase.gd
# Satan's Shed: the story, the door, the climb, off the roof and through it.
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

func place(a: Vector2, a_depth: float, b: Vector2, b_depth: float, a_inside := true, b_inside := true) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.ladder = null
		w.shed_wall = Vector2.ZERO; w.lose_item()
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	p1._shed_inside = a_inside; p2._shed_inside = b_inside
	p1._air_peak_y = a.y; p2._air_peak_y = b.y
	p1.facing = 1; p2.facing = -1
	main.message.hide()
	await wait(20)

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.match_type = "shed"
	settings.slots.assign(["Human", "Human", "Off", "Off"])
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
	await wait(60 * 11)  # The story.
	Input.action_press("p1_jump"); await wait(3); Input.action_release("p1_jump")
	while not main._started: await wait(1)
	p2.stocks = 99
	var shed: Rect2 = main.shed
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	var top: float = main.SHED_TOP

	caption.text = "Satan's Shed: walls all round, and a roof"
	await place(Vector2(900, 470), 0.0, Vector2(950, 470), 0.0)
	p2.percent = 110.0
	await tap("p1_heavy"); await wait(70)
	caption.text = "Out the door..."
	await place(Vector2(main.SHED_DOOR_X - 10.0, floor_y), shed.end.y - 30.0, Vector2(700, 470), 0.0)
	p2.can_act = false
	Input.action_press("p1_down"); Input.action_press("p1_grab")
	await wait(75)
	Input.action_release("p1_grab")
	await wait(15)
	Input.action_release("p1_down")
	caption.text = "...up the outside..."
	Input.action_press("p1_up"); await tap("p1_jump")
	await wait(int((floor_y - top) / Wrestler.SHED_CLIMB_SPEED * 60.0 + Wrestler.SHED_OVER_TIME * 60.0) + 20)
	Input.action_release("p1_up")
	caption.text = "...and onto the roof"
	await wait(50)
	p2.can_act = true

	caption.text = "Throw them off it"
	await place(Vector2(1135, top), 300.0, Vector2(1180, top), 300.0)
	p2.percent = 60.0
	await tap("p1_heavy"); await wait(150)

	caption.text = "Beat them up enough, and slam them through it"
	await place(Vector2(560, top), 0.0, Vector2(610, top), 0.0)
	p2.percent = 95.0
	await wait(10)
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy"); await wait(150)

	caption.text = "CPU vs CPU, up top"
	await place(Vector2(700, top), -100.0, Vector2(860, top), -100.0)
	p2.percent = 50.0; p1.percent = 50.0
	p1.brain = CpuBrain.new("hard"); p2.brain = CpuBrain.new("hard")
	p1.brain.match_type = "shed"; p2.brain.match_type = "shed"
	await wait(60 * 14)
	quit()
