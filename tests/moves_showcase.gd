extends SceneTree
# Record it with:  godot --write-movie moves.avi --fixed-fps 60 -s tests/moves_showcase.gd
# Shows every directional move, then the air throws, with the input on screen.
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
	await wait(30)

func strike(text: String, dir: String, button: String, gap := 70.0) -> void:
	await reset(gap)
	caption.text = text
	if dir != "": Input.action_press(dir)
	await tap(button)
	if dir != "": Input.action_release(dir)
	await wait(70)

func air_throw(text: String, dir: String) -> void:
	await reset(50.0)
	caption.text = text
	await tap("p1_grab"); await wait(12)
	Engine.time_scale = 0.6
	await tap("p1_jump"); await wait(8)
	if dir != "": await tap(dir)
	await wait(100)
	Engine.time_scale = 1.0
	await wait(30)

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

func _run() -> void:
	while not p1.can_act: await wait(1)
	await strike("Strike: Jab", "", "p1_attack")
	await strike("Side + Strike: Big Boot", "p1_right", "p1_attack")
	await strike("Up + Strike: Headbutt", "p1_up", "p1_attack")
	await strike("Down + Strike: Leg Sweep", "p1_down", "p1_attack")
	await strike("Heavy: Lariat", "", "p1_heavy", 110.0)
	await strike("Side + Heavy: Spear", "p1_right", "p1_heavy", 160.0)
	await strike("Up + Heavy: Uppercut", "p1_up", "p1_heavy")
	await air_throw("Grab, Jump, then land: Falling Powerbomb", "")
	await air_throw("Grab, Jump, Up: Sky Toss", "p1_up")
	await air_throw("Grab, Jump, Forward: Air Toss", "p1_right")
	await air_throw("Grab, Jump, Back: Air Suplex", "p1_left")
	caption.text = ""
	await wait(20)
	quit()
