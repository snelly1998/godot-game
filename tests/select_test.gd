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
	check(select._cursor[1] == Roster.ORDER.size() - 1, "P2's cursor wraps around to the last wrestler")
	check(not select._starting, "P2 hasn't picked yet, so no match")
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

	# Vs a CPU: only P1 picks, the CPU is random.
	settings.slots[1] = "CPU Normal"
	select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	await tap("p1_jump")
	check(select._starting, "vs a CPU, P1 picking is enough")
	print("DONE, %d failures" % fails)
	quit(fails)
