extends SceneTree
# Screenshots for the art style:  SHOT_DIR=/full/path xvfb-run -a godot --rendering-driver opengl3 -s tests/realism_shots.gd -- clint rayo
# Two wrestlers squaring off close up, then a wide shot, a lariat and a slam.
var main
var p1: Wrestler
var p2: Wrestler

func wait(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	_run()

func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var a: String = args[0] if args.size() > 0 else "clint"
	var b: String = args[1] if args.size() > 1 else "rayo"
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.match_type = "standard"
	gs.slots[0] = "Human"; gs.slots[1] = "Human"; gs.slots[2] = "Off"; gs.slots[3] = "Off"
	gs.items = false
	gs.characters[0] = a; gs.characters[1] = b
	Engine.time_scale = 1.0
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	p1.show_hitboxes = false; p2.show_hitboxes = false
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	while not p1.can_act: await wait(1)
	if main.referee:
		if main.referee.puppet: main.referee.puppet.queue_free()
		main.referee.queue_free(); main.referee = null
		p1.referee = null; p2.referee = null
	var cams: Array = main.find_children("*", "RingCamera", true, false)
	for cam in cams:
		cam.min_distance = 2.4; cam.max_distance = 3.0
	p1.global_position = Vector2(590, 470); p2.global_position = Vector2(690, 470)
	p1.facing = 1; p2.facing = -1
	await wait(90)
	await shot("close")
	Input.action_press("p1_attack"); await wait(1); Input.action_release("p1_attack")
	await wait(6)
	await shot("jab")
	await wait(40)
	Input.action_press("p2_right"); Input.action_press("p2_attack"); await wait(2)
	Input.action_release("p2_attack"); Input.action_release("p2_right")
	await wait(9)
	await shot("big_boot")
	await wait(80)
	for cam in cams:
		cam.min_distance = 5.5; cam.max_distance = 10.0
	await wait(90)
	await shot("wide")
	quit()
