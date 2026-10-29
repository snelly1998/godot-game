extends SceneTree
# Checks the referee's count-out (scripts/count_out.gd), pins only counting
# in the ring in standard matches, and the Falls Count Anywhere and Hardcore
# match types. Run with:
#   godot --headless --fixed-fps 60 -s tests/count_out_test.gd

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
	while not main._started:
		await wait(1)
	return main

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func floor_y(main) -> float:
	return main.get_node("Gameplay/Floor").global_position.y

## Out on the floor to the right of the ring.
func put_outside(main, w: Wrestler, extra := 0.0) -> void:
	var ring: StageBlock = main.ring
	w.global_position = Vector2(ring.global_position.x + ring.width / 2.0 + 120.0 + extra, floor_y(main) - 1.0)
	w.depth = 0.0
	w.velocity = Vector2.ZERO

## Standing in the middle of the ring.
func put_inside(main, w: Wrestler, x := 0.0) -> void:
	var ring: StageBlock = main.ring
	w.global_position = Vector2(ring.global_position.x + x, ring.global_position.y - 1.0)
	w.depth = 0.0
	w.velocity = Vector2.ZERO

## Lay `w` out right next to `by`, then have Player 1 go for the cover.
func cover(main, by: Wrestler, w: Wrestler) -> void:
	w.global_position = Vector2(by.global_position.x + 50.0, by.global_position.y)
	w.depth = by.depth
	by.facing = 1
	w.percent = 120.0
	w._knock_down(true, Vector2.ZERO)
	w._down_left = 8.0
	await wait(40)
	Input.action_press("p1_down")
	await tap("p1_grab")
	Input.action_release("p1_down")

## Player 1 picks up a chair and swings it at `w`.
func chair_shot(main, by: Wrestler, w: Wrestler) -> void:
	for it in main.get_tree().get_nodes_in_group("items"):
		it.queue_free()
	put_inside(main, by, -60.0)
	put_inside(main, w, 300.0)
	by.facing = 1
	await wait(5)
	main.spawn_item(Item.Kind.CHAIR, by.global_position + Vector2(15.0, -1.0), 0.0)
	await wait(30)
	await tap("p1_grab")
	await wait(30)
	w.global_position = by.global_position + Vector2(55.0, 0.0)
	w.depth = by.depth
	w.facing = -1
	await wait(3)
	await tap("p1_attack")
	await wait(40)

func seconds(n: float) -> int:
	return int(n * 60.0)

