class_name Career
extends RefCounted
## Career mode: your own wrestler (from Create a Wrestler) works one weekly
## TV match and one big show a month. The big shows follow the wrestling
## year: Over the Top in month 2, the Massive Show in month 4, Cash Grab in
## month 10. A career starts in month 5, so the Massive Show is the end of your
## first year. Any match can be played or simmed.
##
## On top of that:
##  - Popularity (0-100): wins, big wins and good matches (the star rating)
##    raise it, losses lower it. It decides your spot on the card and your
##    title shots.
##  - Belts: the World, TV, House, Tag Team and Hardcore titles, each held
##    by someone on the roster. Get popular enough (and win a couple in a
##    row) for a shot; win it and you defend it. The TV title is on the line
##    on your weekly show, the Hardcore title in Hardcore Rules matches, the
##    rest at the big shows. Win Over the Top (once you're popular enough)
##    for a World title shot.
##  - The Cash Grab briefcase: whoever wins the Cash Grab can cash it in for
##    a World title match any time in the next BRIEFCASE_MONTHS months:
##    before or after the champion's match, during it, or backstage. A CPU
##    with the briefcase cashes in too, on you if you're the champion.
##  - Rivalries: lose to someone (or get jumped) and it starts. They run in
##    on your weekly match, you face them at the next big show, and if they
##    beat you there it ends in a gimmick match.
##  - A manager: one of the real ones (scripts/managers.gd) stands at
##    ringside every match; a wrestler who manages you runs in sometimes.
##    Treat them badly and they turn on you. Each real manager has their own
##    storyline too (CareerStory).
##  - A tag partner, for tag matches and the Tag Team titles. They can turn
##    on you too.
##  - Mr. Bigsby runs the company. Popular faces he doesn't like get handicap
##    matches and get screwed out of title matches. A heel he likes gets help.
##  - Face/heel turns, from the career screen or from the choices that come up.
##  - Injuries: a rough match can put you out. Rest a month, or wrestle hurt
##    (you start the match beaten up, and it can get worse).
##  - Training: wins earn points for Strength, Speed and Stamina, or to learn
##    someone else's signature move or finisher.
##  - Brands: the roster is split between Monday Mayhem and Friday Fury. Your weekly
##    show is your brand's. Contracts run a year, and the other brand makes
##    offers once you're popular. Last Team Standing is Monday Mayhem vs Friday Fury.
##  - Stables: join (or start) a group, and they run in for you.
##  - Year-end awards (Match of the Year, Wrestler of the Year), and when you
##    retire, a career summary and maybe the Hall of Fame (saved in HALL_FILE).
##  - Money: every match pays a purse (more on the big shows, for title
##    matches, wins and a higher spot on the card), and merchandise sells
##    every month, more the more popular you are. Spend it on a trainer
##    (training points), a physio (an injury heals sooner) or a recovery
##    program (no slowing down for a year).
##  - The booker: most matches come with something he wants from it (a good
##    rating, going long, winning with your finisher...): do it for a bonus,
##    and he remembers if you don't (scripts/booker_goals.gd).
##  - Age: you start at the age you pick and get a year older every year.
##    From DECLINE_AGE you slow down a little each year, and from
##    FAREWELL_AGE the boss asks about a farewell tour: a last storyline
##    against the people you've faced most, then you retire. Retire (on the
##    career screen) can start one any time.
##  - Head to head: your record against everyone you've faced (records()).
##  - Storylines that run over a few months (scripts/career_story.gd), with
##    short scenes before and after their matches. Any week you're not in
##    one, somebody makes you an offer (scripts/career_offers.gd), and yes or
##    no, your answer starts the next one. Some wrestlers have a storyline
##    from their own career (scripts/career_legends.gd).
##
## Popularity is balanced so that a decent record (winning more than you
## lose, on Normal) gets a World title shot in about a year to a year and a
## half (tests/career_balance.gd sims it): wins give a little, losses take
## less, gains shrink the more popular you are, and above POP_DRIFT_FROM you
## lose POP_DRIFT a month if you don't keep it up.
##
## scripts/career_screen.gd shows it, main.gd plays the matches.
## Saved to user://career.cfg (FILE), one section per part (see save()), so
## a new part can get a section of its own without touching the others.

const FILE := "user://career.cfg"
const VERSION := 2
const START_MONTH := 5
const BOSS := "mcmann"  ## Mr. Bigsby: runs the company, never booked as a regular opponent.
const MONTH_NAMES := ["January", "February", "March", "April", "May", "June", "July",
		"August", "September", "October", "November", "December"]
## One big show a month: {name, match (a GameSettings.MATCH_TYPES id), foes (how
## many opponents)}. A tag match's foes count both of them; you get a partner.
const SHOWS := [
	{"name": "First Bell", "match": "standard", "foes": 1},
	{"name": "Over the Top", "match": "rumble", "foes": 7},
	{"name": "Steel Survival", "match": "chamber", "foes": 5},
	{"name": "The Massive Show", "match": "standard", "foes": 1},
	{"name": "Aftershock", "match": "standard", "foes": 1},
	{"name": "The Gauntlet", "match": "gauntlet", "foes": 3},
	{"name": "Hardcore Rules", "match": "hardcore", "foes": 1},
	{"name": "Heatwave", "match": "standard", "foes": 1},
	{"name": "Grudge Night", "match": "tencount", "foes": 1},
	{"name": "Cash Grab", "match": "cash", "foes": 1},
	{"name": "Last Team Standing", "match": "tag", "foes": 2},
	{"name": "End of Days", "match": "shed", "foes": 1},
]
const LEVELS := ["easy", "normal", "hard"]
## The same ids as scripts/titles.gd (the belts the champions wear).
const BELTS := ["world", "tv", "house", "tag", "hardcore"]
const BELT_NAMES := {"world": "World Heavyweight Championship", "tv": "Television Championship",
		"house": "House Championship", "tag": "Tag Team Championship", "hardcore": "Hardcore Championship"}
const BELT_SHORT := {"world": "World", "tv": "TV", "house": "House", "tag": "Tag Team", "hardcore": "Hardcore"}
## The singles belts under the World title: you hold one of them at a time,
## and give it up when you win the World title.
const UNDERCARD := ["tv", "house", "hardcore"]
## The popularity a title shot needs (and SHOT_STREAK wins in a row).
const SHOT_AT := {"house": 20, "tv": 30, "hardcore": 35, "tag": 25, "world": 70}
const HARDCORE_MATCH := "hardcore"  ## The Hardcore title is always on the line in this (no DQ, weapons everywhere).
## Once in a while a big show's title match is a ladder match: the belt hangs
## over the ring and whoever pulls it down is the champion.
const LADDER_TITLE := 0.15
const LADDER_TYPES := ["cash", "tlc"]
const SHOT_STREAK := 2
## Title rankings: the top RANK_SIZE contenders for each singles belt. Beat
## someone ranked above you and you take their spot, beat the champion in a
## match that isn't for the belt and you're number one, lose and you slip.
## Number one gets the champion walking up to you (a storyline: CareerOffers).
const RANKED := ["world", "tv", "house", "hardcore"]
const RANK_SIZE := 5
const WORLD_RANK_POP := 55     ## Popular enough to be ranked for the World title.
## One-on-one match types a title match or a grudge match can be.
const SINGLES := ["standard", "cage", "backstage", "tencount", "shed", "tapout", "iron", "nhb", "casket", "fca", "hardcore"]
## The blowoff of a rivalry is one of these.
const GIMMICKS := ["cage", "backstage", "tencount", "shed", "tapout", "nhb", "casket", "staple", "barbed", "fca", "hardcore"]
const SPOTS := [[0, "Opener"], [25, "Midcard"], [50, "Upper midcard"], [75, "Main event"]]
const RUN_IN_TYPES := ["standard", "tag", "cash", "backstage", "tencount", "iron", "tapout", "tlc", "triple", "fatal4", "nhb", "casket", "staple", "barbed", "fca", "hardcore"]  ## = Interference.ALLOWED
## Everyone for themselves: first fall wins (see MatchRules.FIRST_FALL).
const MULTI := ["triple", "fatal4"]
## How often a match the office books (not a storyline's) is a Triple Threat
## or a Four Corners, [weekly TV, big show].
const TRIPLE_ODDS := [0.25, 0.3]
const FATAL4_ODDS := [0.08, 0.12]
const TRIPLE_TITLE := 0.25  ## A title match that's a Triple Threat.
## ...and how often a one-on-one is something other than a standard match.
const VARIETY_ODDS := [0.15, 0.3]
const VARIETY := ["tapout", "tencount", "nhb", "cage", "backstage", "tlc", "iron"]
## What hangs over the ring in a ladder match that isn't for a belt: the
## contract makes the winner number one in their division. (A storyline can
## hang something else: El Rayo's mask.)
const PRIZE_NAMES := {"contract": "contract", "mask": "mask"}
const MANAGER_RUN_IN := 0.35  ## The chance your manager comes out to help.
const STABLE_RUN_IN := 0.3
const BRANDS := ["Monday Mayhem", "Friday Fury"]
const CONTRACT_MONTHS := 12
const STABLE_NAMES := ["The Syndicate", "The Order", "The Collective", "The Brotherhood", "The Faction", "The Union"]
const STATS := ["strength", "speed", "stamina"]
const MAX_STAT := 5
const FINISHER_COST := 5
const SIGNATURE_COST := 3
## Finishers unlock by popularity (your best so far, so they stay unlocked):
## [popularity needed, most finisher damage (Finishers.TIMELINES "damage"), name].
## You start with only the low ones; your own finisher waits for its tier.
const FINISHER_TIERS := [[0, 24.0, "Low"], [30, 25.0, "Medium"], [50, 26.0, "High"], [70, 1000.0, "Top"]]
## Your finisher while your own is still locked, by archetype (all Low).
const STARTER_FINISHERS := {"giant": "boulder_slam", "powerhouse": "boulder_slam", "bruiser": "twist_of_fate",
		"technician": "royal_figure_four", "flyer": "dragon_crossbody", "cruiser": "relampago_swing"}
