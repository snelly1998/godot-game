extends SceneTree
# Screenshots:  SHOT_DIR=/some/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 30 -s tests/career_show_showcase.gd
# Career: the hub's buttons, the show card, picking your title match, the
# goals, and running in on someone else's match.

func wait(n: int) -> void:
	for i in n: await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	_run()

## The career screen, with a page open (`page`: a career_screen method, or "").
func screen(page: String, name: String) -> void:
	var s = load("res://scenes/career.tscn").instantiate()
	s.match_scene = ""
	root.add_child(s)
	await wait(20)
	if page != "":
		s.call(page)
		await wait(10)
	await shot(name)
	s.queue_free()
	await wait(2)

func _run() -> void:
	await wait(2)
	Career.save_path = "user://career_show_showcase.cfg"
	var c := Career.create("hank", "normal")
	c.event = {}
	c.scene.clear()
	c.arc_break = 999
	c.arc = {}
	c.pick_card()
	c.report(true, "PINFALL", 3.25)  # A show done: last show's results.
	c.event = {}
	c.scene.clear()
	c.card["title"] = "tv"
	c.card["foes"] = [c.champion_of("tv")[0]]
	c.card["match"] = "standard"
	c.card["note"] = "TV title match"
	c.goals_done["first_win"] = c.when()
	c.save()
	await screen("", "01_hub_buttons")
	await screen("_show_card", "02_show_card")
	await screen("_show_pick_match", "03_pick_match")
	await screen("_show_goals", "04_goals")

	# Run in on their match.
	c = Career.load_saved()
	CareerStory.start(c, "spurned")
	c.arc["beat"] = 2
	var card := {"kind": "tv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
	CareerStory.book(c, card)
	c.card = card
	var gs = root.get_node("GameSettings")
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	root.add_child(main)
	while not main._started:
		await wait(5)
	await wait(60)
	await shot("05_waiting_in_back")
	main.ambush_node.run_in()
	await wait(150)
	await shot("06_ran_in")
	Career.delete_saved()
	quit()
