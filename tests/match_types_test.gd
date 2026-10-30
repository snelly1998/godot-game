extends SceneTree
# Checks the Tag Team, Over the Top and Cash Grab match types: the rules
# (tags, over-the-top eliminations, pulling down the briefcase) and that CPUs
# can play each one to a finish. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/match_types_test.gd
# (--fixed-fps runs the CPU matches as fast as the computer can.)

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(3)
	Input.action_release(action)
	await wait(2)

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

## Let the CPUs play until somebody wins (or time runs out). Returns seconds taken.
func play_out(main, max_seconds: float) -> float:
	var frames := 0
	while not main._game_over and frames < int(max_seconds * 60):
		await wait(1)
		frames += 1
	return frames / 60.0

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.interference = 0  # Run-ins have their own test; here they'd only make CPU matches run long.
	settings.managers_on = false  # (Managers distracting the ref would hold up the pins.)
	settings.stocks = 2
	settings.partners_together = false

	# --- Tag team rules ---
	var main = await start_match("tag", ["Human", "CPU Easy", "Off", "CPU Easy"])
	check(main.wrestlers.size() == 4, "tag team has 4 wrestlers (%d)" % main.wrestlers.size())
	var p1: Wrestler = main.wrestlers[0]
	var p3: Wrestler = main.wrestlers[2]
	check(p3.state == Wrestler.State.APRON and p1.partner == p3, "Player 3 starts on the apron as Player 1's partner")
	check(p1.team == p3.team and p1.team != main.wrestlers[1].team, "P1 & P3 vs P2 & P4")
	check(main.wrestlers[3].state == Wrestler.State.APRON, "Player 4 waits on the other apron")
	await wait_for_go(main)
	# Freeze the other team so they don't interfere.
	for w in [main.wrestlers[1], main.wrestlers[3]]:
		w.can_act = false
		w.global_position = Vector2(900, 470)
	# Hitting your partner does nothing.
	check(not p1.is_foe(p3) and p1.is_foe(main.wrestlers[1]), "partners aren't foes")
	p1.global_position = Vector2(p1.apron_spot().x + 40.0, 470)
	p1.depth = Wrestler.APRON_DEPTH + 10.0  # The back corner, where the partner holds the tag rope.
	await wait(5)
	check(p1.can_tag(), "next to our corner: can tag")
	var tags := [0]
	main.tag_made.connect(func(_a, _b): tags[0] += 1)
	await tap("p1_grab")
	check(p1.state == Wrestler.State.APRON, "P1 tagged out onto the apron")
	await wait(60)
	check(p3.state != Wrestler.State.APRON and p3.is_in_play() and p3.global_position.x > p1.global_position.x + 30.0,
			"P3 came over the ropes into the ring (x %.0f)" % p3.global_position.x)
	check(tags[0] == 1, "tag_made signal fired")
	p1.percent = 40.0
	await wait(60)
	check(p1.percent < 40.0, "resting on the apron heals a little (%.1f%%)" % p1.percent)
	# A KO brings the partner in, and the KO'd one comes back on the apron.
	p3._lose_stock()
	await wait(2)
	check(p1.is_in_play(), "losing a stock brings the partner in (hot tag)")
	await wait(80)
	check(p3.state == Wrestler.State.APRON and p3.stocks == 1, "...and the KO'd one respawns on the apron (stocks %d)" % p3.stocks)

	# Pinning the legal man takes a stock off their team.
	var foe: Wrestler = main.wrestlers[1]
	for w: Wrestler in main.wrestlers:
		w.storm_ins = false  # (No partner climbing in to save it.)
	foe.can_act = true
	foe.brain = null
	foe.global_position = Vector2(600, 470)
	p1.global_position = Vector2(560, 470)
	foe.depth = 0.0; p1.depth = 0.0
	await wait(5)
	foe._knock_down(true, Vector2.ZERO)
	foe._down_left = 5.0
	await wait(40)
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")
	check(p1.state == Wrestler.State.PINNING, "pin the legal man")
	foe.can_act = false  # No kicking out.
	var foe_stocks := foe.stocks
	await wait(400)  # The ref gets there, then a steady 3-second count.
	check(foe.stocks == foe_stocks - 1, "a pinfall takes a stock off the legal man (%d -> %d)" % [foe_stocks, foe.stocks])

	# --- CPU tag team to a finish ---
	settings.stocks = 1
	main = await start_match("tag", ["CPU Hard", "CPU Hard", "CPU Normal", "CPU Normal"], true)
	await wait_for_go(main)
	var tag_count := [0]
	main.tag_made.connect(func(_a, _b): tag_count[0] += 1)
	var t := await play_out(main, 900.0)  # Slower pin counts and rope crawls make it longer.
	check(main._game_over, "CPU tag match finishes (%.0fs, %d tags): %s" % [t, tag_count[0], main.message.text.split("\n")[0]])

	# --- Over the Top rules ---
	settings.rumble_entrants = 4
	settings.rumble_cpu = "CPU Easy"
	main = await start_match("rumble", ["Human", "CPU Easy", "Off", "Off"])
	main.rumble_interval = 2.0
	main._rumble_timer = 2.0
	check(main.wrestlers.size() == 2 and main._rumble_queue.size() == 2, "Over the Top starts with 2, 2 more to come")
	await wait_for_go(main)
	var entered := [0]
	main.entrant_entered.connect(func(_w, _n): entered[0] += 1)
	await wait(int(2.5 * 60))
	check(main.wrestlers.size() == 3 and entered[0] == 1, "an entrant comes out on the timer (%d)" % main.wrestlers.size())
	p1 = main.wrestlers[0]
	# Rolling out under the ropes is safe.
	for w in main.wrestlers.slice(1):
		w.can_act = false
		w.global_position = Vector2(760, 470)
		w.state = Wrestler.State.NORMAL  # Let go of us if they had us in a grab or hold,
		w._held = null                   # or they'd drag us back over to them.
		w._hold_target = null
	p1.global_position = Vector2(p1.ring.rope_left() + 30.0, 470)
	p1._holder = null
	p1.state = Wrestler.State.NORMAL  # (In case the CPU just knocked us down.)
	p1._set_lying(false)
	p1.velocity = Vector2.ZERO
	await wait(5)
	Input.action_press("p1_left")
	await wait(50)
	Input.action_release("p1_left")
	await wait(60)
	check(p1.global_position.y > 600.0 and p1.state != Wrestler.State.OUT, "rolling under the ropes to the floor doesn't eliminate you (%s at %s, %s, %d in)" % [p1.character, p1.global_position, Wrestler.State.keys()[p1.state], main.wrestlers.size()])
	# Back in, then get launched over the top rope.
	p1.global_position = Vector2(p1.ring.rope_left() + 60.0, 470)
	p1.velocity = Vector2.ZERO
	await wait(20)
	var hit := {"type": "strike", "damage": 10.0, "base_knockback": 900.0, "knockback_growth": 0.0, "angle": 35.0}
	var thrower: Wrestler = main.wrestlers[1]
	thrower.facing = -1
	var gone := [0]
	main.wrestler_eliminated.connect(func(_w): gone[0] += 1)
	p1.receive_hit(hit, thrower)
	await wait(120)
	check(p1.state == Wrestler.State.OUT and gone[0] == 1, "over the top rope onto the floor: eliminated (state %d)" % p1.state)
	check(not main._game_over, "no winner while entrants are still to come")

	# --- CPU Over the Top to a finish ---
	settings.rumble_entrants = 6
	settings.rumble_cpu = "CPU Normal"
	main = await start_match("rumble", ["CPU Hard", "CPU Normal", "Off", "Off"], true)
	main.rumble_interval = 8.0
	main._rumble_timer = 8.0
	await wait_for_go(main)
	t = await play_out(main, 450.0)
	var outs := 0
	for w in main.wrestlers:
		if w.state == Wrestler.State.OUT: outs += 1
	check(main._game_over and main.wrestlers.size() == 6 and outs == 5,
			"CPU Over the Top finishes (%.0fs, %d entrants, %d out): %s" % [t, main.wrestlers.size(), outs, main.message.text.split("\n")[0]])

	# --- Cash Grab rules ---
	main = await start_match("cash", ["Human", "CPU Easy", "Off", "Off"])
	await wait_for_go(main)
	main.wrestlers[1].can_act = false
	main.wrestlers[1].global_position = Vector2(900, 470)
	check(main.briefcase != null, "the briefcase hangs over the ring")
	var ladder: Item = null
	for i in 240:
		await wait(1)
		for node in get_nodes_in_group("items"):
			if (node as Item).kind == Item.Kind.LADDER and (node as Item).is_standing():
				ladder = node
		if ladder: break
	check(ladder != null and absf(ladder.global_position.x - main.briefcase.global_position.x) < Wrestler.BRIEFCASE_REACH,
			"a ladder drops in under the briefcase")
	p1 = main.wrestlers[0]
	p1.global_position = Vector2(ladder.global_position.x - 60.0, 470)
	await wait(10)
	await tap("p1_jump")
	check(p1.state == Wrestler.State.CLIMBING, "climb the ladder")
	Input.action_press("p1_up")
	await wait(120)
	Input.action_release("p1_up")
	check(p1.can_reach_briefcase(), "at the top, the briefcase is in reach")
	var won := [0]
	main.briefcase_won.connect(func(_w): won[0] += 1)
	Input.action_press("p1_grab")
	await wait(50)
	check(p1.briefcase_pull > 0.5 and p1.is_reaching(), "holding grab pulls at it (%.2fs)" % p1.briefcase_pull)
	# A punch from someone on the other leg knocks you off and resets it.
	var rival: Wrestler = main.wrestlers[1]
	rival.global_position = Vector2(ladder.global_position.x + 60.0, 470)
	rival.can_act = true
	rival.brain = CpuBrain.new("bag")
	rival._start_climbing(ladder)
	rival.global_position.y = ladder.top_y() + 20.0
	rival.facing = -1
	var before_pull := p1.briefcase_pull
	p1.receive_hit(Wrestler.LADDER_PUNCH, rival)
	check(p1.state != Wrestler.State.CLIMBING and p1.briefcase_pull == 0.0 and before_pull > 0.0, "getting hit on the ladder knocks you off and resets the pull")
	Input.action_release("p1_grab")
	await wait(90)
	# Climb back up and finish the job.
	rival.ladder = null
	rival.state = Wrestler.State.NORMAL
	rival.global_position = Vector2(1000, 470)
	rival.can_act = false
	p1.global_position = Vector2(ladder.global_position.x - 60.0, 470)
	p1.velocity = Vector2.ZERO
	p1.depth = 0.0
	await wait(30)
	await tap("p1_jump")
	Input.action_press("p1_up")
	await wait(120)
	Input.action_release("p1_up")
	Input.action_press("p1_grab")
	await wait(int(Wrestler.BRIEFCASE_PULL_TIME * 60) + 20)
	Input.action_release("p1_grab")
	check(won[0] == 1 and main._game_over and "BRIEFCASE" in main.message.text, "pull it down to win: \"%s\"" % main.message.text.split("\n")[0])

	# --- CPU Cash Grab to a finish, with four ---
	main = await start_match("cash", ["CPU Hard", "CPU Normal", "CPU Normal", "CPU Easy"], true)
	await wait_for_go(main)
	t = await play_out(main, 360.0)
	check(main._game_over and "BRIEFCASE" in main.message.text, "CPU Cash Grab finishes (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	# --- Standard with four (free-for-all) ---
	settings.stocks = 1
	main = await start_match("standard", ["CPU Hard", "CPU Normal", "CPU Normal", "CPU Hard"], true)
	await wait_for_go(main)
	check(main.wrestlers.size() == 4, "standard match with four")
	t = await play_out(main, 900.0)
	check(main._game_over, "4-way free-for-all finishes (%.0fs): %s" % [t, main.message.text.split("\n")[0]])

	settings.match_type = "standard"
	settings.slots[2] = "Off"
	settings.slots[3] = "Off"
	print("\n%d failed" % fails)
	quit(1 if fails > 0 else 0)