## Match types rough enough to hurt someone more often.
const BRUTAL := ["cage", "backstage", "shed", "tlc", "tencount", "rumble", "nhb", "staple", "barbed", "chamber", "fca", "hardcore"]
const HURT_PERCENT := 40.0  ## Wrestling hurt: you start the match at this %.
const HALL_FILE := "user://hall_of_fame.cfg"
## Money: a match's purse by your spot on the card, times PPV_PURSE at the
## big shows (and TITLE_PURSE for a title match), plus WIN_BONUS of it for
## a win. Merchandise: popularity squared x MERCH a month, and CHAMP_MERCH
## more for each belt you hold.
const PURSE := {"Opener": 500, "Midcard": 1000, "Upper midcard": 2000, "Main event": 4000}
const PPV_PURSE := 3.0
const TITLE_PURSE := 1.5
const WIN_BONUS := 0.5
const MERCH := 1.5
const CHAMP_MERCH := 1000
const TRAINER_COST := 2500     ## A training point (+TRAINER_MORE each time).
const TRAINER_MORE := 1000
const PHYSIO_COST := 4000      ## An injury heals a month sooner.
const RECOVERY_COST := 10000   ## No slowing down at the end of this year.
## Age.
const START_AGES := [21, 25, 29, 33, 37]
const START_AGE := 25
const DECLINE_AGE := 35        ## From here a stat drops each year (and you're a bit slower and weaker).
const FAREWELL_AGE := 38       ## From here the boss asks about a farewell tour once a year.
const AGE_SLOWDOWN := 0.02     ## Power and speed lost per year past DECLINE_AGE - 1...
const AGE_SLOWDOWN_MAX := 0.16 ## ...up to this much.
const FAREWELL_ARC := "farewell"
## Popularity from a match: [TV, big show]. A title win adds POP_TITLE, and
## a played match adds half its star rating (rounded down).
const POP_WIN := [2, 4]
const POP_LOSS := [-1, -2]
const POP_TITLE := 4
const POP_DRIFT_FROM := 60
const POP_DRIFT := 2
## Winning Over the Top earns a World title shot only once you're this
## popular (before that it's just a big win).
const BIG_WIN_SHOT_POP := 45
## You're only in the Cash Grab ladder match once you're this popular.
const CASH_GRAB_POP := 40
const BRIEFCASE_MONTHS := 12
## Cashing in: when, and how beaten up the champion is by then (their %).
const CASH_INS := {
	"before": {"name": "Before their match", "percent": 20.0, "match": "standard"},
	"during": {"name": "During their match", "percent": 55.0, "match": "standard"},
	"after": {"name": "After their match", "percent": 80.0, "match": "standard"},
	"backstage": {"name": "Ambush them backstage", "percent": 45.0, "match": "backstage"},
}
## A CPU with the briefcase cashes in on you after a big show you win as
## World champion this often (and always before it runs out), and you're
## this beaten up when they do.
const CPU_CASH_IN := 0.3
const CASHED_ON_PERCENT := 70.0
## Picking the match for your big-show title match (as champion or challenger).
const STIPULATIONS := ["standard", "cage", "tencount", "tapout", "iron", "nhb", "fca", "backstage", "tlc", "casket", "shed"]
const RIVAL_RETURN_MONTHS := 12  ## An old rival comes back this long after your feud ended...
const RIVAL_RETURN := 0.25       ## ...this often, any week you'd get an offer.

static var save_path := FILE  ## Tests point this somewhere else.
static var hall_path := HALL_FILE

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
var boss_favor: int = 0        ## What Bigsby thinks of you, -100 to 100.
## The next match: {kind ("tv"/"ppv"), match, foes, partner, title, run_in
## ({id, side: "you"/"them"} or empty), note}. Picked once, so a restart
## or a trip to the menu doesn't reroll it.
var card: Dictionary = {}
## Every match so far: {year, month, week, show, match, foes, partner, title, won, how}.
var history: Array[Dictionary] = []
var news: Array[String] = []   ## What happened since the last match.
## A choice waiting for an answer: {id, who, text, choices}. Empty if none.
var event: Dictionary = {}
var brand: String = "Monday Mayhem"     ## Your brand: your weekly show.
var brands: Dictionary = {}    ## Everyone else's brand (Roster id -> "Monday Mayhem" / "Friday Fury").
var contract: int = CONTRACT_MONTHS  ## Months left on your contract.
var stable: Dictionary = {}    ## {name, members (Roster ids, not you)}, empty if you're not in one.
var injury: int = 0            ## Months you should be out (0: fit).
var points: int = 0            ## Training points to spend.
var stats: Dictionary = {"strength": 0, "speed": 0, "stamina": 0}
## Moves learned in training: {finisher, signature, signature_name} (any of them).
var moves: Dictionary = {}
var peak: int = 10             ## Best popularity so far.
## Title reigns: {belt, from ("May, Year 1"), to ("" while you hold it), defenses}.
var reigns: Array[Dictionary] = []
var awards: Array[Dictionary] = []  ## {year, award, detail}: the ones you won.
## The storyline going on (scripts/career_story.gd): {id, beat, cast}, or empty.
var arc: Dictionary = {}
var arc_break: int = 0         ## Months with no storylines (0: an offer comes any week you're not in one).
var arcs_done: Array[String] = []  ## Storylines you've had (they come round again once you've had them all).
var scene: Array = []          ## Scene lines still to show ([speaker id, text]), after a storyline match.
## The Cash Grab briefcase: {holder (a Roster id, or yours), months (left)}, or empty.
var briefcase: Dictionary = {}
var rankings: Dictionary = {}  ## Belt -> its contenders (Roster ids, you too), number one first.
var money: int = 0             ## In the bank.
var earned: int = 0            ## Over the whole career.
var trainers: int = 0          ## Training points bought (each costs more).
var age: int = START_AGE
var recovery_year: int = 0     ## The year you paid for a recovery program in.
var farewell_asked: int = 0    ## The last year the boss asked about a farewell tour.
var retiring := false          ## The farewell tour's last match is done: retire.
var _paid: Array[String] = []  ## What this match paid, for the news.
## The rest of this show's card (scripts/career_show.gd), and which show it's for.
var undercard: Array = []
var undercard_show: String = ""
var last_show: Dictionary = {}  ## The last show's results: {show, when, matches} (CareerShow).
var your_card: Dictionary = {}  ## Your match, while you watch someone else's (CareerShow.watch, not saved).
## A rematch clause: {belt, who, yours (true: you lost it to them; false:
## they lost it to you)}, used at the next big show. Empty if none.
var rematch: Dictionary = {}
var old_rivals: Array = []     ## Feuds that are over: {id, at (months into the career)}. They come back.
var goals_done: Dictionary = {}  ## CareerGoals id -> when ("May, Year 1").
var best_streak: int = 0


## A new career for `id`, starting in month 5 of year 1.
static func create(id: String, cpu_level: String = "normal", start_age: int = START_AGE) -> Career:
	var c := Career.new()
	c.wrestler = id
	c.level = cpu_level if cpu_level in LEVELS else "normal"
	c.age = start_age
	c.alignment = Roster.alignment(id)
	c.brand = BRANDS.pick_random()
	c._split_brands()
	for belt in BELTS:
		c._crown(belt)
	c._fill_rankings()
	c._signing()  # The boss signs you first; the offers start after your first match.
	c.pick_card()
	return c


## Day one: the boss signs you to the company, in his office.
func _signing() -> void:
	var you := tag_of(wrestler)
	scene = [[BOSS, "%s. I've seen your matches. I like what I see." % you],
			[BOSS, "I'm offering you a contract. %d months, on %s, starting this week." % [CONTRACT_MONTHS, brand]],
			[BOSS, "Do well out there, and you'll get your chances. Sign here."]]
	event = {"id": "signing", "who": BOSS, "text": "%s offers you a contract." % name_of(BOSS), "choices": ["Sign the contract"]}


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
	if c.belts.has("mid"):  # Before the TV title, there was the Continental title.
		c.belts["tv"] = c.belts["mid"]
		c.belts.erase("mid")
	if "mid" in c.shots:
		c.shots.erase("mid")
		c.shots.append("tv")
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
	c.brand = _new_brand(String(cfg.get_value("brand", "brand", BRANDS[0])))
	c.brands = cfg.get_value("brand", "roster", {})
	for id in c.brands:
		c.brands[id] = _new_brand(String(c.brands[id]))
	c.contract = int(cfg.get_value("brand", "contract", CONTRACT_MONTHS))
	c.stable = cfg.get_value("stable", "stable", {})
	c.injury = int(cfg.get_value("injury", "months", 0))
	c.points = int(cfg.get_value("training", "points", 0))
	var saved_stats: Dictionary = cfg.get_value("training", "stats", {})
	for stat in STATS:
		c.stats[stat] = clampi(int(saved_stats.get(stat, 0)), 0, MAX_STAT)
	c.moves = cfg.get_value("training", "moves", {})
	c.peak = maxi(c.popularity, int(cfg.get_value("popularity", "peak", c.popularity)))
	for r in cfg.get_value("titles", "reigns", []):
		if r.get("belt", "") == "mid":
			r["belt"] = "tv"
		c.reigns.append(r)
	c.briefcase = cfg.get_value("briefcase", "briefcase", {})
	if not c.briefcase.is_empty() and not Roster.has(c.briefcase.get("holder", "")):
		c.briefcase = {}
	for a in cfg.get_value("awards", "won", []):
		c.awards.append(a)
	c.arc = cfg.get_value("story", "arc", {})
	c.arc_break = int(cfg.get_value("story", "break", 0))
	c.arcs_done.assign(cfg.get_value("story", "done", []))
	c.scene = cfg.get_value("story", "scene", [])
	c.rankings = cfg.get_value("rankings", "lists", {})
	c.money = int(cfg.get_value("money", "bank", 0))
	c.earned = int(cfg.get_value("money", "earned", 0))
	c.trainers = int(cfg.get_value("money", "trainers", 0))
	c.age = int(cfg.get_value("age", "age", START_AGE))
	c.recovery_year = int(cfg.get_value("age", "recovery_year", 0))
	c.farewell_asked = int(cfg.get_value("age", "farewell_asked", 0))
	c.retiring = bool(cfg.get_value("age", "retiring", false))
	c.undercard = cfg.get_value("show", "undercard", [])
	c.undercard_show = String(cfg.get_value("show", "undercard_show", ""))
	c.last_show = cfg.get_value("show", "last", {})
	c.rematch = cfg.get_value("titles", "rematch", {})
	if not c.rematch.is_empty() and not Roster.has(c.rematch.get("who", "")):
		c.rematch = {}
	c.old_rivals = cfg.get_value("rivalry", "old", [])
	c.goals_done = cfg.get_value("goals", "done", {})
	c.best_streak = maxi(c.streak, int(cfg.get_value("goals", "best_streak", 0)))
	if not c.arc.is_empty() and not CareerStory.exists(c.arc.get("id", "")):
		c.arc = {}
	c._split_brands()  # Anyone new on the roster gets a brand.
	if not c.stable.is_empty():
		var members: Array = c.stable.get("members", []).filter(func(id): return Roster.has(id))
		c.stable = {} if members.is_empty() else {"name": c.stable.get("name", STABLE_NAMES[0]), "members": members}
	# Anyone who's been deleted from the roster since.
	for belt in BELTS:
		var holders: Array = c.belts.get(belt, [])
		if holders.is_empty() or holders.any(func(id): return not Roster.has(id)):
			c._crown(belt)
	c._fill_rankings()
	if not Roster.has(c.rival):
		c.rival = ""
		c.heat = 0
	if not Roster.has(c.manager) and not Managers.has(c.manager):
		c.manager = ""
	if not Roster.has(c.partner):
		c.partner = ""
	if not c._card_ok():
		c.pick_card()
	else:
		c.undercard = c.undercard.filter(func(m): return (m["a"] + m["b"]).all(func(id): return Roster.has(id)))
		CareerShow.book(c)  # (Tops it up: a save from before show cards, or someone's been deleted.)
	return c


