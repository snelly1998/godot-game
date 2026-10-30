extends SceneTree
# Controller controls: the default pad layout (shield on LB, run on LT,
# taunt on RT or R3), button names for Xbox / PlayStation / Switch pads, the round
# stick dead zone and 8-way aiming, Run, right-stick strikes, rebinding the
# triggers, whole pad layouts, and the reversal rumble cue.
# Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/pad_controls_test.gd

var settings
var main
var p1: Wrestler
var p2: Wrestler
var fails := 0

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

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

func trigger(right: bool) -> InputEventJoypadMotion:
	var m := InputEventJoypadMotion.new()
	m.axis = JOY_AXIS_TRIGGER_RIGHT if right else JOY_AXIS_TRIGGER_LEFT
	m.axis_value = 1.0
	return m

func _run() -> void:
	settings.reset_controls()
	settings.pad_style = "xbox"

	# The default layout.
	check(settings.pad_names(0, "shield") == "LB", "shield on LB (%s)" % settings.pad_names(0, "shield"))
	check(settings.pad_names(0, "run") == "LT", "run on LT (%s)" % settings.pad_names(0, "run"))
	check(settings.pad_names(0, "taunt") in ["R3 / RT", "RT / R3"], "taunt on RT and R3 (%s)" % settings.pad_names(0, "taunt"))
	check(settings.key_names(0, "run") == "Q" and settings.key_names(1, "run") == "Num4", "run keys: Q / Num4 (%s, %s)" % [settings.key_names(0, "run"), settings.key_names(1, "run")])
	check(settings.pad_names(2, "run") == "LT" and settings.pad_names(2, "taunt") in ["R3 / RT", "RT / R3"], "player 3 gets run on LT and taunt on RT too")
	check(settings.layout_of(0) == "Standard", "default layout is Standard (%s)" % settings.layout_of(0))

	# Button names by pad.
	settings.pad_style = "playstation"
	check(settings.pad_names(0, "attack") == "Cross" and settings.pad_names(0, "run") == "L2" and settings.pad_names(0, "taunt") in ["R3 / R2", "R2 / R3"],
			"PlayStation names (%s, %s, %s)" % [settings.pad_names(0, "attack"), settings.pad_names(0, "run"), settings.pad_names(0, "taunt")])
	settings.pad_style = "switch"
	check(settings.pad_names(0, "attack") == "B" and settings.pad_names(0, "heavy") == "A" and settings.pad_names(0, "run") == "ZL",
			"Switch names (%s, %s, %s)" % [settings.pad_names(0, "attack"), settings.pad_names(0, "heavy"), settings.pad_names(0, "run")])
	settings.pad_style = "xbox"
	check(settings.pad_kind_for_name("PS5 Controller") == "playstation" and settings.pad_kind_for_name("DualSense Wireless Controller") == "playstation",
			"PlayStation pads are spotted by name")
	check(settings.pad_kind_for_name("Nintendo Switch Pro Controller") == "switch", "Switch pads are spotted by name")
	check(settings.pad_kind_for_name("Xbox Series Controller") == "xbox" and settings.pad_kind_for_name("Generic USB pad") == "xbox", "anything else: Xbox names")

	# Round dead zone and 8 ways.
	check(settings.apply_deadzone(Vector2(0.15, 0.1), 0.2) == Vector2.ZERO, "inside the dead zone: nothing")
	check(absf(settings.apply_deadzone(Vector2(1, 0), 0.2).length() - 1.0) < 0.01, "all the way: full speed")
	check(settings.dir8(Vector2(0.92, 0.38)) == Vector2i(1, 0), "22 degrees off: still straight right")
	check(settings.dir8(Vector2(0.7, -0.7)) == Vector2i(1, -1), "a diagonal is a diagonal")
	check(settings.dir8(Vector2(0.3, 0.9)) == Vector2i(0, 1), "mostly down: down")
	check(settings.dir8(Vector2(0.3, 0.0)) == Vector2i.ZERO, "a nudge isn't a direction for dir8's default")

	# Rebind a trigger, save, load back.
	settings.rebind(0, "grab", trigger(false))
	check(settings.pad_names(0, "grab") == "LT", "grab rebound to LT (%s)" % settings.pad_names(0, "grab"))
	check(settings.is_bindable_pad_input(trigger(true)) and not settings.is_bindable_pad_input(InputEventJoypadMotion.new()), "triggers can be bound, the stick can't")
	InputMap.load_from_project_settings()
	settings.add_extra_player_actions()
	settings.load_controls()
	check(settings.pad_names(0, "grab") == "LT" and settings.pad_names(0, "taunt") in ["R3 / RT", "RT / R3"], "trigger rebinds are saved (%s, %s)" % [settings.pad_names(0, "grab"), settings.pad_names(0, "taunt")])

	# Layouts.
	settings.apply_layout(1, "Wrestling")
	check(settings.pad_names(1, "grab") == "B" and settings.pad_names(1, "attack") == "X" and settings.pad_names(1, "shield") == "Y" and settings.pad_names(1, "finisher") == "RT",
			"Wrestling layout (grab %s, strike %s, block %s)" % [settings.pad_names(1, "grab"), settings.pad_names(1, "attack"), settings.pad_names(1, "shield")])
	check(settings.layout_of(1) == "Wrestling" and settings.layout_of(0) == "Custom", "layout_of knows it (and P1's is Custom now)")
	settings.apply_layout(1, "Smash Classic")
	check(settings.pad_names(1, "shield") == "LB / LT / RT" and settings.pad_names(1, "run") == "L3", "Smash Classic: shield on LB and both triggers")
	var pressed := InputEventJoypadButton.new(); pressed.button_index = JOY_BUTTON_LEFT_SHOULDER; pressed.pressed = true; pressed.device = 1
	check(InputMap.event_is_action(pressed, "p2_shield") and not InputMap.event_is_action(pressed, "p2_run"), "the layout really is bound")

	# An old controls file (from before triggers could be rebound) keeps the new trigger defaults.
	settings.reset_controls()
	var old := ConfigFile.new()
	old.set_value("p1_shield", "keys", [KEY_SHIFT]); old.set_value("p1_shield", "buttons", [JOY_BUTTON_LEFT_SHOULDER])
	old.set_value("p1_attack", "keys", [KEY_K]); old.set_value("p1_attack", "buttons", [JOY_BUTTON_A])
	old.save(settings.CONTROLS_FILE)
	settings.load_controls()
	check(settings.pad_names(0, "shield") == "LB" and settings.pad_names(0, "run") == "LT" and settings.key_names(0, "attack") == "K",
			"an old controls file loads fine (%s, %s)" % [settings.pad_names(0, "shield"), settings.pad_names(0, "run")])
	settings.reset_controls()

	await _match_checks()
	settings.fake_sticks.clear()
	print("DONE, %d failures" % fails)
	quit(fails)

