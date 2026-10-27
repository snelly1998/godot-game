extends SceneTree
# Record it with:  godot --write-movie /full/path/items.avi --fixed-fps 60 -s tests/items_showcase.gd
# Chairs, tables and ladders, with the input on screen.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset(a: float, b: float) -> void:
	Engine.time_scale = 1.0
	for it in get_nodes_in_group("items"): it.queue_free()
	for w in [p1, p2]:
		w.lose_item(); w.ladder = null
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false
		w.percent = 0.0; w.percent_changed.emit(0.0)
	p1.global_position = Vector2(a, 470); p2.global_position = Vector2(b, 470)
	p1.facing = 1; p2.facing = -1
	await wait(20)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # Items are placed by hand below.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	p2.brain = CpuBrain.new("bag")
	main.get_node("HUD/Controls").hide()
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 34)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 10)
	caption.position = Vector2(0, 200); caption.size = Vector2(1280, 60)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	# Steel chair
	await reset(520, 585)
	caption.text = "Items drop in from above"
	main.spawn_item(Item.Kind.CHAIR, Vector2(555, -60))
	await wait(70)
	caption.text = "Grab next to a chair: pick it up"
	await tap("p1_grab"); await wait(30)
	caption.text = "Strike: CHAIR SHOT! (slow motion)"
	Engine.time_scale = 0.3
	await tap("p1_attack"); await wait(70)
	Engine.time_scale = 1.0
	await wait(30)
	await reset(380, 820)
	main.spawn_item(Item.Kind.CHAIR, Vector2(400, 400))
	await wait(25)
	await tap("p1_grab"); await wait(20)
	caption.text = "Heavy: throw the chair"
	await tap("p1_heavy"); await wait(80)
	# Table
	await reset(560, 610)
	caption.text = "Tables..."
	main.spawn_item(Item.Kind.TABLE, Vector2(660, -60))
	await wait(70)
	caption.text = "Grab, Jump, land: powerbomb through the table!"
	await tap("p1_grab"); await wait(12)
	Engine.time_scale = 0.6
	await tap("p1_jump")
	await wait(130)
	Engine.time_scale = 1.0
	await wait(40)
	# Ladder: climb either side, dive off the top
	await reset(540, 900)
	caption.text = "Ladders: press Up next to either side to climb"
	var ladder: Item = main.spawn_item(Item.Kind.LADDER, Vector2(625, -150))
	await wait(70)
	await tap("p1_up")
	Input.action_press("p1_up"); await wait(40); Input.action_release("p1_up")
	Input.action_press("p1_down"); await wait(45); Input.action_release("p1_down")
	await wait(15)
	p1.global_position.x = 700
	p2.global_position.x = 470; p2.facing = 1
	await wait(10)
	await tap("p1_up")
	Input.action_press("p1_up"); await wait(80); Input.action_release("p1_up")
	await wait(15)
	caption.text = "Jump off and elbow drop: HIGH FLYER!"
	Engine.time_scale = 0.6
	Input.action_press("p1_left")
	await tap("p1_jump"); await wait(14)
	Input.action_release("p1_left")
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(90)
	Engine.time_scale = 1.0
	await wait(50)
	# Knock the ladder over with someone on it
	await reset(440, 700)
	for it in get_nodes_in_group("items"): it.queue_free()
	caption.text = "Dropkick the ladder: it topples and they go flying"
	main.spawn_item(Item.Kind.LADDER, Vector2(640, -150))
	await wait(70)
	p2.brain = null  # Drive P2 by hand to climb it.
	p2.facing = -1
	await tap("p2_up")
	Input.action_press("p2_up"); await wait(70); Input.action_release("p2_up")
	p1.global_position.x = 530
	await wait(10)
	Engine.time_scale = 0.6
	await tap("p1_jump"); await wait(8)
	await tap("p1_heavy")
	await wait(120)
	Engine.time_scale = 1.0
	await wait(40)
	caption.text = ""
	await wait(10)
	quit()
