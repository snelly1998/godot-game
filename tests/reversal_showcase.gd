extends SceneTree
# Record it with:  godot --write-movie /abs/path/reversals.avi --fixed-fps 60 -s tests/reversal_showcase.gd
# Reversals with Reversal Prompts on: a grab turned around, then each throw
# reversed into a counter. It freezes on each prompt so you can read it.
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
	gs.reversal_prompts = true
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
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w._held = null; w._holder = null
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.carry_rotation = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w.percent = 20.0; w.no_sell_chance = 0.0
		w._clear_buttons()
	p1.global_position = Vector2(580, 470); p2.global_position = Vector2(630, 470)
	p1.facing = 1; p2.facing = -1
	await wait(30)

## P2 sees the prompt (frozen for a moment) and presses it.
func reverse_it(button: String) -> void:
	for i in 10:
		if p2.reversal_button() != "": break
		await wait(1)
	# Freeze on the prompt for a moment.
	await process_frame
	paused = true
	for i in 45: await process_frame
	paused = false
	await tap("p2_" + button)

func _run() -> void:
	while not p1.can_act: await wait(1)
	await wait(30)
	await reset()
	caption.text = "Grabbed: press Grab"
	await tap("p1_grab")
	await reverse_it("grab")
	await wait(70)
	for t in [["attack", "Suplex: press Strike"], ["heavy", "DDT: press Heavy"], ["grab", "Irish whip: press Grab"], ["shield", "Hip toss: press Shield"]]:
		await reset()
		caption.text = t[1]
		await tap("p1_grab"); await wait(18)
		await tap("p1_" + t[0])
		await reverse_it(t[0])
		await wait(110)
	quit()