static func has_saved() -> bool:
	return load_saved() != null


## Saves from before the brands were renamed (Monday Mayhem and Friday Fury).
static func _new_brand(b: String) -> String:
	return BRANDS[1] if b == "Smack" + "king" else (BRANDS[0] if not BRANDS.has(b) else b)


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
	cfg.set_value("card", "match", card if your_card.is_empty() else your_card)  # (Not the match you're watching.)
	cfg.set_value("events", "pending", event)
	cfg.set_value("events", "news", news)
	cfg.set_value("history", "shows", history)
	cfg.set_value("popularity", "peak", peak)
	cfg.set_value("titles", "reigns", reigns)
	cfg.set_value("brand", "brand", brand)
	cfg.set_value("brand", "roster", brands)
	cfg.set_value("brand", "contract", contract)
	cfg.set_value("stable", "stable", stable)
	cfg.set_value("injury", "months", injury)
	cfg.set_value("training", "points", points)
	cfg.set_value("training", "stats", stats)
	cfg.set_value("training", "moves", moves)
	cfg.set_value("awards", "won", awards)
	cfg.set_value("story", "arc", arc)
	cfg.set_value("story", "break", arc_break)
	cfg.set_value("story", "done", arcs_done)
	cfg.set_value("story", "scene", scene)
	cfg.set_value("rankings", "lists", rankings)
	cfg.set_value("briefcase", "briefcase", briefcase)
	cfg.set_value("money", "bank", money)
	cfg.set_value("money", "earned", earned)
	cfg.set_value("money", "trainers", trainers)
	cfg.set_value("age", "age", age)
	cfg.set_value("age", "recovery_year", recovery_year)
	cfg.set_value("age", "farewell_asked", farewell_asked)
	cfg.set_value("age", "retiring", retiring)
	cfg.set_value("show", "undercard", undercard)
	cfg.set_value("show", "undercard_show", undercard_show)
	cfg.set_value("show", "last", last_show)
	cfg.set_value("titles", "rematch", rematch)
	cfg.set_value("rivalry", "old", old_rivals)
	cfg.set_value("goals", "done", goals_done)
	cfg.set_value("goals", "best_streak", best_streak)
	cfg.save(save_path)


func _card_ok() -> bool:
	if card.is_empty() or String(card.get("kind", "")) != ("ppv" if is_ppv() else "tv") and not card.has("cash_in"):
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


## Your brand's weekly show ("Monday Mayhem" or "Friday Fury"), or the big show's name.
func show_name() -> String:
	return show()["name"] if is_ppv() else brand


func match_type() -> String:
	return String(card.get("match", "standard"))


func foes() -> Array:
	return card.get("foes", [])


## A storyline beat where you run in on someone else's match (scripts/career_ambush.gd).
func is_ambush() -> bool:
	return String(card.get("ambush", "")) != ""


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
	if Managers.has(id):
		return Managers.tag_of(id)
	return Roster.info(id)["tag"] if Roster.has(id) else id.to_upper()


static func name_of(id: String) -> String:
	if Managers.has(id):
		return Managers.name_of(id)
	return Roster.info(id)["name"] if Roster.has(id) else id


## "HANK", or "HANK & DUKE".
func champion_line(belt: String) -> String:
	var names: Array[String] = []
	for id in champion_of(belt):
		names.append("YOU" if id == wrestler else tag_of(id))
	return " & ".join(names) if not names.is_empty() else "Vacant"


# --- Booking the next match ---

## Everyone who can be booked against you, in a random order (not you, the
## boss, your manager, partner, stable mates or rival, or anyone in `taken`).
## Your rival is only booked on purpose (the grudge match and the blowoff).
func _free(taken: Array) -> Array:
	var out := []
	var mates: Array = stable.get("members", [])
	for id in Roster.ids():
		if id in [wrestler, BOSS, manager, partner, rival] or id in taken or id in mates:
			continue
		out.append(id)
	out.shuffle()
	return out


## `on_brand`: "" for anyone, or only wrestlers on that brand (if there
## are enough of them).
func _pick_foes(n: int, taken: Array = [], on_brand: String = "") -> Array:
	var pool := _free(taken)
	if n < 4:  # Not last week's opponents again (fine in an Over the Top or the Chamber).
		var fresh_pool := _free(taken + last_foes())
		if fresh_pool.size() >= n:
			pool = fresh_pool
	if on_brand != "":
		var mine: Array = pool.filter(func(id): return brand_of(id) == on_brand)
		if mine.size() >= n:
			pool = mine
	var out := []
	for i in n:
		out.append(pool[i % pool.size()] if not pool.is_empty() else Roster.ids()[i % Roster.ids().size()])
	return out


## Which singles title is on the line for you ("" for none): the World
## title first, then the others (one you hold, or a shot you've earned). The
## TV title is on the line on the weekly show, the others at the big shows.
func _singles_title(big_show: bool) -> String:
	for belt in (["world", "hardcore", "house"] if big_show else ["tv"]):
		if belt == arc.get("belt", "") and not holds(belt):
			continue  # (The storyline about it books that shot.)
		if holds(belt) or belt in shots:
			return belt
	return ""


## A singles title match (or a defense) for `title`.
func _book_title(c: Dictionary, title: String) -> void:
	c["title"] = title
	if title == "hardcore":
		c["match"] = HARDCORE_MATCH
	elif c["kind"] == "ppv" and randf() < LADDER_TITLE:
		c["match"] = LADDER_TYPES.pick_random()
	elif not c["match"] in SINGLES:
		c["match"] = "standard"
	if holds(title):
		c["foes"] = [rival] if rival != "" and not _holds_any(rival) and not rival in last_foes() else _pick_foes(1, _all_champions())
		c["note"] = "%s title defense" % BELT_SHORT[title]
	else:
		c["foes"] = [champion_of(title)[0]]
		c["note"] = "%s title match" % BELT_SHORT[title]
	if c["match"] in LADDER_TYPES:
		c["note"] += ": the belt hangs over the ring, pull it down to win"
	elif c["match"] == "standard" and title != "hardcore" and randf() < TRIPLE_TITLE:
		var third := _pick_foes(1, c["foes"] + _all_champions())
		if not third.is_empty():
			c["match"] = "triple"
			c["foes"] = c["foes"] + third
			c["note"] = "Triple Threat for the %s title: whoever gets the fall is champion" % BELT_SHORT[title]


## Pick the next match (a cash-in waiting to happen stays next).
func pick_card() -> void:
	if card.has("cash_in"):
		return
	var c := {"kind": "ppv" if is_ppv() else "tv", "match": "standard", "foes": [], "partner": "",
			"title": "", "run_in": {}, "note": ""}
	if CareerStory.due(self):
		CareerStory.book(self, c)
	elif is_ppv() and _book_rematch(c):
		pass
	elif is_ppv():
		_book_ppv(c)
	else:
		_book_tv(c)
	_add_run_in(c)
	card = c
	card["goal"] = BookerGoals.pick(self)
	CareerShow.book(self)


## A rematch clause at the big show: yours, for the belt you lost, or the
## old champion's, for the one you took. False if it can't happen tonight
## (the big show has its own match) or any more (the belt's moved on).
func _book_rematch(c: Dictionary) -> bool:
	if rematch.is_empty() or show()["match"] in ["rumble", "gauntlet", "chamber", "cash", "tag"]:
		return false
	var belt: String = rematch["belt"]
	var who: String = rematch["who"]
	var mine := bool(rematch.get("yours", true))
	rematch = {}
	if mine and (holds(belt) or champion_of(belt) != [who]):
		return false
	if not mine and (not holds(belt) or _holds_any(who)):
		return false
	c["title"] = belt
	c["foes"] = [who]
	c["match"] = HARDCORE_MATCH if belt == "hardcore" else "standard"
	if mine:
		c["note"] = "Your rematch clause: %s title match" % BELT_SHORT[belt]
	else:
		c["note"] = "%s's rematch clause: %s title defense" % [tag_of(who), BELT_SHORT[belt]]
	return true


## Your big-show title match, one on one: champion or challenger, you pick
## the match (STIPULATIONS). Not the Hardcore title (that's always Hardcore).
func can_pick_match() -> bool:
	var title: String = card.get("title", "")
	return is_ppv() and title != "" and title != "tag" and title != "hardcore" and foes().size() == 1 \
			and not card.has("cash_in") and not is_ambush() and not card.has("watch")


func pick_match(type: String) -> void:
	if not can_pick_match() or not type in STIPULATIONS:
		return
	card["match"] = type
	var title: String = card["title"]
	card["note"] = "%s title %s, your pick: %s" % [BELT_SHORT[title], "defense" if holds(title) else "match",
			GameSettings.MATCH_NAMES[type]]
	if type in LADDER_TYPES:
		card["note"] += ": the belt hangs over the ring, pull it down to win"
	if not card.get("run_in", {}).is_empty() and not type in RUN_IN_TYPES:
		card["run_in"] = {}
	save()


