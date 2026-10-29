extends SceneTree
# Wrestler archetypes (scripts/archetypes.gd): everyone has one, each one's
# own moves come out on the standard buttons, and the perks work: Giants'
# armor and being too big to lift, Powerhouses lifting them anyway, High
# Flyers' triple jump. Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/archetype_test.gd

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

func place(a1: String, a2: String) -> void:
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL; w.pose_override = ""
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w._no_sell_cooldown = 0.0; w._fired_up_left = 0.0; w.no_sell_chance = 0.0
		w.depth = 0.0; w.depth_velocity = 0.0; w._stun_left = 0.0; w._hitlag_left = 0.0
		w._held = null; w._holder = null; w.current_throw = ""; w.current_move = ""
		w._clear_buttons(); w.brain = null; w.has_finisher = false; w.set_meter(0.0)
	p1.archetype = a1; p2.archetype = a2
	p1.global_position = Vector2(600, 470); p2.global_position = Vector2(660, 470)
	p1.facing = 1; p2.facing = -1
	main._game_over = false
	for a in ["attack", "heavy", "grab", "finisher", "shield", "jump", "left", "right", "up", "down"]:
		Input.action_release("p1_" + a); Input.action_release("p2_" + a)
	await wait(20)

## Hold `dirs` and tap `button` for P1, then wait.
func press(button: String, dirs: Array = [], frames := 3) -> void:
	for d in dirs: Input.action_press("p1_" + d)
	Input.action_press("p1_" + button)
	await wait(frames)
	Input.action_release("p1_" + button)
	for d in dirs: Input.action_release("p1_" + d)

func _initialize() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.use_roster = false
	root.add_child(main)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	_run()

func _run() -> void:
	while not p1.can_act: await wait(1)

	# --- The data hangs together ---
	var no_arch := []
	for id in Roster.ORDER:
		if not Archetypes.ARCHETYPES.has(str(Roster.info(id).get("archetype", ""))):
			no_arch.append(id)
	check(no_arch.is_empty(), "every built-in wrestler has an archetype %s" % [no_arch])
	var bad := []
	for a in Archetypes.ORDER:
		for pair in Archetypes.own_moves(a):
			var std: String = pair[0]
			var own: String = pair[1]
			var throw := Wrestler.THROWS.has(own)
			if not (Wrestler.MOVES.has(own) or throw) or Wrestler.base_move(own) != std:
				bad.append("%s: %s is not a version of %s" % [a, own, std])
			elif throw and not WrestlerView.THROW_POSES.has(own):
				bad.append("%s has no thrower poses" % own)
			elif not throw and not WrestlerView.MOVE_FRAMES.has(own):
				bad.append("%s has no frame" % own)
			if not Archetypes.MOVE_NAMES.has(own):
				bad.append("%s has no move list name" % own)
	check(bad.is_empty(), "every archetype move is a real move with frames and a name %s" % [bad])
	check(Archetypes.guess({"weight": 1.6, "speed": 0.7, "jumps": 1}) == "giant", "a made-up 1.6-weight wrestler is guessed a Giant")
	check(Archetypes.guess({"weight": 0.8, "speed": 1.15, "jump": 1.08, "jumps": 3}) == "flyer", "a light triple jumper is guessed a High Flyer")
	var flyer := Wrestler.new()
	Roster.apply(flyer, "duke", false)
	check(flyer.archetype == "flyer" and flyer.max_jumps == 3, "Duke is a High Flyer with a triple jump")
	check(flyer.gravity < 1900.0, "and floats (gravity %.0f)" % flyer.gravity)
	flyer.free()

	# --- Their own moves on the standard buttons ---
	await place("cruiser", "")
	await press("attack", ["right"])
	check(p1.current_move == "spin_kick", "Cruiserweight: Side + Strike is a spinning heel kick (%s)" % p1.current_move)
	await wait(20)
	check(p2.percent > 0.0, "and it lands (%.1f%%)" % p2.percent)

	await place("", "")
	await press("attack", ["right"])
	check(p1.current_move == "big_boot", "no archetype: still the big boot (%s)" % p1.current_move)

	await place("bruiser", "")
	await press("heavy")
	check(p1.current_move == "discus_lariat", "Bruiser: Heavy is a discus lariat (%s)" % p1.current_move)

	await place("flyer", "")
	p2.global_position.x = 720.0
	await press("jump", [], 10)
	await wait(6)
	await press("attack")
	check(p1.current_move == "flying_crossbody", "High Flyer: Strike in the air is a crossbody (%s)" % p1.current_move)
	var downed := false
	for i in 90:
		await wait(1)
		downed = downed or p2.state == Wrestler.State.KNOCKDOWN
	check(downed, "and it flattens them")

	# --- Giants: armor ---
	await place("", "giant")
	p2.global_position.x = 640.0
	p2._start_move("lariat")
	await wait(4)
	p1._start_move("jab")
	await wait(10)
	check(p2.state == Wrestler.State.ATTACK and p2.current_move == "lariat", "a jab doesn't stop a Giant's lariat (%s)" % Wrestler.State.keys()[p2.state])
	check(p2.percent > 0.0, "but it still hurts a little (%.1f%%)" % p2.percent)

	await place("", "")
	p2.global_position.x = 640.0
	p2._start_move("lariat")
	await wait(4)
	p1._start_move("jab")
	await wait(10)
	check(p2.state != Wrestler.State.ATTACK, "anyone else's lariat is stopped by a jab")

	# --- Giants: too big to lift ---
	await place("technician", "giant")
	p1._start_holding(p2)
	await wait(12)
	await press("finisher")
	await wait(4)
	check(p1.current_throw == "" and p2.state != Wrestler.State.GRABBED, "a Technician can't gorilla press a Giant")
	check(p1.state == Wrestler.State.HITSTUN, "they shove them off")

	await place("powerhouse", "giant")
	p1._start_holding(p2)
	await wait(12)
	await press("finisher")
	await wait(4)
	check(p1.current_throw == "military_press", "a Powerhouse military presses a Giant (%s)" % p1.current_throw)
	await wait(120)

	await place("bruiser", "")
	p1._start_holding(p2)
	await wait(12)
	await press("heavy")
	await wait(4)
	check(p1.current_throw == "piledriver", "Bruiser: grab + Heavy is a piledriver (%s)" % p1.current_throw)
	await wait(120)

	# Aimed: hold a direction as you pick it and it lands that way.
	# Aimed: hold a direction as you pick it and it lands that way (a
	# suplex turns its back that way first, so it lands there too).
	for pick in [["bruiser", "heavy", "piledriver"], ["technician", "attack", "dragon_suplex"]]:
		await place(pick[0], "")
		p1._start_holding(p2)
		await wait(12)
		Input.action_press("p1_left")
		await press(pick[1])
		Input.action_release("p1_left")
		check(p1.current_throw == pick[2], "%s picked (%s)" % [pick[2], p1.current_throw])
		await wait(120)
		var dx := p2.global_position.x - p1.global_position.x
		check(dx < 0.0, "%s aimed left lands on the left (%.0f)" % [pick[2], dx])

	print("ALL PASS" if fails == 0 else "%d FAILED" % fails)
	quit(1 if fails else 0)
