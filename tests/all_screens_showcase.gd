extends SceneTree
# A screenshot of every screen in the game. Needs a display:
#   xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s tests/all_screens_showcase.gd -- /abs/out/dir

var out := "user://"
var settings
var n := 0

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func shot(name: String) -> void:
	await wait(3)
	await RenderingServer.frame_post_draw
	n += 1
	root.get_texture().get_image().save_png(out.path_join("%02d_%s.png" % [n, name]))
	print("saved ", n, " ", name)

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0: out = args[0]
	settings = root.get_node_or_null("GameSettings")
	_run()

func clear() -> void:
	paused = false
	for c in root.get_children():
		if c != settings and c.name != "Audio" and c.name != "HighlightStore":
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
	Career.save_path = "user://all_screens_career.cfg"
	Career.delete_saved()

	# --- Title menu and its pages ---
	var menu = await show("res://scenes/menu.tscn")
	await wait(30)
	await shot("title")
	menu._show_story()
	await shot("story_chapters")
	menu._show_main()
	menu._show_vs()
	await shot("vs_setup")
	menu._show_main()
	menu._show_tournament()
	await shot("tournament_setup")

	# --- Character select ---
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.characters.assign(["hank", "duke", "rayo", "boulder"])
	await show("res://scenes/character_select.tscn")
	await wait(20)
	await shot("character_select_2p")
	settings.match_type = "tag"
	settings.slots.assign(["Human", "Human", "CPU Hard", "Human"])
	var select = await show("res://scenes/character_select.tscn")
	await wait(20)
	select._pick(1)
	await shot("character_select_4p")
	settings.match_type = "standard"

	# --- Settings, controls, touch layout ---
	var settings_menu = await show("res://scenes/settings.tscn")
	await shot("settings_gameplay")
	for i in range(1, settings_menu.TABS.size()):
		settings_menu._enter_tab(i)
		await shot("settings_" + String(settings_menu.TABS[i]).to_lower().replace(" ", "_"))
	var controls = await show("res://scenes/controls_menu.tscn")
	await shot("controls_players_1_2")
	controls._show_page(1)
	await shot("controls_players_3_4")
	await show("res://scenes/touch_layout.tscn")
	await wait(10)
	await shot("touch_layout_editor")

	# --- Create a Wrestler ---
	var creator = await show("res://scenes/creator.tscn")
	await wait(20)
	for i in creator.TABS.size():
		creator._show_tab(i)
		await wait(5)
		await shot("create_wrestler_" + String(creator.TABS[i]).to_lower())

	# --- Highlights ---
	await show("res://scenes/highlights.tscn")
	await wait(10)
	await shot("highlights")

	# --- Tournament bracket ---
	settings.mode = settings.Mode.TOURNAMENT
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.tournament_size = 8
	settings.tournament = Tournament.create(settings)
	await show("res://scenes/bracket.tscn")
	await wait(10)
	await shot("tournament_bracket")

	# --- Career ---
	settings.mode = settings.Mode.CAREER
	await show("res://scenes/career.tscn")
	await wait(10)
	await shot("career_new")
	var c := Career.create("hank", "normal")
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	c.points = 6
	c.save()
	var screen = await show("res://scenes/career.tscn")
	await wait(20)
	await shot("career_calendar")
	screen._show_rankings()
	await wait(5)
	await shot("career_rankings")
	screen = await show("res://scenes/career.tscn")
	screen._show_training()
	await wait(5)
	await shot("career_training")
	screen = await show("res://scenes/career.tscn")
	screen._show_hall()
	await wait(5)
	await shot("career_hall_of_fame")
	var e := CareerOffers._event("team", "duke", "Dazzlin' Duke wants to team up with you.", ["Team up", "No thanks"],
			"{you}, you and me would make one hell of a team. What do you say?")
	c.event = e
	c.save()
	await show("res://scenes/career.tscn")
	await wait(20)
	await shot("career_offer")
	settings.career = c
	CareerCutscene.pending = [["duke", CareerStory.fill(c, e["pitch"][0])]]
	CareerCutscene.pending_title = ""
	var cut = await show("res://scenes/career_cutscene.tscn")
	while not cut._box.visible: await wait(1)
	await wait(60)
	await shot("career_cutscene")
	while not cut._choices.visible:
		cut._advance = true
		await wait(5)
	await wait(10)
	await shot("career_cutscene_choice")
	Career.delete_saved()

	# --- Story mode intro ---
	settings.mode = settings.Mode.STORY
	settings.story_chapter = 1
	settings.story_retry = false
	var story_main = await show("res://scenes/main.tscn")
	await wait(240)
	await shot("story_scene")
	var story: StoryMode = story_main.story
	var t := 0
	while story.phase != StoryMode.Phase.FIGHT and t < 4000:
		await wait(10)
		t += 10
	await wait(60)
	await shot("story_fight")

	# --- A Vs match: entrance, HUD, pause, move list, replay, result ---
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.entrances = true
	settings.slots.assign(["Human", "CPU Normal", "Off", "Off"])
	settings.characters.assign(["boulder", "duke", "rayo", "hank"])
	settings.entrance_pending = true
	var main = await show("res://scenes/main.tscn", func(m): m.items_enabled = false)
	await wait(150)
	await shot("ring_entrance")
	await wait(300)
	await shot("ring_entrance_2")
	while not main._started: await wait(5)
	main.wrestlers[1].brain = null
	await wait(90)
	await shot("match_hud")
	main.pause_menu.open()
	await wait(5)
	await shot("pause_menu")
	main.pause_menu._show_moves()
	await wait(5)
	await shot("pause_move_list")
	main.pause_menu._show_main()
	main.pause_menu._replay_button.pressed.emit()
	await wait(60)
	await shot("instant_replay")
	main.replay.stop()
	paused = false
	main.pause_menu.resume()
	await wait(5)
	main.wrestlers[1]._knock_down(true, Vector2.ZERO)
	main._end_match(main.wrestlers[0], "PINFALL")
	await wait(90)
	await shot("match_result")

	# --- Training ---
	settings.mode = settings.Mode.TRAINING
	settings.entrances = false
	main = await show("res://scenes/main.tscn", func(m): m.items_enabled = false)
	while not main.p1.can_act: await wait(5)
	await wait(150)
	await shot("training")
	main.pause_menu.open()
	await wait(5)
	await shot("training_pause")
	await clear()
	quit()
