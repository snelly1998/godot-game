extends SceneTree
# Checks Career mode: a career starts in month 5, the calendar has the big
# shows in the right months, it saves and loads, results move it on a month
# (and into a new year after December), and a career match plays this
# month's match and reports back. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func _init() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	Career.save_path = "user://career_test.cfg"
	Career.delete_saved()
	check(Career.load_saved() == null, "No career saved to start with")

	check(Career.SHOWS[1]["match"] == "rumble", "Month 2 is Over the Top")
	check(Career.SHOWS[3]["name"] == "Rasslemadness", "Month 4 is Rasslemadness")
	check(Career.SHOWS[9]["match"] == "cash", "Month 10 is the Cash Grab")
	check(Career.SHOWS.all(func(s): return s["match"] in gs.MATCH_TYPES), "Every show is a real match type")

	var c := Career.create("hank", "easy")
	check(c.month == 5 and c.year == 1, "A career starts in month 5 of year 1")
	check(c.foes.size() == 1 and c.foes[0] != "hank" and Roster.has(c.foes[0]), "One opponent who isn't you (%s)" % [c.foes])
	var lineup := c.lineup()
	check(lineup.size() == 2 and lineup[0]["level"] == "" and lineup[0]["character"] == "hank" and lineup[1]["level"] == "easy",
			"You're Player 1 against an Easy CPU")
	c.save()
	var foe: String = c.foes[0]
	var l := Career.load_saved()
	check(l != null and l.wrestler == "hank" and l.month == 5 and l.level == "easy" and l.foes == c.foes,
			"It saves and loads, opponent and all")

	c.report(true, "PINFALL")
	c.report(false, "SUBMISSION")
	check(c.month == 7 and c.wins == 1 and c.losses == 1 and c.history.size() == 2, "Two shows: month 7, 1-1")
	check(c.result_for(5) == true and c.result_for(6) == false and c.result_for(7) == null, "The calendar knows how they went")
	check(c.history[0]["foes"] == [foe], "History remembers who you fought")
	while c.month != 2:
		c.report(true, "PINFALL")
	check(c.year == 2, "After December it's a new year (%d)" % c.year)
	check(c.match_type() == "rumble" and c.foes.size() == 7, "February: an 8-man Over the Top")
	check(c.lineup().all(func(e): return e["team"] == 0 or e["level"] == "easy"), "Everyone else in it is a CPU")
	c.report(true, "OVER THE TOP")
	c.report(true, "ESCAPE")
	check(c.result_for(12) == true and c.result_for(5) == true, "Last year's shows still show up until they come round again")
	while c.month != 11:
		c.report(true, "PINFALL")
	var tag := c.lineup()
	check(tag.size() == 4 and tag[2]["team"] == 0 and tag[2]["level"] != "" and tag[1]["team"] == 1,
			"November is a tag match with a CPU partner")
	check(c.partner != "hank" and not c.partner in c.foes, "Your partner isn't you or one of them")

	# A match: this month's show, and the result goes back to the career.
	c = Career.create("hank", "easy")
	c.save()
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""  # Stay put after the match.
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.career == c and main.match_type == "standard", "A career match plays this month's match")
	check(main.wrestlers.size() == 2 and main.wrestlers[0].character == "hank" and main.wrestlers[0].brain == null,
			"You're the human in it")
	check(main.wrestlers[0].stocks == 1, "One fall")
	main._end_match(main.wrestlers[0], "PINFALL")
	await create_timer(4.5).timeout
	check(c.month == 6 and c.wins == 1, "Winning it moves the career on a month (month %d, %d-%d)" % [c.month, c.wins, c.losses])
	check(Career.load_saved().month == 6, "...and saves it")
	main.queue_free()
	await wait(2)

	Career.delete_saved()
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
