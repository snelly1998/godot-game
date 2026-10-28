class_name Career
extends RefCounted
## Career mode: your own wrestler (from Create a Wrestler) works one weekly
## TV match and one big show a month. The big shows follow the wrestling
## year: Over the Top in month 2, Rasslemadness in month 4, Cash Grab in
## month 10. A career starts in month 5, so Rasslemadness is the end of your
## first year. Any match can be played or simmed.
##
## On top of that:
##  - Popularity (0-100): wins, big wins and good matches (the star rating)
##    raise it, losses lower it. It decides your spot on the card and your
##    title shots.
##  - Belts: the World, Continental and Tag Team titles, each held by
##    someone on the roster. Get popular enough (and win a couple in a row)
##    for a shot at a big show; win it and you defend it at the next ones.
##    Win Over the Top or the Cash Grab for a World title shot.
##  - Rivalries: lose to someone (or get jumped) and it starts. They run in
##    on your weekly match, you face them at the next big show, and if they
##    beat you there it ends in a gimmick match.
##  - A manager, who comes out to help you sometimes. Treat them badly and
##    they turn on you.
##  - A tag partner, for tag matches and the Tag Team titles. They can turn
##    on you too.
##  - Mr. McMann runs the company. Popular faces he doesn't like get handicap
##    matches and get screwed out of title matches. A heel he likes gets help.
##  - Face/heel turns, from the career screen or from the choices that come up.
##
## scripts/career_screen.gd shows it, main.gd plays the matches.
## Saved to user://career.cfg (FILE), one section per part (see save()), so
## a new part can get a section of its own without touching the others.

const FILE := "user://career.cfg"
const VERSION := 2
const START_MONTH := 5
const TV_NAME := "Monday Night Brawl"
const BOSS := "mcmann"  ## Mr. McMann: runs the company, never booked as a regular opponent.
const MONTH_NAMES := ["January", "February", "March", "April", "May", "June", "July",
		"August", "September", "October", "November", "December"]
## One big show a month: {name, match (a GameSettings.MATCH_TYPES id), foes (how
## many opponents)}. A tag match's foes count both of them; you get a partner.
const SHOWS := [
	{"name": "New Year's Riot", "match": "standard", "foes": 1},
	{"name": "Over the Top", "match": "rumble", "foes": 7},
	{"name": "Elimination Cage", "match": "cage", "foes": 1},
	{"name": "Rasslemadness", "match": "standard", "foes": 1},
	{"name": "Blowback", "match": "standard", "foes": 1},
	{"name": "King of the Canvas", "match": "gauntlet", "foes": 3},
	{"name": "Hardcore Rules", "match": "backstage", "foes": 1},
	{"name": "SummerSmash", "match": "standard", "foes": 1},
	{"name": "No Forgiveness", "match": "tencount", "foes": 1},
	{"name": "Cash Grab", "match": "cash", "foes": 1},
	{"name": "Survivor Showdown", "match": "tag", "foes": 2},
	{"name": "End of Days", "match": "shed", "foes": 1},
]
const LEVELS := ["easy", "normal", "hard"]
const BELTS := ["world", "mid", "tag"]
const BELT_NAMES := {"world": "World Heavyweight Championship", "mid": "Continental Championship",
		"tag": "Tag Team Championship"}
const BELT_SHORT := {"world": "World", "mid": "Continental", "tag": "Tag Team"}
## The popularity a title shot needs (and SHOT_STREAK wins in a row).
const SHOT_AT := {"mid": 30, "tag": 25, "world": 65}
const SHOT_STREAK := 2
## One-on-one match types a title match or a grudge match can be.
const SINGLES := ["standard", "cage", "backstage", "tencount", "shed", "tapout", "iron"]
## The blowoff of a rivalry is one of these.
const GIMMICKS := ["cage", "backstage", "tencount", "shed", "tapout"]
const SPOTS := [[0, "Opener"], [25, "Midcard"], [50, "Upper midcard"], [75, "Main event"]]
const RUN_IN_TYPES := ["standard", "tag", "cash", "backstage", "tencount", "iron", "tapout", "tlc"]  ## = Interference.ALLOWED
const MANAGER_RUN_IN := 0.35  ## The chance your manager comes out to help.

