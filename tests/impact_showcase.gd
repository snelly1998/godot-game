extends SceneTree
# Record it with:  godot --write-movie /abs/path/impact.avi --fixed-fps 60 -s tests/impact_showcase.gd
# Hits and slams landing (contact flashes, sparks, shockwaves), then every
# wrestler's finisher. Pass a wrestler id after "--" to show only theirs:
#   godot ... -s tests/impact_showcase.gd -- rayo
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action); await wait(1)

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	_run()

func start(me: String, foe: String) -> void:
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = me; gs.characters[1] = foe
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
	while not p1.can_act: await wait(1)
	p2.brain = CpuBrain.new("bag")

func reset(gap := 70.0, x := 560.0) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false
		w.depth = 0.0; w.depth_velocity = 0.0
	p1.percent = 0.0; p2.percent = 60.0
	p1.global_position = Vector2(x, 470); p2.global_position = Vector2(x + gap, 470)
	p1.facing = 1; p2.facing = -1
	await wait(20)

func strike(text: String, dir: String, button: String, gap := 70.0, after := 80) -> void:
	await reset(gap)
	caption.text = text
	if dir != "": Input.action_press(dir)
	await tap(button)
	if dir != "": Input.action_release(dir)
	await wait(after)

func throw(text: String, button: String) -> void:
	await reset(55.0)
	caption.text = text
	await tap("p1_grab"); await wait(14)
	await tap(button)
	await wait(110)

func finisher(me: String, foe: String) -> void:
	await start(me, foe)
	caption.text = Roster.WRESTLERS[me]["name"]
	await reset(70.0, 520.0)
	p1.has_finisher = true
	await wait(20)
	caption.text = ""
	await tap("p1_finisher")
	while p1.state == Wrestler.State.FINISHER: await wait(1)
	await wait(80)
	main.queue_free()
	await wait(2)

func _run() -> void:
	await process_frame
	var only := OS.get_cmdline_user_args()
	var foes := {"hank": "duke", "duke": "boulder", "rayo": "hank", "boulder": "rayo",
			"colossus": "rayo", "clover": "boulder", "silas": "duke", "clint": "hank", "digger": "clint",
			"rex": "hayden", "jacques": "hustle", "mangler": "santos", "santos": "brent", "hustle": "ronan",
			"ronan": "rex", "hayden": "brent", "mcmann": "shay", "shay": "mcmann", "brent": "hayden",
			"johnny": "clint", "spike": "bjorn", "bjorn": "spike",
			"creeper": "vance", "sarge": "wildfire", "vance": "hunter", "wildfire": "sarge", "hunter": "glitter",
			"glitter": "creeper",
			"inferno": "digger", "bastion": "hunter", "kirk": "brent", "jace": "mack", "mack": "jace",
			"goldbrick": "colossus", "stingray": "rex", "shin": "spike",
			"rusty": "rex", "ricky": "rex", "billion": "rusty", "flawless": "hank", "yokohama": "brent", "sheik": "hank",
			"marty": "brent", "anvil": "hayden", "owen": "brent", "bulldog": "hunter", "kojo": "rex", "bigeli": "boulder", "xander": "vance"}
	if only.is_empty():
		await start("boulder", "hank")
		for cam in main.find_children("*", "RingCamera", true, false):
			cam.min_distance = 3.8; cam.max_distance = 4.6  # Up close, so the flashes are easy to see.
		Engine.time_scale = 0.6
		await strike("Jab", "", "p1_attack", 70.0, 45)
		await strike("Big Boot", "p1_right", "p1_attack")
		await strike("Lariat", "", "p1_heavy", 120.0, 100)
		await strike("Spear", "p1_right", "p1_heavy", 170.0, 100)
		await throw("German suplex", "p1_attack")
		await throw("DDT", "p1_heavy")
		Engine.time_scale = 1.0
		main.queue_free()
		await wait(2)
		for id in ["rayo", "hank", "duke", "boulder"]:
			await finisher(id, foes[id])
	else:
		for id in only:
			await finisher(id, foes[id])
	quit()
