extends SceneTree
# Record it with:  godot --write-movie /abs/path/taunts.avi --fixed-fps 60 -s tests/taunt_showcase.gd
# Every wrestler's taunt, two at a time. Pass ids after "--" to pick who.
var main
var p1: Wrestler
var p2: Wrestler
var caption: Label

func wait(n: int) -> void:
	for i in n: await physics_frame

func _initialize() -> void:
	for pair in [["GameSettings", "res://scripts/game_settings.gd"], ["Audio", "res://scripts/audio.gd"]]:
		if root.get_node_or_null(pair[0]) == null:
			var node: Node = load(pair[1]).new()
			node.name = pair[0]
			root.add_child(node)
	_run()

## Turn a wrestler already in the ring into someone else (just the look and
## their taunt, which is all this clip needs).
func become(w: Wrestler, id: String) -> void:
	for v in main.find_children("*", "WrestlerView", true, false):
		if v.wrestler == w:
			var base: float = v.sprite.pixel_size / w.sprite_scale
			Roster.apply(w, id, false)
			v.sprite.texture = w.sprite_sheet
			v.sprite.pixel_size = base * w.sprite_scale
			v._sprite_y = 24.0 * v.sprite.pixel_size
			v.tag.text = Roster.info(id)["tag"]

func _run() -> void:
	await process_frame
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		ids = Roster.ORDER.duplicate()
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = ids[0]; gs.characters[1] = ids[1]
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
	if main.referee:  # Out of the way.
		if main.referee.puppet: main.referee.puppet.queue_free()
		main.referee.queue_free(); main.referee = null
		p1.referee = null; p2.referee = null
	for i in range(0, ids.size() - 1, 2):
		become(p1, ids[i]); become(p2, ids[i + 1])
		for w in [p1, p2]:
			w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.depth = 0.0
		p1.global_position = Vector2(565, 470); p2.global_position = Vector2(715, 470)
		p1.facing = 1; p2.facing = -1
		caption.text = "%s  and  %s" % [Roster.info(ids[i])["name"], Roster.info(ids[i + 1])["name"]]
		await wait(20)
		p1._taunt_cooldown = 0.0; p2._taunt_cooldown = 0.0
		Input.action_press("p1_taunt"); Input.action_press("p2_taunt")
		await wait(2)
		Input.action_release("p1_taunt"); Input.action_release("p2_taunt")
		await wait(int(Wrestler.TAUNT_TIME * 60) + 15)
	quit()
