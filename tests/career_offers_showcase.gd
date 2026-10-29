extends SceneTree
# Screenshots:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/career_offers_showcase.gd
# Career's weekly offers: the pitch, the choice, the crowd's chairs after
# you beat The Mangler, and the boss calling for the bell on Brent Hartley.
var settings

func wait(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func career() -> Career:
	var c := Career.create("hank", "normal")
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	return c

func match_for(c: Career) -> Node:
	settings.mode = settings.Mode.CAREER
	settings.career = c
	settings.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	return main

func _run() -> void:
	Career.save_path = "user://career_showcase.cfg"
	# The offer: Duke wants to team up.
	var c := career()
	var e := CareerOffers._event("team", "duke", "Dazzlin' Duke wants to team up with you.", ["Team up", "No thanks"],
			"{you}, you and me would make one hell of a team. What do you say?")
	c.event = e
	c.scene.append(["duke", CareerStory.fill(c, e["pitch"][0])])
	c.save()
	var screen = load("res://scenes/career.tscn").instantiate()
	screen.match_scene = ""
	screen.cutscene_scene = ""
	root.add_child(screen)
	await wait(20)
	await shot("01_offer_pitch")
	screen.queue_free()
	c.scene.clear()
	c.save()
	await wait(2)
	screen = load("res://scenes/career.tscn").instantiate()
	screen.match_scene = ""
	screen.cutscene_scene = ""
	root.add_child(screen)
	await wait(20)
	await shot("02_offer_choice")
	c._set_rank("tv", 2)
	screen._show_rankings()
	await wait(5)
	await shot("11_rankings")
	screen.queue_free()
	await wait(2)

	# The same offer, backstage: Duke walks up to you.
	c = career()
	c.event = e
	settings.career = c
	CareerCutscene.pending = [["duke", CareerStory.fill(c, e["pitch"][0])]]
	CareerCutscene.pending_title = ""
	var cut = load("res://scenes/career_cutscene.tscn").instantiate()
	cut.career_scene = ""
	root.add_child(cut)
	await wait(35)
	await shot("07_cutscene_walk_up")
	while not cut._box.visible: await wait(1)
	await wait(60)
	await shot("08_cutscene_pitch")
	while not cut._choices.visible:
		cut._advance = true
		await wait(5)
	await wait(10)
	await shot("09_cutscene_choice")
	cut.queue_free()
	await wait(2)
	# The boss, in his office.
	c = career()
	settings.career = c
	CareerStory.start(c, "legend_brent")
	c.arc["beat"] = 2
	c.pick_card()
	CareerCutscene.pending = c.card["scene"]
	CareerCutscene.pending_title = c.card["note"]
	cut = load("res://scenes/career_cutscene.tscn").instantiate()
	cut.career_scene = ""
	root.add_child(cut)
	while not cut._box.visible: await wait(1)
	await wait(60)
	await shot("10_cutscene_office")
	cut.queue_free()
	await wait(2)

	# Beat The Mangler: chairs.
	c = career()
	CareerStory.start(c, "legend_mangler")
	c.pick_card()
	c.card["run_in"] = {}
	var main = await match_for(c)
	for w in main.wrestlers: w.can_act = false
	main.wrestlers[1]._knock_down(true, Vector2.ZERO)
	main._end_match(main.wrestlers[0], "PINFALL")
	await wait(25)
	await shot("03_mangler_chairs_flying")
	await wait(60)
	await shot("04_mangler_chairs_in_ring")
	main.queue_free()
	await wait(10)

	# Brent: the boss calls for the bell.
	c = career()
	CareerStory.start(c, "legend_brent")
	c.arc["beat"] = 3
	c.week = 1
	c.month = 8
	c.pick_card()
	main = await match_for(c)
	var you: Wrestler = main.wrestlers[0]
	var brent: Wrestler = main.wrestlers[1]
	brent.brain = null
	brent.global_position = you.global_position + Vector2(40, 0)
	brent.depth = you.depth
	brent._knock_down(true, Vector2.ZERO)
	await wait(25)
	you._start_submission(brent)
	await wait(30)
	await shot("05_screwjob_hold")
	while not main._game_over: await wait(1)
	await wait(10)
	await shot("06_screwjob_bell")
	main.queue_free()
	await wait(2)
	Career.delete_saved()
	quit()