func _book_ppv(c: Dictionary) -> void:
	var ppv := show()
	var type: String = ppv["match"]
	c["match"] = type
	match type:
		"rumble", "gauntlet", "chamber":
			c["foes"] = _pick_foes(int(ppv["foes"]))
			if type in ["rumble", "chamber"] and popularity >= BIG_WIN_SHOT_POP and not holds("world"):
				c["note"] = "The winner gets a World title shot"
			return
		"cash":
			if popularity >= CASH_GRAB_POP and not holds("world") and briefcase.get("holder", "") != wrestler:
				c["foes"] = _pick_foes(1, _all_champions())
				c["note"] = "The winner gets the briefcase: a World title match any time in the next %d months" % BRIEFCASE_MONTHS
				return
			# Not in the ladder match (not popular enough yet, or the champion): a regular match on the show.
			type = "standard"
			c["match"] = type
		"tag":
			_book_tag(c, true)
			if c["title"] == "":
				# Last Team Standing: your brand against the other one.
				var other: String = BRANDS[1 - BRANDS.find(brand)]
				c["foes"] = _pick_foes(2, [c["partner"]], other)
				c["note"] = "%s vs %s" % [brand, other]
			return
	var title := _singles_title(true)
	if title != "":
		_book_title(c, title)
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
	_book_singles(c, true, "")


## A tag match, with your partner (or someone the office pairs you with).
func _book_tag(c: Dictionary, big_show: bool) -> void:
	c["match"] = "tag"
	var mates: Array = stable.get("members", [])
	c["partner"] = partner if partner != "" else (mates.pick_random() if not mates.is_empty() else _pick_foes(1, [], brand)[0])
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
	var title := _singles_title(false)
	if title != "":
		_book_title(c, title)
		if rival != "" and heat in [1, 3] and not c["foes"].has(rival):
			c["run_in"] = {"id": rival, "side": "them"}
		return
	if rival != "" and heat in [1, 3]:
		c["foes"] = _pick_foes(1, [rival], brand)
		c["run_in"] = {"id": rival, "side": "them"}
		c["note"] = "%s is lurking" % tag_of(rival)
		return
	if alignment == "face" and popularity >= 50 and boss_favor <= -20 and randf() < 0.5:
		c["foes"] = _pick_foes(2, [], brand)
		c["note"] = "Handicap match, booked by Mr. Bigsby"
		return
	if (partner != "" or not stable.is_empty()) and (holds("tag") or randf() < 0.3):
		_book_tag(c, false)
		return
	_book_singles(c, false, brand)


## The office's usual booking: one on one (now and then a gimmick match),
## or a Triple Threat or a Four Corners. A big show with its own gimmick
## keeps it.
func _book_singles(c: Dictionary, big_show: bool, on_brand: String) -> void:
	var i := int(big_show)
	c["foes"] = _contender_or(_pick_foes(1, [], on_brand))
	if c["match"] != "standard":
		return
	var roll := randf()
	if roll < FATAL4_ODDS[i] + TRIPLE_ODDS[i]:
		var more := 2 if roll < FATAL4_ODDS[i] else 1
		var extra := _pick_foes(more, c["foes"], on_brand)
		if extra.size() == more:
			c["match"] = "fatal4" if more == 2 else "triple"
			c["foes"] = c["foes"] + extra
			c["note"] = "%s: pin or submit anyone to win" % GameSettings.MATCH_NAMES[c["match"]]
		return
	if randf() < VARIETY_ODDS[i]:
		c["match"] = VARIETY.pick_random()
		c["note"] = GameSettings.MATCH_NAMES[c["match"]]
		if c["match"] == "tlc":
			c["prize"] = "contract"
			c["note"] += ": pull down the contract and you're next in line for a title"


## Who might run in: Bigsby at a title match, or your manager.
func _add_run_in(c: Dictionary) -> void:
	if not c["run_in"].is_empty() or not c["match"] in RUN_IN_TYPES or c.has("ambush"):
		return
	var in_match: Array = c["foes"] + [c["partner"]]
	if c["title"] != "" and not BOSS in in_match:
		if alignment == "face" and boss_favor <= -30 and randf() < 0.5:
			c["run_in"] = {"id": BOSS, "side": "them"}
			return
		if alignment == "heel" and boss_favor >= 30 and randf() < 0.5:
			c["run_in"] = {"id": BOSS, "side": "you"}
			return
	if Managers.has(manager):
		if manager_trust <= 0:
			c["manager_against"] = true  # At ringside as usual... but not for you.
		return  # (A real manager's at ringside anyway: see lineup().)
	if manager != "" and not manager in in_match:
		if manager_trust <= 0:
			c["run_in"] = {"id": manager, "side": "them"}  # They've had enough of you.
			return
		if randf() < MANAGER_RUN_IN:
			c["run_in"] = {"id": manager, "side": "you"}
			return
	var mates: Array = stable.get("members", []).filter(func(id): return not id in in_match)
	if not mates.is_empty() and randf() < STABLE_RUN_IN:
		c["run_in"] = {"id": mates.pick_random(), "side": "you"}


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
	if card.has("watch"):
		return CareerShow.lineup(self)  # Someone else's match on the show.
	var ambush := is_ambush()
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": wrestler, "team": 0,
			"manager": Managers.NONE if ambush else your_manager(), "manager_against": bool(card.get("manager_against", false))}]
	var type := match_type()
	var f := foes()
	if ambush:  # Their match: they're on their own sides, you're in the back.
		for i in f.size():
			list.append({"slot": i + 1, "level": level, "character": f[i], "team": i + 1, "manager": Managers.NONE})
		return list
	var theirs: String = card.get("foe_manager", "")
	for i in f.size():
		# A storyline can put a manager in their corner; otherwise their own.
		list.append({"slot": i + 1, "level": level, "character": f[i], "team": i + 1 if type in ["rumble", "chamber"] + MULTI else 1,
				"manager": theirs if theirs != "" and i == 0 else Managers.AUTO})
	if type == "tag":
		list.insert(2, {"slot": 4, "level": level, "character": card["partner"], "team": 0})
	return list


## Who's at ringside with you this match: a storyline's booking, or your
## manager if they're one of the real ones ("" for nobody).
func your_manager() -> String:
	var booked: String = card.get("your_manager", "")
	if booked != "":
		return booked
	if not Managers.has(manager) or manager == card.get("foe_manager", ""):
		return Managers.NONE  # (A storyline's put them in the other corner tonight.)
	return manager


## Who runs in this match: {id, side ("you" or "them")}, or empty.
func run_in() -> Dictionary:
	return card.get("run_in", {})


# --- After the match ---

## The chance of winning a simmed match.
func win_odds() -> float:
	var type := match_type()
	var o := 0.5 + (popularity - 30) / 250.0
	o += {"easy": 0.15, "normal": 0.0, "hard": -0.12}.get(level, 0.0)
	if foes().size() >= 2 and not type in ["tag", "gauntlet", "rumble", "chamber"] + MULTI:
		o -= 0.2  # Handicap.
	if type == "triple":
		o -= 0.12
	if type == "fatal4":
		o -= 0.2
	if type == "gauntlet":
		o -= 0.1
	if type == "rumble":
		o = 0.1 + popularity / 400.0
	if type == "chamber":
		o = 0.12 + popularity / 350.0
	if String(card.get("title", "")) != "" and not holds(card["title"]):
		o -= 0.1
	if not run_in().is_empty():
		o += 0.1 if run_in()["side"] == "you" else -0.1
	o += 0.01 * (int(stats["strength"]) + int(stats["speed"]) + int(stats["stamina"]))
	if injury > 0:
		o -= 0.15
	o += (float(card.get("foe_percent", 0.0)) - float(card.get("you_percent", 0.0))) / 200.0  # Cash-ins.
	return clampf(o, 0.05, 0.9)


## Don't play it: the result comes from popularity and difficulty.
func sim() -> bool:
	var won := randf() < win_odds()
	if not won and match_type() in MULTI and not foes().is_empty():
		card["winner"] = foes().pick_random()  # (Somebody got the fall.)
	report(won, "SIM")
	return won


## The match is over: write it down, sort out belts and rivalries, move on
## to the next match, and save. `stars` is the match's rating.
func report(won: bool, how: String, stars: float = 0.0) -> void:
	var c := card
	var ppv := is_ppv()
	var title: String = c.get("title", "")
	var show_was: String = c.get("show", show_name())
	news.clear()
	var pay := 0 if is_ambush() else purse(won)  # A run-in isn't a booked match.
	var goal: Dictionary = c.get("goal", {})
	var goal_met := false
	if not goal.is_empty() and how != "SIM" and how != "LOST ON PURPOSE":
		goal_met = BookerGoals.met(goal, won, how, stars, c.get("stats", {}))
	history.append({"year": year, "month": month, "week": week, "show": show_was, "match": match_type(),
			"foes": foes().duplicate(), "partner": c.get("partner", ""), "title": title, "won": won, "how": how,
			"stars": stars, "cash_in": c.has("cash_in"), "pay": pay, "goal": goal_met, "ambush": is_ambush()})
	_pay(pay)
	_paid = ["purse %s" % money_text(pay)]
	if not goal.is_empty() and how != "LOST ON PURPOSE":
		_goal_result(goal, goal_met, how == "SIM", pay)
	if is_ambush():
		# A run-in: not on your record, but it gets you noticed.
		if won:
			_add_popularity(1)
			news.append("You laid out %s in the middle of their match." % name_of(foes()[0]))
		else:
			news.append("%s fought you off." % name_of(foes()[0]))
	else:
		if won:
			wins += 1
			streak += 1
			best_streak = maxi(best_streak, streak)
			points += (2 if ppv else 1) + (1 if title != "" else 0)
		else:
			losses += 1
			streak = 0
		var gain: int = POP_WIN[int(ppv)] if won else POP_LOSS[int(ppv)]
		if won and title != "":
			gain += POP_TITLE
		gain += int(stars / 2.0)
		_gain(gain)
		if c.has("cash_in"):
			news.append("Paid: %s." % ", ".join(_paid))
			_paid = []
			_cash_in_result(won, c)
			return

		if title != "":
			_title_result(title, won, c)
		if ppv and show()["match"] == "cash":
			_briefcase_result(won)
		if won and match_type() in ["rumble", "chamber"] and not holds("world") and not "world" in shots:
			if popularity >= BIG_WIN_SHOT_POP:
				shots.append("world")
				news.append("You've earned a World title shot.")
			else:
				_gain(3)
				news.append("A big win, but the office doesn't think you're ready for a World title shot yet.")
		_rivalry_result(won, c)
		_manager_result(c)
		_partner_result(won, c)
		if won and c.get("prize", "") == "contract":
			var d := division()
			if d != "" and _rankable(d) and rank_of(d) != 1:
				_set_rank(d, 1)
				news.append("You pulled down the contract: you're next in line for the %s title." % BELT_SHORT[d])
		_rankings_result(won, c)
		if won and alignment == "heel":
			boss_favor = mini(boss_favor + 2, 100)
		if how != "LOST ON PURPOSE":
			_injury_result(won)
		if not ppv and not stable.is_empty() and randf() < 0.2:
			var mate: String = stable["members"].pick_random()
			news.append("You ran in to help %s, and %s has your back." % [tag_of(mate), stable["name"]])
			_add_popularity(1)

	CareerStory.result(self, won)
	var you := CareerShow.bout([wrestler] + ([c["partner"]] if c.get("partner", "") != "" else []), foes().duplicate(),
			match_type(), title)
	you["winner"] = "a" if won else "b"
	you["stars"] = stars
	you["you"] = true
	you["how"] = how
	var defended := CareerShow.finish(self, show_was, ppv, you)

	week += 1
	if week > 1:
		_next_month()
	if ppv:
		_other_title_changes(defended)
	_earn_shots()
	_fill_rankings()
	CareerGoals.check(self)
	CareerStory.tick(self)
	if event.is_empty():
		_roll_event()
	pick_card()
	var holder: String = briefcase.get("holder", "")
	if ppv and holds("world") and holder != "" and holder != wrestler \
			and ((won and randf() < CPU_CASH_IN) or int(briefcase["months"]) <= 0):
		_cpu_cash_in(show_was)
	news.append("Paid: %s." % ", ".join(_paid))
	_paid = []
	save()


