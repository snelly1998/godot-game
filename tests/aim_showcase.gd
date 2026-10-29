extends SceneTree
# Record it with:  godot --write-movie /abs/path/aimed_throws.avi --fixed-fps 60 -s tests/aim_showcase.gd
# Aimed throws: grab, hold a direction, pick a throw. It lands that way,
# turning round with them first when it has to.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func tap(action: String) -> void:
	Input.action_press(action); await wait(2); Input.action_release(action)

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.entrances = false
	gs.characters[0] = "hank"; gs.characters[1] = "duke"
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
	_run()

func reset() -> void:
	for d in ["left", "right", "up", "down"]: Input.action_release("p1_" + d)
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w._held = null; w._holder = null
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.carry_rotation = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w.percent = 20.0; w.no_sell_chance = 0.0
		w._clear_buttons()
	p2.brain = null
	p1.global_position = Vector2(580, 470); p2.global_position = Vector2(630, 470)
	p1.facing = 1; p2.facing = -1
	await wait(30)

func _run() -> void:
	while not p1.can_act: await wait(1)
	await wait(30)
	for t in [[[], "attack", "Suplex, nothing held: over and behind"],
			[["right"], "attack", "Suplex + Right: turn round, land it on the right"],
			[["left"], "heavy", "DDT + Left: turn and spike them that way"],
			[["down"], "heavy", "DDT + Down: toward the camera"],
			[["up"], "attack", "Suplex + Up: up the ring"],
			[["right", "down"], "finisher", "Press + Down-Right: into that corner"],
			[["up", "left"], "shield", "Hip toss + Up-Left: launched that way"]]:
		await reset()
		caption.text = t[2]
		await tap("p1_grab"); await wait(20)
		for d in t[0]: Input.action_press("p1_" + d)
		await tap("p1_" + t[1])
		await wait(4)
		for d in t[0]: Input.action_release("p1_" + d)
		await wait(110)
	quit()
