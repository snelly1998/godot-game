extends SceneTree
# Rebinding on the Controls screen. Run from this folder with:
#   godot --headless -s tests/controls_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code; e.pressed = true
	return e

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.reset_controls()
	check(settings.key_names(0, "attack") == "F" and settings.pad_names(0, "attack") == "A", "default strike: F / pad A")
	check(settings.pad_names(0, "grab") == "RB" and settings.pad_names(0, "finisher") == "Y", "grab on RB, finisher on Y")
	check(settings.pad_names(0, "shield") == "LB / LT / RT", "shield on LB and the triggers (%s)" % settings.pad_names(0, "shield"))

	var menu = load("res://scenes/controls_menu.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	menu._start_rebind([0, "attack", true])
	Input.parse_input_event(key(KEY_K))
	await wait(2)
	check(settings.key_names(0, "attack") == "K", "rebind P1 strike to K (%s)" % settings.key_names(0, "attack"))
	check(menu._buttons[[0, "attack", true]].text == "K", "the screen shows the new key")
	var pressed := InputEventKey.new(); pressed.physical_keycode = KEY_K; pressed.pressed = true
	check(InputMap.event_is_action(pressed, "p1_attack") and not InputMap.event_is_action(key(KEY_F), "p1_attack"), "K strikes now, F doesn't")

	menu._start_rebind([1, "grab", false])
	var b := InputEventJoypadButton.new(); b.button_index = JOY_BUTTON_X; b.pressed = true
	Input.parse_input_event(b)
	await wait(2)
	check(settings.pad_names(1, "grab") == "X", "rebind P2 pad grab to X (%s)" % settings.pad_names(1, "grab"))

	menu._start_rebind([0, "heavy", true])
	Input.parse_input_event(key(KEY_ESCAPE))
	await wait(2)
	check(settings.key_names(0, "heavy") == "G" and menu._waiting.is_empty(), "Esc cancels a rebind")

	# Saved: wipe the map and load it back.
	InputMap.load_from_project_settings()
	settings.load_controls()
	check(settings.key_names(0, "attack") == "K" and settings.pad_names(1, "grab") == "X", "rebinds are saved and load back")

	menu._reset()
	check(settings.key_names(0, "attack") == "F" and settings.pad_names(1, "grab") == "RB", "reset to defaults")
	print("DONE, %d failures" % fails)
	quit(fails)
