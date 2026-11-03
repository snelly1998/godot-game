class_name BookerGoals
extends Control
## Career mode's booker: most matches come with something he wants out of
## it. Do it and there's a bonus (BONUS of the purse, a little popularity and
## the boss's favor); don't and he remembers. A simmed match doesn't count.
##
## The goals (Career.card["goal"], picked by pick() when the match is booked):
##  stars      - a match rated at least `stars` (more the higher you are on the card)
##  minutes    - go at least `minutes` minutes
##  quick      - win inside `minutes` minutes
##  finisher   - win with your finisher (it has to land, then you win)
##  submission - win by submission (where a tap-out wins it)
##  clean      - a face: win without a weapon
##  weapon     - a heel, in a match with no disqualifications: use a weapon
##
## In the match, one of these sits under the star rating with the goal on
## it, and goes green once it's done (main.gd adds it in Career). It counts
## what the goals need: the time since the bell, your finishers and your
## weapon shots, and hands them over as Career.card["stats"].

const BONUS := 0.5      ## Of the purse.
const POP := 1
const FAVOR := 3
const STARS_BY_SPOT := {"Opener": 2.0, "Midcard": 2.5, "Upper midcard": 3.0, "Main event": 3.5}
const NO_DQ := ["hardcore", "nhb", "fca", "backstage", "street", "tlc", "cage", "shed", "staple", "barbed", "casket", "chamber"]
const SUBMISSION_TYPES := ["standard", "tapout", "nhb", "fca", "hardcore"]
const WIN_TYPES := ["rumble", "gauntlet", "chamber"]  ## Too many people for "win with..." goals.
const DONE := Color(0.4, 0.95, 0.45)

var main: Node
var goal: Dictionary = {}
var time := 0.0
var finishers := 0
var weapon_hits := 0
var _label: Label


# ------------------------------------------------------------ picking one

## A goal for career `c`'s next match ({} for none: a cash-in, say).
static func pick(c: Career) -> Dictionary:
	if c.card.has("cash_in") or c.foes().is_empty():
		return {}
	var type := c.match_type()
	var options: Array[Dictionary] = []
	options.append({"id": "stars", "stars": STARS_BY_SPOT.get(c.spot(), 2.5) + (0.5 if c.is_ppv() else 0.0)})
	if not type in ["iron", "rumble", "gauntlet"]:
		options.append({"id": "minutes", "minutes": 4 if c.is_ppv() else 3})
	if not type in WIN_TYPES:
		options.append({"id": "finisher"})
		if c.spot() in ["Opener", "Midcard"] or c.popularity >= 60:
			options.append({"id": "quick", "minutes": 2})
		if type in SUBMISSION_TYPES:
			options.append({"id": "submission"})
		if c.alignment == "face":
			options.append({"id": "clean"})
	if c.alignment == "heel" and type in NO_DQ:
		options.append({"id": "weapon"})
	return options.pick_random()


## "Get a 3 star match", "Win with your finisher"...
static func text(goal: Dictionary) -> String:
	match String(goal.get("id", "")):
		"stars": return "Get a %s star match" % MatchRating.stars_text(float(goal["stars"]))
		"minutes": return "Go at least %d minutes" % int(goal["minutes"])
		"quick": return "Win inside %d minutes" % int(goal["minutes"])
		"finisher": return "Win with your finisher"
		"submission": return "Win by submission"
		"clean": return "Win without a weapon"
		"weapon": return "Use a weapon"
	return ""


## Did you do it? `stats`: what the match counted (time, finishers, weapon_hits).
static func met(goal: Dictionary, won: bool, how: String, stars: float, stats: Dictionary) -> bool:
	var minutes := float(stats.get("time", 0.0)) / 60.0
	match String(goal.get("id", "")):
		"stars": return stars >= float(goal["stars"])
		"minutes": return minutes >= float(goal["minutes"])
		"quick": return won and minutes < float(goal["minutes"])
		"finisher": return won and int(stats.get("finishers", 0)) > 0
		"submission": return won and how == "SUBMISSION"
		"clean": return won and int(stats.get("weapon_hits", 0)) == 0
		"weapon": return int(stats.get("weapon_hits", 0)) > 0
	return false


# ------------------------------------------------------------ in the match

func setup(match_main: Node, c: Career) -> void:
	main = match_main
	goal = c.card.get("goal", {})
	position = Vector2(1280.0 - 420.0, 46.0)
	size = Vector2(410.0, 26.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label = Label.new()
	_label.size = size
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	add_child(_label)
	visible = not goal.is_empty()
	var you: Wrestler = main.wrestlers[0]
	you.finisher_impact.connect(func(_move_name: String): finishers += 1)
	you.weapon_hit.connect(func(_target: Wrestler): weapon_hits += 1)
	_refresh()


func _process(delta: float) -> void:
	if main._started and not main._game_over:
		time += delta
	_refresh()


## What the match counted, for Career.report().
func stats() -> Dictionary:
	return {"time": time, "finishers": finishers, "weapon_hits": weapon_hits}


## Done already? (Goals that need the win wait for it.)
func done() -> bool:
	match String(goal.get("id", "")):
		"stars": return main.rating != null and main.rating.stars() >= float(goal["stars"])
		"minutes": return time >= float(goal["minutes"]) * 60.0
		"weapon": return weapon_hits > 0
	return false


func _refresh() -> void:
	if goal.is_empty():
		return
	var line := "BOOKER: " + text(goal).to_upper()
	if goal.get("id", "") in ["minutes", "quick"]:
		line += "   %d:%02d" % [int(time) / 60, int(time) % 60]
	_label.text = line
	_label.add_theme_color_override("font_color", DONE if done() else UiStyle.GOLD)
