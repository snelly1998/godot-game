extends SceneTree
# Title belts: the art, Vs title matches, champions coming out with the belt.
# Run with:  godot --headless -s tests/titles_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func wait_time(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()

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

func _match(type: String, title: String, entrances := false) -> Node:
	settings.match_type = type
	settings.title_match = title
	settings.entrance_pending = entrances
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	return main

func _done(main: Node) -> void:
	main.queue_free()
	await wait(3)

func _run() -> void:
	Titles.use_file("user://test_titles.cfg")
	settings.mode = settings.Mode.VS
	settings.slots = ["CPU Normal", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = "hank"; settings.characters[1] = "duke"
	settings.characters[2] = "rayo"; settings.characters[3] = "boulder"
	settings.interference = 0
	settings.entrances = true

	# The art.
	for b in Titles.BELTS:
		var img := Titles.held_image(b)
		check(img.get_width() == 38 and img.get_height() == 15 and img.get_pixel(19, 7).a8 > 0, "%s belt drawn" % b)
	check(Titles.belt_of("rayo", {"mid": ["rayo"]}) == "tv", "an old save's Continental title shows as the TV title")
	var plain := Roster.sheet("hank").get_image()
	var worn := Roster.sheet("hank", false, "world").get_image()
	check(worn.get_size() == plain.get_size(), "the belted sheet is the same size as the plain one")
	var gold := Color8(240, 198, 64)
	var found := false
	for y in range(20, 32):
		for x in range(18, 34):
			if worn.get_pixel(x, y).is_equal_approx(gold):
				found = true
	check(found, "the World title's gold plate is round Hank's waist (standing frame)")
	check(Array(Titles.choices("standard")) == ["", "world", "tv", "house", "hardcore"], "singles belts in a standard match")
	check(Array(Titles.choices("tag")) == ["", "tag"], "the tag belts in a tag match")
	check(Titles.choices("rumble").size() == 1, "nothing in Over the Top")

	# A Vs title match for the vacant World title: the winner's the champ.
	var main = await _match("standard", "world")
	check(main.title_belt == "world", "the World title's on the line")
	check(main.p1.belt == "" and main.p2.belt == "", "nobody holds it yet")
	main._end_match(main.p1, "PINFALL")
	check(Titles.vs_champions("world") == ["hank"], "Hank wins it (%s)" % [Titles.vs_champions("world")])
	check(main.message.text.contains("AND THE NEW WORLD HEAVYWEIGHT CHAMPION"), "the new champion is announced")
	await wait_time(1.6)
	check(main._belt_props.size() == 1 and main._belt_props[0].holder == main.p1 and main.p1.pose_override == "press_up",
			"Hank holds the belt up")
	await _done(main)

	# The rematch: the champ wears it (a sheet drawn with it) and has it on the HUD.
	main = await _match("standard", "world")
	check(main.p1.belt == "world" and main.p1.belt_sheet != null, "Hank is the champion now")
	check(main.get_node("HUD/P1Name").get_node_or_null("Belt") != null, "his belt's on the HUD")
	main._end_match(main.p1, "SUBMISSION")
	check(main.message.text.contains("AND STILL WORLD HEAVYWEIGHT CHAMPION"), "he retains")
	await _done(main)

	# Entrances: the champion comes out last, wearing it, then holds it up;
	# then the ref shows it off before the bell.
	settings.characters[0] = "duke"; settings.characters[1] = "hank"
	main = await _match("standard", "world", true)
	var duke: Wrestler = main.p1
	var hank: Wrestler = main.p2
	check(main.entrance != null, "the entrances play")
	await wait(5)
	check(duke.state == Wrestler.State.FINISHED and hank.state == Wrestler.State.OUT, "the challenger comes out first")
	main.entrance.skip()
	await wait_time(0.6)
	check(hank.state == Wrestler.State.FINISHED and hank.wearing_belt, "then the champion, wearing the belt")
	var held := false
	var ref_held := false
	var t := 0.0
	while t < 30.0 and main.entrance != null:
		await process_frame
		t += root.get_process_delta_time()
		var belt: BeltProp = main.entrance._belt if main.entrance else null
		if belt and belt.visible and belt.holder == hank:
			held = true
		if belt and belt.visible and main.referee and belt.holder == main.referee.puppet:
			ref_held = main.referee.puppet.visible
	check(held, "the champion holds it up in the ring")
	check(ref_held, "the referee holds it up before the bell")
	check(not hank.wearing_belt, "and it's off for the match")
	await _done(main)

	# Tag Team titles go to both winners.
	settings.slots = ["CPU Normal", "CPU Normal", "CPU Normal", "CPU Normal"] as Array[String]
	settings.characters = ["hank", "duke", "rayo", "boulder"] as Array[String]
	main = await _match("tag", "tag")
	var winner: Wrestler = main.wrestlers[1]
	main._end_match(winner, "PINFALL")
	var champs := Titles.vs_champions("tag")
	check(champs.size() == 2 and not champs.has("hank"), "the winning team are Tag Team champions (%s)" % [champs])
	check(main.message.text.contains("TAG TEAM CHAMPIONS"), "announced as Tag Team champions")
	await _done(main)

	# Off: no title, no change.
	settings.slots = ["CPU Normal", "CPU Normal", "Off", "Off"] as Array[String]
	main = await _match("standard", "")
	main._end_match(main.p2, "PINFALL")
	check(Titles.vs_champions("world") == ["hank"], "a non-title match leaves the belts alone")
	await _done(main)

	print("titles_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
