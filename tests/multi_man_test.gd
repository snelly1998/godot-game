extends SceneTree
# Checks the Triple Threat, Four Corners and Tornado Tag (scripts/match_rules.gd): the
# menu fills their slots, the first pin wins, someone else can break a pin
# up (and CPUs run over to do it), and CPUs play both to a finish. Also that
# the menu has no Stocks setting and the Iron Man is still there. Run from
# this folder with:
#   godot --headless --fixed-fps 60 -s tests/multi_man_test.gd

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func start_match(type: String, slots: Array, items := false):
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	for i in 4:
		settings.slots[i] = slots[i]
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = items
	root.add_child(main)
	await wait(1)
	return main

func wait_for_go(main) -> void:
	while not main._started:
		await wait(1)
	for w: Wrestler in main.wrestlers:
		while not w.can_act:
			await wait(1)

func play_out(main, max_seconds: float) -> float:
	var frames := 0
	while not main._game_over and frames < int(max_seconds * 60):
		await wait(1)
		frames += 1
	return frames / 60.0

## Lay `victim` out on the mat with `pinner` covering them.
func cover(pinner: Wrestler, victim: Wrestler) -> void:
	victim.global_position = Vector2(640, 470)
	pinner.global_position = Vector2(590, 470)
	victim.depth = 0.0
	pinner.depth = 0.0
	pinner.facing = 1
	victim.percent = 220.0
	await wait(3)
	victim._knock_down(true, Vector2.ZERO)
	while not victim._down_on_mat:
		await wait(1)
	victim._down_left = 5.0
	pinner._start_pin(victim)

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.stocks = 1
	settings.entrances = false
	settings.interference = 0
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)

	# --- The menu ---
	var menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await wait(2)
	menu._show_vs()
	check(not menu.has_method("_cycle_stocks"), "no Stocks button on the Vs menu")
	check(settings.MATCH_NAMES["iron"] == "Iron Man", "Iron Clock is now called Iron Man")
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.match_type = "triple"
	menu._refresh()
	check(settings.active_slots() == [0, 1, 2], "Triple Threat: Player 3 filled in, Player 4 left out (%s)" % [settings.active_slots()])
	check(menu._slot_buttons[2].visible and not menu._slot_buttons[3].visible, "Triple Threat: no Player 4 button")
	menu._cycle_slot(2)
	menu._cycle_slot(2); menu._cycle_slot(2); menu._cycle_slot(2); menu._cycle_slot(2)
	check(settings.slot_type(2) != "Off", "Triple Threat: Player 3 can't be turned off (%s)" % settings.slot_type(2))
	settings.match_type = "fatal4"
	check(settings.active_slots().size() == 4, "Four Corners: all four slots filled (%s)" % [settings.active_slots()])
	settings.match_type = "tornado"
	check(settings.active_slots().size() == 4, "Tornado Tag: all four slots filled (%s)" % [settings.active_slots()])
	menu._refresh()
	check(menu._teams_button.visible, "Tornado Tag: the Teams button is there")
	check(Tournament.NOT_ONE_ON_ONE.has("triple") and Tournament.NOT_ONE_ON_ONE.has("fatal4") and Tournament.NOT_ONE_ON_ONE.has("tornado"),
			"not in tournament bouts")
	menu.queue_free()
	await wait(2)

	# --- Triple Threat: first pin wins, and pins can be broken up ---
	var main = await start_match("triple", ["Human", "Human", "Human", "Off"])
	check(main.wrestlers.size() == 3 and main.rules != null, "Triple Threat has three wrestlers and its rules")
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	var p3: Wrestler = main.wrestlers[2]
	check(p1.team != p2.team and p2.team != p3.team and p1.team != p3.team, "everyone for themselves")
	check(p1.break_ups and p1.pins_allowed and p1.infinite_stocks, "break-ups on, pins count, nobody's put out")
	await wait_for_go(main)
	p3.global_position = Vector2(900, 470)
	await cover(p1, p2)
	check(p1.state == Wrestler.State.PINNING, "P1 covers P2")
	await wait(20)
	var broken := [false]
	p1.hold_broken_up.connect(func(_by): broken[0] = true)
	var stomp: Dictionary = Wrestler.MOVES["stomp"]
	p1.receive_hit(stomp, p3)
	check(broken[0] and p1.state != Wrestler.State.PINNING and p2.state != Wrestler.State.PINNED,
			"P3 hits P1 off the pin (p1 %s, p2 %s)" % [p1.state, p2.state])
	check("BREAKS IT UP" in main.last_message, "...BREAKS IT UP! (%s)" % main.last_message)
	check(not main._game_over, "the match goes on")
	await wait(90)
	# This time nobody stops it.
	await cover(p1, p2)
	await play_out(main, 6.0)
	check(main._game_over and main.message.text.begins_with(main._display_name(p1)) and "PINFALL" in main.message.text,
			"first pin wins it: %s" % main.message.text.split("\n")[0])
	check(p3.state != Wrestler.State.OUT and p2.state != Wrestler.State.OUT, "nobody was put out")

	# --- A CPU runs over and breaks up the pin ---
	main = await start_match("triple", ["Human", "Human", "CPU Hard", "Off"])
	p1 = main.wrestlers[0]; p2 = main.wrestlers[1]; p3 = main.wrestlers[2]
	await wait_for_go(main)
	p3.global_position = Vector2(1000, 470)
	p3.depth = 0.0
	await cover(p1, p2)
	broken[0] = false
	p1.hold_broken_up.connect(func(by): broken[0] = by == p3)
	var n := 0
	while not broken[0] and not main._game_over and n < 300:
		await wait(1); n += 1
	check(broken[0] and not main._game_over, "a Hard CPU breaks up the pin (%.1fs)" % (n / 60.0))

	# --- Tornado Tag: all four in, the partner breaks it up, a pin wins it for the team ---
	settings.partners_together = false  # P1 & P3 vs P2 & P4.
	main = await start_match("tornado", ["Human", "Human", "Human", "Human"])
	p1 = main.wrestlers[0]; p2 = main.wrestlers[1]; p3 = main.wrestlers[2]
	var p4: Wrestler = main.wrestlers[3]
	check(p1.team == p3.team and p2.team == p4.team and p1.team != p2.team, "Tornado Tag: two teams of two")
	await wait_for_go(main)
	var apron := 0
	for w: Wrestler in main.wrestlers:
		if w.state == Wrestler.State.APRON: apron += 1
	check(apron == 0 and p1.break_ups, "all four are in the ring, nobody on the apron")
	p3.global_position = Vector2(300, 470); p4.global_position = Vector2(1000, 470)
	await cover(p1, p2)
	broken[0] = false
	p1.hold_broken_up.connect(func(by): broken[0] = by == p4)
	p1.receive_hit(stomp, p4)
	check(broken[0] and p1.state != Wrestler.State.PINNING, "P2's partner breaks up the pin")
	await wait(90)
	await cover(p1, p2)
	await play_out(main, 6.0)
	check(main._game_over and main.message.text.begins_with(main._team_name(p1.team)) and "WIN BY PINFALL" in main.message.text,
			"a pin wins it for the team: %s" % main.message.text.split("\n")[0])

	# --- CPUs play them to a finish ---
	for type in ["triple", "fatal4", "tornado"]:
		var slots := ["CPU Hard", "CPU Normal", "CPU Normal", "Off" if type == "triple" else "CPU Hard"]
		main = await start_match(type, slots, true)
		var breaks := [0]
		for w: Wrestler in main.wrestlers:
			w.hold_broken_up.connect(func(_by): breaks[0] += 1)
		await wait_for_go(main)
		var t := await play_out(main, 600.0)
		var out := 0
		for w: Wrestler in main.wrestlers:
			if w.state == Wrestler.State.OUT: out += 1
		check(main._game_over and out == 0, "CPU %s finishes on the first fall (%.0fs, %d break-ups): %s"
				% [settings.MATCH_NAMES[type], t, breaks[0], main.message.text.split("\n")[0]])

	print("FAILS: %d" % fails)
	quit(1 if fails > 0 else 0)
