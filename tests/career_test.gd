extends SceneTree
# Checks Career mode: a career starts on May's TV show, a TV match and a
# big show each month with the big shows in the right months, it saves and
# loads, popularity, title shots and belts, rivalries, a manager, a partner,
# McMann, turns, simmed matches, and a career match that plays the card and
# reports back. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

func wait(frames: int) -> void:
	for i in frames:
		await physics_frame

## Play matches (won) until it's month `m`'s big show.
func skip_to(c: Career, m: int) -> void:
	var guard := 0
	while not (c.month == m and c.is_ppv()) and guard < 40:
		c.event = {}
		c.report(true, "PINFALL")
		guard += 1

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
	check(c.month == 5 and c.year == 1 and not c.is_ppv(), "A career starts with May's TV show, year 1")
	check(c.show_name() == c.brand and c.brand in Career.BRANDS, "...on your brand's show, %s" % c.brand)
	check(c.foes().size() >= 1 and not c.foes().has("hank") and not c.foes().has(Career.BOSS), "Opponents aren't you or the boss (%s)" % [c.foes()])
	check(Career.BELTS.all(func(b): return not c.champion_of(b).is_empty() and not c.holds(b)), "Every belt has a champion, and it isn't you")
	check(c.champion_of("tag").size() == 2, "The tag belts have two champions")
	var lineup := c.lineup()
	check(lineup[0]["level"] == "" and lineup[0]["character"] == "hank" and lineup[1]["level"] == "easy",
			"You're Player 1 against Easy CPUs")
	c.popularity = 33
	c.save()
	var l := Career.load_saved()
	check(l != null and l.wrestler == "hank" and l.month == 5 and l.level == "easy" and l.foes() == c.foes()
			and l.popularity == 33 and l.belts == c.belts, "It saves and loads, card, popularity and belts too")

	# A month: the TV match, then the big show.
	c = Career.create("hank", "easy")
	c.rival = ""
	var pop := c.popularity
	c.report(true, "PINFALL", 3.0)
	check(c.is_ppv() and c.month == 5 and c.show_name() == "Blowback", "After TV comes the big show (%s)" % c.show_name())
	check(c.popularity == pop + 5 + 3, "A win and a 3-star match: +8 popularity (%d -> %d)" % [pop, c.popularity])
	c.event = {}
	c.rival = ""
	c.report(false, "SUBMISSION")
	check(c.month == 6 and not c.is_ppv() and c.wins == 1 and c.losses == 1, "Then next month's TV (1-1)")
	check(c.results_for(5)["tv"] == true and c.results_for(5)["ppv"] == false and c.results_for(6)["tv"] == null,
			"The calendar knows how they went")

	# Popularity and a win streak earn a title shot; win it and you're champion.
	c = Career.create("hank", "easy")
	c.popularity = 40
	c.streak = 1
	c.event = {}
	c.report(true, "PINFALL")
	check("mid" in c.shots, "Popular enough and on a streak: a Continental title shot (%s)" % [c.shots])
	check(c.card["title"] == "mid" and c.foes() == c.champion_of("mid"), "The big show is a title match against the champion")
	c.event = {}
	c.report(true, "PINFALL")
	check(c.holds("mid") and not "mid" in c.shots, "Win it and you're the Continental Champion")
	skip_to(c, 7)
	c.shots.clear()  # (Popular enough for a World title shot by now.)
	c.rival = ""
	c.pick_card()
	check(c.card["title"] == "mid" and c.holds("mid") and not c.foes().has("hank"), "...and you defend it at the next big show")
	c.event = {}
	c.report(false, "PINFALL")
	check(not c.holds("mid") and c.champion_of("mid") == [c.history[-1]["foes"][0]], "Lose a defense and they take the belt")

	# Over the Top: an 8-man rumble; winning it is a World title shot.
	c = Career.create("hank", "normal")
	skip_to(c, 2)
	check(c.match_type() == "rumble" and c.foes().size() == 7, "February: an 8-man Over the Top")
	check(c.lineup().all(func(e): return e["team"] == 0 or e["level"] == "normal"), "Everyone else in it is a CPU")
	for belt in Career.BELTS:  # (A year of wins: he's likely a champion by now.)
		if c.holds(belt):
			c._crown(belt)
	c.shots.clear()
	c.report(true, "OVER THE TOP")
	check("world" in c.shots, "Winning Over the Top earns a World title shot")
	check(c.year == 2, "It's year 2 by then")
	check(c.results_for(12)["ppv"] == true, "Last year's December still shows until it comes round again")

	# Rivalries: they run in on your TV match, then the grudge match, then a gimmick blowoff.
	c = Career.create("hank", "normal")
	c.shots.clear()
	c.popularity = 0  # No title shots to get in the way.
	c.streak = 0
	c.event = {}
	c._start_rivalry("rex", 1)
	c.pick_card()
	check(c.run_in().get("id", "") == "rex" and c.run_in()["side"] == "them" and not c.foes().has("rex"),
			"A rival runs in on your TV match")
	c.report(true, "PINFALL")
	check(c.heat == 2 and c.foes() == ["rex"] and c.card["note"] == "Grudge match", "Then it's the grudge match at the big show")
	c.event = {}
	c.report(false, "PINFALL")
	check(c.heat == 3 and c.rival == "rex", "Lose it and the rivalry goes on")
	c.event = {}
	c.report(true, "PINFALL")
	check(c.heat == 4, "They run in again")
	var guard := 0
	while c.foes() != ["rex"] and guard < 8:  # (June's show is the Gauntlet: it waits for a one-on-one show.)
		c.event = {}
		c.report(true, "PINFALL")
		guard += 1
	check(c.heat == 4 and c.foes() == ["rex"] and c.match_type() in Career.GIMMICKS, "...to a gimmick blowoff (%s)" % c.match_type())
	c.event = {}
	c.report(true, "PINFALL")
	check(c.rival == "" and c.heat == 0, "And then it's over")

	# A manager, and what happens when you push them too far.
	c = Career.create("hank", "normal")
	c.event = {"id": "manager_offer", "who": "duke", "text": "", "choices": ["Accept", "No thanks"]}
	c.answer(0)
	check(c.manager == "duke", "Accept a manager")
	check(not c.foes().has("duke"), "Your manager isn't booked against you")
	c.event = {"id": "manager_talk", "who": "duke", "text": "", "choices": ["Let them", "Do it yourself"]}
	c.answer(1)
	c.event = {"id": "manager_talk", "who": "duke", "text": "", "choices": ["Let them", "Do it yourself"]}
	c.answer(1)
	check(c.manager_trust <= 0 and c.run_in().get("id", "") == "duke" and c.run_in()["side"] == "them"
			if c.match_type() in Career.RUN_IN_TYPES else c.manager_trust <= 0, "Treat them badly and they run in against you")
	if c.run_in().get("id", "") == "duke":
		c.report(false, "PINFALL")
		check(c.manager == "", "...and they're not your manager any more")

	# A partner for tag matches and the tag belts.
	c = Career.create("hank", "normal")
	c.event = {"id": "partner_offer", "who": "rayo", "text": "", "choices": ["Team up", "No thanks"]}
	c.answer(0)
	check(c.partner == "rayo", "Team up with a partner")
	skip_to(c, 11)
	c.partner = "rayo"  # (In case they turned on you on the way.)
	c.pick_card()
	var tag := c.lineup()
	check(c.match_type() == "tag" and tag.size() == 4 and tag[2]["character"] == "rayo" and tag[2]["team"] == 0 and tag[1]["team"] == 1,
			"November is a tag match with your partner")

	# McMann: a heel who takes his hand gets backing; a face who refuses him doesn't.
	c = Career.create("hank", "normal")
	c.event = {"id": "boss_job", "who": "rex", "text": "", "choices": ["Do as he says", "Refuse"]}
	var before := c.losses
	c.answer(0)
	check(c.losses == before + 1 and c.boss_favor >= 25 and c.history[-1]["how"] == "LOST ON PURPOSE",
			"Do as McMann says: you lose, and he likes you")
	c.event = {"id": "boss_job", "who": "rex", "text": "", "choices": ["Do as he says", "Refuse"]}
	c.answer(1)
	check(c.boss_favor == 0, "Refuse him and he likes you less")

	# Turning.
	c = Career.create("hank", "normal")
	c.manager = "duke"  # A face.
	pop = c.popularity
	c.turn()
	check(c.alignment == "heel" and c.manager == "" and c.popularity == maxi(pop - 10, 0), "Turn heel: a face manager walks out")

	# Simmed matches.
	c = Career.create("hank", "hard")
	var wins := 0
	for i in 40:
		c.event = {}
		if c.sim():
			wins += 1
	check(c.history.size() == 40 and wins > 0 and wins < 40, "Simmed matches can go either way (%d of 40)" % wins)
	check(c.history.all(func(h): return h["how"] == "SIM"), "...and say so")

	# Brands: the roster is split, TV is your brand, Survivor Showdown is brand vs brand.
	c = Career.create("hank", "normal")
	check(Roster.ids().all(func(id): return id == "hank" or c.brands.has(id)), "Everyone else is on a brand")
	var on_brand: Array = Roster.ids().filter(func(id): return c.brand_of(id) == c.brand and id != "hank")
	check(on_brand.size() >= 5 and on_brand.size() <= 14, "The roster is split about in half (%d on %s)" % [on_brand.size(), c.brand])
	check(c.foes().all(func(id): return c.brand_of(id) == c.brand), "Your TV opponents are on your brand")
	skip_to(c, 11)
	c.partner = ""
	c.shots.erase("tag")
	if c.holds("tag"):
		c.belts["tag"] = ["duke", "rayo"]
	c.pick_card()
	check(c.foes().all(func(id): return c.brand_of(id) != c.brand), "Survivor Showdown: against the other brand (%s)" % c.card["note"])
	c.contract = 0
	c.event = {}
	c.week = 0
	c.pick_card()
	c.report(true, "PINFALL")
	check(c.event.get("id", "") == "contract_up", "When the contract's up, there's a choice")
	var was_brand := c.brand
	c.answer(1)
	check(c.brand != was_brand and c.contract == Career.CONTRACT_MONTHS, "Jump to the other brand, on a new contract")

	# Injuries: rest heals; wrestling hurt starts you beaten up.
	c = Career.create("hank", "normal")
	c.injury = 1
	var w0: Wrestler = load("res://scenes/wrestler.tscn").instantiate()
	c.apply_to(w0)
	check(is_equal_approx(w0.percent, Career.HURT_PERCENT), "Wrestling hurt: you start at %d%%" % int(Career.HURT_PERCENT))
	w0.free()
	var m := c.month
	c.rest()
	check(c.injury == 0 and c.month == m + 1 and not c.is_ppv(), "Rest a month and you're fit again")
	check(c.win_odds() > 0.0, "Odds are a number")

	# Training.
	c = Career.create("hank", "normal")
	c.points = 10
	check(c.train("strength") and c.stats["strength"] == 1 and c.points == 8, "Train Strength: 2 points for level 1")
	check(c.learn_finisher("tombstone_drop") and c.points == 3, "Learn a finisher for %d points" % Career.FINISHER_COST)
	check(not c.learn_finisher("diamond_elbow"), "Not enough points for another")
	var w1: Wrestler = load("res://scenes/wrestler.tscn").instantiate()
	var power := w1.power
	c.apply_to(w1)
	check(w1.power > power and w1.finisher == "tombstone_drop", "Your training and finisher are in the match")
	w1.free()
	check(Career.finisher_list().size() >= 10 and Career.signature_list().size() >= 10, "There are moves to learn")

	# Stables.
	c = Career.create("hank", "normal")
	c.event = {"id": "stable_invite", "who": ["duke", "rayo"], "name": "The Order", "text": "", "choices": ["Join", "No thanks"]}
	c.answer(0)
	check(c.stable.get("name", "") == "The Order" and not c.foes().has("duke") and not c.foes().has("rayo"),
			"Join a stable: your stable mates aren't booked against you")
	c.save()
	check(Career.load_saved().stable.get("members", []) == ["duke", "rayo"], "The stable is saved")

	# Awards and retirement.
	Career.hall_path = "user://career_test_hall.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Career.hall_path))
	c = Career.create("hank", "normal")
	c.history.append({"year": 1, "month": 8, "week": 1, "show": "SummerSmash", "match": "standard", "foes": ["rex"],
			"partner": "", "title": "", "won": true, "how": "PINFALL", "stars": 4.5})
	c._year_end_awards()
	check(c.awards.any(func(a): return a["award"] == "Match of the Year"), "A 4 1/2 star match is Match of the Year")
	c.popularity = 80
	c._add_popularity(0)
	var summary := c.retire()
	check(summary["hall"] and summary["best"].size() == 1 and summary["awards"].size() >= 1, "Retire a main-eventer: into the Hall of Fame")
	check(Career.hall_of_fame().size() == 1 and Career.load_saved() == null, "The Hall of Fame keeps them, and the career save is gone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Career.hall_path))

	# A match: the card, and the result goes back to the career.
	c = Career.create("hank", "easy")
	c.rival = ""
	c.pick_card()
	c.card["foes"] = ["duke"]
	c.card["match"] = "standard"
	c.card["run_in"] = {"id": "rex", "side": "them"}
	c.save()
	gs.mode = gs.Mode.CAREER
	gs.career = c
	gs.entrance_pending = false
	var main = load("res://scenes/main.tscn").instantiate()
	main.career_scene = ""  # Stay put after the match.
	main.items_enabled = false
	root.add_child(main)
	await wait(2)
	check(main.career == c and main.match_type == "standard", "A career match plays the card")
	check(main.wrestlers.size() == 2 and main.wrestlers[0].character == "hank" and main.wrestlers[0].brain == null,
			"You're the human in it")
	check(main.wrestlers[0].stocks == 1, "One fall")
	check(main.interference != null and main.interference.will_happen(), "The booked run-in is coming")
	var w: Wrestler = main.interference.run_in()
	check(w != null and w.character == "rex" and w.team == main.wrestlers[1].team, "...and they help the other side")
	main._end_match(main.wrestlers[0], "PINFALL")
	await create_timer(4.5).timeout
	check(c.is_ppv() and c.wins == 1, "Winning it moves the career on (%d-%d)" % [c.wins, c.losses])
	check(Career.load_saved().is_ppv(), "...and saves it")
	main.queue_free()
	await wait(2)

	Career.delete_saved()
	Roster.align_override = {}
	gs.career = null
	gs.mode = gs.Mode.VS
	print("career_test: %d failure(s)" % fails)
	quit(1 if fails > 0 else 0)
