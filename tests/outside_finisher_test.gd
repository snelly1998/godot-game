extends SceneTree
# Finishers hit outside the ring: ones that work the ropes throw them in
# first, and top-rope dives get a ladder brought over (by the ref, or with
# no ref by whoever's doing it). Run from this folder with:
#   godot --headless --fixed-fps 60 -s tests/outside_finisher_test.gd

var fails := 0
var settings
var main
var p1: Wrestler
var p2: Wrestler

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func tap(action: String) -> void:
	Input.action_press(action)
	await wait(2)
	Input.action_release(action)
	await wait(1)

func start_match(type: String) -> void:
	for c in root.get_children():
		if c.name != "GameSettings": c.queue_free()
	await wait(2)
	settings.mode = settings.Mode.VS
	settings.match_type = type
	settings.slots[0] = "Human"
	settings.slots[1] = "Human"
	settings.slots[2] = "Off"
	settings.slots[3] = "Off"
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(1)
	p1 = main.get_node("Gameplay/Player1"); p2 = main.get_node("Gameplay/Player2")
	while not main._started: await wait(1)

func place(a: Vector2, b: Vector2, z: float) -> void:
	for it in root.get_tree().get_nodes_in_group("items"):
		it.queue_free()
	for w in [p1, p2]:
		w.velocity = Vector2.ZERO; w.state = Wrestler.State.NORMAL
		w._set_lying(false); w._tumbling = false; w._invincible_left = 0.0
		w.percent = 0.0; w.depth = z; w.depth_velocity = 0.0
	p1.global_position = a; p2.global_position = b
	p1.facing = 1 if b.x > a.x else -1; p2.facing = -p1.facing
	await wait(20)

func ladders() -> Array:
	var list := []
	for it in root.get_tree().get_nodes_in_group("items"):
		if it.kind == Item.Kind.LADDER:
			list.append(it)
	return list

## Throw `id` from a, b on line z. Returns what happened.
func run_finisher(id: String, a: Vector2, b: Vector2, z: float) -> Dictionary:
	await place(a, b, z)
	p1.finisher = id
	p1.has_finisher = true
	var got := {"started": false, "in_ring": false, "ladder": false, "top": 9999.0, "impact": false,
			"stray": false, "frames": 0}
	var on_start := func(_n):
		got["started"] = true
		got["in_ring"] = p1._in_ring(p1) and p1._in_ring(p2)
		for l in ladders():
			got["ladder"] = got["ladder"] or l.is_standing()
	var on_impact := func(_n): got["impact"] = true
	p1.finisher_started.connect(on_start)
	p1.finisher_impact.connect(on_impact)
	await tap("p1_finisher")
	var n := 0
	while p1.state != Wrestler.State.FINISHER and n < 30: await wait(1); n += 1
	var w: Rect2 = p1.walls.abs()
	while p1.state == Wrestler.State.FINISHER and n < 1800:
		await wait(1); n += 1
		got["top"] = minf(got["top"], p1.global_position.y)
		for x in [p1, p2]:
			if x.global_position.x < w.position.x or x.global_position.x > w.end.x \
					or x.depth < w.position.y or x.depth > w.end.y:
				got["stray"] = true
	got["frames"] = n
	got["down"] = p2.state == Wrestler.State.KNOCKDOWN
	p1.finisher_started.disconnect(on_start)
	p1.finisher_impact.disconnect(on_impact)
	await wait(30)
	return got

func _initialize() -> void:
	settings = root.get_node_or_null("GameSettings")
	if settings == null:
		settings = load("res://scripts/game_settings.gd").new()
		settings.name = "GameSettings"
		root.add_child(settings)
	_run()

