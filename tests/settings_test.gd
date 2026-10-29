extends SceneTree
# The Settings screen: options change, save, and load back. Run from this folder with:
#   godot --headless -s tests/settings_test.gd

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

## The button (or slider) on the row called `name`.
func row(menu, name: String) -> Control:
	for page in menu._pages:
		for r in page.get_children():
			if r.get_child(0).text == name:
				return menu._value_of(r)
	return null

func _run() -> void:
	settings.reset_options()
	var audio = root.get_node_or_null("Audio")
	if audio: audio.reset_volumes()
	var menu = load("res://scenes/settings.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	check(menu._tabs.size() == 5 and menu._pages[0].visible and not menu._pages[1].visible, "five tabs, Gameplay showing")
	menu._tabs[1].grab_focus()
	await wait(1)
	check(menu._pages[1].visible and not menu._pages[0].visible, "moving onto a tab shows its page")

	var prompts := row(menu, "Reversal Prompts") as Button
	check(prompts.text == "Off", "Reversal Prompts start Off")
	prompts.pressed.emit()
	check(prompts.text == "On" and settings.reversal_prompts, "...and turn On")
	var rumble := row(menu, "Controller Rumble") as Button
	rumble.pressed.emit()
	check(not settings.rumble_on and rumble.text == "Off", "rumble turns off")
	var speed := row(menu, "Game Speed") as Button
	speed.pressed.emit()
	check(speed.text == "%d%%" % roundi(settings.game_speed * 100.0), "Game Speed steps (%s)" % speed.text)

	var music := row(menu, "Music") as HSlider
	check(music != null and music.value == 100, "Music slider at 100")
	music.value = 40
	if audio:
		check(is_equal_approx(audio.get_volume("Music"), 0.4), "the slider sets the Music volume")

	var graphics := row(menu, "Graphics") as Button
	graphics.pressed.emit()
	graphics.pressed.emit()
	check(settings.graphics == "low" and graphics.text == "Low", "Graphics goes to Low")
	var light := SpotLight3D.new()
	light.shadow_enabled = true
	root.add_child(light)
	check(not light.shadow_enabled, "Low turns a new light's shadows off")
	light.queue_free()

	var venue := row(menu, "Venue") as Button
	venue.pressed.emit()
	var saved_venue: String = settings.venue
	var interference := row(menu, "Interference") as Button
	interference.pressed.emit()
	check(settings.interference == 30, "Interference steps 20 -> 30")

	# A fresh GameSettings reads it all back (match defaults only load outside
	# tests, so read the file for those).
	var fresh = load("res://scripts/game_settings.gd").new()
	fresh.load_options()
	check(fresh.reversal_prompts and not fresh.rumble_on and fresh.graphics == "low", "options load back")
	var cfg := ConfigFile.new()
	cfg.load(settings.OPTIONS_FILE)
	check(cfg.get_value("defaults", "venue") == saved_venue and cfg.get_value("defaults", "interference") == 30, "match defaults saved")
	fresh.free()

	menu._reset()
	check(not settings.reversal_prompts and settings.rumble_on and settings.graphics == "high" and settings.interference == 20,
			"Reset to defaults puts them back")
	check(prompts.text == "Off" and (row(menu, "Music") as HSlider).value == 100, "...and the screen shows it")
	menu.queue_free()
	await wait(2)
	print("ALL PASSED" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