## Popularity earned: the more popular you are, the less a win adds
## (x1.2 at 0, x0.35 at 85 and up). Losses aren't scaled.
func _gain(n: int) -> void:
	if n > 0:
		n = maxi(1, roundi(n * maxf(0.35, 1.2 - popularity / 100.0)))
	_add_popularity(n)


func _add_popularity(n: int) -> void:
	var was := peak
	popularity = clampi(popularity + n, 0, 100)
	peak = maxi(peak, popularity)
	_finisher_unlocks(was)


## Tell them about any finisher tier the new peak popularity just opened up.
func _finisher_unlocks(was: int) -> void:
	for tier in FINISHER_TIERS:
		if was < int(tier[0]) and peak >= int(tier[0]):
			news.append("The crowd's behind you: %s power finishers unlocked in Training." % tier[2])
			var own := own_finisher()
			if not moves.has("finisher") and own != "" and tier_of(own) == FINISHER_TIERS.find(tier):
				news.append("You can hit your own finisher again: %s." % Finishers.name_of(own))


## On to next month's TV show: contracts run down, injuries heal, and after
## December, the year's awards and a new year.
func _next_month() -> void:
	week = 0
	month += 1
	if popularity > POP_DRIFT_FROM:
		_add_popularity(-POP_DRIFT)  # The crowd wants more from you.
	if arc.is_empty() and arc_break > 0:
		arc_break -= 1
	if injury > 0:
		injury -= 1
		if injury == 0:
			news.append("You're cleared to wrestle again.")
	contract -= 1
	_merch()
	if not briefcase.is_empty():
		briefcase["months"] = int(briefcase["months"]) - 1
		_briefcase_month()
	if month > 12:
		_year_end_awards()
		month = 1
		year += 1
		_birthday()


## Wrestling hurt can make it worse; a rough match (or a loss) can hurt you.
func _injury_result(won: bool) -> void:
	if injury > 0:
		if randf() < 0.35:
			injury += 1
			news.append("Wrestling hurt made it worse: out %d more month%s." % [injury, "" if injury == 1 else "s"])
		return
	var odds := 0.03 + (0.05 if match_type() in BRUTAL else 0.0) + (0.0 if won else 0.03)
	odds -= 0.004 * int(stats["stamina"])
	odds += 0.01 * maxi(age - DECLINE_AGE + 1, 0)  # Older bodies break easier.
	if randf() < odds:
		injury = 2 if randf() < 0.25 else 1
		news.append("You got hurt: you should rest for %d month%s." % [injury, "" if injury == 1 else "s"])


## Injured: sit out the rest of this month (no match, no result).
func rest() -> void:
	news.clear()
	news.append("You took time off to heal.")
	_add_popularity(-2)
	_next_month()  # (Takes a month off the injury.)
	if not _paid.is_empty():
		news.append("Paid: %s." % ", ".join(_paid))
		_paid = []
	CareerStory.tick(self)
	if event.is_empty():
		_roll_event()
	pick_card()
	save()


func _title_result(title: String, won: bool, c: Dictionary) -> void:
	var belt: String = BELT_NAMES[title]
	if won and not holds(title):
		belts[title] = [wrestler, c["partner"]] if title == "tag" else [wrestler]
		shots.erase(title)
		news.append("You won the %s!" % belt)
		var old: String = foes()[0] if not foes().is_empty() else ""
		if title != "tag" and Roster.has(old) and not match_type() in MULTI:
			rematch = {"belt": title, "who": old, "yours": false}
			news.append("%s gets a rematch at the next big show." % tag_of(old))
		reigns.append({"belt": title, "from": when(), "to": "", "defenses": 0,
				"partner": c["partner"] if title == "tag" else ""})
		if title == "world":
			for b in UNDERCARD:
				shots.erase(b)
				if holds(b):
					_end_reign(b)
					_crown(b)
					news.append("You gave up the %s. It goes to %s." % [BELT_NAMES[b], champion_line(b)])
	elif won:
		news.append("You kept the %s." % belt)
		var r := _reign(title)
		if not r.is_empty():
			r["defenses"] = int(r["defenses"]) + 1
	elif holds(title):
		_end_reign(title)
		var by: String = c.get("winner", "")
		belts[title] = [by] if by in foes() and title != "tag" else foes().slice(0, 2 if title == "tag" else 1)
		news.append("You lost the %s to %s." % [belt, champion_line(title)])
		if title != "tag":
			rematch = {"belt": title, "who": champion_of(title)[0], "yours": true}
			news.append("You've got a rematch clause: a %s title match at the next big show." % BELT_SHORT[title])
	else:
		shots.erase(title)
		news.append("No %s for you this time." % belt)
		var by: String = c.get("winner", "")
		if match_type() in MULTI and by in foes() and not champion_of(title).has(by):
			var old := champion_line(title)
			belts[title] = [by]  # The challenger who got the fall is the new champion.
			news.append("%s pinned %s and won the %s." % [name_of(by), old, belt])


## "May, Year 1".
func when() -> String:
	return "%s, Year %d" % [month_name(month), year]


## Your reign with `belt` going on now (empty if none).
func _reign(belt: String) -> Dictionary:
	for i in range(reigns.size() - 1, -1, -1):
		if reigns[i]["belt"] == belt and reigns[i]["to"] == "":
			return reigns[i]
	return {}


func _end_reign(belt: String) -> void:
	var r := _reign(belt)
	if not r.is_empty():
		r["to"] = when()


## 1 and 3: they ran in on you. 2: the grudge match (win it and it's over).
## 4: the blowoff, and it's over either way.
func _rivalry_result(won: bool, c: Dictionary) -> void:
	if rival != "":
		var ran_in: bool = run_in().get("id", "") == rival
		if (heat in [1, 3] and ran_in) or (heat in [2, 4] and foes().has(rival)):
			heat += 1
			if (heat == 3 and won) or heat >= 5:
				news.append("Your rivalry with %s is over." % tag_of(rival))
				end_feud(rival)
				rival = ""
				heat = 0
		return
	if won or foes().is_empty() or match_type() in ["rumble", "gauntlet", "chamber"] or not arc.is_empty():
		return
	var winner: String = foes()[0]
	if winner != BOSS and winner != c.get("partner", "") and randf() < 0.5:
		_start_rivalry(winner, 1)


## A feud's over: one day they'll be back (CareerStory's "rival_return").
func end_feud(id: String) -> void:
	if not Roster.has(id) or id == BOSS:
		return
	old_rivals = old_rivals.filter(func(r): return r["id"] != id)
	old_rivals.append({"id": id, "at": months_in()})


## Months since the start of the career (for how long ago things were).
func months_in() -> int:
	return year * 12 + month


## An old rival who's been gone long enough to come back ("" for none).
func returning_rival() -> String:
	for r in old_rivals:
		if months_in() - int(r["at"]) >= RIVAL_RETURN_MONTHS and Roster.has(r["id"]) and r["id"] != rival \
				and r["id"] != partner and not r["id"] in stable.get("members", []):
			return r["id"]
	return ""


## Your singles record against `id`: [wins, losses] (not counting run-ins).
func record_against(id: String) -> Array:
	var out := [0, 0]
	for h in history:
		if h.get("ambush", false) or h["match"] in ["rumble", "chamber", "gauntlet"] or not id in h["foes"]:
			continue
		out[0 if h["won"] else 1] += 1
	return out


func _start_rivalry(id: String, at_heat: int) -> void:
	rival = id
	heat = at_heat
	news.append("%s has started a rivalry with you." % tag_of(id))


func _manager_result(c: Dictionary) -> void:
	if manager == "":
		return
	if c.get("manager_against", false) and Managers.has(manager):
		news.append("%s turned on you at ringside, and isn't your manager any more." % tag_of(manager))
		manager = ""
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
	if not arc.is_empty():
		odds = 0.0  # (In a storyline, the storyline decides who turns.)
	if partner_trust <= 0 or randf() < odds:
		news.append("%s turned on you after the match!" % tag_of(partner))
		var was := partner
		partner = ""
		if holds("tag"):
			_end_reign("tag")
			_crown("tag")
			news.append("The Tag Team titles are vacated, and go to %s." % champion_line("tag"))
		shots.erase("tag")
		if rival == "":
			_start_rivalry(was, 2)


## Belts you don't hold change hands at the big shows sometimes.
func _other_title_changes(defended: Array = []) -> void:
	for belt in BELTS:
		if holds(belt) or belt in defended or randf() >= (0.25 if belt == "hardcore" else 0.1):
			continue
		var old_champs := champion_of(belt).duplicate()
		var taken := old_champs.duplicate()
		taken.append(rival)
		var pool := _free(taken)
		if pool.size() < 2:
			continue
		# A singles belt goes to its number one contender (if that's not you).
		var top: String = ""
		for id in rankings.get(belt, []):
			if id != wrestler and id in pool:
				top = id
				break
		title_change(belt, [top] if top != "" else pool.slice(0, 2 if belt == "tag" else 1))