func _run() -> void:
	settings.stocks = 1
	var ring_ids := []
	var ladder_ids := []
	for id in Finishers.TIMELINES:
		match Finishers.outside_need(Finishers.TIMELINES[id]):
			"ring": ring_ids.append(id)
			"ladder": ladder_ids.append(id)
	check(ring_ids.size() >= 4 and ladder_ids.size() >= 4, "finishers sort into ring %s and ladder %s" % [ring_ids, ladder_ids])
	check(Finishers.outside_need(Finishers.TIMELINES["ice_cold_stunner"]) == "", "a stunner needs nothing")

	# The ladder version climbs a lot higher.
	var show := Finishers.on_ladder(Finishers.TIMELINES["diamond_elbow"], 240.0)
	var top := 0.0
	for key in show["attacker"]:
		if key[2] == "perch": top = key[1].y
	check(absf(top + 240.0) < 1.0, "on a ladder the perch is up at the top of it (%.0f)" % top)
	# Pointing to the sky (or a taunt) up there stays up there, right until the leap.
	for id in ladder_ids:
		var keys: Array = Finishers.on_ladder(Finishers.TIMELINES[id], 240.0)["attacker"]
		var perched := false
		var dips := []
		var high := 0.0
		for key in keys:
			if key[2] == "rise":
				break
			if key[2] == "perch":
				perched = true
				high = key[1].y
			elif perched and key[1].y > high + 1.0:
				dips.append("%s %.0f" % [key[2], key[1].y])
		check(perched and dips.is_empty(), "%s stays on top of the ladder before the leap %s" % [id, dips])

	await start_match("standard")
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	var spots := [[Vector2(120, floor_y), Vector2(180, floor_y), 0.0], [Vector2(420, floor_y), Vector2(480, floor_y), 410.0],
			[Vector2(1160, floor_y), Vector2(1100, floor_y), -200.0]]
	for id in ring_ids:
		for s in spots:
			var r: Dictionary = await run_finisher(id, s[0], s[1], s[2])
			check(r["started"] and r["in_ring"] and r["impact"] and r["down"] and not r["stray"],
					"%s from the floor at %s: thrown in, then it plays in the ring %s" % [id, s[0], r])
	for id in ladder_ids:
		for s in spots:
			var r: Dictionary = await run_finisher(id, s[0], s[1], s[2])
			check(r["started"] and r["ladder"] and r["impact"] and r["down"] and not r["stray"]
					and r["top"] < floor_y - 120.0,
					"%s from the floor at %s: the ref brings a ladder and they dive off it %s" % [id, s[0], r])
			check(main.referee._mode == "" and main.referee._run == null, "the ref's done with the ladder")
	# In the ring nothing changes.
	var r: Dictionary = await run_finisher("diamond_elbow", Vector2(560, 470), Vector2(620, 470), 0.0)
	check(r["started"] and r["in_ring"] and not r["ladder"] and r["down"] and ladders().is_empty(), "in the ring it's off the turnbuckle as always")

	# No ref (Ten Count): they go and get the ladder themselves.
	await start_match("tencount")
	check(main.referee == null, "Ten Count has no ref")
	r = await run_finisher("clover_splash", Vector2(120, floor_y), Vector2(180, floor_y), 0.0)
	check(r["started"] and r["ladder"] and r["impact"] and r["down"] and r["top"] < floor_y - 120.0,
			"no ref: they fetch the ladder themselves %s" % r)

	# Backstage there's no ring: dives still get a ladder, the rest play where they are.
	await start_match("backstage")
	floor_y = main.get_node("Gameplay/Floor").global_position.y
	r = await run_finisher("diamond_elbow", Vector2(620, floor_y), Vector2(680, floor_y), 0.0)
	check(r["started"] and r["ladder"] and r["impact"] and r["down"], "backstage: a ladder off the wall %s" % r)
	r = await run_finisher("hurricane_leg_drop", Vector2(620, floor_y), Vector2(680, floor_y), 0.0)
	check(r["started"] and r["impact"] and r["down"] and r["frames"] < 700, "backstage: the leg drop plays on the floor %s" % r)

	print("DONE, %d failures" % fails)
	quit(1 if fails > 0 else 0)
