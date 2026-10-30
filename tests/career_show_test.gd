extends SceneTree
# Checks Career mode's show cards (other matches on every show, watch one
# and its result counts, the rest are decided after yours, champions
# defend at the big show), picking your big-show title match, rematch
# clauses, old rivals coming back, and the career goals. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_show_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## A new career with no storylines (they'd change the bookings).
func fresh() -> Career:
	var c := Career.create("hank", "easy")
	c.arc_break = 999
	c.arc = {}
	c.event = {}
	c.scene.clear()
	c.pick_card()
	return c

## Win matches until the big show is next.
func to_ppv(c: Career) -> void:
	var guard := 0
	while not c.is_ppv() and guard < 4:
		c.event = {}
		c.report(true, "PINFALL")
		guard += 1

func people(m: Dictionary) -> Array:
	return m["a"] + m["b"]

func _init() -> void:
	await process_frame
	var gs = root.get_node("GameSettings")
	Career.save_path = "user://career_show_test.cfg"

	# The card: other matches, nobody twice, nobody from your match.
	var c := fresh()
	check(not c.is_ppv() and c.undercard.size() == CareerShow.SIZE[0], "The weekly show has %d other matches" % c.undercard.size())
	var everyone: Array = [c.wrestler] + c.foes()
	var clash := false
	for m in c.undercard:
		for id in people(m):
			clash = clash or id in everyone or not Roster.has(id)
			everyone.append(id)
	check(not clash, "...with nobody in two matches (or yours)")
	c.save()
	var l := Career.load_saved()
	check(l.undercard == c.undercard, "...and it's saved")
	to_ppv(c)
	check(c.is_ppv() and c.undercard.size() == CareerShow.SIZE[1], "The big show has %d" % c.undercard.size())
	var defenses: Array = c.undercard.filter(func(m): return m["title"] != "")
	check(defenses.size() >= 2 and defenses.all(func(m): return m["a"] == c.champion_of(m["title"]) and not c.holds(m["title"])),
			"...with the champions defending (%d title matches)" % defenses.size())
	var tag_defense: Array = c.undercard.filter(func(m): return m["title"] == "tag")
	check(tag_defense.all(func(m): return m["a"].size() == 2 and m["b"].size() == 2 and m["match"] == "tag"), "...the Tag titles two on two")
	var ranked: Array = defenses.filter(func(m): return m["title"] in Career.RANKED and m["b"][0] == c.rankings[m["title"]][0])
	check(not ranked.is_empty(), "...against their number one contender")
	# Keep it booked when your card is re-picked (an answer to an offer, say).
	var before := c.undercard.duplicate(true)
	c.pick_card()
	check(c.undercard.size() == before.size() and c.undercard.filter(func(m): return m in before).size() >= before.size() - 2,
			"Re-picking your match keeps the rest of the card")

	# Your match is over: the rest is decided, and an upset crowns a new champion.
	var upset: Dictionary = defenses[0]
	upset["winner"] = "b"
	upset["stars"] = 3.0
	var belt: String = upset["title"]
	var new_champs: Array = upset["b"].duplicate()
	c.event = {}
	c.report(true, "PINFALL", 2.5)
	check(c.champion_of(belt) == new_champs, "A challenger wins: new %s champion (%s)" % [belt, c.champion_line(belt)])
	check(c.news.any(func(n): return "beat" in n and Career.BELT_NAMES[belt] in n), "...and it's in the news")
	var last: Dictionary = c.last_show
	check(not last.is_empty() and last["matches"].size() == CareerShow.SIZE[1] + 1 and last["matches"][0].get("you", false),
			"The last show's results stay up (yours first)")
	check(last["matches"].all(func(m): return m["winner"] != "" and CareerShow.result(m) != ""), "...every match has a result")
	check(c.undercard.size() == CareerShow.SIZE[0], "...and the next show has its own card")

	# Watch one: a CPU match, its result counts, your match is still next.
	c = fresh()
	var yours := c.card.duplicate(true)
	var m0: Dictionary = c.undercard[0]
	c.save()
	CareerShow.watch(c, 0)
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.wrestlers.size() == 2 and main.wrestlers[0].character == m0["a"][0] and main.wrestlers[1].character == m0["b"][0],
			"Watch: %s vs %s" % [m0["a"][0], m0["b"][0]])
	check(main.wrestlers.all(func(w: Wrestler): return w.brain != null), "...both computer-controlled")
	check(Career.load_saved().card == yours, "...and the save still has your match next")
	main._end_match(main.wrestlers[1], "PINFALL")
	await create_timer(5.0).timeout
	check(c.card == yours and c.undercard[0]["winner"] == "b" and c.undercard[0]["watched"], "It counts: %s won" % m0["b"][0])
	check(Career.load_saved().undercard[0]["winner"] == "b", "...and it's saved")
	main.queue_free()
	await wait(2)
	c.event = {}
	c.report(true, "PINFALL")
	check(c.last_show["matches"][1]["winner"] == "b", "...and it stays that way on the results")

	# Pick your match: champion or challenger, at the big show.
	c = fresh()
	to_ppv(c)
	c.card["title"] = "tv"
	c.card["foes"] = [c.champion_of("tv")[0]]
	c.card["match"] = "standard"
	check(c.can_pick_match(), "A big-show title match: you pick the match")
	c.pick_match("cage")
	check(c.match_type() == "cage" and "Steel Cage" in c.card["note"], "...a Steel Cage (%s)" % c.card["note"])
	check(Career.load_saved().match_type() == "cage", "...and it sticks")
	c.pick_match("rumble")
	check(c.match_type() == "cage", "...from the list only")
	c.card["title"] = "hardcore"
	check(not c.can_pick_match(), "Not for the Hardcore title")
	c.card["title"] = ""
	check(not c.can_pick_match(), "Not without a title")

	# Rematch clauses.
	c = fresh()
	c.belts["tv"] = [c.wrestler]
	c.reigns.append({"belt": "tv", "from": c.when(), "to": "", "defenses": 0, "partner": ""})
	var foe: String = Roster.ids().filter(func(id): return id != c.wrestler and not c._holds_any(id) and id != Career.BOSS)[0]
	c.card = {"kind": "tv", "match": "standard", "foes": [foe], "partner": "", "title": "tv", "run_in": {}, "note": ""}
	c.event = {}
	c.report(false, "PINFALL")
	check(c.champion_of("tv") == [foe] and c.news.any(func(x): return "rematch clause" in x),
			"Lose your title: you get a rematch clause")
	check(c.is_ppv() and c.card["title"] == "tv" and c.foes() == [foe] and "rematch" in c.card["note"],
			"...at the next big show (%s)" % c.card["note"])
	c.event = {}
	c.report(true, "PINFALL")
	check(c.holds("tv") and c.rematch.get("who", "") == foe and not c.rematch.get("yours", true),
			"Win it back: now they've got a rematch clause")
	to_ppv(c)
	var guard := 0
	while not "rematch" in String(c.card["note"]) and guard < 3:  # (A big show with its own match: the one after.)
		c.event = {}
		c.report(true, "PINFALL")
		to_ppv(c)
		guard += 1
	check(c.card["title"] == "tv" and c.foes() == [foe] and "rematch" in c.card["note"], "...at the next big show they can (%s)" % c.card["note"])

	# Old rivals come back, with your record against them.
	c = fresh()
	var old: String = c.foes()[0]
	c.history.append({"year": 1, "month": 5, "week": 0, "show": "x", "match": "standard", "foes": [old], "partner": "",
			"title": "", "won": true, "how": "PINFALL", "stars": 0.0})
	c.end_feud(old)
	check(c.returning_rival() == "", "An old rival doesn't come back right away")
	c.year += 1
	check(c.returning_rival() == old, "...but a year later they might")
	c.arc_break = 0
	c.event = {}
	var tries := 0
	while c.arc.is_empty() and tries < 200:
		c.event = {}
		CareerStory.tick(c)
		if c.arc.get("id", "") != "rival_return":
			c.arc = {}
		tries += 1
	check(c.arc.get("id", "") == "rival_return" and c.rival == old, "...and the storyline brings them back (%d tries)" % tries)
	var card := {"kind": "tv", "match": "standard", "foes": [], "partner": "", "title": "", "run_in": {}, "note": ""}
	CareerStory.book(c, card)
	var r := c.record_against(old)
	check(card["scene"].any(func(line): return ("%d-%d" % [r[0], r[1]]) in line[1]), "...reminding you of your record against them (%d-%d)" % [r[0], r[1]])
	check(not old in c.old_rivals.map(func(x): return x["id"]), "...once")
	check(not "rival_return" in CareerStory.fitting(c), "...never as a random storyline")

	# Goals.
	c = fresh()
	var points := c.points
	c.event = {}
	c.report(true, "PINFALL")
	check(c.goals_done.has("first_win") and c.points >= points + 1 and c.news.any(func(n): return "First Win" in n), "First win: a goal done")
	for b in Career.BELTS:
		c.reigns.append({"belt": b, "from": c.when(), "to": c.when(), "defenses": 0, "partner": ""})
	CareerGoals.check(c)
	check(c.goals_done.has("grand_slam") and c.goals_done.has("triple_crown") and c.goals_done.has("world"),
			"Every title: Grand Slam and Triple Crown")
	check(c.hall_worthy() and "Grand Slam" in c.summary()["goals"], "...and that's Hall of Fame material")
	var n := c.goals_done.size()
	CareerGoals.check(c)
	check(c.goals_done.size() == n, "A goal only counts once")
	c.save()
	check(Career.load_saved().goals_done.size() == n, "Goals are saved")

	Career.delete_saved()
	Roster.align_override = {}
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_show_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
