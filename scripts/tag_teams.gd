class_name TagTeams
extends RefCounted
## Real tag teams. When both partners end up on the same side of a Tag Team
## or Tornado Tag match, they're billed by the team's name, come out together
## to the team's own music (scripts/entrance.gd), and either one can finish
## with the team's double-team finisher: their partner comes in off the apron
## (or over from wherever they are) to help. See Wrestler.team_finisher.
##
##  name      - the team, as the announcer and the results bill them
##  short     - a short version for the character select cards
##  members   - the wrestlers (Roster ids). Any two of them make the team.
##  finisher  - the double-team finisher (Finishers.TIMELINES, with a
##              "partner" track). The first member always plays the
##              "attacker" part, their partner the "partner" part, whichever
##              of them lands it. Two members without the first (a three-man
##              team) go by the name but have no team finisher.
##  color     - the team's color (the card badge, the pyro)
##  entrance  - how they come out together: "style" (Entrance.STYLES), "pyro"
##              (Entrance.PYRO_COLORS), "theme" (their music) and "poses":
##              [first member's pose, second member's pose, seconds]

const TEAMS := {
	"mega_powers": {
		"name": "The Superstars", "short": "SUPERSTARS", "members": ["hank", "duke"],
		"finisher": "mega_powers_drop", "color": [240, 200, 40],
		"entrance": {"style": "showman", "pyro": "Gold", "theme": "theme_team_mega_powers",
				"poses": [["hulk", "point", 0.9], ["point_up", "point_up", 1.0], ["flex", "sign", 1.0]]},
	},
	"rock_n_sock": {
		"name": "The Odd Fellows", "short": "ODD FELLOWS", "members": ["boulder", "mangler"],
		"finisher": "socko_elbow", "color": [230, 230, 215],
		"entrance": {"style": "pyro", "pyro": "Fire", "theme": "theme_team_rock_n_sock",
				"poses": [["point", "claw", 1.0], ["point_up", "taunt", 1.0], ["flex", "claw", 0.9]]},
	},
	"rockers": {
		"name": "The Heartthrobs", "short": "HEARTTHROBS", "members": ["hayden", "marty"],
		"finisher": "stereo_superkicks", "color": [230, 90, 160],
		"entrance": {"style": "flyer", "pyro": "Pink", "theme": "theme_team_rockers",
				"poses": [["point_up", "point_up", 0.9], ["taunt", "taunt", 0.9], ["jig", "jig", 0.8]]},
	},
	"hart_foundation": {
		"name": "The Family Business", "short": "FAMILY BUSINESS", "members": ["brent", "anvil"],
		"finisher": "hart_attack", "color": [240, 110, 180],
		"entrance": {"style": "pyro", "pyro": "Pink", "theme": "theme_team_hart_foundation",
				"poses": [["point", "hulk", 1.0], ["flex", "flex", 1.0], ["point_up", "taunt", 0.9]]},
	},
	"degeneration": {
		"name": "The Degenerates", "short": "DEGENERATES", "members": ["hunter", "hayden"],
		"finisher": "degeneration_pedigree", "color": [60, 220, 80],
		"entrance": {"style": "glass", "pyro": "Green", "theme": "theme_team_degeneration",
				"poses": [["spit", "point_up", 1.3], ["taunt", "taunt", 1.0], ["flex", "jig", 0.9]]},
	},
	"new_day": {
		"name": "Tomorrow", "short": "TOMORROW", "members": ["bigeli", "kojo", "xander"],
		"finisher": "midnight_hour", "color": [70, 170, 240],
		"entrance": {"style": "showman", "pyro": "Blue", "theme": "theme_team_new_day",
				"poses": [["jig", "jig", 1.0], ["point_up", "point_up", 0.9], ["flex", "taunt", 1.0]]},
	},
}

