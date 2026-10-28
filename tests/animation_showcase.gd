extends SceneTree
# Record it with:  godot --write-movie /abs/path/anims.avi --fixed-fps 60 -s tests/animation_showcase.gd
# Close up and in slow motion: strikes (windup, hit, follow-through), getting
# hit, a throw, getting back up, a missed grab and running.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset(gap := 70.0) -> void:
	Engine.time_scale = 1.0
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
	Engine.time_scale = 0.25
	if dir != "": Input.action_press(dir)
	await tap(button)
	if dir != "": Input.action_release(dir)
	await wait(80)
	Engine.time_scale = 1.0

func _initialize() -> void:
	root.get_node("GameSettings").show_hitboxes = false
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
	for cam in main.find_children("*", "RingCamera", true, false):
		cam.min_distance = 2.6; cam.max_distance = 3.4

func _run() -> void:
	await wait(2)
	close_camera()
	while not p1.can_act: await wait(1)
	await wait(40)  # Let "GO!" clear.
	await strike("Jab", "", "p1_attack")
	await strike("Big Boot", "p1_right", "p1_attack")
	await strike("Headbutt", "p1_up", "p1_attack")
	await strike("Leg Sweep", "p1_down", "p1_attack")
	await strike("Lariat", "", "p1_heavy", 110.0)
	await strike("Uppercut", "p1_up", "p1_heavy")
	await strike("Missed grab", "", "p1_grab", 160.0)
	# A suplex, then the slow climb back up.
	await reset(50.0)
	caption.text = "German suplex, then getting up"
	await tap("p1_grab"); await wait(20)
	Engine.time_scale = 0.5
	await tap("p1_attack")
	for i in 400:
		if p2.state == Wrestler.State.GETUP: break
		if p2.state == Wrestler.State.KNOCKDOWN and p2._down_left < 0.4: Engine.time_scale = 0.3
		await wait(1)
	Engine.time_scale = 0.3
	for i in 200:
		if p2.state != Wrestler.State.GETUP: break
		await wait(1)
	await wait(20)
	# Running off the ropes.
	await reset(400.0)
	caption.text = "Running"
	p2.global_position = Vector2(1000, 470)
	Engine.time_scale = 0.5
	await tap("p1_right"); await tap("p1_right")
	await wait(85)
	Engine.time_scale = 1.0
	caption.text = ""
	await wait(10)
	quit()
