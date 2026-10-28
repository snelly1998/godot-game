extends SceneTree
# Ring entrances before a match. Run with:
#   godot --headless --fixed-fps 60 -s tests/entrance_test.gd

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

func _match(type: String) -> Node:
	settings.match_type = type
	settings.entrance_pending = true
	var main = load("res://scenes/main.tscn").instantiate()
	main.items_enabled = false
	main.show_story = false
	root.add_child(main)
	await wait(3)
	return main

func _run() -> void:
	settings.mode = settings.Mode.VS
	settings.slots = ["Human", "CPU Normal", "Off", "Off"] as Array[String]
	settings.characters[0] = "clint"; settings.characters[1] = "digger"
	settings.entrances = true

	# Clint comes out first; Gravedigger waits in the back.
	var main = await _match("standard")
	var p1: Wrestler = main.p1
	var p2: Wrestler = main.p2
	var start1 := Vector2(_start_x(main, 0), p1.global_position.y)
	check(main.entrance != null, "the entrances play")
	check(not main.get_node("HUD").visible, "the HUD is out of the way")
	check(p2.state == Wrestler.State.OUT, "P2 waits in the back (hidden)")
	check(p1.global_position.x < 100.0 and p1.global_position.y > 600.0, "P1 starts out by the curtain (%s)" % p1.global_position)
	check(not main._started, "no bell yet")
	await wait(240)
	check(p1.global_position.x > 150.0, "P1 walks to the ring (%s)" % p1.global_position)
	var seen_inside := false
	for i in 600:
		await process_frame
		if p1.global_position.y < 480.0 and p1.global_position.x > 280.0:
			seen_inside = true
		if p2.state != Wrestler.State.OUT:
			break
	check(seen_inside, "P1 climbs in")
	check(p2.state == Wrestler.State.FINISHED, "then P2 comes out")
	check(absf(p1.global_position.x - start1.x) < 2.0 and p1.state == Wrestler.State.NORMAL, "P1 back on their starting spot")
	main.entrance.skip()
	await wait(30)
	check(p2.state == Wrestler.State.NORMAL and p2.global_position.y < 480.0, "skipping puts P2 straight in the ring")
	for i in 200:
		await process_frame
		if main._started:
			break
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
