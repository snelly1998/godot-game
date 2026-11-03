class_name CareerGoals
extends RefCounted
## Career mode's goals: a checklist of big things to do in a career (win
## every title for the Grand Slam, a long title reign, a winning streak...).
## Each one done is news, gets you noticed and earns training points, and
## the Hall of Fame counts them. Career.goals_done remembers when.

## {id, name, text, pop, points}. Checked after every match.
const GOALS := [
	{"id": "first_win", "name": "First Win", "text": "Win a match", "pop": 1, "points": 1},
	{"id": "first_gold", "name": "First Gold", "text": "Win any title", "pop": 2, "points": 2},
	{"id": "world", "name": "World Champion", "text": "Win the World Heavyweight title", "pop": 3, "points": 3},
	{"id": "triple_crown", "name": "Triple Crown", "text": "Hold the World, TV and Tag Team titles (any time)", "pop": 4, "points": 4},
	{"id": "grand_slam", "name": "Grand Slam", "text": "Hold all five titles (any time)", "pop": 6, "points": 6},
	{"id": "defenses", "name": "Fighting Champion", "text": "Defend a title 5 times in one reign", "pop": 3, "points": 3},
	{"id": "streak", "name": "On a Roll", "text": "Win 10 matches in a row", "pop": 3, "points": 3},
	{"id": "rumble", "name": "Last One In", "text": "Win Over the Top", "pop": 2, "points": 2},
	{"id": "briefcase", "name": "Briefcase", "text": "Win the Cash Grab briefcase", "pop": 2, "points": 2},
	{"id": "great_match", "name": "Match of the Night", "text": "Have a match rated 4 1/2 stars or better", "pop": 2, "points": 2},
	{"id": "main_event", "name": "Main Eventer", "text": "Reach 75 popularity", "pop": 0, "points": 3},
	{"id": "fifty", "name": "Fifty Wins", "text": "Win 50 matches", "pop": 2, "points": 3},
]
const GREAT_MATCH := 4.5
const HALL_GOALS := 8   ## This many goals done gets you in the Hall of Fame.


## Is goal `id` done (by what the career says now)?
static func reached(c: Career, id: String) -> bool:
	var held := {}
	for r in c.reigns:
		held[r["belt"]] = true
	match id:
		"first_win": return c.wins >= 1
		"first_gold": return not held.is_empty()
		"world": return held.has("world")
		"triple_crown": return held.has("world") and held.has("tv") and held.has("tag")
		"grand_slam": return Career.BELTS.all(func(b): return held.has(b))
		"defenses": return c.reigns.any(func(r): return int(r["defenses"]) >= 5)
		"streak": return c.best_streak >= 10
		"rumble": return c.history.any(func(h): return h["match"] == "rumble" and h["won"])
		"briefcase": return c.briefcase.get("holder", "") == c.wrestler or c.history.any(func(h): return h.get("cash_in", false))
		"great_match": return c.history.any(func(h): return float(h.get("stars", 0.0)) >= GREAT_MATCH)
		"main_event": return c.peak >= 75
		"fifty": return c.wins >= 50
	return false


## After a match: any goals newly done get their reward and a line in the news.
static func check(c: Career) -> void:
	for g in GOALS:
		if c.goals_done.has(g["id"]) or not reached(c, g["id"]):
			continue
		c.goals_done[g["id"]] = c.when()
		c.news.append("Goal: %s! (%s)" % [g["name"], g["text"]])
		c._add_popularity(int(g["pop"]))
		c.points += int(g["points"])


static func info(id: String) -> Dictionary:
	for g in GOALS:
		if g["id"] == id:
			return g
	return {}
