extends SceneTree
# Checks the loading screen: menu -> match loads on a thread behind it, it
# goes once the match is up, a reload (Restart Match) goes through it too,
# and quitting to the menu works. Run from this folder with:
#   godot --headless -s tests/loading_screen_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func screen() -> Node:
	for c in root.get_children():
		if c is LoadingScreen: return c
	return null

## Up to `limit` frames, but at least 30 real seconds: headless frames run
## far faster than the threaded load, so frames alone can run out first.
func until_gone(limit: int) -> bool:
	var start := Time.get_ticks_msec()
	var i := 0
	while i < limit or Time.get_ticks_msec() - start < 30000:
		if screen() == null: return true
		await wait(1)
		i += 1
	return screen() == null

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.slots[0] = "CPU Normal"; settings.slots[1] = "CPU Normal"
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	current_scene = menu
	await wait(2)

	LoadingScreen.go(menu, "res://scenes/main.tscn")
	await wait(1)
	var s = screen()
	check(s != null and s.visible, "the loading screen comes up")
	if s:
		check(s._status.text != "" and s.get_child(0).get_child_count() > 4, "with the wrestlers, a tip and the bar")
	LoadingScreen.go(menu, "res://scenes/menu.tscn")
	await wait(1)
	var count := 0
	for c in root.get_children():
		if c is LoadingScreen: count += 1
	check(count == 1, "a second go while loading is ignored")
	check(await until_gone(600), "it goes away once the match is in")
	check(current_scene != null and current_scene.name == "Main", "the match is the scene now")

	var before = current_scene
	LoadingScreen.restart(current_scene)
	check(await until_gone(600), "Restart Match goes through it too")
	check(current_scene != null and current_scene.name == "Main" and current_scene != before, "...and starts a new match")

	LoadingScreen.go(current_scene, current_scene.menu_scene)
	check(await until_gone(600), "Quit to Menu")
	check(current_scene != null and current_scene.name == "Menu", "...is back on the menu")

	LoadingScreen.go(current_scene, "")
	await wait(1)
	check(screen() == null, "a blank scene path (the tests) does nothing")

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(fails)
