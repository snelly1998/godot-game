extends SceneTree
# Record it with:  godot --write-movie /full/path/springboards.avi --fixed-fps 60 -s tests/springboard_showcase.gd
# The ropes sagging and flinging you, every springboard move, the dive to the
# outside and the rebound lariat.
var main
var p1: Wrestler
var p2: Wrestler
var ring: StageBlock
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset(a: float, b: float, b_y := 470.0) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.ladder = null
		w.percent = 0.0; w.percent_changed.emit(0.0); w.carry_rotation = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0
	p1.global_position = Vector2(a, 470); p2.global_position = Vector2(b, b_y)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	main.message.hide()
	await wait(30)

## Walk P1 into the right-hand ropes and press `button` there.
func spring(button: String, slow := 0.6) -> void:
	Input.action_press("p1_right"); await wait(14)
	Engine.time_scale = slow
	await tap(button)
	await wait(10)
	Input.action_release("p1_right")
	await wait(90)
	Engine.time_scale = 1.0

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
	p2.brain = CpuBrain.new("bag")
	ring = p1.ring
	var by_ropes := ring.rope_right() - 60.0

	await reset(by_ropes, by_ropes - 300.0)
	caption.text = "Lean on the ropes: they give"
	Input.action_press("p1_right"); await wait(16)
	caption.text = "Jump into them: they stretch, then fling you"
	Engine.time_scale = 0.5
	Input.action_press("p1_jump"); await wait(14)
	Input.action_release("p1_right")
	await wait(40); Input.action_release("p1_jump")
	await wait(50)
	Engine.time_scale = 1.0
	await wait(30)

	await reset(by_ropes, by_ropes - 260.0)
	caption.text = "Strike into the ropes: springboard crossbody"
	await spring("p1_attack")

	await reset(by_ropes, by_ropes - 220.0)
	caption.text = "Heavy: springboard moonsault"
	await spring("p1_heavy")

	await reset(by_ropes, by_ropes - 200.0)
	p2._knock_down(true, Vector2.ZERO); p2._down_left = 6.0
	await wait(30)
	caption.text = "Heavy with them down: 450 splash"
	await spring("p1_heavy")

	await reset(by_ropes, by_ropes - 230.0)
	caption.text = "Grab: springboard cutter"
	await spring("p1_grab")

	await reset(by_ropes, ring.rope_right() + 130.0, 600.0)
	p2._knock_down(true, Vector2.ZERO); p2._down_left = 6.0
	await wait(40)
	caption.text = "Them outside: over the top rope onto them"
	await spring("p1_attack", 0.5)
	await wait(40)

	await reset(ring.rope_right() - 330.0, ring.rope_right() - 620.0)
	caption.text = "Run into the ropes: they sling you back faster..."
	p1._start_running(1, false)
	while not p1.rebounding: await wait(1)
	caption.text = "...for a harder running lariat"
	while p1.global_position.x - p2.global_position.x > 150.0: await wait(1)
	Engine.time_scale = 0.6
	await tap("p1_heavy")
	await wait(80)
	Engine.time_scale = 1.0
	quit()
