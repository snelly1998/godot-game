extends SceneTree
# Screenshots of every menu screen, for checking how they look. Needs a display:
#   xvfb-run godot --rendering-driver opengl3 -s tests/menus_showcase.gd -- /abs/out/dir

var out := "user://"
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(3)
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func show(path: String) -> Node:
	for c in root.get_children():
		if c != settings and c.name != "Audio":
			c.queue_free()
	await wait(1)
	var scene = load(path).instantiate()
	if "match_scene" in scene: scene.match_scene = ""
	root.add_child(scene)
	await wait(2)
	return scene

func _run() -> void:
	seed(3)
	settings.story_unlocked = 4
	var menu = await show("res://scenes/menu.tscn")
	await shot("01_title")
	menu._show_story()
	await shot("02_story")
	menu._show_main()
	menu._show_vs()
	await shot("03_vs")
	menu._show_main()
	menu._show_tournament()
	await shot("04_tournament")

	settings.mode = settings.Mode.VS
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.characters.assign(["hank", "duke", "rayo", "boulder"])
	var select = await show("res://scenes/character_select.tscn")
	await shot("05_select_2p")
	settings.slots.assign(["Human", "Human", "CPU Hard", "Human"])
	select = await show("res://scenes/character_select.tscn")
	select._pick(1)
	await shot("06_select_4p")

	await show("res://scenes/controls_menu.tscn")
	await shot("07_controls")
	var settings_menu = await show("res://scenes/settings.tscn")
	await shot("07b_settings_gameplay")
	for i in [1, 2, 3, 4]:
		settings_menu._enter_tab(i)
		await shot("07%s_settings_%s" % ["cdef"[i - 1], settings_menu.TABS[i].to_lower().replace(" ", "_")])
	await show("res://scenes/creator.tscn")
	await shot("08_creator")

	settings.mode = settings.Mode.TOURNAMENT
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.tournament_size = 8
	settings.tournament = Tournament.create(settings)
	await show("res://scenes/bracket.tscn")
	await shot("09_bracket")

	settings.mode = settings.Mode.TRAINING
	settings.characters.assign(["boulder", "duke", "rayo", "hank"])
	var main = await show("res://scenes/main.tscn")
	main.items_enabled = false
	while not main.p1.can_act: await wait(1)
	await wait(20)
	await shot("11_match_hud")
	main.pause_menu.open()
	await shot("10_pause")
	quit()