## Stables: bigger groups, which can have tag teams in them. Two stablemates
## on the same side who aren't one of the tag teams go by the stable's name
## and come out together. Stablemates run in to help each other (Interference)
## and CPUs leave each other alone in matches with more than two sides.
##  name, short, members, color, entrance - as for TEAMS (no finisher; the
##  entrance "poses" are for the first two out)
const STABLES := {
	"evolution": {
		"name": "The Darwins", "short": "DARWINS", "members": ["hunter", "rex", "vance", "bastion"],
		"color": [200, 40, 50],
		"entrance": {"style": "pyro", "pyro": "Red", "theme": "theme_stable_evolution",
				"poses": [["point", "strut", 1.0], ["flex", "taunt", 1.0]]},
	},
	"corporation": {
		"name": "The Board of Directors", "short": "BOARD OF DIRECTORS", "members": ["mcmann", "shay", "boulder", "inferno", "colossus"],
		"color": [240, 200, 60],
		"entrance": {"style": "boss", "pyro": "Gold", "theme": "theme_stable_corporation",
				"poses": [["strut", "point", 1.0], ["point", "flex", 1.0]]},
	},
	"nwo": {
		"name": "The Takeover", "short": "TAKEOVER", "members": ["hank", "santos", "stingray"],
		"color": [235, 235, 235],
		"entrance": {"style": "boss", "pyro": "White", "theme": "theme_stable_nwo",
				"poses": [["sign", "sign", 1.2], ["point", "point_up", 1.0]]},
	},
	"heenan_family": {
		"name": "The Family", "short": "THE FAMILY", "members": ["rex", "jacques", "flawless"],
		"color": [150, 60, 170],
		"entrance": {"style": "showman", "pyro": "Purple", "theme": "theme_stable_heenan_family",
				"poses": [["strut", "hulk", 1.0], ["taunt", "flex", 1.0]]},
	},
	"hart_foundation": {
		"name": "The Family Business", "short": "FAMILY BUSINESS", "members": ["brent", "anvil", "owen", "bulldog"],
		"color": [240, 110, 180],
		"entrance": {"style": "pyro", "pyro": "Pink", "theme": "theme_team_hart_foundation",
				"poses": [["point", "flex", 1.0], ["point_up", "taunt", 0.9]]},
	},
	"new_day": {
		"name": "Tomorrow", "short": "TOMORROW", "members": ["bigeli", "kojo", "xander"],
		"color": [70, 170, 240],
		"entrance": {"style": "showman", "pyro": "Blue", "theme": "theme_team_new_day",
				"poses": [["jig", "jig", 1.0], ["point_up", "point_up", 0.9]]},
	},
}


## The team `a` and `b` make together (a TEAMS key), or "".
static func team_of(a: String, b: String) -> String:
	for key in TEAMS:
		var members: Array = TEAMS[key]["members"]
		if a != b and members.has(a) and members.has(b):
			return key
	return ""


## Every team `id` is part of (TEAMS keys).
static func teams_with(id: String) -> Array[String]:
	var out: Array[String] = []
	for key in TEAMS:
		if (TEAMS[key]["members"] as Array).has(id):
			out.append(key)
	return out


## `id`'s partner on `team`.
static func partner_of(team: String, id: String) -> String:
	for m in TEAMS[team]["members"]:
		if m != id:
			return m
	return ""


static func info(team: String) -> Dictionary:
	return CustomNames.group(team, TEAMS.get(team, {}))


## The double-team finisher `a` and `b` get as `team` (`a` doing it), and
## whether `a` plays the "partner" part of it. "" if this pair hasn't one.
static func finisher_for(team: String, a: String, b: String) -> Array:
	var members: Array = TEAMS[team]["members"]
	if members[0] != a and members[0] != b:
		return ["", false]
	return [String(TEAMS[team]["finisher"]), members[0] != a]


## The stable `a` and `b` are both in (a STABLES key), or "".
static func stable_of(a: String, b: String) -> String:
	for key in STABLES:
		var members: Array = STABLES[key]["members"]
		if a != b and members.has(a) and members.has(b):
			return key
	return ""


## Every stable `id` is in (STABLES keys).
static func stables_with(id: String) -> Array[String]:
	var out: Array[String] = []
	for key in STABLES:
		if (STABLES[key]["members"] as Array).has(id):
			out.append(key)
	return out


## In a stable together?
static func stablemates(a: String, b: String) -> bool:
	return stable_of(a, b) != ""


## A team's or a stable's name, entrance and color, whichever `key` is
## (with your names for it: CustomNames).
static func group(key: String) -> Dictionary:
	return CustomNames.group(key, TEAMS[key] if TEAMS.has(key) else STABLES.get(key, {}))


static func group_color(key: String) -> Color:
	var c: Array = group(key).get("color", [255, 255, 255])
	return Color8(c[0], c[1], c[2])
