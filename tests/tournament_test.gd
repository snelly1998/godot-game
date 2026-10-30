extends SceneTree
# Four players and Tournament mode: Players 3 and 4's controls, controllers
# going to the human players in order, character select for four, the
# bracket (seeding, winners going through, skipping CPU bouts, the champion)
# and a tournament bout in the match. Run from this folder with:
#   godot --headless -s tests/tournament_test.gd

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

func pad_device(action: String) -> int:
	for e in InputMap.action_get_events(action):
		if e is InputEventJoypadButton:
			return e.device
	return -99

func _run() -> void:
	await process_frame  # Let GameSettings._ready() make the P3/P4 controls.
	# Players 3 and 4 have controls: Player 2's buttons, no keys.
	check(InputMap.has_action("p3_attack") and InputMap.has_action("p4_finisher"), "p3_ and p4_ actions exist")
	check(settings.pad_names(2, "attack") == "A" and settings.key_names(3, "attack") == "-", "P3/P4: pad buttons, no keys")

	# Controllers go to the human players in order.
	settings.mode = settings.Mode.VS
	settings.match_type = "standard"
	settings.slots.assign(["Human", "CPU Normal", "Human", "Off"])
	settings.pads.assign([0, 1, 2, 3])
	settings.apply_pad_mapping()
	check(pad_device("p1_jump") == 0 and pad_device("p3_jump") == 1, "P1 and P3 playing: P3 is on the second pad")
	settings.swap_pads()
	settings.apply_pad_mapping()
	check(pad_device("p1_jump") == 1 and pad_device("p3_jump") == 0, "Pads swaps them")
	settings.slots.assign(["Human", "Human", "Human", "Human"])
	settings.pads.assign([0, 1, 2, 3])
	settings.apply_pad_mapping()
	check(pad_device("p4_jump") == 3, "four players: P4 is on the fourth pad")
	check(settings.active_slots().size() == 4, "four slots in the match")

	# Character select: all four pick at once.
	settings.characters.assign(["hank", "hank", "hank", "hank"])
	var select = load("res://scenes/character_select.tscn").instantiate()
	select.match_scene = ""
	root.add_child(select)
	await wait(2)
	check(select._players.size() == 4 and select._compact, "four panels on character select")
	await tap("p3_right"); await tap("p3_attack")
	await tap("p4_right"); await tap("p4_right"); await tap("p4_attack")
	await tap("p1_attack")
	check(not select._starting, "P2 hasn't picked: no match yet")
	await tap("p2_attack")
	check(select._starting, "everyone picked: the match starts")
	check(settings.characters[2] == Roster.ids()[1] and settings.characters[3] == Roster.ids()[2], "P3 and P4's picks saved (%s)" % [settings.characters])
	select.queue_free()
	await wait(2)

	# A four-way match: P3 and P4 read their own controls.
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.wrestlers.size() == 4 and main.wrestlers[2].player_prefix == "p3_" and main.wrestlers[2].brain == null, "P3 is a human on p3_ controls")
	check(main.wrestlers[3].tag == "P4", "P4's tag")
	main.queue_free()
	await wait(2)

	# The bracket: 8 entrants, P1 and P3 can't meet before the final.
	settings.mode = settings.Mode.TOURNAMENT
	settings.slots.assign(["Human", "Off", "Human", "Off"])
	settings.characters.assign(["hank", "duke", "rayo", "boulder"])
	settings.tournament_size = 8
	settings.tournament_match = "standard"
	settings.tournament_cpu = "CPU Hard"
	var t: Tournament = Tournament.create(settings)
	check(t.entrants.size() == 8 and t.rounds.size() == 3, "8 entrants, 3 rounds")
	check(t.entrants[0]["slot"] == 0 and t.entrants[4]["slot"] == 2, "P1 and P3 in different halves")
	var names := {}
	for e in t.entrants:
		names[e["character"]] = true
	check(names.size() == 8, "nobody's in it twice")
	check(t.has_human() and not t.is_final(), "first bout has Player 1 in it")
	var lineup: Array[Dictionary] = t.bout_lineup()
	check(lineup[0]["slot"] == 0 and lineup[0]["level"] == "" and lineup[1]["level"] == "hard", "bout lineup: P1 vs a Hard CPU")
	t.report(0)
	check(t.rounds[1][0][0] == 0 and t.bout == 1, "the winner goes through to the semi-finals")
	t.simulate()
	check(t.rounds[1][0][1] >= 0, "a skipped CPU bout fills the next slot")
	while not t.is_over():
		t.simulate()
	check(t.champion >= 0 and t.alive(t.champion), "a champion at the end (%s)" % t.entrant_name(t.champion))
	check(Tournament.one_on_one_types().find("tag") == -1, "no tag matches as bouts")

	# A bout in the match: P3 on the first wrestler, winners reported.
	settings.tournament_size = 4
	t = Tournament.create(settings)
	t.report(t.current()[0])  # P1 goes through.
	settings.tournament = t
	check(t.has_human() and t.entrants[t.current()[0]]["slot"] == 2, "second bout: P3's")
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.tournament_scene = ""
	root.add_child(main)
	await wait(2)
	check(main.tournament == t and main.p1.player_prefix == "p3_" and main.p1.tag == "P3", "P3 is the first wrestler out, on p3_")
	check(main.p2.brain != null, "against a CPU")
	main._end_match(main.p1, "PINFALL")
	await create_timer(6.0).timeout
	check(t.stage == 1 and t.rounds[1][0][1] == t.rounds[0][1][0], "P3 goes through to the final")
	check(t.is_final(), "the final's next")
	main.queue_free()
	await wait(2)

	# The bracket screen, then the champion.
	var bracket = load("res://scenes/bracket.tscn").instantiate()
	bracket.match_scene = ""
	root.add_child(bracket)
	await wait(2)
	check(bracket._buttons.get_child_count() >= 2 and (bracket._buttons.get_child(0) as Button).text == "FIGHT!", "bracket: FIGHT! for the final")
	bracket.queue_free()
	await wait(2)
	t.report(t.current()[0])
	bracket = load("res://scenes/bracket.tscn").instantiate()
	root.add_child(bracket)
	await wait(2)
	check(t.is_over() and (bracket._buttons.get_child(0) as Button).text == "Run it back", "champion screen")
	bracket.queue_free()
	settings.tournament = null
	settings.mode = settings.Mode.VS
	settings.slots.assign(["Human", "Human", "Off", "Off"])

	print("\n%d failures" % fails)
	quit(1 if fails > 0 else 0)
