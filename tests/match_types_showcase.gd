extends SceneTree
# Record it with:
#   godot --write-movie /full/path/match_types.avi --fixed-fps 60 -s tests/match_types_showcase.gd
# A tag, a few minutes of Over the Top squeezed into seconds, and a Cash Grab.
var settings
var main
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(3); Input.action_release(action); await wait(2)

func start(type: String, slots: Array, text: String) -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.items = false
	for i in 4: settings.slots[i] = slots[i]
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for w in main.wrestlers: w.show_hitboxes = false
	main.get_node("HUD/Controls").hide()
	caption = Label.new()
	caption.add_theme_font_size_override("font_size", 28)
	caption.add_theme_color_override("font_outline_color", Color.BLACK)
	caption.add_theme_constant_override("outline_size", 10)
	caption.position = Vector2(0, 620); caption.size = Vector2(1280, 50)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text = text
	main.get_node("HUD").add_child(caption)
	while not main._started: await wait(1)

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func _run() -> void:
	await wait(2)
	settings.stocks = 2
	settings.partners_together = false
	settings.characters.assign(["hank", "boulder", "rayo", "duke"])

	# Tag team: Hank walks back to his corner and tags in El Rayo.
	await start("tag", ["Human", "CPU Hard", "CPU Hard", "CPU Normal"], "TAG TEAM: walk to your corner and grab to tag your partner in")
	var p1: Wrestler = main.wrestlers[0]
	await wait(50)
	Input.action_press("p1_left")
	while not p1.can_tag(): await wait(1)
	Input.action_release("p1_left")
	await wait(4)
	await tap("p1_grab")
	await wait(60 * 9)

	# Over the Top: six entrants, one every few seconds (12 in the real thing).
	settings.rumble_entrants = 6
	settings.rumble_cpu = "CPU Hard"
	await start("rumble", ["CPU Hard", "CPU Hard", "Off", "Off"], "OVER THE TOP: a new entrant every few seconds. Over the top rope and you're out!")
	main.rumble_interval = 3.5
	main._rumble_timer = 3.5
	var frames := 0
	while not main._game_over and frames < 60 * 40:
		await wait(1); frames += 1
	await wait(100)

	# Cash Grab: climb the ladder and pull down the briefcase.
	await start("cash", ["CPU Hard", "CPU Normal", "CPU Normal", "Off"], "CASH GRAB: climb the ladder and hold grab to pull down the briefcase")
	frames = 0
	while not main._game_over and frames < 60 * 40:
		await wait(1); frames += 1
	await wait(120)
	quit()