static var save_path := FILE  ## Tests point this somewhere else.

var wrestler: String = ""      ## Your Roster id.
var level: String = "normal"   ## How good the opponents are.
var year: int = 1
var month: int = START_MONTH   ## 1-12: the next match's month.
var week: int = 0              ## 0: the weekly TV match is next, 1: the big show.
var wins: int = 0
var losses: int = 0
var streak: int = 0            ## Wins in a row.
var popularity: int = 10
var alignment: String = "face"
## Who holds each belt (Roster ids; yours when it's you). The tag belts have two.
var belts: Dictionary = {}
var shots: Array[String] = []  ## Belts you've earned a shot at.
var rival: String = ""
## How far the rivalry's got: 1 they'll run in on your TV match, 2 the grudge
## match at the next big show, 3 they run in again, 4 the gimmick blowoff.
var heat: int = 0
var manager: String = ""
var manager_trust: int = 3     ## 0 and they turn on you.
var partner: String = ""       ## Your regular tag partner.
var partner_trust: int = 3
var boss_favor: int = 0        ## What McMann thinks of you, -100 to 100.
## The next match: {kind ("tv"/"ppv"), match, foes, partner, title, run_in
## ({id, side: "you"/"them"} or empty), note}. Picked once, so a restart
## or a trip to the menu doesn't reroll it.
var card: Dictionary = {}
## Every match so far: {year, month, week, show, match, foes, partner, title, won, how}.
var history: Array[Dictionary] = []
var news: Array[String] = []   ## What happened since the last match.
## A choice waiting for an answer: {id, who, text, choices}. Empty if none.
var event: Dictionary = {}


## A new career for `id`, starting in month 5 of year 1.
static func create(id: String, cpu_level: String = "normal") -> Career:
	var c := Career.new()
	c.wrestler = id
	c.level = cpu_level if cpu_level in LEVELS else "normal"
	c.alignment = Roster.alignment(id)
	for belt in BELTS:
		c._crown(belt)
	c.pick_card()
	return c


## The saved career, or null if there isn't one (or its wrestler's gone).
static func load_saved() -> Career:
	var cfg := ConfigFile.new()
	if cfg.load(save_path) != OK:
		return null
	var c := Career.new()
	c.wrestler = String(cfg.get_value("career", "wrestler", ""))
	if not Roster.has(c.wrestler):
		return null
	var version := int(cfg.get_value("career", "version", 1))
	c.level = String(cfg.get_value("career", "level", "normal"))
	c.year = maxi(1, int(cfg.get_value("career", "year", 1)))
	c.month = clampi(int(cfg.get_value("career", "month", START_MONTH)), 1, 12)
	c.week = clampi(int(cfg.get_value("career", "week", 1 if version < 2 else 0)), 0, 1)
	c.alignment = String(cfg.get_value("career", "alignment", Roster.alignment(c.wrestler)))
	c.wins = int(cfg.get_value("record", "wins", 0))
	c.losses = int(cfg.get_value("record", "losses", 0))
	c.streak = int(cfg.get_value("record", "streak", 0))
	c.popularity = clampi(int(cfg.get_value("popularity", "value", 10)), 0, 100)
	c.belts = cfg.get_value("titles", "belts", {})
	c.shots.assign(cfg.get_value("titles", "shots", []))
	c.rival = String(cfg.get_value("rivalry", "rival", ""))
	c.heat = int(cfg.get_value("rivalry", "heat", 0))
	c.manager = String(cfg.get_value("manager", "id", ""))
	c.manager_trust = int(cfg.get_value("manager", "trust", 3))
	c.partner = String(cfg.get_value("partner", "id", ""))
	c.partner_trust = int(cfg.get_value("partner", "trust", 3))
	c.boss_favor = int(cfg.get_value("mcmann", "favor", 0))
	c.card = cfg.get_value("card", "match", {}) if version >= 2 else {}
	c.event = cfg.get_value("events", "pending", {})
	c.news.assign(cfg.get_value("events", "news", []))
	for h in cfg.get_value("history", "shows", []):
		c.history.append(h)
	# Anyone who's been deleted from the roster since.
	for belt in BELTS:
		var holders: Array = c.belts.get(belt, [])
		if holders.is_empty() or holders.any(func(id): return not Roster.has(id)):
			c._crown(belt)
	if not Roster.has(c.rival):
		c.rival = ""
		c.heat = 0
	if not Roster.has(c.manager):
		c.manager = ""
	if not Roster.has(c.partner):
		c.partner = ""
	if not c._card_ok():
		c.pick_card()
	return c


