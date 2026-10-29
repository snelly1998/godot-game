extends SceneTree
# Character select, and that the picks reach the match. Run from this folder with:
#   godot --headless -s tests/select_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(2)
	Input.action_release(action)
	await wait(2)

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

## Every card on screen above the info panels, none on top of each other,
## each name fits, and the faces come before the heels.
func check_layout(select, what: String) -> void:
	var ok := true
	var seen_heel := false
	var area := Rect2(0, 50, 1280, 346)
	if select._scroll_max > 0.0:  # (Card positions are in the scrolling grid.)
		area = Rect2(0, 0, 1280, select._view.size.y + select._scroll_max)
	for k in select._order.size():
		var n: int = select._order[k]
		var card: Control = select._cards[n]
		var r := Rect2(card.position, card.size)
		if not area.encloses(r):
			ok = false
		for j in k:
			if r.intersects(Rect2(select._cards[select._order[j]].position, card.size)):
				ok = false
		for c in card.get_children():
			if c is Label and c.text != "?" and (c.get_minimum_size().y > c.size.y + 1.0 or c.position.x + c.size.x > card.size.x):
				ok = false
		if n != select._random:
			var heel: bool = Roster.alignment(select._ids[n]) == "heel"
			if seen_heel and not heel:
				ok = false
			seen_heel = seen_heel or heel
	check(ok and select._order.size() == select._ids.size() + 1 and select._order[-1] == select._random,
			"%s: every card fits, faces then heels then Random" % what)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "Human"
	settings.characters[0] = "hank"; settings.characters[1] = "hank"
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""  # Don't actually start the match here.
	root.add_child(select)
	await wait(2)
	await tap("p1_right"); await tap("p1_right")
	await tap("p1_jump")
	check(select._ready_flags[0] and select._cursor[0] == 2, "P1 moves right twice and picks El Rayo")
	await tap("p2_left")
	check(select._cursor[1] == select._random, "P2's cursor wraps around to the Random card")
	await tap("p2_left")
	check(select._cursor[1] == select._order[-2] and Roster.alignment(select._ids[select._cursor[1]]) == "heel", "and then the last heel")
	await tap("p2_right")
	check(not select._starting, "P2 hasn't picked yet, so no match")
	check_layout(select, "the roster")
	# Faces on top, heels underneath.
	await tap("p2_right")  # From Random round to Hank.
	await tap("p2_down")
	var heel_row := 0  # (The faces can take more than one row.)
	while Roster.alignment(select._ids[select._rows[heel_row][0]]) != "heel":
		heel_row += 1
	check(select._cursor[1] == select._rows[1][0] and (heel_row > 1 or Roster.alignment(select._ids[select._cursor[1]]) == "heel"),
			"down goes from Hank to the start of the next row (%s; the heels start on row %d)" % [select._ids[select._cursor[1]], heel_row + 1])
	await tap("p2_up")
	check(select._cursor[1] == 0, "and up comes back to Hank")
	await tap("p2_left")
	await tap("p1_grab")
	check(not select._ready_flags[0], "grab un-picks")
	await tap("p1_attack")
	await tap("p2_right"); await tap("p2_right"); await tap("p2_attack")
	check(select._starting, "both picked: the match starts")
	check(settings.characters[0] == "rayo" and settings.characters[1] == "duke", "picks saved (%s)" % [settings.characters])
	select.queue_free()
	await wait(2)

	# The match uses them.
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	var p1: Wrestler = main.get_node("Gameplay/Player1")
	var p2: Wrestler = main.get_node("Gameplay/Player2")
	check(p1.character == "rayo" and p1.max_jumps == 3 and p1.weight < 1.0, "P1 is El Rayo: light, triple jump")
	check(p2.character == "duke", "P2 is Dazzlin' Duke")
	check(main.get_node("HUD/P1Name").text == "RAYO", "HUD shows the name (%s)" % main.get_node("HUD/P1Name").text)
	main.queue_free()
	await wait(2)

	# Mirror match: P2 gets the other colors.
	settings.characters[0] = "boulder"; settings.characters[1] = "boulder"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	check(p1.sprite_sheet != p2.sprite_sheet and p2.sprite_sheet.resource_path.ends_with("boulder_b.png"), "mirror match: P2 wears the alternate colors")
	main.queue_free()
	await wait(2)

	# Vs a CPU: P1 picks, then picks for the CPU (who starts on Random).
	settings.slots[1] = "CPU Normal"
	select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	check(select._cursor[1] == select._random and not select._ready_flags[1], "the CPU's cursor starts on Random")
	await tap("p1_jump")
	check(select._ready_flags[0] and not select._starting, "P1 picked; now P1 picks for the CPU")
	await tap("p1_grab")
	check(not select._ready_flags[0], "grab goes back to P1's own pick")
	await tap("p1_jump")
	var own: int = select._cursor[0]
	await tap("p1_right"); await tap("p1_right")
	check(select._cursor[1] == 1 and select._cursor[0] == own, "P1 moves the CPU's cursor, not their own")
	await tap("p1_jump")
	check(select._starting and settings.characters[1] == "duke", "P1 chose Duke for the CPU (%s)" % settings.characters[1])
	select.queue_free()
	await wait(2)

	# Leaving the CPU on Random gets someone random.
	select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	await tap("p1_jump"); await tap("p1_jump")
	check(select._starting and settings.characters[1] in Roster.ids(), "a random CPU (%s)" % settings.characters[1])
	select.queue_free()
	await wait(2)

	# P1 on Random too.
	select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	select._cursor[0] = select._random
	select._pick(0); select._pick(1)
	check(select._starting and settings.characters[0] in Roster.ids(), "P1 on Random gets a real wrestler (%s)" % settings.characters[0])
	select.queue_free()
	await wait(2)

	# A big roster: made-up wrestlers with long names and no short name
	# still fit (on top of the 42 built-ins), in more rows.
	Roster.use_save_file("user://test_select_wrestlers.json")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.reload_saves()
	for k in 4:
		var entry: Dictionary = Roster.info("hank").duplicate(true)
		entry["name"] = "The Extremely Long Named Wrestler %d" % k
		entry["tag"] = ""
		entry["align"] = "heel" if k % 2 else "face"
		Roster.save_created("", entry)
	settings.slots.assign(["Human", "Human", "Human", "Human"])
	select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	check(select._rows.size() >= 2 and select._card.x >= select.MIN_CARD, "the cards stay big (%d rows, %d wide)" % [select._rows.size(), select._card.x])
	check_layout(select, "a big roster")
	check(select._scroll_max > 0.0, "a big roster scrolls")
	select._cursor[0] = select._rows[0][0]
	for k in select._rows.size() - 1:
		select._move_row(0, 1)
	await wait(40)
	var card: Control = select._cards[select._cursor[0]]
	check(select._view.get_global_rect().encloses(card.get_global_rect()),
			"moving down to the last row scrolls it into view (%s)" % card.get_global_rect())
	select._move_row(0, 1)
	await wait(40)
	card = select._cards[select._cursor[0]]
	check(select._cursor[0] in select._rows[0] and select._view.get_global_rect().encloses(card.get_global_rect()),
			"and down again wraps back to the top")
	select.queue_free()
	await wait(2)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Roster.save_path))
	Roster.use_save_file(Roster.SAVE_FILE)
	print("DONE, %d failures" % fails)
	quit(fails)