## Someone else's title match: `new` beat the champion for `belt`.
func title_change(belt: String, new: Array) -> void:
	var old := champion_line(belt)
	var old_champs := champion_of(belt).duplicate()
	belts[belt] = new.duplicate()
	news.append("%s beat %s for the %s." % [champion_line(belt), old, BELT_NAMES[belt]])
	if belt in RANKED and not old_champs.is_empty():
		var list: Array = rankings.get(belt, [])
		for id in new:
			list.erase(id)
		list.insert(mini(1, list.size()), old_champs[0])  # The old champion wants it back.
		rankings[belt] = list


## The Tag Team titles: popular enough, on a streak, with a partner. (The
## singles belts go by the rankings.)
func _earn_shots() -> void:
	for belt in BELTS:
		if belt in RANKED:
			continue
		if holds(belt) or belt in shots or popularity < int(SHOT_AT[belt]) or streak < SHOT_STREAK:
			continue
		if belt == "tag" and partner == "":
			continue
		if belt in UNDERCARD and (holds("world") or UNDERCARD.any(func(b): return holds(b) or b in shots)):
			continue  # One of those at a time.
		shots.append(belt)
		news.append("You've earned a %s title shot." % BELT_SHORT[belt])


# --- Title rankings ---

## Your place in `belt`'s rankings (1 is number one), or 0.
func rank_of(belt: String) -> int:
	return (rankings.get(belt, []) as Array).find(wrestler) + 1


## The belt you'd be ranked for now, by popularity ("" for none): the World
## title once you're popular enough (or a midcard champion getting there),
## otherwise the best midcard belt you could go for. One midcard belt at a
## time.
func division() -> String:
	if holds("world"):
		return ""
	var midcard_champ := UNDERCARD.any(func(b): return holds(b))
	if popularity >= WORLD_RANK_POP or (midcard_champ and popularity >= WORLD_RANK_POP - 15):
		return "world"
	if midcard_champ:
		return ""
	var best := ""
	for belt in ["house", "tv", "hardcore"]:
		if popularity >= int(SHOT_AT[belt]) - 10:
			best = belt
	return best


## Can you be ranked for `belt` at all? (Not if you hold it, or hold the World title.)
func _rankable(belt: String) -> bool:
	return not holds(belt) and (belt == "world" or not holds("world"))


## Keep the rankings full: champions, the boss and anyone gone come off,
## and the next ones in fill the gaps.
func _fill_rankings() -> void:
	var champs := _all_champions()
	for belt in RANKED:
		var list: Array = []
		for id in rankings.get(belt, []):
			if id == wrestler or (Roster.has(id) and id != BOSS and not champs.has(id)):
				list.append(id)
		if not _rankable(belt):
			list.erase(wrestler)
		var pool: Array = []
		for id in Roster.ids():
			if id != wrestler and id != BOSS and not champs.has(id) and not list.has(id):
				pool.append(id)
		pool.shuffle()
		while list.size() < RANK_SIZE and not pool.is_empty():
			list.append(pool.pop_back())
		rankings[belt] = list.slice(0, RANK_SIZE)


## Put yourself at `place` in `belt`'s rankings (past the end: you're out).
func _set_rank(belt: String, place: int) -> void:
	var list: Array = rankings.get(belt, [])
	var was := rank_of(belt)
	list.erase(wrestler)
	if place <= RANK_SIZE:
		list.insert(mini(place - 1, list.size()), wrestler)
	rankings[belt] = list.slice(0, RANK_SIZE)
	var now := rank_of(belt)
	if now == 1 and was != 1:
		news.append("You're the number one contender for the %s title." % BELT_SHORT[belt])
	elif now == 0 and was > 0:
		news.append("You've dropped out of the %s title rankings." % BELT_SHORT[belt])
	elif now > 0 and was == 0:
		news.append("You're in the %s title rankings, at number %d." % [BELT_SHORT[belt], now])


## After a match: beat someone ranked above you and you take their place;
## beat a champion (not for their belt) and you're number one; win a couple
## in a row and you move up one; lose and you slip one.
func _rankings_result(won: bool, c: Dictionary) -> void:
	var type := match_type()
	if type in ["rumble", "gauntlet", "chamber"]:
		return
	var title: String = c.get("title", "")
	if not won:
		for belt in RANKED:
			if rank_of(belt) > 0:
				_set_rank(belt, rank_of(belt) + 1)
		return
	var d := division()
	var moved := {}
	if d != "" and _rankable(d) and rank_of(d) == 0:
		_set_rank(d, RANK_SIZE)
		moved[d] = true
	for f in foes():
		for belt in RANKED:
			if not _rankable(belt) or belt == title:
				continue
			var in_reach: bool = rank_of(belt) > 0 or belt == d or (belt == "world" and popularity >= WORLD_RANK_POP - 15) \
					or (belt != "world" and d != "world" and d != "")
			if champion_of(belt).has(f) and in_reach:
				if rank_of(belt) != 1:
					_set_rank(belt, 1)
					news.append("You beat the %s champion. That makes you next in line." % BELT_SHORT[belt])
				moved[belt] = true
				continue
			var i: int = (rankings.get(belt, []) as Array).find(f)
			if i >= 0 and rank_of(belt) > 0 and i + 1 < rank_of(belt):
				_set_rank(belt, i + 1)  # (They drop one, below you.)
				moved[belt] = true
	if streak >= SHOT_STREAK and streak % SHOT_STREAK == 0:
		for belt in RANKED:
			if rank_of(belt) > 1 and not moved.has(belt):
				_set_rank(belt, rank_of(belt) - 1)


## Who you faced last week ([] after an Over the Top, the Chamber or the
## Gauntlet: a crowd doesn't count).
func last_foes() -> Array:
	if history.is_empty() or String(history[-1].get("match", "")) in ["rumble", "chamber", "gauntlet"]:
		return []
	return history[-1].get("foes", [])


## Half the time, the office books you against whoever's just above you.
func _contender_or(picked: Array) -> Array:
	var next := next_contender()
	if next != "" and next in _free([]) and not next in last_foes() and randf() < 0.5:
		return [next]
	return picked


## Who's just above you in the rankings you're highest in ("" for nobody).
func next_contender() -> String:
	for belt in RANKED:
		var r := rank_of(belt)
		if r > 1:
			return rankings[belt][r - 2]
	return ""


# --- The Cash Grab briefcase ---

## The Cash Grab is over: you won the briefcase, or someone else did.
func _briefcase_result(won: bool) -> void:
	var winner := ""
	if match_type() == "cash":
		winner = wrestler if won else String(foes()[0])
	else:
		var pool := _free(_all_champions())
		if pool.is_empty():
			return
		winner = pool[0]
	briefcase = {"holder": winner, "months": BRIEFCASE_MONTHS + 1}  # (A month comes off straight away, at the end of the show.)
	if winner == wrestler:
		news.append("You won the Cash Grab briefcase! Cash it in for a World title match any time in the next %d months." % BRIEFCASE_MONTHS)
	else:
		news.append("%s won the Cash Grab briefcase." % tag_of(winner))


func has_briefcase() -> bool:
	return briefcase.get("holder", "") == wrestler


## You can cash in any time you're not the champion (and not in the middle
## of a choice, or already cashing in).
func can_cash_in() -> bool:
	return has_briefcase() and not holds("world") and not champion_of("world").is_empty() \
			and event.is_empty() and not card.has("cash_in")


## Cash in now (`timing`: a CASH_INS key): the next match is for the World
## title, against a champion who's beaten up already (or jumped backstage).
## The match that was next comes after it.
func cash_in(timing: String) -> void:
	if not can_cash_in() or not CASH_INS.has(timing):
		return
	var how: Dictionary = CASH_INS[timing]
	var champ: String = champion_of("world")[0]
	briefcase = {}
	card = {"kind": card.get("kind", "tv"), "match": how["match"], "foes": [champ], "partner": "", "title": "world",
			"run_in": {}, "note": "Cashing in the briefcase: %s" % String(how["name"]).to_lower(), "cash_in": timing,
			"foe_percent": how["percent"], "show": show_name(), "was": card}
	news.clear()
	news.append("You're cashing in the Cash Grab briefcase on %s!" % tag_of(champ))
	save()


## A CPU with the briefcase runs down after your match: you start beaten up.
func _cpu_cash_in(at_show: String) -> void:
	var holder: String = briefcase["holder"]
	briefcase = {}
	news.append("%s is cashing in the Cash Grab briefcase on you!" % tag_of(holder))
	card = {"kind": card.get("kind", "tv"), "match": "standard", "foes": [holder], "partner": "", "title": "world",
			"run_in": {}, "note": "%s cashes in the briefcase on you, right after your match" % tag_of(holder),
			"cash_in": "them", "you_percent": CASHED_ON_PERCENT, "show": at_show, "was": card}


func _cash_in_result(won: bool, c: Dictionary) -> void:
	_title_result("world", won, c)
	if c["cash_in"] == "them" and not won:
		news.push_front("%s cashed in on you." % tag_of(foes()[0]))
	elif c["cash_in"] != "them" and not won:
		news.push_front("The cash-in failed.")
	# Then the match that was next (a title match gets booked again: the champion may have changed).
	var was: Dictionary = c.get("was", {})
	card = was
	if was.is_empty() or String(was.get("title", "")) != "" or not _card_ok():
		pick_card()
	save()


## A month off the briefcase. Yours runs out; a CPU cashes in on a CPU
## champion sometimes (always before it runs out). On you, it's after a big
## show (report()).
func _briefcase_month() -> void:
	var holder: String = briefcase["holder"]
	var left := int(briefcase["months"])
	if holder == wrestler:
		if left <= 0:
			briefcase = {}
			news.append("Your Cash Grab briefcase ran out.")
		elif left == 1:
			news.append("One month left to cash in your briefcase.")
		return
	if holds("world"):
		return
	if champion_of("world").has(holder) or champion_of("world").is_empty():
		briefcase = {}
		return
	if left > 0 and randf() >= 0.15:
		return
	var old := champion_line("world")
	briefcase = {}
	if randf() < 0.75:
		belts["world"] = [holder]
		news.append("%s cashed in the Cash Grab briefcase on %s and won the World title!" % [tag_of(holder), old])
	else:
		news.append("%s cashed in the Cash Grab briefcase on %s, and came up short." % [tag_of(holder), old])


# --- Choices that come up between matches ---

