extends SceneTree
# Checks the Career storyline beats where you run in on somebody else's
# match: the beat books their match, you wait in the back while they wrestle,
# you come out, the other guy leaves, and laying them out (or not) goes back
# to the career without touching your record. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_ambush_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## A career with arc `id` at its ambush beat, booked.
func at_ambush(id: String) -> Career:
	var c := Career.create("hank", "easy")
	c.event = {}
	c.scene.clear()
	c.popularity = 40
	CareerStory.start(c, id)
	var list := CareerStory.beats(c)
	for i in list.size():
		if list[i].get("ambush", false):
			c.arc["beat"] = i
	var card := {"kind": "tv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
	CareerStory.book(c, card)
	c.card = card
	return c

## Play the ambush match until it's over. Returns main.
func play(c: Career) -> Node:
	var gs = root.get_node("GameSettings")
	c.save()
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	return main

## Until their match has started (after the show's title card).
func started(main: Node) -> void:
	for i in 60:
		if main._started:
			return
		await create_timer(0.25).timeout

func _init() -> void:
	await process_frame
	Career.save_path = "user://career_ambush_test.cfg"

	# Which storylines have one.
	var arcs := []
	for table in [CareerStory.ARCS, CareerOffers.ARCS, CareerLegends.ARCS]:
		for id in table:
			if table[id]["beats"].any(func(b): return b.get("ambush", false)):
				arcs.append(id)
	check(arcs.size() >= 5, "Several storylines have you run in on someone (%s)" % ", ".join(arcs))
	for id in arcs:
		var c := at_ambush(id)
		var f: Array = c.card["foes"]
		check(c.is_ambush() and f.size() == 2 and c.card["ambush"] == f[0] and not c.wrestler in f
				and f.all(func(x): return Roster.has(x)) and c.card["run_in"].is_empty()
				and not "{" in c.card["note"],
				"%s: books %s vs %s, you run in on %s (%s)" % [id, f[0], f[1] if f.size() > 1 else "?", c.card["ambush"], c.card["note"]])
		var lineup := c.lineup()
		check(lineup.size() == 3 and lineup[1]["team"] != lineup[2]["team"] and lineup[0]["manager"] == Managers.NONE,
				"%s: it's their match, on their own sides" % id)
	check("run in on" in at_ambush(arcs[0]).card_line(), "The calendar says you're running in")

	# Play one: you're in the back, then out you come.
	var c := at_ambush(arcs[0])
	var target: String = c.card["ambush"]
	var main = await play(c)
	var you: Wrestler = main.wrestlers[0]
	check(main.ambush_node != null and main.interference == null and main.count_out == null,
			"An ambush match: no other run-ins, no count-outs")
	check(main.wrestlers.size() == 3 and main.wrestlers[1].character == target, "%s is in the ring with %s" % [target, main.wrestlers[2].character])
	check(you.state == Wrestler.State.OUT and you.global_position.x < -1000.0, "You're in the back")
	await started(main)
	await create_timer(1.0).timeout
	check(main._started and you.state == Wrestler.State.OUT and not you.can_act, "...still in the back once their match starts")
	check(main.wrestlers.all(func(w: Wrestler): return not w.pins_allowed), "Nobody can win their match by pinfall")
	main.ambush_node.run_in()
	await wait(2)
	check(you.state != Wrestler.State.OUT and you.can_act and you.global_position.x > 0.0, "Run in: you're out")
	check(main.wrestlers[2].brain is Interference.Leaving, "...and the other guy heads to the back")
	await create_timer(9.0).timeout
	check(main.wrestlers[2].state == Wrestler.State.OUT, "...and he's gone")
	var wins := c.wins
	var losses := c.losses
	var pop := c.popularity
	var beat := int(c.arc["beat"])
	main.wrestlers[1].percent += CareerAmbush.LAY_OUT + 1.0
	await create_timer(7.0).timeout  # (The results wait out the celebration first.)
	check(main._game_over and c.history[-1]["how"] == "AMBUSH" and c.history[-1]["won"], "Lay them out: you win the segment")
	check(c.wins == wins and c.losses == losses, "...and it's not on your record (%d-%d)" % [c.wins, c.losses])
	check(c.popularity >= pop, "...but it gets you noticed")
	check(c.arc.is_empty() or int(c.arc.get("beat", 0)) == beat + 1, "...and the storyline moves on")
	main.queue_free()
	await wait(2)

	# Out of time: they fight you off.
	c = at_ambush(arcs[0])
	main = await play(c)
	await started(main)
	main.ambush_node.run_in()
	main.ambush_node._brawl_left = 0.5
	await create_timer(6.0).timeout
	check(main._game_over and c.history[-1]["how"] == "FOUGHT OFF" and not c.history[-1]["won"] and c.losses == 0,
			"Run out of time: they fight you off (not a loss on your record)")
	main.queue_free()
	await wait(2)

	# Waiting too long: you come out on your own.
	c = at_ambush(arcs[0])
	main = await play(c)
	main.ambush_node._wait = CareerAmbush.AUTO_AFTER
	await started(main)
	await create_timer(0.5).timeout
	check(main.ambush_node.ran_in, "Wait long enough and you come out anyway")
	main.queue_free()
	await wait(2)

	# Simmed: it still moves the story on.
	c = at_ambush(arcs[0])
	var b := int(c.arc["beat"])
	c.sim()
	check(c.history[-1]["ambush"] and (c.arc.is_empty() or int(c.arc["beat"]) == b + 1), "Sim it: the storyline moves on")

	Career.delete_saved()
	Roster.align_override = {}
	var gs = root.get_node("GameSettings")
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_ambush_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
