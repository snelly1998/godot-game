extends SceneTree
# Record it with:  godot --write-movie /full/path/depth.avi --fixed-fps 60 -s tests/depth_showcase.gd
# Moving around the whole ring: walking in depth, rolling out the back,
# a ring-out off the front, the corner turnbuckles, then a CPU match.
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

func reset(a: Vector2, a_depth: float, b: Vector2, b_depth: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.depth_velocity = 0.0; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.ladder = null
		w.percent = 0.0; w.percent_changed.emit(0.0)
	p1.global_position = a; p2.global_position = b
	p1.depth = a_depth; p2.depth = b_depth
	main.message.hide()
	await wait(20)

func _initialize() -> void:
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
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	p2.stocks = 99
	var ring: StageBlock = p1.ring

	caption.text = "Up and down walk around the ring"
	await reset(Vector2(500, 470), 0.0, Vector2(780, 470), 0.0)
	await hold("p1_up", 40)
	Input.action_press("p1_right"); await hold("p1_down", 50); Input.action_release("p1_right")
	await hold("p1_left", 30)
	await hold("p1_up", 25)
	await wait(20)

	caption.text = "Hits only land when you're lined up"
	await reset(Vector2(560, 470), -120.0, Vector2(660, 470), 60.0)
	await tap("p1_attack"); await wait(30)
	await hold("p1_down", 30)
	await tap("p1_heavy"); await wait(60)

	caption.text = "Walk into the ropes to roll out under them"
	await reset(Vector2(600, 470), -150.0, Vector2(800, 470), 0.0)
	await hold("p1_up", 110)
	await wait(30)
	caption.text = "...and jump back in"
	Input.action_press("p1_down"); await tap("p1_jump"); await wait(12); await tap("p1_jump"); await wait(45)
	Input.action_release("p1_down"); await wait(30)

	caption.text = "Hold down as a big hit lands: over the front ropes!"
	await reset(Vector2(560, 470), 180.0, Vector2(640, 470), 190.0)
	p2.percent = 110.0; p2.percent_changed.emit(110.0)
	await tap("p1_heavy"); await hold("p1_down", 20)
	await wait(90)
	while p2.state != Wrestler.State.NORMAL: await wait(1)

	caption.text = "Jump in any corner to climb the turnbuckle"
	await reset(Vector2(ring.rope_left() + 60.0, 470), ring.rope_front() - 60.0, Vector2(700, 470), 120.0)
	Input.action_press("p1_left"); await hold("p1_down", 20); Input.action_release("p1_left")
	await tap("p1_jump"); await wait(40)
	caption.text = "...and dive off the top"
	Input.action_press("p1_right"); await tap("p1_jump"); await wait(18); Input.action_release("p1_right")
	await tap("p1_attack"); await wait(90)

	caption.text = "CPU vs CPU"
	await reset(Vector2(460, 470), 0.0, Vector2(820, 470), 0.0)
	p1.brain = CpuBrain.new("hard"); p2.brain = CpuBrain.new("hard")
	await wait(60 * 22)
	quit()