## Maybe something comes up that needs an answer.
func _roll_event() -> void:
	if randf() > 0.4 and contract > 0:
		return
	var options: Array[Dictionary] = []
	# (Managers, partners, stables, the boss's backing and the other brand
	# come as the weekly offers now: CareerOffers.)
	if manager != "":
		options.append({"id": "manager_talk", "who": manager,
				"text": "%s wants to do the talking for you on TV." % name_of(manager), "choices": ["Let them", "Do it yourself"]})
	if alignment == "face" and popularity >= 40 and arc.is_empty():
		var pick: String = _pick_foes(1)[0]
		options.append({"id": "boss_job", "who": pick,
				"text": "Mr. Bigsby wants you to lose to %s." % name_of(pick), "choices": ["Do as he says", "Refuse"]})
	var other: String = BRANDS[1 - BRANDS.find(brand)]
	if contract <= 0:
		options = [{"id": "contract_up", "who": other,
				"text": "Your %s contract is up. %s has made an offer too." % [brand, other],
				"choices": ["Re-sign with " + brand, "Jump to " + other]}]
	if not options.is_empty():
		event = options.pick_random()


## Answer the waiting choice (`choice` is its button, 0 or 1).
func answer(choice: int) -> void:
	if event.is_empty():
		return
	var e := event
	event = {}
	news.clear()
	var who: String = str(e.get("who", ""))
	var yes := choice == 0
	match String(e["id"]):
		"signing":
			news.append("You signed with %s. Your first match is this week." % brand)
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
				news.push_front("You lost to %s, the way Mr. Bigsby wanted." % tag_of(who))
				save()
				return
			boss_favor = maxi(boss_favor - 25, -100)
			news.append("Mr. Bigsby won't forget that.")
		"boss_backing":
			boss_favor = clampi(boss_favor + (30 if yes else -10), -100, 100)
			if yes:
				news.append("Mr. Bigsby has your back.")
		"jumped":
			if yes:
				_start_rivalry(who, 1)
			else:
				_add_popularity(-2)
		"brand_offer":
			if yes:
				_switch_brand()
		"offer":
			CareerOffers.answer(self, e, yes)
		"farewell":
			if yes:
				start_farewell()  # (Saves and books the first match.)
				return
			news.append("Not yet. You've got more in you.")
		"arc_turn_offer":
			if yes:
				turn()
				CareerStory.start(self, "boss_corner")
			else:
				news.append("You turned Mr. Bigsby down.")
				CareerStory.start(self, "boss_feud")
		"contract_up":
			contract = CONTRACT_MONTHS
			if yes:
				news.append("You re-signed with %s." % brand)
			else:
				_switch_brand()
		"stable_invite":
			if yes:
				var members: Array = e.get("who", [])
				stable = {"name": e.get("name", STABLE_NAMES[0]), "members": members}
				if rival in members:
					rival = ""
					heat = 0
				news.append("You're in %s now." % stable["name"])
	pick_card()
	save()


## Turn heel (or face). The crowd needs time to come round, Bigsby changes
## his mind about you, and a manager on the other side walks out.
func turn() -> void:
	alignment = "heel" if alignment == "face" else "face"
	news.clear()
	news.append("You turned %s." % alignment)
	_add_popularity(-10)
	boss_favor = clampi(boss_favor + (20 if alignment == "heel" else -20), -100, 100)
	if manager != "" and (Managers.alignment(manager) if Managers.has(manager) else Roster.alignment(manager)) != alignment:
		news.append("%s walked out on you." % tag_of(manager))
		manager = ""
	if not stable.is_empty() and stable["members"].any(func(id): return Roster.alignment(id) != alignment):
		news.append("%s threw you out." % stable["name"])
		stable = {}
	pick_card()
	save()


## Sign with the other brand, for a year.
func _switch_brand() -> void:
	brand = BRANDS[1 - BRANDS.find(brand)]
	contract = CONTRACT_MONTHS
	_add_popularity(3)
	boss_favor = maxi(boss_favor - 10, -100)
	news.append("You're on %s now." % brand)


## Deal the roster out to the two brands (everyone who hasn't got one yet).
func _split_brands() -> void:
	var ids: Array = Roster.ids().filter(func(id): return not brands.has(id) and id != wrestler)
	ids.shuffle()
	var count := {"Monday Mayhem": 0, "Friday Fury": 0}
	for id in brands:
		count[brands[id]] = int(count.get(brands[id], 0)) + 1
	for id in ids:
		var b: String = "Monday Mayhem" if int(count["Monday Mayhem"]) <= int(count["Friday Fury"]) else "Friday Fury"
		brands[id] = b
		count[b] = int(count[b]) + 1


func brand_of(id: String) -> String:
	return brand if id == wrestler else String(brands.get(id, BRANDS[0]))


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
		if int(h["month"]) == m and int(h["year"]) == y and not h.get("cash_in", false):
			out["ppv" if int(h.get("week", 1)) == 1 else "tv"] = bool(h["won"])
	return out


## "vs HANK", "with DUKE, vs HANK & REX", "8-man Over the Top"...
## Who's in your next match, by name: "Hurricane Hank vs Dazzlin' Duke",
## "Hank & Duke vs ...", or "Hank in a 8-man Over the Top".
func matchup() -> String:
	var type := match_type()
	var names: Array[String] = []
	for id in foes():
		names.append(name_of(id))
	var you := name_of(wrestler)
	if card.has("watch"):
		return CareerShow.matchup(self)
	if is_ambush():
		return "%s vs %s" % [names[0], names[1]] if names.size() > 1 else names[0]
	match type:
		"rumble", "chamber":
			return "%s in a %d-man %s" % [you, foes().size() + 1, GameSettings.MATCH_NAMES[type]]
		"gauntlet":
			return "%s vs %s" % [you, ", then ".join(names)]
		"tag":
			var them := " & ".join(names)
			return "%s & %s vs %s" % [you, name_of(card.get("partner", "")), them]
	if type in MULTI:
		return "%s vs %s" % [you, " vs ".join(names)]
	if names.size() > 1:
		return "%s vs %s (handicap)" % [you, " & ".join(names)]
	return "%s vs %s" % [you, " & ".join(names)]


func card_line() -> String:
	var type := match_type()
	var names: Array[String] = []
	for id in foes():
		names.append(tag_of(id))
	var line := "vs " + " & ".join(names)
	if is_ambush():
		return "run in on %s" % " vs ".join(names)
	if type == "rumble" or type == "chamber":
		line = "%d-man %s" % [foes().size() + 1, GameSettings.MATCH_NAMES[type]]
	elif type == "gauntlet":
		line = "vs " + ", then ".join(names)
	elif type == "tag":
		line = "with %s, %s" % [tag_of(card["partner"]), line]
	return line


# --- Training ---

## What the next level of `stat` costs (0: it's maxed).
func stat_cost(stat: String) -> int:
	var lvl := int(stats.get(stat, 0))
	return 0 if lvl >= MAX_STAT else lvl + 2


func train(stat: String) -> bool:
	var cost := stat_cost(stat)
	if cost == 0 or points < cost:
		return false
	points -= cost
	stats[stat] = int(stats[stat]) + 1
	save()
	return true


## Every finisher there is: [Finishers.TIMELINES key, name].
static func finisher_list() -> Array:
	var out := []
	for key in Finishers.TIMELINES:
		out.append([key, Finishers.name_of(key)])
	return out


## Every signature move on the roster: [move, name].
static func signature_list() -> Array:
	var out := []
	var seen := {}
	for id in Roster.ids():
		var d := Roster.info(id)
		if d.has("signature") and not seen.has(d["signature"]):
			seen[d["signature"]] = true
			out.append([d["signature"], d.get("signature_name", String(d["signature"]).to_upper())])
	return out


## Which of FINISHER_TIERS a finisher is in (by its damage).
static func tier_of(key: String) -> int:
	var damage := float(Finishers.TIMELINES.get(key, {}).get("damage", 0.0))
	for i in FINISHER_TIERS.size():
		if damage <= float(FINISHER_TIERS[i][1]):
			return i
	return FINISHER_TIERS.size() - 1


## The popularity a finisher needs.
static func finisher_pop(key: String) -> int:
	return int(FINISHER_TIERS[tier_of(key)][0])


func finisher_unlocked(key: String) -> bool:
	return peak >= finisher_pop(key)


## Your wrestler's own finisher (Roster), or "".
func own_finisher() -> String:
	var own := str(Roster.info(wrestler).get("finisher", ""))
	return own if Finishers.TIMELINES.has(own) else ""


## The finisher you hit in the match: one you learned, else your own once
## it's unlocked, else a Low one that suits your archetype.
func current_finisher() -> String:
	if Finishers.TIMELINES.has(moves.get("finisher", "")):
		return moves["finisher"]
	var own := own_finisher()
	if own == "" or finisher_unlocked(own):
		return own
	var starter: String = STARTER_FINISHERS.get(Archetypes.of(Roster.info(wrestler)), "twist_of_fate")
	return starter if Finishers.TIMELINES.has(starter) else own


func learn_finisher(key: String) -> bool:
	if points < FINISHER_COST or not Finishers.TIMELINES.has(key) or not finisher_unlocked(key):
		return false
	points -= FINISHER_COST
	moves["finisher"] = key
	save()
	return true


func learn_signature(move: String, move_name: String) -> bool:
	if points < SIGNATURE_COST:
		return false
	points -= SIGNATURE_COST
	moves["signature"] = move
	moves["signature_name"] = move_name
	save()
	return true


## Your training and moves on your wrestler in the match (after Roster.apply),
## and wrestling hurt: you start beaten up.
func apply_to(w: Wrestler) -> void:
	if card.has("watch"):
		return  # (You're not in it.)
	w.power *= 1.0 + 0.06 * int(stats["strength"])
	w.run_speed *= 1.0 + 0.03 * int(stats["speed"])
	w.weight *= 1.0 + 0.04 * int(stats["stamina"])
	var slower := 1.0 - age_slowdown()
	w.power *= slower
	w.run_speed *= slower
	var fin := current_finisher()
	if fin != "":
		w.finisher = fin
	if moves.has("signature"):
		w.signature = moves["signature"]
		w.signature_name = moves.get("signature_name", w.signature_name)
	if injury > 0:
		w.percent = HURT_PERCENT
	w.percent = maxf(w.percent, float(card.get("you_percent", 0.0)))  # Cashed in on.


## A cash-in: the champion (Player 2) has already been through a match.
func apply_to_foe(w: Wrestler) -> void:
	if card.has("watch"):
		return
	w.percent = maxf(w.percent, float(card.get("foe_percent", 0.0)))


