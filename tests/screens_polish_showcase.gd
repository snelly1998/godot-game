extends SceneTree
# Screenshots of the screens the menu polish touched (title, story chapters,
# Vs / Tournament setup, career rankings and Hall of Fame, the match HUD,
# the results card and Training). Needs a display:
#   xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 -s tests/screens_polish_showcase.gd -- /abs/out/dir

var out := "user://"
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(3)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("saved ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	settings = root.get_node_or_null("GameSettings")
	_run()

func clear() -> void:
	paused = false
	for c in root.get_children():
		if c != settings and not c.name in ["Audio", "HighlightStore", "UiFx"]:
			c.queue_free()
	await wait(2)

func show(path: String, setup := Callable()) -> Node:
	await clear()
	var scene = load(path).instantiate()
	for p in ["match_scene", "career_scene", "cutscene_scene", "tournament_scene"]:
		if p in scene: scene.set(p, "")
	if setup.is_valid(): setup.call(scene)
	root.add_child(scene)
	await wait(4)
	return scene

func _run() -> void:
	seed(3)
	settings.story_unlocked = 6
	Career.save_path = "user://screens_polish_career.cfg"
	Career.delete_saved()

	var menu = await show("res://scenes/menu.tscn")
	await wait(30)
	await shot("01_title")
	menu._show_story()
	await wait(20)
	await shot("02_story_chapters")
	menu._show_main()
	menu._show_vs()
	await wait(20)
	await shot("03_vs_setup")
	settings.match_type = "tag"
	menu._refresh()
	menu._match_button.grab_focus()
	await wait(20)
	await shot("04_vs_setup_tag")
	settings.match_type = "standard"
	menu._show_main()
	menu._show_tournament()
	await wait(20)
	await shot("05_tournament_setup")

	settings.mode = settings.Mode.CAREER
	var c := Career.create("hank", "normal")
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	c.save()
	var screen = await show("res://scenes/career.tscn")
	await wait(20)
	screen._show_rankings()
	await wait(20)
	await shot("06_career_rankings")
	screen = await show("res://scenes/career.tscn")
	screen._show_hall()
	await wait(20)
	await shot("07_career_hall_of_fame")
	screen = await show("res://scenes/career.tscn")
	screen._show_training()
	await wait(20)
	await shot("08_career_training")
	Career.delete_saved()

	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = false
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.characters.assign(["boulder", "duke", "rayo", "hank"])
	var main = await show("res://scenes/main.tscn", func(m): m.items_enabled = false)
	while not main._started: await wait(5)
	main.wrestlers[1].brain = null
	await wait(90)
	await shot("09_match_hud")
	main.wrestlers[1]._knock_down(true, Vector2.ZERO)
	main._end_match(main.wrestlers[0], "PINFALL")
	await wait(150)
	await shot("10_match_result")

	settings.match_type = "tag"
	settings.slots.assign(["Human", "CPU Normal", "CPU Normal", "CPU Normal"])
	main = await show("res://scenes/main.tscn", func(m): m.items_enabled = false)
	while not main._started: await wait(5)
	await wait(60)
	await shot("11_tag_hud")
	main._end_match(main.wrestlers[1], "SUBMISSION")
	await wait(150)
	await shot("12_tag_result")
	settings.match_type = "standard"

	settings.mode = settings.Mode.TRAINING
	main = await show("res://scenes/main.tscn", func(m): m.items_enabled = false)
	while not main.p1.can_act: await wait(5)
	await wait(150)
	await shot("13_training")
	await clear()
	quit()