static func has_saved() -> bool:
	return load_saved() != null


static func delete_saved() -> void:
	if FileAccess.file_exists(save_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("career", "version", VERSION)
	cfg.set_value("career", "wrestler", wrestler)
	cfg.set_value("career", "level", level)
	cfg.set_value("career", "year", year)
	cfg.set_value("career", "month", month)
	cfg.set_value("career", "week", week)
	cfg.set_value("career", "alignment", alignment)
	cfg.set_value("record", "wins", wins)
	cfg.set_value("record", "losses", losses)
	cfg.set_value("record", "streak", streak)
	cfg.set_value("popularity", "value", popularity)
	cfg.set_value("titles", "belts", belts)
	cfg.set_value("titles", "shots", shots)
	cfg.set_value("rivalry", "rival", rival)
	cfg.set_value("rivalry", "heat", heat)
	cfg.set_value("manager", "id", manager)
	cfg.set_value("manager", "trust", manager_trust)
	cfg.set_value("partner", "id", partner)
	cfg.set_value("partner", "trust", partner_trust)
	cfg.set_value("mcmann", "favor", boss_favor)
	cfg.set_value("card", "match", card)
	cfg.set_value("events", "pending", event)
	cfg.set_value("events", "news", news)
	cfg.set_value("history", "shows", history)
	cfg.save(save_path)


func _card_ok() -> bool:
	if card.is_empty() or String(card.get("kind", "")) != ("ppv" if is_ppv() else "tv"):
		return false
	var people: Array = card.get("foes", []).duplicate()
	if card.get("partner", "") != "":
		people.append(card["partner"])
	if not card.get("run_in", {}).is_empty():
		people.append(card["run_in"]["id"])
	return not people.is_empty() and people.all(func(id): return Roster.has(id))


# --- Where you are ---

## This month's big show.
func show() -> Dictionary:
	return SHOWS[month - 1]


func is_ppv() -> bool:
	return week == 1


## "Monday Night Brawl", or the big show's name.
func show_name() -> String:
	return show()["name"] if is_ppv() else TV_NAME


func match_type() -> String:
	return String(card.get("match", "standard"))


func foes() -> Array:
	return card.get("foes", [])


static func month_name(m: int) -> String:
	return MONTH_NAMES[m - 1]


## "Opener", "Midcard"...
func spot() -> String:
	var name: String = SPOTS[0][1]
	for s in SPOTS:
		if popularity >= int(s[0]):
			name = s[1]
	return name


func holds(belt: String) -> bool:
	return belts.get(belt, []).has(wrestler)


func champion_of(belt: String) -> Array:
	return belts.get(belt, [])


## "HANK", from the roster.
static func tag_of(id: String) -> String:
	return Roster.info(id)["tag"] if Roster.has(id) else id.to_upper()


static func name_of(id: String) -> String:
	return Roster.info(id)["name"] if Roster.has(id) else id


## "HANK", or "HANK & DUKE".
func champion_line(belt: String) -> String:
	var names: Array[String] = []
	for id in champion_of(belt):
		names.append("YOU" if id == wrestler else tag_of(id))
	return " & ".join(names) if not names.is_empty() else "Vacant"


# --- Booking the next match ---

## Everyone who can be booked against you, in a random order (not you, the
## boss, your manager or your partner, or anyone in `taken`).
func _free(taken: Array) -> Array:
	var pool: Array = Roster.ids().filter(func(id): return id != wrestler and id != BOSS
			and id != manager and id != partner and not id in taken)
	pool.shuffle()
	return pool


func _pick_foes(n: int, taken: Array = []) -> Array:
	var pool := _free(taken)
	var out := []
	for i in n:
		out.append(pool[i % pool.size()] if not pool.is_empty() else Roster.ids()[i % Roster.ids().size()])
	return out


## Which singles title is on the line for you at this big show ("" for none):
## defending one you hold comes first, then a shot you've earned.
func _singles_title() -> String:
	for belt in ["world", "mid"]:
		if holds(belt) or belt in shots:
			return belt
	return ""


## Pick the next match.
func pick_card() -> void:
	var c := {"kind": "ppv" if is_ppv() else "tv", "match": "standard", "foes": [], "partner": "",
			"title": "", "run_in": {}, "note": ""}
	if is_ppv():
		_book_ppv(c)
	else:
		_book_tv(c)
	_add_run_in(c)
	card = c


func _book_ppv(c: Dictionary) -> void:
	var ppv := show()
	var type: String = ppv["match"]
	c["match"] = type
	match type:
		"rumble", "cash", "gauntlet":
			c["foes"] = _pick_foes(int(ppv["foes"]))
			if type != "gauntlet":
				c["note"] = "The winner gets a World title shot"
			return
		"tag":
			_book_tag(c, true)
			return
	var title := _singles_title()
	if title != "":
		c["title"] = title
		if not type in SINGLES:
			c["match"] = "standard"
		if holds(title):
			c["foes"] = [rival] if rival != "" and not _holds_any(rival) else _pick_foes(1, _all_champions())
			c["note"] = "%s title defense" % BELT_SHORT[title]
		else:
			c["foes"] = [champion_of(title)[0]]
			c["note"] = "%s title match" % BELT_SHORT[title]
		return
	if rival != "" and heat in [2, 4]:
		c["foes"] = [rival]
		if heat == 4:
			c["match"] = GIMMICKS.pick_random()
			c["note"] = "The blowoff: %s" % GameSettings.MATCH_NAMES[c["match"]]
		else:
			if not type in SINGLES:
				c["match"] = "standard"
			c["note"] = "Grudge match"
		return
	if partner != "" and (holds("tag") or "tag" in shots):
		_book_tag(c, true)
		return
	c["foes"] = _pick_foes(1)


## A tag match, with your partner (or someone the office pairs you with).
func _book_tag(c: Dictionary, big_show: bool) -> void:
	c["match"] = "tag"
	c["partner"] = partner if partner != "" else _pick_foes(1)[0]
	var taken := [c["partner"]]
	if partner != "" and holds("tag") and (big_show or randf() < 0.5):
		c["title"] = "tag"
		c["foes"] = _pick_foes(2, taken + champion_of("tag"))
		c["note"] = "Tag Team title defense"
	elif partner != "" and big_show and "tag" in shots and not champion_of("tag").has(c["partner"]):
		c["title"] = "tag"
		c["foes"] = champion_of("tag").duplicate()
		c["note"] = "Tag Team title match"
	else:
		c["foes"] = _pick_foes(2, taken)


func _book_tv(c: Dictionary) -> void:
	if rival != "" and heat in [1, 3]:
		c["foes"] = _pick_foes(1, [rival])
		c["run_in"] = {"id": rival, "side": "them"}
		c["note"] = "%s is lurking" % tag_of(rival)
		return
	if alignment == "face" and popularity >= 50 and boss_favor <= -20 and randf() < 0.5:
		c["foes"] = _pick_foes(2)
		c["note"] = "Handicap match, booked by Mr. McMann"
		return
	if partner != "" and (holds("tag") or randf() < 0.3):
		_book_tag(c, false)
		return
	c["foes"] = _pick_foes(1)


## Who might run in: McMann at a title match, or your manager.
func _add_run_in(c: Dictionary) -> void:
	if not c["run_in"].is_empty() or not c["match"] in RUN_IN_TYPES:
		return
	var in_match: Array = c["foes"] + [c["partner"]]
	if c["title"] != "" and not BOSS in in_match:
		if alignment == "face" and boss_favor <= -30 and randf() < 0.5:
			c["run_in"] = {"id": BOSS, "side": "them"}
			return
		if alignment == "heel" and boss_favor >= 30 and randf() < 0.5:
			c["run_in"] = {"id": BOSS, "side": "you"}
			return
	if manager != "" and not manager in in_match:
		if manager_trust <= 0:
			c["run_in"] = {"id": manager, "side": "them"}  # They've had enough of you.
		elif randf() < MANAGER_RUN_IN:
			c["run_in"] = {"id": manager, "side": "you"}


func _holds_any(id: String) -> bool:
	return BELTS.any(func(b): return champion_of(b).has(id))


func _all_champions() -> Array:
	var out := []
	for belt in BELTS:
		out.append_array(champion_of(belt))
	return out


## Give `belt` to someone on the roster (not you).
func _crown(belt: String) -> void:
	var pool := _free(_all_champions())
	if pool.size() < 2:
		pool = _free([])
	belts[belt] = pool.slice(0, 2 if belt == "tag" else 1)


## The match's wrestlers, the way main.gd's _lineup() wants them. You're
## always first (Player 1); a tag match goes you, them, your partner, them.
func lineup() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": wrestler, "team": 0}]
	var type := match_type()
	var f := foes()
	for i in f.size():
		list.append({"slot": i + 1, "level": level, "character": f[i], "team": i + 1 if type == "rumble" else 1})
	if type == "tag":
		list.insert(2, {"slot": 4, "level": level, "character": card["partner"], "team": 0})
	return list


## Who runs in this match: {id, side ("you" or "them")}, or empty.
func run_in() -> Dictionary:
	return card.get("run_in", {})


# --- After the match ---

## The chance of winning a simmed match.
func win_odds() -> float:
	var type := match_type()
	var o := 0.5 + (popularity - 40) / 200.0
	o += {"easy": 0.15, "normal": 0.0, "hard": -0.15}.get(level, 0.0)
	if foes().size() >= 2 and type != "tag" and type != "gauntlet" and type != "rumble":
		o -= 0.2  # Handicap.
	if type == "gauntlet":
		o -= 0.1
	if type == "rumble":
		o = 0.1 + popularity / 400.0
	if String(card.get("title", "")) != "" and not holds(card["title"]):
		o -= 0.1
	if not run_in().is_empty():
		o += 0.1 if run_in()["side"] == "you" else -0.1
	return clampf(o, 0.05, 0.9)


## Don't play it: the result comes from popularity and difficulty.
func sim() -> bool:
	var won := randf() < win_odds()
	report(won, "SIM")
	return won


## The match is over: write it down, sort out belts and rivalries, move on
## to the next match, and save. `stars` is the match's rating.
func report(won: bool, how: String, stars: float = 0.0) -> void:
	var c := card
	var ppv := is_ppv()
	var title: String = c.get("title", "")
	news.clear()
	history.append({"year": year, "month": month, "week": week, "show": show_name(), "match": match_type(),
			"foes": foes().duplicate(), "partner": c.get("partner", ""), "title": title, "won": won, "how": how})
	if won:
		wins += 1
		streak += 1
	else:
		losses += 1
		streak = 0
	var gain := (8 if ppv else 5) if won else (-4 if ppv else -2)
	if won and title != "":
		gain += 6
	gain += int(stars)
	_add_popularity(gain)

	if title != "":
		_title_result(title, won, c)
	if won and match_type() in ["rumble", "cash"] and not holds("world") and not "world" in shots:
		shots.append("world")
		news.append("You've earned a World title shot.")
	_rivalry_result(won, c)
	_manager_result(c)
	_partner_result(won, c)
	if won and alignment == "heel":
		boss_favor = mini(boss_favor + 2, 100)

	week += 1
	if week > 1:
		week = 0
		month += 1
		if month > 12:
			month = 1
			year += 1
	if ppv:
		_other_title_changes()
	_earn_shots()
	if event.is_empty():
		_roll_event()
	pick_card()
	save()


func _add_popularity(n: int) -> void:
	popularity = clampi(popularity + n, 0, 100)


func _title_result(title: String, won: bool, c: Dictionary) -> void:
	var belt: String = BELT_NAMES[title]
	if won and not holds(title):
		belts[title] = [wrestler, c["partner"]] if title == "tag" else [wrestler]
		shots.erase(title)
		news.append("You won the %s!" % belt)
	elif won:
		news.append("You kept the %s." % belt)
	elif holds(title):
		belts[title] = foes().slice(0, 2 if title == "tag" else 1)
		news.append("You lost the %s to %s." % [belt, champion_line(title)])
	else:
		shots.erase(title)
		news.append("No %s for you this time." % belt)


## 1 and 3: they ran in on you. 2: the grudge match (win it and it's over).
## 4: the blowoff, and it's over either way.
func _rivalry_result(won: bool, c: Dictionary) -> void:
	if rival != "":
		var ran_in: bool = run_in().get("id", "") == rival
		if (heat in [1, 3] and ran_in) or (heat in [2, 4] and foes().has(rival)):
			heat += 1
			if (heat == 3 and won) or heat >= 5:
				news.append("Your rivalry with %s is over." % tag_of(rival))
				rival = ""
				heat = 0
		return
	if won or foes().is_empty() or match_type() in ["rumble", "gauntlet"]:
		return
	var winner: String = foes()[0]
	if winner != BOSS and winner != c.get("partner", "") and randf() < 0.5:
		_start_rivalry(winner, 1)


func _start_rivalry(id: String, at_heat: int) -> void:
	rival = id
	heat = at_heat
	news.append("%s has started a rivalry with you." % tag_of(id))


func _manager_result(_c: Dictionary) -> void:
	if manager == "":
		return
	var r := run_in()
	if r.get("id", "") == manager and r.get("side", "") == "them":
		news.append("%s turned on you, and isn't your manager any more." % tag_of(manager))
		var was := manager
		manager = ""
		if rival == "":
			_start_rivalry(was, 2)


func _partner_result(won: bool, c: Dictionary) -> void:
	if partner == "" or c.get("partner", "") != partner:
		return
	partner_trust += 1 if won else -1
	# After the match, a partner who's had enough (or of the other side) can turn.
	var odds := 0.04 + (0.1 if Roster.alignment(partner) != alignment else 0.0)
	if partner_trust <= 0 or randf() < odds:
		news.append("%s turned on you after the match!" % tag_of(partner))
		var was := partner
		partner = ""
		if holds("tag"):
			_crown("tag")
			news.append("The Tag Team titles are vacated, and go to %s." % champion_line("tag"))
		shots.erase("tag")
		if rival == "":
			_start_rivalry(was, 2)


## Belts you don't hold change hands at the big shows sometimes.
func _other_title_changes() -> void:
	for belt in BELTS:
		if holds(belt) or randf() >= 0.1:
			continue
		var old := champion_line(belt)
		var taken := champion_of(belt).duplicate()
		taken.append(rival)
		var pool := _free(taken)
		if pool.size() < 2:
			continue
		belts[belt] = pool.slice(0, 2 if belt == "tag" else 1)
		news.append("%s beat %s for the %s." % [champion_line(belt), old, BELT_NAMES[belt]])


func _earn_shots() -> void:
	for belt in BELTS:
		if holds(belt) or belt in shots or popularity < int(SHOT_AT[belt]) or streak < SHOT_STREAK:
			continue
		if belt == "tag" and partner == "":
			continue
		if belt == "mid" and holds("world"):
			continue
		shots.append(belt)
		news.append("You've earned a %s title shot." % BELT_SHORT[belt])


# --- Choices that come up between matches ---

## Maybe something comes up that needs an answer.
func _roll_event() -> void:
	if randf() > 0.4:
		return
	var options: Array[Dictionary] = []
	var same: Array = _free([rival]).filter(func(id): return Roster.alignment(id) == alignment)
	if manager == "" and popularity >= 15 and not same.is_empty():
		options.append({"id": "manager_offer", "who": same[0],
				"text": "%s wants to be your manager." % name_of(same[0]), "choices": ["Accept", "No thanks"]})
	if partner == "" and same.size() >= 2:
		options.append({"id": "partner_offer", "who": same[1],
				"text": "%s wants to team up with you." % name_of(same[1]), "choices": ["Team up", "No thanks"]})
	if manager != "":
		options.append({"id": "manager_talk", "who": manager,
				"text": "%s wants to do the talking for you on TV." % name_of(manager), "choices": ["Let them", "Do it yourself"]})
	if alignment == "face" and popularity >= 40:
		var pick: String = _pick_foes(1)[0]
		options.append({"id": "boss_job", "who": pick,
				"text": "Mr. McMann wants you to lose to %s." % name_of(pick), "choices": ["Do as he says", "Refuse"]})
	if alignment == "heel" and boss_favor < 30:
		options.append({"id": "boss_backing", "who": BOSS,
				"text": "Mr. McMann offers to back you.", "choices": ["Shake his hand", "Turn him down"]})
	if rival == "":
		var jumper: String = _pick_foes(1)[0]
		options.append({"id": "jumped", "who": jumper,
				"text": "%s attacked you in the parking lot." % name_of(jumper), "choices": ["Go after them", "Let it go"]})
	if not options.is_empty():
		event = options.pick_random()


## Answer the waiting choice (`choice` is its button, 0 or 1).
func answer(choice: int) -> void:
	if event.is_empty():
		return
	var e := event
	event = {}
	news.clear()
	var who: String = e.get("who", "")
	var yes := choice == 0
	match String(e["id"]):
		"manager_offer":
			if yes:
				manager = who
				manager_trust = 3
				news.append("%s is your manager now." % tag_of(who))
		"partner_offer":
			if yes:
				partner = who
				partner_trust = 3
				news.append("You're teaming with %s now." % tag_of(who))
		"manager_talk":
			if yes:
				_add_popularity(2)
				manager_trust += 1
			else:
				manager_trust -= 2
				news.append("%s didn't like that." % tag_of(manager) if manager_trust > 0
						else "%s has had enough of you." % tag_of(manager))
		"boss_job":
			if yes:
				boss_favor = mini(boss_favor + 25, 100)
				card["foes"] = [who]
				report(false, "LOST ON PURPOSE")  # Saves, and books the next one.
				news.push_front("You lost to %s, the way Mr. McMann wanted." % tag_of(who))
				save()
				return
			boss_favor = maxi(boss_favor - 25, -100)
			news.append("Mr. McMann won't forget that.")
		"boss_backing":
			boss_favor = clampi(boss_favor + (30 if yes else -10), -100, 100)
			if yes:
				news.append("Mr. McMann has your back.")
		"jumped":
			if yes:
				_start_rivalry(who, 1)
			else:
				_add_popularity(-2)
	pick_card()
	save()


## Turn heel (or face). The crowd needs time to come round, McMann changes
## his mind about you, and a manager on the other side walks out.
func turn() -> void:
	alignment = "heel" if alignment == "face" else "face"
	news.clear()
	news.append("You turned %s." % alignment)
	_add_popularity(-10)
	boss_favor = clampi(boss_favor + (20 if alignment == "heel" else -20), -100, 100)
	if manager != "" and Roster.alignment(manager) != alignment:
		news.append("%s walked out on you." % tag_of(manager))
		manager = ""
	pick_card()
	save()


## "Loves you", "doesn't trust you"...
func boss_mood() -> String:
	if boss_favor >= 30:
		return "has your back"
	if boss_favor <= -30:
		return "is out to get you"
	if boss_favor < 0:
		return "doesn't trust you"
	return "is watching you"


## How this year's month `m` went: {"tv": true/false/null, "ppv": ...},
## null where it hasn't happened (this time round).
func results_for(m: int) -> Dictionary:
	var out := {"tv": null, "ppv": null}
	var y := year if m < month or (m == month and week == 1) else year - 1
	for h in history:
		if int(h["month"]) == m and int(h["year"]) == y:
			out["ppv" if int(h.get("week", 1)) == 1 else "tv"] = bool(h["won"])
	return out


## "vs HANK", "with DUKE, vs HANK & REX", "8-man Over the Top"...
func card_line() -> String:
	var type := match_type()
	var names: Array[String] = []
	for id in foes():
		names.append(tag_of(id))
	var line := "vs " + " & ".join(names)
	if type == "rumble":
		line = "%d-man %s" % [foes().size() + 1, GameSettings.MATCH_NAMES[type]]
	elif type == "gauntlet":
		line = "vs " + ", then ".join(names)
	elif type == "tag":
		line = "with %s, %s" % [tag_of(card["partner"]), line]
	return line