# --- Money ---

## What this match pays (`won`: with the win bonus).
func purse(won: bool) -> int:
	var base := float(PURSE.get(spot(), 500))
	if is_ppv() or card.has("cash_in"):
		base *= PPV_PURSE
	if String(card.get("title", "")) != "":
		base *= TITLE_PURSE
	if won:
		base *= 1.0 + WIN_BONUS
	return int(roundf(base / 50.0)) * 50


func _pay(n: int) -> void:
	money += n
	earned += maxi(n, 0)


## A month of merchandise: popularity squared, and more for a champion.
func merch() -> int:
	var belts_held := 0
	for belt in BELTS:
		if holds(belt):
			belts_held += 1
	return int(roundf(popularity * popularity * MERCH / 50.0)) * 50 + belts_held * CHAMP_MERCH


func _merch() -> void:
	var n := merch()
	if n > 0:
		_pay(n)
		_paid.append("merchandise %s" % money_text(n))


## "$12,450".
static func money_text(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "," + digits.right(3) + out
		digits = digits.left(digits.length() - 3)
	return ("-" if n < 0 else "") + "$" + digits + out


func trainer_cost() -> int:
	return TRAINER_COST + TRAINER_MORE * trainers


## Spend money: "trainer" (a training point), "physio" (a month off an
## injury) or "recovery" (no slowing down at the end of this year).
func buy(what: String) -> bool:
	var cost := 0
	match what:
		"trainer": cost = trainer_cost()
		"physio":
			if injury <= 0:
				return false
			cost = PHYSIO_COST
		"recovery":
			if recovery_year == year or age < DECLINE_AGE - 1:
				return false
			cost = RECOVERY_COST
		_: return false
	if money < cost:
		return false
	money -= cost
	match what:
		"trainer":
			trainers += 1
			points += 1
		"physio":
			injury -= 1
			if injury == 0:
				news.append("You're cleared to wrestle again.")
		"recovery":
			recovery_year = year
	save()
	return true


## The booker's goal for the match: a bonus if you did it, and he remembers
## if you didn't (a simmed match doesn't count either way).
func _goal_result(goal: Dictionary, met: bool, simmed: bool, pay: int) -> void:
	if simmed:
		return
	if met:
		var bonus := maxi(int(roundf(pay * BookerGoals.BONUS / 50.0)) * 50, 250)
		_pay(bonus)
		_paid.append("booker's bonus %s" % money_text(bonus))
		_add_popularity(BookerGoals.POP)
		boss_favor = mini(boss_favor + BookerGoals.FAVOR, 100)
		news.append("The booker wanted: %s. You did it." % BookerGoals.text(goal).to_lower())
	else:
		boss_favor = maxi(boss_favor - BookerGoals.FAVOR, -100)
		news.append("The booker wanted: %s. He noticed you didn't." % BookerGoals.text(goal).to_lower())


# --- Age ---

## How much slower and weaker age has made you (0 until DECLINE_AGE).
func age_slowdown() -> float:
	return clampf(AGE_SLOWDOWN * (age - DECLINE_AGE + 1), 0.0, AGE_SLOWDOWN_MAX)


## A new year: a year older. From DECLINE_AGE a stat drops (unless you
## paid for a recovery program this year).
func _birthday() -> void:
	age += 1
	news.append("You're %d now." % age)
	if age < DECLINE_AGE:
		return
	if recovery_year == year - 1:
		news.append("The recovery program paid off: you haven't slowed down.")
		return
	var trained: Array = STATS.filter(func(st): return int(stats[st]) > 0)
	if trained.is_empty():
		news.append("Age is catching up with you.")
		return
	var stat: String = trained.pick_random()
	stats[stat] = int(stats[stat]) - 1
	news.append("Age is catching up with you: %s down to %d." % [stat.capitalize(), int(stats[stat])])


## Start the farewell tour: a last storyline against the people you've
## faced most (and with the partner you teamed with most), then you retire.
func start_farewell() -> void:
	if arc.get("id", "") == FAREWELL_ARC:
		return
	var fixed := {}
	var faced: Array = records().map(func(r): return r["id"])
	var picks: Array = []
	if rival != "" and Roster.has(rival):
		picks.append(rival)
	for id in faced:
		if not id in picks and Roster.has(id) and id != BOSS and id != wrestler:
			picks.append(id)
	var roles := ["nemesis", "old_foe", "old_foe2"]
	for i in mini(roles.size(), picks.size()):
		fixed[roles[i]] = picks[i]
	var friend := most_teamed()
	if friend != "" and not friend in fixed.values():
		fixed["old_friend"] = friend
	arc = {}
	event = {}
	CareerStory.start(self, FAREWELL_ARC, fixed)
	pick_card()
	save()


# --- Head to head ---

## Your record against everyone you've faced, most matches first:
## [{id, wins, losses, last: "W"/"L"}]. Over the Top and the like count
## for everyone in them.
func records() -> Array:
	var by_id := {}
	var order: Array = []
	for h in history:
		for id in h.get("foes", []):
			if not Roster.has(id):
				continue
			if not by_id.has(id):
				by_id[id] = {"id": id, "wins": 0, "losses": 0, "last": ""}
				order.append(id)
			var r: Dictionary = by_id[id]
			r["wins" if h["won"] else "losses"] += 1
			r["last"] = "W" if h["won"] else "L"
	var out: Array = []
	for id in order:
		out.append(by_id[id])
	out.sort_custom(func(a, b): return a["wins"] + a["losses"] > b["wins"] + b["losses"])
	return out


## Your record against `id`: [wins, losses].
func head_to_head(id: String) -> Array:
	for r in records():
		if r["id"] == id:
			return [int(r["wins"]), int(r["losses"])]
	return [0, 0]


## The partner you've teamed with most ("" if nobody).
func most_teamed() -> String:
	var count := {}
	var best := ""
	for h in history:
		var p: String = h.get("partner", "")
		if p == "" or not Roster.has(p):
			continue
		count[p] = int(count.get(p, 0)) + 1
		if best == "" or count[p] > count[best]:
			best = p
	return best


# --- Awards, retirement and the Hall of Fame ---

## Match of the Year (your best-rated match, if it's good enough) and
## Wrestler of the Year (you, with a big year or the World title).
func _year_end_awards() -> void:
	var mine: Array = history.filter(func(h): return int(h["year"]) == year and h["how"] != "SIM")
	var best: Dictionary = {}
	for h in mine:
		if best.is_empty() or float(h.get("stars", 0.0)) > float(best.get("stars", 0.0)):
			best = h
	if not best.is_empty() and float(best.get("stars", 0.0)) >= 4.0:
		var names: Array[String] = []
		for id in best["foes"]:
			names.append(tag_of(id))
		_award("Match of the Year", "vs %s at %s (%s)" % [" & ".join(names), best["show"],
				MatchRating.stars_text(float(best["stars"]))])
	var year_matches: Array = history.filter(func(h): return int(h["year"]) == year and not h.get("ambush", false))
	var year_wins := year_matches.filter(func(h): return h["won"]).size()
	if (year_matches.size() >= 8 and year_wins >= year_matches.size() * 0.7) or (holds("world") and popularity >= 70):
		_award("Wrestler of the Year", "%d-%d" % [year_wins, year_matches.size() - year_wins])
	else:
		news.append("Wrestler of the Year: %s." % champion_line("world"))


func _award(award: String, detail: String) -> void:
	awards.append({"year": year, "award": award, "detail": detail})
	news.append("You won %s: %s!" % [award, detail])
	_add_popularity(5)
	points += 2


## Into the Hall of Fame? A main-eventer, a World champion, three title
## reigns or two awards gets in.
func hall_worthy() -> bool:
	return peak >= 75 or reigns.any(func(r): return r["belt"] == "world") or reigns.size() >= 3 or awards.size() >= 2 \
			or goals_done.has("grand_slam") or goals_done.size() >= CareerGoals.HALL_GOALS


## The career at a glance: {name, years, record, peak, reigns, best, awards, hall}.
func summary() -> Dictionary:
	var rated: Array = history.filter(func(h): return h["how"] != "SIM" and float(h.get("stars", 0.0)) > 0.0)
	rated.sort_custom(func(a, b): return float(a["stars"]) > float(b["stars"]))
	var best := []
	for h in rated.slice(0, 3):
		var names: Array[String] = []
		for id in h["foes"]:
			names.append(tag_of(id))
		best.append("%s  vs %s, %s, Year %d  (%s)" % [h["show"], " & ".join(names), month_name(int(h["month"])),
				int(h["year"]), MatchRating.stars_text(float(h["stars"]))])
	var reign_lines := []
	for r in reigns:
		reign_lines.append("%s Champion: %s to %s, %d defense%s" % [BELT_SHORT[r["belt"]], r["from"],
				r["to"] if r["to"] != "" else "the end", int(r["defenses"]), "" if int(r["defenses"]) == 1 else "s"])
	var award_lines := []
	for a in awards:
		award_lines.append("Year %d: %s" % [int(a["year"]), a["award"]])
	var rivals := []
	for r in records().slice(0, 3):
		rivals.append("%s  %d-%d" % [name_of(r["id"]), int(r["wins"]), int(r["losses"])])
	var goal_lines := []
	for g in CareerGoals.GOALS:
		if goals_done.has(g["id"]):
			goal_lines.append(g["name"])
	return {"name": name_of(wrestler), "wrestler": wrestler, "years": year, "record": "%d-%d" % [wins, losses],
			"peak": peak, "reigns": reign_lines, "best": best, "awards": award_lines, "hall": hall_worthy(),
			"age": age, "earned": earned, "rivals": rivals, "farewell": retiring, "goals": goal_lines}


## Hang up the boots: end any title reigns, add the career to the Hall of
## Fame file (inducted or not), and delete the save. Returns summary().
func retire() -> Dictionary:
	for belt in BELTS:
		if holds(belt):
			_end_reign(belt)
	var s := summary()
	var cfg := ConfigFile.new()
	cfg.load(hall_path)
	var careers: Array = cfg.get_value("hall", "careers", [])
	careers.append(s)
	cfg.set_value("hall", "careers", careers)
	cfg.save(hall_path)
	delete_saved()
	return s


## Every retired career, oldest first (summary() dictionaries).
static func hall_of_fame() -> Array:
	var cfg := ConfigFile.new()
	if cfg.load(hall_path) != OK:
		return []
	return cfg.get_value("hall", "careers", [])
