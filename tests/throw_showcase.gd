extends SceneTree
# Record it with:  godot --write-movie throws.avi --fixed-fps 60 -s tests/throw_showcase.gd
# Throw showcase: each throw once, in half-speed slow motion.
var main
var p1: Wrestler
var p2: Wrestler

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func reset() -> void:
	Engine.time_scale = 1.0
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0
	p1.global_position = Vector2(610, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	await wait(45)

func show_throw(dir: String) -> void:
	await reset()
	await tap("p1_grab"); await wait(20)
	Engine.time_scale = 0.5
	await tap(dir)
	await wait(110)
	Engine.time_scale = 1.0
	await wait(40)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	main.get_node("HUD/Controls").hide()
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)
	await show_throw("p1_left")    # German suplex
	await show_throw("p1_up")      # Gorilla press
	await show_throw("p1_down")    # DDT
	await show_throw("p1_attack")  # Hip toss
	quit()
