extends SceneTree
# Screenshots of the five hardcore match types. Needs a display (not --headless):
#   xvfb-run godot --fixed-fps 30 -s tests/hardcore_shots.gd -- /full/path/to/folder
var settings

func wait(n: int) -> void:
	for i in n: await process_frame

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func shot(name: String) -> void:
	await wait(3)
	var out: String = OS.get_cmdline_user_args()[0] if not OS.get_cmdline_user_args().is_empty() else "/tmp"
	root.get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name])

func start(type: String):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.slots = ["CPU Hard", "CPU Normal", "Off", "Off"] as Array[String]
	settings.interference = 0
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	while not main._started:
		await wait(1)
	return main

func _run() -> void:
	settings.rumble_entrants = 6
	var main = await start("nhb")
	await wait(90)
	main.rules.go_through(main.wrestlers[0])
	await wait(150)
	await shot("nhb_backstage")
	main = await start("casket")
	var c: StageBlock = main.rules.casket
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	await wait(30)
	for w in main.wrestlers: w.can_act = false
	p2.global_position = Vector2(c.global_position.x, c.global_position.y); p2.depth = c.depth_center
	p2.percent = 200.0; p2._knock_down(true, Vector2.ZERO)
	p1.global_position = Vector2(c.global_position.x - 140.0, 619.0); p1.depth = c.depth_center; p1.state = Wrestler.State.NORMAL
	await wait(50)
	await shot("casket")
	main = await start("chamber")
	await wait(int(20.5 * 60))
	await shot("chamber")
	main = await start("barbed")
	await wait(200)
	await shot("barbed")
	main = await start("staple")
	await wait(200)
	await shot("staple")
	quit()