func place() -> void:
	settings.fake_sticks.clear()
	for a in ["attack", "heavy", "grab", "shield", "finisher", "jump", "run", "left", "right", "up", "down"]:
		Input.action_release("p1_" + a)
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._held = null; w._holder = null; w.depth = 0.0; w.depth_velocity = 0.0
		w._stun_left = 0.0; w._hitlag_left = 0.0; w._invincible_left = 0.0
		w._clear_buttons()
	p1.global_position = Vector2(560, 470); p2.global_position = Vector2(720, 470)
	p1.facing = 1; p2.facing = -1
	await wait(20)

func _match_checks() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	while not p1.can_act: await wait(1)
	p2.no_sell_chance = 0.0

	# A light push walks (half a push did nothing before).
	await place()
	settings.fake_sticks[0] = [Vector2(0.4, 0.0), Vector2.ZERO]
	await wait(20)
	check(p1.velocity.x > 20.0, "a light push walks (%.0f)" % p1.velocity.x)
	var light := p1.velocity.x
	settings.fake_sticks[0] = [Vector2(1.0, 0.0), Vector2.ZERO]
	await wait(20)
	check(p1.velocity.x > light + 20.0, "all the way walks faster (%.0f vs %.0f)" % [p1.velocity.x, light])
	# Off a little to the side of straight up: walks straight up (8 ways).
	settings.fake_sticks[0] = [Vector2(0.3, -0.9), Vector2.ZERO]
	await wait(20)
	check(absf(p1.velocity.x) < 1.0 and p1.depth_velocity < -1.0, "a slightly crooked up goes straight up (vx %.0f, vz %.0f)" % [p1.velocity.x, p1.depth_velocity])
	check(p1._aim() == "up", "and moves read it as up (%s)" % p1._aim())

	# Hold Run (LT / Q) and a direction: run.
	await place()
	Input.action_press("p1_run")
	Input.action_press("p1_left")
	await wait(3)
	check(p1.state == Wrestler.State.RUNNING and p1.facing == -1, "Run + left runs (state %d)" % p1.state)
	# It's a sprint, not an Irish whip: it steers, and letting go stops it.
	Input.action_press("p1_up")
	await wait(10)
	check(p1.state == Wrestler.State.RUNNING and p1.depth_velocity < -50.0, "the sprint steers away from the camera (vz %.0f)" % p1.depth_velocity)
	Input.action_release("p1_up")
	Input.action_release("p1_run")
	await wait(2)
	check(p1.state == Wrestler.State.NORMAL, "let go of Run and the sprint stops (state %d)" % p1.state)
	Input.action_release("p1_left")
	await wait(60)
	# Run alone (no direction) does nothing.
	await place()
	Input.action_press("p1_run")
	await wait(5)
	check(p1.state == Wrestler.State.NORMAL, "Run without a direction stands still")
	Input.action_release("p1_run")

	# The stick runs too: push right on the stick while holding Run.
	await place()
	settings.fake_sticks[0] = [Vector2(0.9, 0.2), Vector2.ZERO]
	Input.action_press("p1_run")
	await wait(3)
	check(p1.state == Wrestler.State.RUNNING and p1.facing == 1, "Run + stick right runs")
	Input.action_release("p1_run")
	settings.fake_sticks.clear()
	await wait(60)

	# Flick the right stick: a strike that way.
	await place()
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(0.0, -1.0)]
	await wait(3)
	check(p1.current_move == "headbutt", "right stick up: headbutt (%s)" % p1.current_move)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
	await wait(60)
	await place()
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(0.0, 1.0)]
	await wait(3)
	check(p1.current_move == "leg_sweep", "right stick down: leg sweep (%s)" % p1.current_move)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
	await wait(60)
	await place()
	p1.facing = 1
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(-1.0, 0.0)]
	await wait(3)
	check(p1.current_move == "big_boot" and p1.facing == -1, "right stick left: turns and big boots (%s)" % p1.current_move)
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
	await wait(60)
	# Two quick side flicks don't make you run.
	await place()
	for i in 2:
		settings.fake_sticks[0] = [Vector2.ZERO, Vector2(1.0, 0.0)]
		await wait(2)
		settings.fake_sticks[0] = [Vector2.ZERO, Vector2.ZERO]
		await wait(2)
	check(p1.state != Wrestler.State.RUNNING, "two right-stick flicks aren't a double-tap run")
	await wait(60)
	# Switched off in Settings: nothing.
	await place()
	settings.right_stick_strikes = false
	settings.fake_sticks[0] = [Vector2.ZERO, Vector2(0.0, -1.0)]
	await wait(3)
	check(p1.state == Wrestler.State.NORMAL, "Right Stick Strikes off: a flick does nothing")
	settings.right_stick_strikes = true
	settings.fake_sticks.clear()

	# Being grabbed is a reversal chance (the controller buzzes on it).
	await place()
	var chances := [0]
	p2.reversal_chance.connect(func(): chances[0] += 1)
	p2.brain = null  # Stand still.
	p2.player_prefix = "p2_"
	p1.global_position = Vector2(680, 470)
	await wait(5)
	Input.action_press("p1_grab"); await wait(2); Input.action_release("p1_grab")
	for i in 30:
		if p1.state == Wrestler.State.HOLDING: break
		await wait(1)
	check(p1.state == Wrestler.State.HOLDING and chances[0] >= 1, "grabbed: a reversal chance (%d)" % chances[0])
