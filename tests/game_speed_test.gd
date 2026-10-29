extends SceneTree
# Checks Game Speed: the match clock slows while the bell is live, the pause
# menu cycles it, and it's saved. Run from this folder with:
#   godot --headless -s tests/game_speed_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match():
	paused = false
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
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
	check(is_equal_approx(settings.game_speed, 1.0), "test scripts run at full speed")
	settings.game_speed = 0.8
	settings.mode = settings.Mode.VS
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"
	var main = await start_match()
	check(is_equal_approx(Engine.time_scale, 1.0), "the countdown runs at full speed")
	while not main.p1.can_act: await wait(1)
	await wait(3)
	check(is_equal_approx(Engine.time_scale, 0.8), "the fight runs at 80%% (%.2f)" % Engine.time_scale)
	main._slow_motion(0.5, 0.2)
	await wait(2)
	check(is_equal_approx(Engine.time_scale, 0.4), "slow motion stacks on top (%.2f)" % Engine.time_scale)
	await wait(30)
	check(is_equal_approx(Engine.time_scale, 0.8), "...and goes back to 80% after")

	main.pause_menu.open()
	check(is_equal_approx(Engine.time_scale, 1.0), "the pause menu runs at full speed")
	check(main.pause_menu._speed_button.text == "Game Speed: 80%", "pause menu shows it (%s)" % main.pause_menu._speed_button.text)
	main.pause_menu._cycle_speed()
	check(main.pause_menu._speed_button.text == "Game Speed: 90%", "...and steps it up (%s)" % main.pause_menu._speed_button.text)
	var cfg := ConfigFile.new()
	check(cfg.load(settings.OPTIONS_FILE) == OK and is_equal_approx(float(cfg.get_value("options", "game_speed", 0.0)), 0.9), "...and saves it")
	main.pause_menu._cycle_speed(); main.pause_menu._cycle_speed()
	check(main.pause_menu._speed_button.text == "Game Speed: 60%", "wraps round from 100%% to 60%% (%s)" % main.pause_menu._speed_button.text)
	main.pause_menu.resume()
	await wait(6)
	check(is_equal_approx(Engine.time_scale, 0.6), "the new speed takes hold on resume (%.2f)" % Engine.time_scale)

	main._game_over = true
	await wait(3)
	check(is_equal_approx(Engine.time_scale, 1.0), "back to full speed once the match is over")
	main.queue_free()
	await wait(2)
	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(fails)
