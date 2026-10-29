extends SceneTree
# Record it with:  godot --write-movie /abs/path/archetypes.avi --fixed-fps 60 -s tests/archetype_showcase.gd
# Every archetype's own moves (scripts/archetypes.gd), one wrestler of each
# doing them on the same opponent. Pass archetype ids after "--" to pick:
#   godot ... -s tests/archetype_showcase.gd -- giant flyer
# Add "throws" for just their own throws.
const WHO := {"cruiser": "rayo", "flyer": "duke", "technician": "brent", "bruiser": "clint",
		"powerhouse": "bjorn", "giant": "colossus"}
const AIR := ["flying_elbow", "leg_drop"]   ## Started from a jump.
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

func start(a: String) -> void:
	if main:
		main.queue_free()
		await wait(2)
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.VS
	gs.slots[0] = "Human"; gs.slots[1] = "Human"
	gs.items = false
	gs.characters[0] = a; gs.characters[1] = "hank" if a != "hank" else "clint"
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
	caption.position = Vector2(0, 110); caption.size = Vector2(1280, 90)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main.get_node("HUD").add_child(caption)
	for cam in main.find_children("*", "RingCamera", true, false):
		cam.min_distance = 2.6; cam.max_distance = 3.4
	while not p1.can_act: await wait(1)
	if main.referee:  # Out of the way: he'd stand in front of them.
		if main.referee.puppet: main.referee.puppet.queue_free()
		main.referee.queue_free(); main.referee = null
		p1.referee = null; p2.referee = null

func reset(gap := 90.0) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._invincible_left = 0.0; w._tumbling = false; w.no_sell_chance = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w.percent = 30.0; w._held = null; w._holder = null
		w.carry_rotation = 0.0
	p2.archetype = ""
	p1.global_position = Vector2(640 - gap / 2.0, 470); p2.global_position = Vector2(640 + gap / 2.0, 470)
	p1.facing = 1; p2.facing = -1
	await wait(25)

var throws_only := false

func show_archetype(arch: String) -> void:
	await start(WHO[arch])
	var title := "%s: %s" % [Archetypes.display_name(arch).to_upper(), Roster.info(WHO[arch])["name"]]
	for pair in Archetypes.own_moves(arch):
		var std: String = pair[0]
		var own: String = pair[1]
		if throws_only and not Wrestler.THROWS.has(own):
			continue
		await reset(150.0 if std in ["spear", "running_lariat", "running_spear"] else 90.0)
		caption.text = "%s\n%s" % [title, Archetypes.MOVE_NAMES[own][0]]
		await wait(20)
		if Wrestler.THROWS.has(own):
			p1._start_holding(p2)
			await wait(15)
			p1._start_throw(std)
			await wait(150)
			continue
		if std in AIR:
			p1.velocity.y = p1.jump_velocity
			await wait(16 if std == "leg_drop" else 10)
		elif std.begins_with("running_"):
			p1.global_position.x -= 120.0
			p1.state = Wrestler.State.RUNNING
			p1.velocity.x = p1.run_speed
			await wait(14)
		p1._start_move(std)
		await wait(110)

func _run() -> void:
	var picks: Array = []
	for a in OS.get_cmdline_user_args():
		if Archetypes.ARCHETYPES.has(a): picks.append(a)
		throws_only = throws_only or a == "throws"
	if picks.is_empty(): picks = Archetypes.ORDER
	for arch in picks:
		await show_archetype(arch)
	quit()
