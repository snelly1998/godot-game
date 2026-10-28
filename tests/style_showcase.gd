extends SceneTree
# Record it with:  godot --write-movie /abs/path/styles.avi --fixed-fps 60 -s tests/style_showcase.gd
# Fighting styles side by side: two wrestlers do the same things at the same
# time (stand, walk, jab, big boot, run, get up) so their own stances, walks
# and strikes are easy to compare. Pass pairs of ids after "--" to pick who:
#   godot ... -s tests/style_showcase.gd -- rex colossus hayden digger
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func both(a1: String, a2: String, frames := 2) -> void:
	Input.action_press(a1); Input.action_press(a2)
	await wait(frames)
	Input.action_release(a1); Input.action_release(a2)
	await wait(1)

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	_run()

func start(a: String, b: String) -> void:
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = a; gs.characters[1] = b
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
	caption.position = Vector2(0, 110); caption.size = Vector2(1280, 60)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	for cam in main.find_children("*", "RingCamera", true, false):
		cam.min_distance = 2.5; cam.max_distance = 3.3
	while not p1.can_act: await wait(1)
	if main.referee:  # Out of the way: he'd stand in front of them.
		if main.referee.puppet: main.referee.puppet.queue_free()
		main.referee.queue_free(); main.referee = null
		p1.referee = null; p2.referee = null

func reset(gap := 150.0) -> void:
	Engine.time_scale = 1.0
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false
		w.depth = 0.0; w.depth_velocity = 0.0; w.percent = 0.0
	p1.global_position = Vector2(640 - gap / 2.0, 470); p2.global_position = Vector2(640 + gap / 2.0, 470)
	p1.facing = 1; p2.facing = -1
	await wait(20)

func pair(a: String, b: String) -> void:
	await start(a, b)
	var names := "%s  vs  %s" % [Roster.info(a)["name"], Roster.info(b)["name"]]
	await reset()
	caption.text = names + "\nStance"
	await wait(80)
	caption.text = names + "\nWalking"
	Input.action_press("p1_left"); Input.action_press("p2_right")
	await wait(30)
	Input.action_release("p1_left"); Input.action_release("p2_right")
	Input.action_press("p1_right"); Input.action_press("p2_left")
	await wait(30)
	Input.action_release("p1_right"); Input.action_release("p2_left")
	await wait(20)
	for s in [["Jab", "", "", "attack"], ["Big boot", "p1_right", "p2_left", "attack"]]:
		await reset()
		caption.text = names + "\n" + s[0]
		Engine.time_scale = 0.35
		if s[1] != "": Input.action_press(s[1]); Input.action_press(s[2])
		await both("p1_" + s[3], "p2_" + s[3])
		if s[1] != "": Input.action_release(s[1]); Input.action_release(s[2])
		await wait(50)
	await reset(420.0)
	caption.text = names + "\nRunning"
	Engine.time_scale = 0.6
	await both("p1_right", "p2_left"); await both("p1_right", "p2_left")
	await wait(32)
	await reset()
	caption.text = names + "\nGetting up"
	Engine.time_scale = 0.6
	p1._knock_down(true, Vector2.ZERO); p2._knock_down(true, Vector2.ZERO)
	p1._down_left = 0.6; p2._down_left = 0.6
	for i in 200:
		if p1.state == Wrestler.State.NORMAL and p2.state == Wrestler.State.NORMAL: break
		await wait(1)
	await wait(30)
	Engine.time_scale = 1.0
	main.queue_free()
	await wait(2)

func _run() -> void:
	await process_frame
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = ["rex", "colossus", "hayden", "digger", "shay", "ronan"]
	for i in range(0, ids.size() - 1, 2):
		await pair(ids[i], ids[i + 1])
	quit()
