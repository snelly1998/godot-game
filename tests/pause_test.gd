extends SceneTree
# Checks the pause menu: pausing, the move list and its previews, the
# hitbox toggle, and dropping weapons in Training. Run from this folder with:
#   godot --headless -s tests/pause_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func press(action: String) -> void:
	var e := InputEventAction.new()
	e.action = action; e.pressed = true
	Input.parse_input_event(e)
	await wait(2)
	e = e.duplicate(); e.pressed = false
	Input.parse_input_event(e)
	await wait(2)

func start_match():
	paused = false
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false  # No random chairs falling into scripted tests.
	root.add_child(main)
	await wait(1)
	return main

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	# Vs: Esc pauses everything, Esc again resumes.
	settings.mode = settings.Mode.VS
	settings.slots[0] = "Human"; settings.slots[1] = "CPU Normal"
	var main = await start_match()
	var p1: Wrestler = main.p1
	while not p1.can_act: await wait(1)
	await press("menu")
	check(paused and main.pause_menu.is_open(), "Esc opens the pause menu and pauses the match")
	var x0: Vector2 = main.p2.global_position
	await wait(30)
	check(main.p2.global_position == x0, "nothing moves while paused")

	# Move list: every row's preview plays without errors, with the hitbox.
	main.pause_menu._show_moves()
	await wait(2)
	var rows := 0
	var hit_seen := false
	for row in main.pause_menu._rows.get_children():
		if row is Button:
			rows += 1
			row.grab_focus()
			await wait(3)
	check(rows >= 30, "move list has every move (%d rows)" % rows)
	check(main.pause_menu._move_input.text.find("[") != -1, "inputs show the bound buttons (%s)" % main.pause_menu._move_input.text)
	# Jab: the preview reaches the active frames and touches the dummy.
	var preview = main.pause_menu._preview
	for row in main.pause_menu._rows.get_children():
		if row is Button and row.text.strip_edges() == "Lariat":
			row.grab_focus()
	await wait(2)
	check(main.pause_menu._move_stats.text.begins_with("Startup 13f"), "lariat frame data (%s)" % main.pause_menu._move_stats.text)
	for f in 40:
		await process_frame
		if preview._hit_flash > 0.0: hit_seen = true
	check(hit_seen, "lariat preview hits the dummy")
	check(main.pause_menu._move_stats.text.find("Damage") != -1, "stats show damage")
	main.pause_menu._switch_button.pressed.emit()
	await wait(2)
	check(main.pause_menu._slot == 1, "switch shows Player 2's moves")
	await press("menu")
	check(main.pause_menu._main_page.visible and paused, "Esc in the move list goes back to the pause page")

	main.pause_menu._toggle_hitboxes()
	check(not p1.show_hitboxes and not main.p2.show_hitboxes, "hitbox toggle turns outlines off")
	main.pause_menu._toggle_hitboxes()
	check(p1.show_hitboxes, "...and back on")
	await press("menu")
	await wait(3)
	check(not paused and not main.pause_menu.is_open(), "Esc again resumes")

	# Training: drop weapons from the menu.
	settings.mode = settings.Mode.TRAINING
	main = await start_match()
	p1 = main.p1
	while not p1.can_act: await wait(1)
	await press("menu")
	var before := root.get_tree().get_nodes_in_group("items").size()
	main.pause_menu._drop(Item.Kind.CHAIR)
	main.pause_menu._drop(Item.Kind.TABLE)
	main.pause_menu._drop(Item.Kind.LADDER)
	await wait(2)
	check(root.get_tree().get_nodes_in_group("items").size() == before + 3, "Training drops a chair, table and ladder")
	main.pause_menu.resume()
	await wait(90)
	var landed := 0
	for it in root.get_tree().get_nodes_in_group("items"):
		if (it as Item).mode == Item.Mode.RESTING: landed += 1
	check(landed == 3, "they fall in and land after resuming (%d)" % landed)
	await press("menu")
	for i in 8: main.pause_menu._drop(Item.Kind.CHAIR)
	await wait(2)
	check(root.get_tree().get_nodes_in_group("items").size() <= PauseMenu.MAX_DROPPED, "dropping lots clears the oldest")
	main.pause_menu._clear_items()
	await wait(2)
	check(root.get_tree().get_nodes_in_group("items").is_empty(), "Clear Weapons removes them")
	main.pause_menu._toggle_drops()
	check(main.items_enabled, "random drops toggle")
	main.pause_menu._show_moves()
	await wait(2)
	check(not main.pause_menu._switch_button.visible, "no Player 2 move list for the bag")
	print("DONE, %d failures" % fails)
	quit(fails)
