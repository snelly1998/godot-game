extends SceneTree
# Ring entrances before a match. Run with:
#   godot --headless -s tests/entrance_test.gd   (--fixed-fps 60 works too)

var fails := 0
var settings

func wait(frames: int) -> void:
	for i in frames:
		await process_frame

## Wait this much game time. The entrances run on time, not frames, so this
## works with or without --fixed-fps.
func wait_time(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		t += root.get_process_delta_time()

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

func _match(type: String) -> Node:
	settings.match_type = type
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	return main

func _run() -> void:
	Titles.use_file("user://test_titles.cfg")  # No champions: nobody's held back to come out last.
	settings.mode = settings.Mode.VS
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = "clint"; settings.characters[1] = "digger"
	settings.entrances = true

	# Hollis comes out first; Night Warden waits in the back.
	var main = await _match("standard")
	var p1: Wrestler = main.p1
	var p2: Wrestler = main.p2
	var start1 := Vector2(_start_x(main, 0), p1.global_position.y)
	check(main.entrance != null, "the entrances play")
	check(not main.get_node("HUD").visible, "the HUD is out of the way")
	check(p2.state == Wrestler.State.OUT, "P2 waits in the back (hidden)")
	check(p1.depth < -900.0 and absf(p1.global_position.y - (620.0 - Arena.RUNWAY_HEIGHT)) < 1.0,
			"P1 starts out in the tunnel, up on the runway (%s, %.0f)" % [p1.global_position, p1.depth])
	check(main.arena.entrance_gate != null and main.arena.tunnel_screen != null, "there's a tunnel, and a gate in the barricade")
	check(not main._started, "no bell yet")
	await wait_time(4.0)
	check(p1.depth > -600.0, "P1 walks down the runway and through the gate (%.0f)" % p1.depth)
	var seen_inside := false
	var seen_steps := false
	var t := 0.0
	while t < 10.0:
		await process_frame
		t += root.get_process_delta_time()
		if p1.global_position.y < 480.0 and p1.global_position.x > 280.0:
			seen_inside = true
		if p1.global_position.y > 500.0 and p1.global_position.y < 590.0 and p1.depth < -300.0 and p1.depth > -400.0:
			seen_steps = true
		if p2.state != Wrestler.State.OUT:
			break
	check(seen_steps, "P1 walks up the ring steps")
	check(seen_inside, "P1 climbs in")
	check(p2.state == Wrestler.State.FINISHED, "then P2 comes out")
	check(absf(p1.global_position.x - start1.x) < 2.0 and p1.state == Wrestler.State.NORMAL, "P1 back on their starting spot")
	main.entrance.skip()
	await wait_time(0.5)
	check(p2.state == Wrestler.State.NORMAL and p2.global_position.y < 480.0, "skipping puts P2 straight in the ring")
	t = 0.0
	while t < 4.0 and not main._started:
		await process_frame
		t += root.get_process_delta_time()
	check(main._started and main.entrance == null, "then the bell")
	check(main.get_node("HUD").visible, "the HUD's back")
	main.queue_free()
	await wait(3)

	# Skip all.
	main = await _match("standard")
	await wait(30)
	main.entrance.skip(true)
	await wait(10)
	check(main.entrance == null and main.p1.state == Wrestler.State.NORMAL and main.p2.state == Wrestler.State.NORMAL,
			"skip all: everyone's in place")
	main.queue_free()
	await wait(3)

	# A rematch (the same scene again) goes straight to the bell.
	settings.entrance_pending = false
	main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	root.add_child(main)
	await wait(3)
	check(main.entrance == null, "no entrances on a rematch")
	main.queue_free()
	await wait(3)

	# Turned off in the Vs menu.
	settings.entrances = false
	main = await _match("standard")
	check(main.entrance == null, "turned off: no entrances")
	main.queue_free()
	await wait(3)
	settings.entrances = true

	# Tag team: the partners walk to their corner and end up on the apron.
	settings.slots = ["Human", "CPU Normal", "CPU Normal", "CPU Normal"] as Array[String]
	main = await _match("tag")
	check(main.entrance != null, "tag team has entrances too")
	main.entrance.skip(true)
	await wait(10)
	var on_apron := 0
	for w: Wrestler in main.wrestlers:
		if w.state == Wrestler.State.APRON:
			on_apron += 1
	check(on_apron == 2, "after them, two partners are on the apron (%d)" % on_apron)
	main.queue_free()
	await wait(3)

	# A steel cage waits up in the rafters until they're both in.
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	main = await _match("cage")
	var cage: Node3D = main.arena.get_node("Cage")
	check(main.entrance != null and cage.position.y > 5.0, "the cage is up out of the way for the entrances")
	main.entrance.skip(true)
	await wait_time(2.5)
	check(main.entrance == null and absf(cage.position.y) < 0.01, "and comes down for the bell (%.2f)" % cage.position.y)
	main.queue_free()
	await wait(3)

	# The ring steps are solid: walk into them from the floor and you stop.
	main = await _match("standard")
	main.entrance.skip(true)
	await wait(10)
	var steps: Array = main.props.filter(func(b): return b.kind == "steps")
	check(steps.size() == 6, "two sets of ring steps, three treads each (%d)" % steps.size())
	var walker: Wrestler = main.p1
	var low: StageBlock = steps[2]  # Front right, the bottom tread.
	walker.global_position = Vector2(low.global_position.x, 619.0)
	walker.depth = low.depth_center + 80.0
	walker.velocity = Vector2.ZERO
	walker.depth_velocity = -200.0
	t = 0.0
	while t < 1.0:
		await physics_frame
		walker.depth_velocity = -200.0
		t += root.get_physics_process_delta_time()
	check(walker.depth > low.depth_center + low.depth / 2.0 - 1.0, "can't walk through the steps (%.0f)" % walker.depth)
	main.queue_free()
	await wait(3)

	# Backstage has no ring to walk to.
	main = await _match("backstage")
	check(main.entrance == null, "no entrances backstage")
	main.queue_free()
	await wait(3)

	# Every built-in wrestler has one.
	var all_have := true
	for id in Roster.ORDER:
		var e := Entrance.entrance_of(id)
		all_have = all_have and Entrance.BUILTIN.has(id) and Entrance.STYLES.has(e["style"]) and not e["poses"].is_empty()
	check(all_have, "every built-in wrestler has an entrance")

	settings.match_type = "standard"
	settings.slots = ["Human", "Human", "Off", "Off"] as Array[String]
	print("\n%d failed" % fails if fails else "\nAll entrance tests passed")
	quit(1 if fails else 0)


func _start_x(main: Node, i: int) -> float:
	return main.START_X[i]
