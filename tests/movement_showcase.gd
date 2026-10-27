extends SceneTree
# Record it with:  godot --write-movie /abs/path/movement.avi --fixed-fps 60 -s tests/movement_showcase.gd
# Walking, stopping, turning, jumping and double-jump flips, then the attack
# windups in slow motion, with the input on screen.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func hold(action: String, n: int) -> void:
	Input.action_press(action); await wait(n); Input.action_release(action)

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset(gap := 70.0) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false
		w.percent = 0.0; w.percent_changed.emit(0.0)
	p1.global_position = Vector2(560, 470); p2.global_position = Vector2(560 + gap, 470)
	p1.facing = 1; p2.facing = -1
	await wait(25)

func strike(text: String, dir: String, button: String, gap := 70.0) -> void:
	await reset(gap)
	caption.text = text
	Engine.time_scale = 0.4
	if dir != "": Input.action_press(dir)
	await tap(button)
	if dir != "": Input.action_release(dir)
	await wait(75)
	Engine.time_scale = 1.0

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	p2.brain = CpuBrain.new("bag")  # Stands still and takes it.
	main.get_node("HUD/Controls").hide()
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 34)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 10)
	caption.position = Vector2(0, 120); caption.size = Vector2(1280, 60)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	_run()

func close_camera() -> void:
	# Follow P1 up close so the animation is easy to see.
	for cam in main.find_children("*", "RingCamera", true, false):
		cam.wrestlers = [p1]; cam.min_distance = 3.6; cam.max_distance = 4.5

func _run() -> void:
	await wait(2)
	close_camera()
	while not p1.can_act: await wait(1)
	p2.global_position = Vector2(980, 470)
	caption.text = "Walk, stop, turn around"
	await hold("p1_right", 70); await wait(30)
	await hold("p1_left", 60); await wait(25)
	await hold("p1_right", 20); await wait(30)
	caption.text = "Jump, double jump (flip), land"
	await tap("p1_jump"); await wait(22); await tap("p1_jump"); await wait(70)
	caption.text = "Jump forward"
	Input.action_press("p1_right"); await tap("p1_jump"); await wait(18); await tap("p1_jump")
	await wait(50); Input.action_release("p1_right"); await wait(40)
	caption.text = "Windups (slow motion)"
	await wait(30)
	await strike("Strike: Jab", "", "p1_attack")
	await strike("Side + Strike: Big Boot", "p1_right", "p1_attack")
	await strike("Heavy: Lariat", "", "p1_heavy", 120.0)
	await strike("Side + Heavy: Spear", "p1_right", "p1_heavy", 170.0)
	await strike("Up + Heavy: Uppercut", "p1_up", "p1_heavy")
	await strike("Down + Heavy: Stomp", "p1_down", "p1_heavy")
	caption.text = ""
	await wait(20)
	quit()
