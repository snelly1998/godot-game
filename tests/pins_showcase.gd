extends SceneTree
# Record it with:  godot --write-movie /full/path/pins.avi --fixed-fps 60 -s tests/pins_showcase.gd
# Pins, kick-outs, submissions, reversals, springboards and turnbuckle dives.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset(a: float, b: float) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.ladder = null
		w.percent = 0.0; w.percent_changed.emit(0.0)
	p1.global_position = Vector2(a, 470); p2.global_position = Vector2(b, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	main.message.hide()
	await wait(20)

func ddt() -> void:
	await tap("p1_grab"); await wait(8)
	await tap("p1_heavy")
	while not (p2.state == Wrestler.State.KNOCKDOWN and p2._down_on_mat): await wait(1)
	p1.global_position.x = p2.global_position.x - 50
	await wait(10)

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
	# Pin + kick out
	await reset(600, 650)
	caption.text = "Down + Grab on a downed opponent: the pin"
	await ddt()
	p2.percent = 20.0
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	await wait(70)
	caption.text = "Mash to kick out!"
	for i in 6: await tap("p2_attack"); await wait(3)
	await wait(90)
	# Submission + reversal
	await reset(600, 650)
	caption.text = "Grab a downed opponent: a ground hold. Heavy: submission"
	await ddt()
	await tap("p1_grab")
	await wait(30)
	await tap("p1_heavy")
	await wait(80)
	caption.text = "Mash out of it: REVERSAL!"
	for i in 10: await tap("p2_heavy"); await wait(2)
	await wait(100)
	# Springboard
	await reset(960, 520)
	caption.text = "Jump while pushing into the ropes: springboard"
	Input.action_press("p1_right"); await wait(10)
	await tap("p1_jump")
	Input.action_release("p1_right")
	Input.action_press("p1_left"); await wait(30)
	await tap("p1_heavy")  # Dropkick
	Input.action_release("p1_left")
	await wait(80)
	# Turnbuckle dive
	await reset(p1.ring.rope_right() - 15, 800)
	caption.text = "Up in the corner: climb the turnbuckle..."
	p2.global_position.x = p1.global_position.x - 150
	await tap("p1_up")
	Input.action_press("p1_up"); await wait(50); Input.action_release("p1_up")
	await wait(30)
	caption.text = "...and dive off the top"
	Engine.time_scale = 0.6
	Input.action_press("p1_left"); await tap("p1_jump"); await wait(20); Input.action_release("p1_left")
	Input.action_press("p1_down"); await tap("p1_attack"); Input.action_release("p1_down")
	await wait(70)
	Engine.time_scale = 1.0
	# Pinfall win
	await reset(600, 650)
	caption.text = "Keep them down for three: PINFALL!"
	await ddt()
	p2.brain = CpuBrain.new("bag")
	Input.action_press("p1_down"); await tap("p1_grab"); Input.action_release("p1_down")
	await wait(240)
	quit()
