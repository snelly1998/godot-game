extends SceneTree
# Career mode's money, the booker's goals, age and the farewell tour, and
# head-to-head records. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_extras_test.gd
# Screenshots: SHOT_DIR=/abs/dir xvfb-run godot --rendering-driver opengl3 --fixed-fps 60 -s tests/career_extras_test.gd

var fails := 0
var gs

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

func shot(name: String) -> void:
	var dir := OS.get_environment("SHOT_DIR")
	if dir != "":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(dir.path_join(name + ".png"))

func fresh(start_age := Career.START_AGE) -> Career:
	var c := Career.create("hank", "easy", start_age)
	c.arc_break = 999
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.pick_card()
	return c

## The career screen, showing `c` (saved first).
func screen_for(c: Career) -> Control:
	c.save()
	var s: Control = load("res://scenes/career.tscn").instantiate()
	s.match_scene = ""
	s.menu_scene = ""
	s.cutscene_scene = ""
	root.add_child(s)
	await wait(3)
	return s

func _init() -> void:
	await process_frame
	gs = root.get_node("GameSettings")
	Career.save_path = "user://career_extras_test.cfg"
	Career.hall_path = "user://hall_extras_test.cfg"
	Career.delete_saved()
	if FileAccess.file_exists(Career.hall_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(Career.hall_path))

	# --- Money
	var c := fresh()
	check(c.money == 0 and c.age == Career.START_AGE, "A career starts broke, at %d" % Career.START_AGE)
	c.card["title"] = ""
	var tv_purse := c.purse(false)
	check(tv_purse == Career.PURSE[c.spot()], "An opener's TV purse (%s)" % Career.money_text(tv_purse))
	check(c.purse(true) > tv_purse, "A win pays more")
	c.report(true, "PINFALL", 0.0)
	check(c.money >= tv_purse and c.earned == c.money, "The purse goes in the bank (%s)" % Career.money_text(c.money))
	check(c.news.any(func(n): return n.begins_with("Paid: purse")), "The news says what it paid")
	check(c.is_ppv() and c.purse(false) >= tv_purse * Career.PPV_PURSE, "The big show pays more")
	c.popularity = 50
	check(c.merch() == 3750, "Merchandise goes by popularity (%s at 50)" % Career.money_text(c.merch()))
	var before := c.money
	c.report(true, "PINFALL", 0.0)  # The big show: on to next month, merchandise sold.
	check(c.money - before > c.purse(true) - 1000, "A month's merchandise is paid too")
	check(Career.money_text(1234567) == "$1,234,567" and Career.money_text(500) == "$500", "Money reads like money")
	c.money = 3000
	var points := c.points
	check(c.buy("trainer") and c.points == points + 1 and c.money == 500, "A trainer: a training point for money")
	check(c.trainer_cost() == Career.TRAINER_COST + Career.TRAINER_MORE, "...and the next one costs more")
	check(not c.buy("trainer"), "Not without the money")
	c.money = 10000
	check(not c.buy("physio"), "No physio when you're fit")
	c.injury = 2
	check(c.buy("physio") and c.injury == 1, "The physio heals you a month sooner")
	check(not c.buy("recovery"), "No recovery program while you're young")

	# --- The booker
	c = fresh()
	var goal: Dictionary = c.card.get("goal", {})
	check(not goal.is_empty() and BookerGoals.text(goal) != "", "A match comes with a booker's goal: %s" % BookerGoals.text(goal))
	check(BookerGoals.met({"id": "stars", "stars": 2.5}, false, "PINFALL", 3.0, {}), "A good rating does it, win or lose")
	check(not BookerGoals.met({"id": "finisher"}, true, "PINFALL", 0.0, {"finishers": 0}), "Win with your finisher: it has to land")
	check(BookerGoals.met({"id": "finisher"}, true, "PINFALL", 0.0, {"finishers": 1}), "...and then you win")
	check(BookerGoals.met({"id": "minutes", "minutes": 3}, false, "PINFALL", 0.0, {"time": 200.0}), "Going long")
	check(not BookerGoals.met({"id": "quick", "minutes": 2}, true, "PINFALL", 0.0, {"time": 200.0}), "...isn't a quick win")
	check(not BookerGoals.met({"id": "clean"}, true, "PINFALL", 0.0, {"weapon_hits": 1}), "A chair shot isn't a clean win")
	c.card["goal"] = {"id": "stars", "stars": 2.0}
	var favor := c.boss_favor
	var bank := c.money
	var expect := c.purse(true)
	c.report(true, "PINFALL", 3.0)
	check(c.boss_favor > favor and c.money > bank + expect, "Do what the booker wants: a bonus (%s)" % Career.money_text(c.money - bank))
	check(c.news.any(func(n): return "booker's bonus" in n), "...in the news")
	c.card["goal"] = {"id": "stars", "stars": 4.0}
	favor = c.boss_favor
	c.report(true, "PINFALL", 1.0)
	check(c.boss_favor < favor and c.news.any(func(n): return "He noticed" in n), "Don't, and he notices")
	c.card["goal"] = {"id": "stars", "stars": 4.0}
	favor = c.boss_favor
	c.sim()
	check(c.boss_favor == favor, "A simmed match doesn't count either way")
	c.alignment = "heel"
	var heel_goals := {}
	for k in 60:
		c.card["match"] = "hardcore"
		heel_goals[BookerGoals.pick(c)["id"]] = true
	check(heel_goals.has("weapon") and not heel_goals.has("clean"), "A heel in a hardcore match gets told to use a weapon")

	# The goal in a match: on the HUD, and its counts go back with the result.
	c = fresh()
	c.card["foes"] = ["duke"]
	c.card["match"] = "standard"
	c.card["run_in"] = {}
	c.card["goal"] = {"id": "minutes", "minutes": 3}
	c.save()
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	gs.managers_on = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	while not main._started: await wait(1)
	check(main.booker != null and main.booker.visible and "GO AT LEAST 3 MINUTES" in main.booker._label.text, "The booker's goal is on screen in the match")
	main.booker.time = 190.0
	main.wrestlers[0].finisher_impact.emit("test")
	await wait(2)
	check(main.booker.done(), "...and it lights up once it's done")
	await shot("booker_hud")
	main._end_match(main.wrestlers[0], "PINFALL")
	await create_timer(6.0).timeout
	check(c.history[-1]["goal"] == true, "The match counted it (%s)" % [c.history[-1]])
	main.queue_free()
	await wait(3)
	gs.mode = gs.Mode.VS

	# --- Age
	c = fresh(33)
	c.stats = {"strength": 2, "speed": 2, "stamina": 2}
	c.month = 12
	c.week = 1
	c.report(true, "PINFALL", 0.0)
	check(c.age == 34 and c.year == 2, "A year older every year (%d)" % c.age)
	check(c.stats.values().reduce(func(a, b): return a + b) == 6, "No slowing down before %d" % Career.DECLINE_AGE)
	c.age = Career.DECLINE_AGE - 1
	c.month = 12
	c.week = 1
	c.report(true, "PINFALL", 0.0)
	check(c.stats.values().reduce(func(a, b): return a + b) == 5, "From %d, a stat drops each year" % Career.DECLINE_AGE)
	check(c.age_slowdown() > 0.0, "...and you're a little slower and weaker (%.2f)" % c.age_slowdown())
	c.money = 20000
	check(c.buy("recovery") and c.recovery_year == c.year, "A recovery program, for money")
	c.month = 12
	c.week = 1
	c.report(true, "PINFALL", 0.0)
	check(c.stats.values().reduce(func(a, b): return a + b) == 5, "...and that year you don't slow down")

	# --- Head to head
	c = fresh()
	c.history = []
	for r in [["duke", true], ["duke", false], ["duke", true], ["rex", false], ["rayo", true]]:
		c.history.append({"year": 1, "month": 5, "week": 0, "show": "x", "match": "standard", "foes": [r[0]],
				"partner": "rayo" if r[0] == "rex" else "", "title": "", "won": r[1], "how": "PINFALL", "stars": 0.0})
	var recs := c.records()
	check(recs[0]["id"] == "duke" and recs[0]["wins"] == 2 and recs[0]["losses"] == 1 and recs[0]["last"] == "W",
			"Records: most-faced first, with wins, losses and the last result")
	check(c.head_to_head("rex") == [0, 1] and c.head_to_head("colossus") == [0, 0], "Head to head with anyone")
	check(c.most_teamed() == "rayo", "Who you've teamed with most")
	var screen := await screen_for(c)
	screen._show_records()
	await wait(3)
	await shot("career_records")
	screen.queue_free()
	await wait(2)

	# --- The farewell tour
	c = fresh(Career.FAREWELL_AGE)
	c.history = []
	for r in [["duke", true], ["duke", false], ["rex", false], ["rex", true], ["rex", true], ["rayo", true], ["boulder", false]]:
		c.history.append({"year": 1, "month": 5, "week": 0, "show": "x", "match": "standard", "foes": [r[0]],
				"partner": "", "title": "", "won": r[1], "how": "PINFALL", "stars": 0.0})
	c.arc_break = 0
	CareerStory.tick(c)
	check(c.event.get("id", "") == "farewell" and not c.scene.is_empty(), "At %d, the boss asks about a farewell tour" % Career.FAREWELL_AGE)
	c.answer(1)
	check(c.arc.is_empty() and c.farewell_asked == c.year, "Not yet: it waits till next year")
	CareerStory.tick(c)
	check(c.event.get("id", "") != "farewell", "...and he doesn't ask again this year")
	c.event = {}
	c.scene.clear()
	c.start_farewell()
	check(c.arc.get("id", "") == Career.FAREWELL_ARC, "The farewell tour starts")
	var cast: Dictionary = c.arc["cast"]
	check(cast.get("nemesis", "") == "rex" and cast.get("old_foe", "") == "duke", "...against the people you've faced most (%s)" % [cast])
	check(c.card.get("arc", "") == Career.FAREWELL_ARC and c.foes() == ["duke"], "Its first match is booked (%s)" % [c.foes()])
	var guard := 0
	while not c.retiring and guard < 12:
		c.event = {}
		c.report(true, "PINFALL", 0.0)
		guard += 1
	check(c.retiring and c.history[-1]["foes"] == ["rex"], "The last match is against the nemesis, then you retire (%d matches)" % guard)
	c.scene.clear()
	screen = await screen_for(c)
	check(not Career.has_saved() and Career.hall_of_fame()[-1]["farewell"] == true, "The career screen retires you: into the Hall of Fame file")
	check(Career.hall_of_fame()[-1]["age"] == Career.FAREWELL_AGE and Career.hall_of_fame()[-1]["rivals"].size() >= 3, "...with your age and biggest rivals")
	await shot("career_farewell_retired")
	screen.queue_free()
	await wait(2)

	# --- The career screen: new career age, hub, training page, retire page
	Career.delete_saved()
	screen = await screen_for(fresh())
	Career.delete_saved()
	screen.queue_free()
	await wait(2)
	var new_screen: Control = load("res://scenes/career.tscn").instantiate()
	new_screen.match_scene = ""
	new_screen.menu_scene = ""
	root.add_child(new_screen)
	await wait(3)
	check(new_screen._age_button != null and "25" in new_screen._age_button.text, "A new career: pick your starting age")
	new_screen._cycle_age()
	check(new_screen._age == 29, "...29")
	new_screen.queue_free()
	await wait(2)
	c = fresh()
	c.money = 12500
	c.report(true, "PINFALL", 0.0)
	c.event = {}
	c.scene.clear()
	c.card["scene_seen"] = true
	screen = await screen_for(c)
	var texts: Array = screen._buttons.get_children().map(func(b): return b.text)
	check("Records" in texts and "Retire" in texts, "The hub has Records and Retire (%s)" % [texts])
	await shot("career_hub")
	screen._show_training()
	await wait(2)
	await shot("career_training_money")
	screen.queue_free()
	await wait(2)
	screen = await screen_for(c)
	screen._retire()
	await wait(2)
	await shot("career_retire_choice")
	screen.queue_free()
	await wait(2)

	Career.delete_saved()
	print("career extras: %d failures" % fails)
	quit(fails)
