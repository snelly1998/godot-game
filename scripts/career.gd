class_name Career
extends RefCounted
## Career mode: your own wrestler (from Create a Wrestler) fights once a
## month, at that month's big show. The shows follow the wrestling year:
## Over the Top in month 2, Rasslemadness in month 4, Cash Grab in month 10.
## A career starts in month 5, so Rasslemadness is the end of your first year.
## scripts/career_screen.gd shows it, main.gd plays the matches.
##
## Saved to user://career.cfg (FILE). Each part of the save is its own
## section, so popularity, titles and storylines can each get a section of
## their own later without touching the others:
##   [career]  version, wrestler, level, year, month
##   [record]  wins, losses
##   [card]    the next show's opponents (picked once, so a restart or a
##             trip to the menu doesn't reroll them)
##   [history] every show so far, oldest first

const FILE := "user://career.cfg"
const VERSION := 1
const START_MONTH := 5
const MONTH_NAMES := ["January", "February", "March", "April", "May", "June", "July",
		"August", "September", "October", "November", "December"]
## One show a month: {name, match (a GameSettings.MATCH_TYPES id), foes (how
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

static var save_path := FILE  ## Tests point this somewhere else.

var wrestler: String = ""      ## Your Roster id.
var level: String = "normal"   ## How good the opponents are.
var year: int = 1
var month: int = START_MONTH   ## 1-12: the next show's month.
var wins: int = 0
var losses: int = 0
var foes: Array[String] = []   ## The next show's opponents (Roster ids).
var partner: String = ""       ## Tag matches: who's in your corner.
## Every show so far: {year, month, show, match, foes, won, how}.
var history: Array[Dictionary] = []


## A new career for `id`, starting in month 5 of year 1.
static func create(id: String, cpu_level: String = "normal") -> Career:
	var c := Career.new()
	c.wrestler = id
	c.level = cpu_level if cpu_level in LEVELS else "normal"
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
	c.level = String(cfg.get_value("career", "level", "normal"))
	c.year = maxi(1, int(cfg.get_value("career", "year", 1)))
	c.month = clampi(int(cfg.get_value("career", "month", START_MONTH)), 1, 12)
	c.wins = int(cfg.get_value("record", "wins", 0))
	c.losses = int(cfg.get_value("record", "losses", 0))
	c.foes.assign(cfg.get_value("card", "foes", []))
	c.partner = String(cfg.get_value("card", "partner", ""))
	for h in cfg.get_value("history", "shows", []):
		c.history.append(h)
	if c.foes.size() != int(c.show()["foes"]) or c.foes.any(func(id): return not Roster.has(id)):
		c.pick_card()  # The roster changed under it.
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
	cfg.set_value("record", "wins", wins)
	cfg.set_value("record", "losses", losses)
	cfg.set_value("card", "foes", foes)
	cfg.set_value("card", "partner", partner)
	cfg.set_value("history", "shows", history)
	cfg.save(save_path)


## This month's show.
func show() -> Dictionary:
	return SHOWS[month - 1]


func match_type() -> String:
	return show()["match"]


static func month_name(m: int) -> String:
	return MONTH_NAMES[m - 1]


## Pick the next show's opponents (and a partner for a tag match), anyone
## on the roster but you.
func pick_card() -> void:
	var pool: Array = Roster.ids().filter(func(id): return id != wrestler)
	pool.shuffle()
	foes.clear()
	for i in int(show()["foes"]):
		foes.append(pool[i % pool.size()])
	partner = String(pool[foes.size() % pool.size()]) if match_type() == "tag" else ""


## The match's wrestlers, the way main.gd's _lineup() wants them. You're
## always first (Player 1); a tag match goes you, them, your partner, them.
func lineup() -> Array[Dictionary]:
	var list: Array[Dictionary] = [{"slot": 0, "level": "", "character": wrestler, "team": 0}]
	var type := match_type()
	for i in foes.size():
		var team := 1
		if type == "rumble":
			team = i + 1  # Every man for himself.
		list.append({"slot": i + 1, "level": level, "character": foes[i], "team": team})
	if type == "tag":
		list.insert(2, {"slot": 4, "level": level, "character": partner, "team": 0})
	return list


## The show's over: write it down, move on to next month, and save.
func report(won: bool, how: String) -> void:
	history.append({"year": year, "month": month, "show": show()["name"], "match": match_type(),
			"foes": foes.duplicate(), "won": won, "how": how})
	if won:
		wins += 1
	else:
		losses += 1
	month += 1
	if month > 12:
		month = 1
		year += 1
	pick_card()
	save()


## How this year's show in month `m` went: true / false, or null if it
## hasn't happened (this time round).
func result_for(m: int) -> Variant:
	for i in range(history.size() - 1, -1, -1):
		var h: Dictionary = history[i]
		var y := year if m < month else year - 1
		if int(h["month"]) == m and int(h["year"]) == y:
			return bool(h["won"])
	return null


## "HANK", from the roster.
static func tag_of(id: String) -> String:
	return Roster.info(id)["tag"] if Roster.has(id) else id.to_upper()


## "vs HANK", "vs HANK & DUKE", "8-man Over the Top"...
func card_line() -> String:
	var type := match_type()
	if type == "rumble":
		return "%d-man %s" % [foes.size() + 1, GameSettings.MATCH_NAMES[type]]
	var names: Array[String] = []
	for id in foes:
		names.append(tag_of(id))
	var line := "vs " + " & ".join(names)
	if type == "gauntlet":
		line = "vs " + ", then ".join(names)
	if type == "tag":
		line = "with %s, %s" % [tag_of(partner), line]
	return line
