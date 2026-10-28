extends SceneTree
# Custom entrances from Create a Wrestler: pyro, lights, light color, the way
# into the ring, and "Watch the entrance". Run with:
#   godot --headless -s tests/entrance_custom_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	Roster.use_save_file("user://test_entrance_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()

	# The picks lay over the style.
	var s := Entrance.style_of({"style": "dark"})
	check(s["posts"] and not s["rain"] and s["dim"] == 1.0, "Lights Out on its own: flames on the posts, dark")
	s = Entrance.style_of({"style": "dark", "fx": "none", "lights": "bright"})
	check(not s["posts"] and not s["rain"] and s["dim"] < 0.2, "no pyro, lights up")
	s = Entrance.style_of({"style": "giant", "way_in": "steps"})
	check(not s["step_over"] and s["stomp"], "a giant can take the steps (and still stomp)")
	s = Entrance.style_of({"style": "flyer", "way_in": "slide", "fx": "all", "lights": "strobe"})
	check(s["slide"] and not s["flip"] and s["fireworks"] and s["runway"] and s["strobe"], "slide, everything, strobe")
	var e := Entrance.entrance_of("hank")
	check(e["fx"] == "" and e["lights"] == "" and e["light"] == "" and e["way_in"] == "", "built-ins keep their style's own")

	# A made-up wrestler with the lot.
	var maker = load("res://scenes/creator.tscn").instantiate()
	root.add_child(maker)
	await wait(2)
	maker.entry["name"] = "Test Strobe"
	maker.entry["entrance"] = {"style": "pyro", "pyro": "Blue", "pose": "", "fx": "all", "lights": "strobe",
			"light": "pyro", "way_in": "slide"}
	var id: String = maker.save()
	maker.queue_free()
	await wait(2)
	check(Roster.info(id)["entrance"]["way_in"] == "slide", "the picks are saved with the wrestler")

	settings.mode = settings.Mode.VS
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = id
	settings.characters[1] = "digger"
	settings.entrances = true
	settings.match_type = "standard"
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	var p1: Wrestler = main.p1
	var arena: Arena = main.arena
	check(main.entrance != null, "the entrance plays")
	var was_white: Color = main.entrance._light_colors[arena.spotlight]
	var seen_dark := false
	var seen_blue := false
	var seen_runway := false
	var seen_lying := false
	var seen_inside := false
	var t := 0.0
	var most_fx := 0
	var outside_fx := 0
	while t < 25.0 and main.p2.state == Wrestler.State.OUT:
		await process_frame
		t += root.get_process_delta_time()
		if not arena.spotlight.visible:
			seen_dark = true
		if arena.spotlight.light_color.b > arena.spotlight.light_color.r + 0.2:
			seen_blue = true
		if main.entrance:
			for f in main.entrance._runway_flames:
				if f.emitting:
					seen_runway = true
		if p1.pose_override == "lie_down" and p1.global_position.y < 500.0:
			seen_lying = true
		if p1.global_position.y < 480.0 and p1.global_position.x > 280.0:
			seen_inside = true
		if p1.global_position.y < 480.0:
			most_fx = maxi(most_fx, arena.fx.get_child_count())
		else:
			outside_fx = maxi(outside_fx, arena.fx.get_child_count())
	check(seen_dark, "the lights strobe")
	check(seen_blue, "the lights go blue, like the pyro")
	check(seen_runway, "flames go up down the runway")
	check(seen_lying, "they slide in under the ropes")
	check(seen_inside, "and get to their spot in the ring")
	check(most_fx > outside_fx + 6, "fireworks over the ring (%d bits of fx in the ring, %d on the way)" % [most_fx, outside_fx])
	main.entrance.skip(true)
	await wait(10)
	check(arena.spotlight.visible and arena.spotlight.light_color.is_equal_approx(was_white), "the lights go back to normal")
	main.queue_free()
	await wait(3)

	# Watch the entrance from the editor, unsaved, and come back to it.
	settings.match_type = "cage"
	settings.characters[0] = "rayo"
	maker = load("res://scenes/creator.tscn").instantiate()
	root.add_child(maker)
	current_scene = maker
	await wait(2)
	maker.open("hank")
	maker._show_tab(4)
	maker._step_entrance("way_in", Entrance.WAYS_IN.keys(), 2)  # Slide.
	maker._changed()
	maker._watch_entrance()
	await wait(4)
	main = current_scene
	check(main != null and main.name == "Main" and main.entrance != null, "Watch the entrance plays it in the arena")
	if main and main.entrance:
		check(main.p1.character == Roster.PREVIEW_ID and Roster.info(Roster.PREVIEW_ID)["entrance"]["way_in"] == "slide",
				"with the unsaved picks")
		check(main.p2.state == Wrestler.State.OUT, "nobody else comes out")
		check(main.match_type == "standard", "in a plain ring")
		main.entrance.skip(true)
	await wait(10)
	maker = current_scene
	check(maker != null and maker.get("editing") == "hank", "back in the editor, on the same wrestler")
	if maker and maker.get("editing") == "hank":
		check(maker.entry["entrance"]["way_in"] == "slide" and maker._unsaved, "the change is still there, not saved")
		check(maker._tab == 4, "on the Entrance tab")
	check(settings.match_type == "cage" and settings.characters[0] == "rayo", "the Vs settings are put back")
	check(not Roster.has(Roster.PREVIEW_ID), "the preview's gone")
	check(Roster.info("hank").get("entrance", {}).get("way_in", "") == "", "and Hank isn't changed")

	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	print("All custom entrance tests passed" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails > 0 else 0)