func _run() -> void:
	settings.stocks = 1
	settings.interference = 0
	settings.managers_on = false  # (A manager's ref distraction would stop the pins and counts.)
	var count_to := CountOut.COUNT_TO * CountOut.COUNT_TIME

	# --- Pins only in the ring ---
	var main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	var p1: Wrestler = main.wrestlers[0]
	var p2: Wrestler = main.wrestlers[1]
	check(main.count_out != null and p1.pins_in_ring, "standard: a count-out ref, and pins only in the ring")
	put_outside(main, p1)
	await wait(10)
	await cover(main, p1, p2)
	check(p1.state != Wrestler.State.PINNING, "no cover out on the floor (state %d)" % p1.state)
	check("IN THE RING" in main.message.text, "the player's told why: %s" % main.message.text)
	put_inside(main, p1, -100.0)
	await wait(10)
	await cover(main, p1, p2)
	check(p1.state == Wrestler.State.PINNING, "a cover in the ring counts")

	# --- The count-out ---
	main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	put_inside(main, p1)
	put_outside(main, p2)
	await wait(seconds(4.0))
	var n: int = main.count_out.number_now()
	check(n == 3 and p2.count_out == 3 and p1.count_out == 0, "the ref counts the one outside (%d, %d)" % [n, p2.count_out])
	put_inside(main, p2, 120.0)
	await wait(10)
	check(main.count_out.number_now() == 0 and p2.count_out == 0, "back in the ring stops the count")
	put_outside(main, p2)
	await wait(seconds(count_to + 1.0))
	check(main._game_over and "COUNT-OUT" in main.message.text, "stay out for 10 and you lose: %s" % main.message.text.split("\n")[0])
	check(p2.state == Wrestler.State.OUT and p1.state != Wrestler.State.OUT, "the one outside is counted out")

	# Both out there at 10: no double count-out, he starts again.
	main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	put_outside(main, p1)
	put_outside(main, p2, 80.0)
	await wait(seconds(count_to + 0.5))
	check(not main._game_over and main.count_out.number_now() < 3, "both outside at 10: the ref starts the count again")

	# --- Iron Man: a count-out's a fall ---
	main = await start_match("iron", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	put_inside(main, p1)
	put_outside(main, p2)
	await wait(seconds(count_to + 0.5))
	check(main.rules._falls[p1.team] == 1 and not main._game_over, "Iron Man: a count-out is a fall (%s)" % str(main.rules._falls))

	# --- Tag team: the partner on the apron isn't counted ---
	main = await start_match("tag", ["Human", "Human", "Human", "Human"])
	var legal: Wrestler = main.wrestlers[0]
	var apron: Wrestler = main.wrestlers[0].partner
	check(apron.state == Wrestler.State.APRON, "tag: a partner on the apron")
	await wait(seconds(3.0))
	check(main.count_out.number_now() == 0, "nobody counted with partners on the apron")
	put_outside(main, legal)
	await wait(seconds(2.5))
	check(main.count_out.number_now() == 2 and apron.count_out == 0, "the legal man's counted (%d)" % main.count_out.number_now())

	# --- No count-outs (and pins anywhere) in the hardcore matches ---
	for type in ["nhb", "staple", "barbed", "fca", "hardcore", "backstage", "shed", "chamber"]:
		main = await start_match(type, ["Human", "Human", "Off", "Off"])
		check(main.count_out == null and not main.wrestlers[0].pins_in_ring, "%s: no count-outs, pins anywhere" % type)
	for type in ["triple", "tencount", "cage", "casket", "tapout"]:
		main = await start_match(type, ["Human", "Human", "Human" if type == "triple" else "Off", "Off"])
		check(main.count_out == null, "%s: no count-outs" % type)

	# --- Falls Count Anywhere ---
	main = await start_match("fca", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	check(main.rules != null and p1.pins_allowed and not p1.rope_breaks, "Falls Count Anywhere: pins count, no rope breaks")
	check(p1.get_meta("exit", Vector2.INF) == Vector2(640.0, main.walls.position.y), "the gate behind the ring goes backstage")
	put_outside(main, p1)
	await wait(10)
	await cover(main, p1, p2)
	check(p1.state == Wrestler.State.PINNING, "a cover out on the floor")
	await wait(seconds(8.0))
	check(main._game_over and "PINFALL" in main.message.text, "falls count anywhere: %s" % main.message.text.split("\n")[0])
	main = await start_match("fca", ["Human", "Human", "Off", "Off"])
	main.rules.go_through(main.wrestlers[0])
	check(main.rules.backstage, "Falls Count Anywhere goes backstage too")

	# --- Hardcore ---
	main = await start_match("hardcore", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	var weapons := 0
	for it in main.get_tree().get_nodes_in_group("items"):
		if (it as Item).is_weapon():
			weapons += 1
	check(weapons >= 6 and not p1.rope_breaks and p1.pins_allowed, "Hardcore: weapons everywhere (%d), no rope breaks" % weapons)
	check(Career.HARDCORE_MATCH == "hardcore", "the Career's Hardcore title is fought in a Hardcore match")

	# --- CPUs beat the count, and count you out ---
	main = await start_match("standard", ["Human", "CPU Normal", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	put_outside(main, p1, 300.0)
	p1.depth = 300.0
	put_outside(main, p2)
	var cpu_back := false
	for i in seconds(count_to + 2.0):
		p1._invincible_left = 0.5  # (So the CPU can't just beat them out there.)
		await wait(1)
		if CountOut.on_ring(p2) and main.count_out.number_now() < CountOut.COUNT_TO:
			cpu_back = true
		if main._game_over:
			break
	check(cpu_back, "the CPU gets back in the ring before 10")
	check(main._game_over and p1.state == Wrestler.State.OUT and "COUNT-OUT" in main.message.text,
			"and the player outside is counted out: %s" % main.message.text.split("\n")[0])

	# --- DQs: a weapon shot under standard rules ---
	main = await start_match("standard", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	await chair_shot(main, p1, p2)
	check("WEAPON" in main.message.text or "DQ" in main.message.text or "DISQUALIFIED" in main.message.text or main._game_over,
			"picking up a chair warns you, then the shot lands")
	await wait(seconds(1.5))
	check(main._game_over and "DISQUALIFICATION" in main.message.text and p1.state == Wrestler.State.OUT,
			"a chair shot in a standard match is a DQ: %s" % main.message.text.split("\n")[0])
	main = await start_match("standard", ["Human", "CPU Normal", "Off", "Off"])
	check(main.wrestlers[1].brain.no_weapons, "CPUs leave weapons alone where they're a DQ")
	main = await start_match("iron", ["Human", "Human", "Off", "Off"])
	p1 = main.wrestlers[0]
	p2 = main.wrestlers[1]
	await chair_shot(main, p1, p2)
	await wait(seconds(1.5))
	check(main.rules._falls[p2.team] == 1 and not main._game_over, "Iron Man: a DQ is a fall for the other side (%s)" % str(main.rules._falls))
	for type in ["hardcore", "fca"]:
		main = await start_match(type, ["Human", "Human", "Off", "Off"])
		p1 = main.wrestlers[0]
		p2 = main.wrestlers[1]
		await chair_shot(main, p1, p2)
		await wait(seconds(1.5))
		check(not main._game_over and p2.percent > 0.0, "%s: no DQ for a chair shot (%.0f%%)" % [type, p2.percent])

	print("count_out_test: %s (%d failed)" % ["ALL PASS" if fails == 0 else "FAILURES", fails])
	quit(1 if fails else 0)
