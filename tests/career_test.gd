extends SceneTree
# Checks Career mode: a career starts on May's TV show, a TV match and a
# big show each month with the big shows in the right months, it saves and
# loads, popularity, title shots and belts, rivalries, a manager, a partner,
# Bigsby, turns, simmed matches, and a career match that plays the card and
# reports back. Run with:
#   godot --headless --fixed-fps 60 -s tests/career_test.gd

var fails := 0

func check(cond: bool, what: String) -> void:
	print(("PASS " if cond else "FAIL ") + what)
	if not cond: fails += 1

## A new career with no storylines for a while (they'd change the bookings
## these checks expect; the storyline checks start their own).
func fresh(level: String) -> Career:
	var c := Career.create("hank", level)
	c.arc_break = 999
	c.arc = {}
	c.event = {}
	c.scene.clear()
	for g in CareerGoals.GOALS:
		c.goals_done[g["id"]] = ""  # (Goals add popularity: career_show_test checks them.)
	c.pick_card()
	c.card["goal"] = {}  # (A booker's goal adds popularity too: booker tests check it.)
	return c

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
	check(Career.SHOWS[3]["name"] == "The Massive Show", "Month 4 is the Massive Show")
	check(Career.SHOWS[9]["match"] == "cash", "Month 10 is the Cash Grab")
	check(Career.SHOWS.all(func(s): return s["match"] in gs.MATCH_TYPES), "Every show is a real match type")

	var c := fresh("easy")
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
	c = fresh("easy")
	c.rival = ""
	var pop := c.popularity
	c.report(true, "PINFALL", 3.0)
	check(c.is_ppv() and c.month == 5 and c.show_name() == "Aftershock", "After TV comes the big show (%s)" % c.show_name())
	check(c.popularity == pop + 3, "A TV win and a 3-star match: +3 popularity (%d -> %d)" % [pop, c.popularity])
	c.event = {}
	c.rival = ""
	c.report(false, "SUBMISSION")
	check(c.month == 6 and not c.is_ppv() and c.wins == 1 and c.losses == 1, "Then next month's TV (1-1)")
	check(c.results_for(5)["tv"] == true and c.results_for(5)["ppv"] == false and c.results_for(6)["tv"] == null,
			"The calendar knows how they went")

	# The rankings: win your way up to number one, and the champion comes to
	# see you; take the shot and win it, and you're champion.
	c = fresh("easy")
	c.popularity = 22
	check(c.division() == "tv" and c.rank_of("tv") == 0, "Popular enough to go after the TV title (%s)" % c.division())
	var unranked: String = c._free(c.rankings["tv"] + c._all_champions())[0]
	c.card["foes"] = [unranked]
	c.card["match"] = "standard"
	c.card["title"] = ""
	c.report(true, "PINFALL")
	check(c.rank_of("tv") == 5, "A win puts you in the TV title rankings at number five")
	var above: String = c.rankings["tv"][1]
	c.event = {}
	c.card = {"kind": "tv", "match": "standard", "foes": [above], "partner": "", "title": "", "run_in": {}, "note": ""}
	c.report(true, "PINFALL")
	# (A title change on the show can move people around: you're above them, at two or better.)
	var below: int = c.rankings["tv"].find(above)
	check(c.rank_of("tv") <= 2 and (below == -1 or below == c.rank_of("tv")), "Beat number two and you take their place")
	c.event = {}
	c.card = {"kind": "tv", "match": "standard", "foes": c.champion_of("tv").duplicate(), "partner": "", "title": "", "run_in": {}, "note": ""}
	c.report(true, "PINFALL")
	check(c.rank_of("tv") == 1, "Beat the TV champion (not for the belt) and you're number one")
	check(not "tv" in c.shots and c.card["title"] == "", "...which isn't a title match by itself")
	c.event = {}
	c.arc_break = 0
	CareerStory.tick(c)
	check(c.event.get("kind", "") == "title" and c.event.get("belt", "") == "tv" and c.event["who"] == c.champion_of("tv")[0],
			"Number one: the TV champion comes to see you")
	c.answer(0)
	check(c.arc.get("id", "") == "title_shot", "Take the shot: the number one contender's storyline")
	var g := 0
	while c.arc.get("id", "") == "title_shot" and g < 8:
		c.event = {}
		c.report(true, "PINFALL")
		g += 1
	check(c.holds("tv") and c.history[-1]["title"] == "tv" and c.history[-1]["show"] != c.brand, "...and you win the TV title at the big show")
	check(c.rank_of("tv") == 0, "The champion isn't in the rankings")
	c.arc = {}
	c.event = {}
	c.arc_break = 999
	c.month = 7  # (Back to where the old checks pick up.)
	c.week = 0
	c.pick_card()
	skip_to(c, 7)
	c.event = {}
	c.report(true, "PINFALL")
	c.shots.clear()  # (Popular enough for a World title shot by now.)
	c.rival = ""
	c.pick_card()
	check(not c.is_ppv() and c.card["title"] == "tv" and c.holds("tv") and not c.foes().has("hank"), "...and you defend it on TV")
	c.event = {}
	c.report(false, "PINFALL")
	check(not c.holds("tv") and c.champion_of("tv") == [c.history[-1]["foes"][0]], "Lose a defense and they take the belt")

	# The other belts: House at the big shows, Hardcore in Hardcore Rules matches.
	check(Career.BELTS == ["world", "tv", "house", "tag", "hardcore"], "Five belts: World, TV, House, Tag Team, Hardcore")
	c = fresh("normal")
	c.event = {}
	c.report(true, "PINFALL")
	c.shots.assign(["hardcore"])
	c.pick_card()
	check(c.is_ppv() and c.card["title"] == "hardcore" and c.match_type() == Career.HARDCORE_MATCH, "A Hardcore title match is Hardcore Rules")
	c.shots.assign(["house"])
	c.pick_card()
	check(c.card["title"] == "house" and c.champion_of("house").all(func(x): return x in c.foes()), "The House title is on the line at a big show")  # (Sometimes a Triple Threat.)
	c.belts["house"] = ["hank"]
	c.shots.assign(["world"])
	c.pick_card()
	c.event = {}
	c.report(true, "PINFALL")
	check(c.holds("world") and not c.holds("house") and not c.champion_of("house").is_empty(), "Win the World title and you give up the House title")

	# Over the Top: an 8-man rumble; winning it is a World title shot.
	c = fresh("normal")
	skip_to(c, 2)
	check(c.match_type() == "rumble" and c.foes().size() == 7, "February: an 8-man Over the Top")
	check(c.lineup().all(func(e): return e["team"] == 0 or e["level"] == "normal"), "Everyone else in it is a CPU")
	for belt in Career.BELTS:  # (A year of wins: he's likely a champion by now.)
		if c.holds(belt):
			c._crown(belt)
	c.shots.clear()
	c.popularity = 60
	c.report(true, "OVER THE TOP")
	check("world" in c.shots, "Winning Over the Top earns a World title shot")
	check(c.year == 2, "It's year 2 by then")
	check(c.results_for(12)["ppv"] == true, "Last year's December still shows until it comes round again")

	# Over the Top before you're popular enough: no shot yet.
	c = fresh("normal")
	skip_to(c, 2)
	for belt in Career.BELTS:
		if c.holds(belt):
			c._crown(belt)
	c.shots.clear()
	c.popularity = 20
	c.report(true, "OVER THE TOP")
	check(not "world" in c.shots, "Win Over the Top too early and it's just a big win")

	# The Cash Grab: win the briefcase, cash it in when you like.
	c = fresh("normal")
	skip_to(c, 10)
	for belt in Career.BELTS:
		if c.holds(belt):
			c._crown(belt)
	c.shots.clear()
	c.rival = ""
	c.popularity = 50
	c.pick_card()
	check(c.match_type() == "cash" and c.foes().size() == 1, "October: the Cash Grab ladder match")
	c.event = {}
	c.report(true, "LADDER")
	check(c.has_briefcase() and int(c.briefcase["months"]) == Career.BRIEFCASE_MONTHS, "Win it and the briefcase is yours for a year")
	c.event = {}
	c.shots.clear()
	c.rival = ""
	c.pick_card()
	check(c.can_cash_in(), "You can cash in any time")
	var champ: String = c.champion_of("world")[0]
	var was_month := c.month
	var was_week := c.week
	var was_card := c.card.duplicate()
	c.cash_in("after")
	check(c.card["title"] == "world" and c.foes() == [champ] and float(c.card["foe_percent"]) == Career.CASH_INS["after"]["percent"],
			"Cashing in: a World title match against the beaten-up champion")
	check(not c.has_briefcase() and not c.can_cash_in(), "...and the briefcase is used up")
	c.save()
	check(Career.load_saved().card.has("cash_in"), "A cash-in waiting to happen is saved")
	c.report(true, "PINFALL")
	check(c.holds("world") and c.month == was_month and c.week == was_week, "Win it and you're the World Champion, then the show goes on")
	check(c.card.get("foes", []) == was_card["foes"] and not c.card.has("cash_in"), "...with the match that was next")

	# Not popular enough: someone else gets the briefcase. And it runs out.
	c = fresh("normal")
	skip_to(c, 10)
	for belt in Career.BELTS:
		if c.holds(belt):
			c._crown(belt)
	c.shots.clear()
	c.popularity = 10
	c.card = {}  # (Winning every week on the way here can leave a CPU's cash-in booked.)
	c.briefcase = {}
	c.pick_card()
	check(c.match_type() != "cash", "Not popular enough: you're not in the ladder match")
	c.event = {}
	c.report(true, "PINFALL")
	check(c.briefcase.get("holder", "") != "" and not c.has_briefcase(), "...and a CPU wins the briefcase (%s)" % c.briefcase.get("holder", ""))
	c.briefcase = {"holder": "hank", "months": 1}
	c._next_month()
	check(c.briefcase.is_empty(), "Don't cash in for a year and it runs out")

	# A CPU with the briefcase cashes in on you, right after a big show.
	c = fresh("normal")
	skip_to(c, 6)
	c.belts["world"] = ["hank"]
	c.briefcase = {"holder": "rex", "months": 1}
	c.rival = ""
	c.event = {}
	c.report(true, "PINFALL")
	check(c.card.get("cash_in", "") == "them" and c.foes() == ["rex"] and c.card["title"] == "world", "Its last month: REX cashes in on the champion, you")
	c.turn()
	check(c.card.get("cash_in", "") == "them", "...and nothing else gets booked over it")
	c.event = {}
	c.report(false, "PINFALL")
	check(c.champion_of("world") == ["rex"] and not c.card.has("cash_in"), "Lose and REX is the World Champion")

	# Old saves: the Continental title is the TV title now.
	c = fresh("normal")
	c.save()
	var old := ConfigFile.new()
	old.load(Career.save_path)
	var old_belts: Dictionary = old.get_value("titles", "belts")
	old_belts["mid"] = old_belts["tv"]
	old_belts.erase("tv")
	old.set_value("titles", "belts", old_belts)
	old.set_value("titles", "shots", ["mid"])
	old.save(Career.save_path)
	l = Career.load_saved()
	check(l.belts.has("tv") and not l.belts.has("mid") and l.shots.size() == 1 and l.shots[0] == "tv", "An old save's Continental title is the TV title")

	# Rivalries: they run in on your TV match, then the grudge match, then a gimmick blowoff.
	c = fresh("normal")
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
	c = fresh("normal")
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
	c = fresh("normal")
	c.event = {"id": "partner_offer", "who": "rayo", "text": "", "choices": ["Team up", "No thanks"]}
	c.answer(0)
	check(c.partner == "rayo", "Team up with a partner")
	skip_to(c, 11)
	c.partner = "rayo"  # (In case they turned on you on the way.)
	c.pick_card()
	var tag := c.lineup()
	check(c.match_type() == "tag" and tag.size() == 4 and tag[2]["character"] == "rayo" and tag[2]["team"] == 0 and tag[1]["team"] == 1,
			"November is a tag match with your partner")

	# Bigsby: a heel who takes his hand gets backing; a face who refuses him doesn't.
	c = fresh("normal")
	c.event = {"id": "boss_job", "who": "rex", "text": "", "choices": ["Do as he says", "Refuse"]}
	var before := c.losses
	c.answer(0)
	check(c.losses == before + 1 and c.boss_favor >= 25 and c.history[-1]["how"] == "LOST ON PURPOSE",
			"Do as Bigsby says: you lose, and he likes you")
	c.event = {"id": "boss_job", "who": "rex", "text": "", "choices": ["Do as he says", "Refuse"]}
	c.answer(1)
	check(c.boss_favor == 0, "Refuse him and he likes you less")

	# Turning.
	c = fresh("normal")
	c.manager = "duke"  # A face.
	pop = c.popularity
	c.turn()
	check(c.alignment == "heel" and c.manager == "" and c.popularity == maxi(pop - 10, 0), "Turn heel: a face manager walks out")

	# Simmed matches.
	c = fresh("hard")
	var wins := 0
	for i in 40:
		c.event = {}
		if c.sim():
			wins += 1
	check(c.history.size() == 40 and wins > 0 and wins < 40, "Simmed matches can go either way (%d of 40)" % wins)
	check(c.history.all(func(h): return h["how"] == "SIM"), "...and say so")

	# Brands: the roster is split, TV is your brand, Last Team Standing is brand vs brand.
	c = fresh("normal")
	check(Roster.ids().all(func(id): return id == "hank" or c.brands.has(id)), "Everyone else is on a brand")
	var on_brand: Array = Roster.ids().filter(func(id): return c.brand_of(id) == c.brand and id != "hank")
	var others := Roster.ids().size() - 1
	check(on_brand.size() >= others * 0.3 and on_brand.size() <= others * 0.7, "The roster is split about in half (%d on %s)" % [on_brand.size(), c.brand])
	check(c.foes().all(func(id): return c.brand_of(id) == c.brand), "Your TV opponents are on your brand")
	skip_to(c, 11)
	c.partner = ""
	c.shots.erase("tag")
	if c.holds("tag"):
		c.belts["tag"] = ["duke", "rayo"]
	c.pick_card()
	check(c.foes().all(func(id): return c.brand_of(id) != c.brand), "Last Team Standing: against the other brand (%s)" % c.card["note"])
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
	c = fresh("normal")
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
	c = fresh("normal")
	c.points = 10
	check(c.train("strength") and c.stats["strength"] == 1 and c.points == 8, "Train Strength: 2 points for level 1")
	check(not c.learn_finisher("tombstone_drop") and c.points == 8, "Top power finishers are locked at the start")
	check(Career.tier_of("relampago_swing") == 0 and Career.tier_of("tombstone_drop") == Career.FINISHER_TIERS.size() - 1, "Finishers are tiered by damage")
	var w2: Wrestler = load("res://scenes/wrestler.tscn").instantiate()
	c.apply_to(w2)
	check(w2.finisher == "boulder_slam", "Hank starts with a Low finisher, not his own (%s)" % w2.finisher)
	w2.free()
	c.news.clear()
	c._add_popularity(Career.FINISHER_TIERS[2][0] - c.peak)
	check(c.finisher_unlocked("hurricane_leg_drop") and c.current_finisher() == "hurricane_leg_drop", "Popular enough and his own finisher's back")
	check(c.news.any(func(n): return "High power finishers unlocked" in n), "The news says what unlocked")
	c._add_popularity(-30)
	check(c.finisher_unlocked("hurricane_leg_drop"), "Unlocks stay when popularity drops")
	c._add_popularity(Career.FINISHER_TIERS[3][0] - c.popularity)
	check(c.learn_finisher("tombstone_drop") and c.points == 3, "Learn a finisher for %d points" % Career.FINISHER_COST)
	check(not c.learn_finisher("diamond_elbow"), "Not enough points for another")
	var w1: Wrestler = load("res://scenes/wrestler.tscn").instantiate()
	var power := w1.power
	c.apply_to(w1)
	check(w1.power > power and w1.finisher == "tombstone_drop", "Your training and finisher are in the match")
	w1.free()
	check(Career.finisher_list().size() >= 10 and Career.signature_list().size() >= 10, "There are moves to learn")

	# Stables.
	c = fresh("normal")
	c.event = {"id": "stable_invite", "who": ["duke", "rayo"], "name": "The Order", "text": "", "choices": ["Join", "No thanks"]}
	c.answer(0)
	check(c.stable.get("name", "") == "The Order" and not c.foes().has("duke") and not c.foes().has("rayo"),
			"Join a stable: your stable mates aren't booked against you")
	c.save()
	check(Career.load_saved().stable.get("members", []) == ["duke", "rayo"], "The stable is saved")

	# Awards and retirement.
	Career.hall_path = "user://career_test_hall.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Career.hall_path))
	c = fresh("normal")
	c.history.append({"year": 1, "month": 8, "week": 1, "show": "Heatwave", "match": "standard", "foes": ["rex"],
			"partner": "", "title": "", "won": true, "how": "PINFALL", "stars": 4.5})
	c._year_end_awards()
	check(c.awards.any(func(a): return a["award"] == "Match of the Year"), "A 4 1/2 star match is Match of the Year")
	c.popularity = 80
	c._add_popularity(0)
	var summary := c.retire()
	check(summary["hall"] and summary["best"].size() == 1 and summary["awards"].size() >= 1, "Retire a main-eventer: into the Hall of Fame")
	check(Career.hall_of_fame().size() == 1 and Career.load_saved() == null, "The Hall of Fame keeps them, and the career save is gone")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Career.hall_path))

	# Storylines: a cast, one beat per match, scenes, then a break and another.
	c = fresh("normal")
	c.partner = "duke"
	CareerStory.start(c, "betrayal")
	c.pick_card()
	check(c.card.get("arc", "") == "betrayal" and c.match_type() == "tag" and c.card["partner"] == "duke",
			"The Betrayal starts: a tag match with your partner")
	check(not c.card["scene"].is_empty() and c.card["scene"][0][0] == "duke" and not "{" in c.card["scene"][0][1],
			"...with a scene first, names filled in (%s)" % [c.card["scene"][0]])
	var villain: String = c.arc["cast"]["villain"]
	check(Roster.alignment(villain) != c.alignment and villain != "duke", "The villain is from the other side (%s)" % villain)
	pop = c.popularity
	c.event = {}
	c.report(false, "PINFALL")
	check(c.popularity == pop, "A storyline loss on TV costs nothing (%d -> %d)" % [pop, c.popularity])
	check(c.is_ppv() and c.card.get("arc", "") == "betrayal" and int(c.arc["beat"]) == 1, "The next beat is at the big show")
	c.event = {}
	c.report(true, "PINFALL")
	check(c.partner == "" and not c.scene.is_empty(), "After it, your partner turns on you (with a scene)")
	var guard2 := 0
	while not c.arc.is_empty() and guard2 < 10:
		c.event = {}
		c.report(true, "PINFALL")
		guard2 += 1
	check("betrayal" in c.arcs_done and c.arc.get("id", "") != "betrayal", "It ends")
	check(c.history.slice(-2).all(func(h): return h["foes"].has("duke") or h["foes"].size() == 1 or h["match"] in Career.MULTI), "...after facing your old partner")
	c.arc = {}
	c.event = {}
	c.arc_break = 0
	c.week = 0
	CareerStory.tick(c)
	check(c.event.get("id", "") == "offer", "With no storyline, somebody makes you an offer (%s)" % c.event.get("kind", ""))
	c.answer(1)
	check(not c.arc.is_empty(), "...and saying no starts a storyline too (%s)" % c.arc.get("id", ""))
	c.save()
	check(Career.load_saved().arc.get("id", "") == c.arc["id"], "The storyline is saved")

	# The champion storylines: a face champion gets Bigsby's offer.
	c = fresh("normal")
	c.alignment = "face"
	c.belts["tv"] = ["hank"]
	check(CareerStory.champion_arc(c) == "boss_offer", "A face champion gets Mr. Bigsby's offer")
	c.arc_break = 0
	CareerStory.tick(c)
	c.pick_card()
	check(c.card.get("arc", "") == "boss_offer", "...as the next match")
	c.event = {}
	c.report(true, "PINFALL")
	check(c.event.get("id", "") == "arc_turn_offer", "After it he asks you to turn heel")
	var keep := c.event.duplicate()
	c.answer(1)
	check(c.arc.get("id", "") == "boss_feud" and c.rival == Career.BOSS and c.alignment == "face",
			"Refuse: Mr. Bigsby is your rival")
	c.event = keep
	c.arc = {}
	c.rival = ""
	c.answer(0)
	check(c.alignment == "heel" and c.manager == Career.BOSS and c.arc.get("id", "") == "boss_corner",
			"Accept: you turn heel and he's your manager")
	c = fresh("normal")
	c.alignment = "heel"
	c.belts["world"] = ["hank"]
	check(CareerStory.champion_arc(c) == "boss_corner", "A heel champion gets him as a manager")
	c.arc_break = 0
	CareerStory.tick(c)
	check(c.manager == Career.BOSS, "...straight away")
	c.pick_card()
	check(c.card["title"] == "world", "...and the story's matches are title defenses (%s)" % c.card["title"])

	# A match: the card, and the result goes back to the career.
	c = fresh("easy")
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
	await create_timer(6.0).timeout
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
