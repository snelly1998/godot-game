extends SceneTree
# Run:  godot --headless --fixed-fps 60 -s tests/venue_test.gd
# Screenshots:  SHOT_DIR=/some/dir xvfb-run -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --fixed-fps 60 -s tests/venue_test.gd
# The venues (scripts/venue.gd): a small gym, the TV arena, a big show arena
# and the Massive Show stadium. Each builds, the crowd grows with the
# venue, and Career / Training / the story finale pick the right one.
var settings
var main
var failures := 0

func wait(n: int) -> void:
	for i in n: await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: failures += 1

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":  # Needs a real renderer (xvfb-run ... --rendering-driver opengl3).
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func _initialize() -> void:
	settings = root.get_node("GameSettings")
	_run()

func start(mode, venue: String, type := "standard") -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = mode
	settings.match_type = type
	settings.venue = venue
	settings.entrances = false
	settings.interference = 0
	settings.slots[0] = "Human"; settings.slots[1] = "CPU Easy"; settings.slots[2] = "Off"; settings.slots[3] = "Off"
	settings.characters[0] = "hustle"; settings.characters[1] = "rex"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	main.get_node("HUD/Controls").hide()
	main.get_node("Gameplay/Player2").brain = null

func _run() -> void:
	var crowds := {}
	for id in Venue.IDS:
		await start(settings.Mode.VS, id)
		var arena: Arena = main.arena
		check(main.venue == id and arena.venue == id and arena.venue_set != null, "%s: the venue is built" % id)
		crowds[id] = arena._crowd.size()
		check(arena.crowd_signs != null and arena.crowd_signs.signs().size() > 0, "%s: fans hold signs (%d)" % [id, arena.crowd_signs.signs().size()])
		check((arena.tunnel_screen == null) == (id == "gym"), "%s: a big screen over the tunnel%s" % [id, " (none in the gym)" if id == "gym" else ""])
		check(arena.entrance_gate != null, "%s: there's still a gate for the entrances" % id)
		await wait(40)
		await shot("venue_" + id)
		if OS.get_environment("SHOT_DIR") != "":  # And a wide one, to see the whole place.
			arena.camera.shot = {"focus": Vector3(0, 1.5, -2.0), "distance": 17.0, "tilt": 0.25, "cut": true}
			await wait(10)
			await shot("venue_%s_wide" % id)
			arena.camera.shot = {}
	print("crowds: ", crowds)
	check(crowds["gym"] < crowds["tv"] and crowds["tv"] < crowds["arena"] and crowds["arena"] < crowds["stadium"],
			"the crowd grows: gym < TV < big arena < stadium")
	await start(settings.Mode.VS, "stadium")
	check(main.arena.has_node("ApronTitle") and main.arena.get_node("ApronTitle").text == "THE MASSIVE SHOW", "the stadium says the Massive Show on the apron")
	check(main.arena.venue_set.has_node("Stars"), "stars over the open stadium")
	await start(settings.Mode.VS, "gym")
	check(main.arena.venue_set.find_children("Rim*", "", false, false).size() == 2, "basketball hoops at both ends of the gym")
	check(not main.arena.has_node("ApronTitle"), "no show name in a Vs match at the gym")

	# Random picks one of them.
	var seen := {}
	for i in 40:
		seen[Venue.pick("random")] = true
	check(seen.size() == Venue.IDS.size(), "Random picks every venue sooner or later")

	# Satan's Shed and the cage go up in any venue.
	await start(settings.Mode.VS, "stadium", "shed")
	check(main.arena.has_node("Shed") and main.arena.venue == "stadium", "Satan's Shed in the stadium")
	await wait(30)
	await shot("venue_stadium_shed")
	await start(settings.Mode.VS, "gym", "cage")
	check(main.arena.has_node("Cage") and main.arena.venue == "gym", "a steel cage in the gym")
	await start(settings.Mode.VS, "arena", "backstage")
	check(main.arena.venue_set == null, "backstage has no venue round it")

	# Training is in the gym.
	await start(settings.Mode.TRAINING, "stadium")
	check(main.venue == "gym", "Training is in the gym")

	# Career: TV in the TV arena, big shows in the big arena, the Massive Show in the stadium.
	var c := Career.create("hank")
	c.month = 2; c.week = 0
	check(Venue.for_career(c) == "tv", "career: the weekly show is in the TV arena")
	c.week = 1
	check(Venue.for_career(c) == "arena", "career: %s is in the big arena" % c.show_name())
	c.month = 4
	check(Venue.for_career(c) == "stadium", "career: the Massive Show is in the stadium")

	# The story's finale is in the stadium; the rest of the road isn't.
	check(StoryMode.create(22).venue() == "stadium" and StoryMode.create(3).venue() == "tv", "story: the Massive Show Royale is in the stadium")

	# Entrances still walk out of the tunnel (the gym's is a curtained doorway).
	if OS.get_environment("SHOT_DIR") != "":
		for id in ["gym", "stadium"]:
			for n in root.get_children():
				if n.name != "GameSettings": n.queue_free()
			await wait(2)
			settings.mode = settings.Mode.VS
			settings.match_type = "standard"
			settings.venue = id
			settings.entrances = true
			settings.entrance_pending = true
			main = load("res://scenes/main.tscn").instantiate()
			main.items_enabled = false
			root.add_child(main)
			await wait(150)
			await shot("venue_%s_entrance" % id)
			await wait(200)
			await shot("venue_%s_entrance2" % id)

	print("venues: %d failures" % failures)
	quit(failures)
