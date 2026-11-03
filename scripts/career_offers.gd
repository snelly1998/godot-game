class_name CareerOffers
extends RefCounted
## Career mode's weekly offers. Any week you're not in a storyline, somebody
## comes to you with one: team up, a title challenge, turn heel (or face),
## a mentor, a manager, a stable, the boss, or the other brand. Whatever you
## answer starts a storyline:
##
##  - Team up with them: your tag team story, ending in a Tag Team title
##    match at the big show. Say no and they're your rival.
##  - Number one in a belt's rankings (Career.rankings): the champion walks
##    up to you. That one comes first, whatever else could. Take the shot,
##    or say not yet and they make it personal, and it ends in a gimmick
##    match for the belt anyway.
##  - Your partner wants the Tag Team titles: go after them together, or
##    say no and your partner turns on you (The Betrayal).
##  - Turn heel (or face) and join them, or say no and they're your rival.
##  - A mentor, a manager, a stable, the boss or the other brand: their
##    storyline if you say yes, a feud with them if you say no.
##
## When the one you turn down has a storyline from their own career
## (CareerLegends), that's the rivalry you get. The offer's pitch plays as a
## scene on the career screen, then you answer it (Career.answer).
##
## The arcs here work the way CareerStory's do (see CareerStory.ARCS).

## How likely each kind of offer is, when it can come up.
const WEIGHTS := {"team": 4, "tag_gold": 3, "turn": 2, "mentor": 1, "manager": 2,
		"stable": 1, "boss": 1, "brand": 1}
const LEGEND_PICK := 0.7  ## The chance the offer comes from someone with a storyline of their own.

const ARCS := {
	"tag_team": {
		"name": "Tag Team",
		"start": {"partner": "friend"},
		"beats": [
			{"kind": "any", "match": "tag", "partner": "friend", "foes": ["villain", "goon"], "note": "Teaming with {friend}",
				"scene": [["friend", "{you}, you and me. Let's show {brand} what a real team looks like."]]},
			{"kind": "any", "match": "tag", "partner": "friend", "foes": ["villain", "goon"], "note": "{you} & {friend} vs {villain} & {goon}",
				"after_win": [["friend", "That's two. Let's keep it going."]]},
			{"kind": "any", "match": "tag", "partner": "friend", "foes": ["goon2", "goon3"], "note": "Number one contenders' match",
				"scene": [["friend", "Win this and we're next for the Tag Team titles."]]},
			{"kind": "ppv", "match": "tag", "partner": "friend", "foes": ["champ", "champ2"], "title": "chase",
				"note": "Tag Team title match: {you} & {friend} vs {champ} & {champ2}",
				"scene": [["champ", "You two think you're a team? We'll see."]],
				"after_win": [["friend", "Champions. Both of us."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"spurned": {
		"name": "You Said No",
		"start": {"rival": "rival"},
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "run_in": {"role": "rival", "side": "them"},
				"note": "{rival} is lurking",
				"scene": [["rival", "You turned me down, {you}. Now you find out what that costs."]]},
			{"kind": "any", "match": "show", "foes": ["rival"], "note": "Grudge match: {you} vs {rival}",
				"after_win": [["rival", "This isn't over."]]},
			{"kind": "tv", "ambush": true, "foes": ["rival", "goon2"], "note": "Run in on {rival}'s match",
				"scene": [["you", "{rival} came after me in my match. Tonight I go after him in his."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["rival"], "note": "{you} vs {rival}: it ends tonight",
				"after_win": [["you", "It's over, {rival}."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"title_shot": {
		"name": "Number One Contender",
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "run_in": {"role": "champ", "side": "them"},
				"note": "The {belt} champion is watching",
				"scene": [["champ", "Number one contender. Let's see what that's worth."]]},
			{"kind": "ppv", "match": "title", "foes": ["champ"], "title": "chase", "note": "{belt} title match",
				"scene": [["you", "{champ}. Tonight that belt is mine."]],
				"after_win": [["you", "New champion."]],
				"win": {"pop": 3}, "loss": {"pop": 1}},
		],
	},
	"title_chase": {
		"name": "Road to the {belt} Title",
		"beats": [
			{"kind": "any", "match": "fatal4", "foes": ["goon", "goon2", "goon3"], "note": "Four Corners: the winner is next for the {belt} title",
				"scene": [["champ", "You want my {belt} title, {you}? Beat the other three first."]]},
			{"kind": "any", "match": "standard", "foes": ["goon2"], "run_in": {"role": "champ", "side": "them"},
				"note": "The {belt} champion is watching"},
			{"kind": "any", "match": "triple", "foes": ["champ", "goon"], "note": "Triple Threat, not for the title: {you} vs {champ} vs {goon}",
				"scene": [["you", "{champ}, I've beaten everyone you've put in front of me."],
						["you", "{next}. You and me, for the {belt} title."]]},
			{"kind": "ppv", "match": "title", "foes": ["champ"], "title": "chase", "note": "{belt} title match",
				"scene": [["champ", "Take a good look at it, {you}. It's as close as you'll get."]],
				"win": {"pop": 3}, "loss": {"pop": 1}},
		],
	},
	"title_spurned": {
		"name": "The {belt} Champion",
		"start": {"rival": "champ"},
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "run_in": {"role": "champ", "side": "them"},
				"scene": [["champ", "Too scared to face me, {you}? Then I'll come to you."]]},
			{"kind": "any", "match": "triple", "foes": ["goon2", "goon3"], "run_in": {"role": "champ", "side": "them"},
				"note": "Triple Threat, and {champ} is lurking"},
			{"kind": "tv", "ambush": true, "foes": ["champ", "goon"], "note": "Run in on {champ}'s match",
				"scene": [["you", "You want a fight, {champ}? You've got one. And I'm taking that belt."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["champ"], "title": "chase", "note": "{belt} title on the line: {you} vs {champ}",
				"after_win": [["you", "Who's scared now?"]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"heel_turn": {
		"name": "The Turn",
		"beats": [
			{"kind": "any", "match": "tag", "partner": "ally", "foes": ["hero", "hero2"], "note": "Teaming with {ally}",
				"scene": [["ally", "Forget the crowd, {you}. They never did anything for you."]]},
			{"kind": "any", "match": "standard", "foes": ["hero"], "run_in": {"role": "ally", "side": "you"},
				"scene": [["hero", "They used to cheer for you, {you}. How could you?"]]},
			{"kind": "any", "match": "triple", "foes": ["hero", "hero2"], "run_in": {"role": "ally", "side": "you"},
				"note": "Triple Threat: {you} vs {hero} vs {hero2}",
				"scene": [["hero", "{next}. I'm going to remind you who you used to be."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["hero"], "note": "{you} vs {hero}",
				"after_win": [["ally", "Nobody's cheering now."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"face_turn": {
		"name": "Redemption",
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["villain"], "note": "{ally} is in your corner",
				"scene": [["ally", "Show them who you really are, {you}."]]},
			{"kind": "any", "match": "tag", "partner": "ally", "foes": ["villain", "goon"], "note": "Teaming with {ally}"},
			{"kind": "any", "match": "triple", "foes": ["villain", "goon"], "note": "Triple Threat: {you} vs {villain} vs {goon}",
				"scene": [["villain", "You were one of us, {you}. Nobody walks away from that."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["villain"], "note": "{you} vs {villain}",
				"after_win": [["ally", "Welcome back."]],
				"win": {"pop": 4, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"managed": {
		"name": "In Your Corner",
		"start": {"manager": "mgr"},
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "manager": {"role": "mgr", "side": "you"},
				"note": "{mgr} is in your corner",
				"scene": [["mgr", "From now on, {you}, I do the talking. You do the winning."]]},
			{"kind": "any", "match": "show", "foes": ["villain"], "manager": {"role": "mgr", "side": "you"}},
			{"kind": "any", "match": "standard", "foes": ["goon2"], "manager": {"role": "mgr", "side": "you"},
				"scene": [["villain", "Without {mgr} you're nothing, {you}."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["villain"], "manager": {"role": "mgr", "side": "you"},
				"note": "{you} vs {villain}",
				"after_win": [["mgr", "What did I tell you?"]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"client_feud": {
		"name": "You Turned Down {mgr}",
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["goon"], "run_in": {"role": "client", "side": "them"},
				"scene": [["mgr", "You said no to me, {you}. My client {client} is going to make you sorry."]]},
			{"kind": "any", "match": "show", "foes": ["client"], "manager": {"role": "mgr", "side": "them"},
				"note": "{you} vs {client}, with {mgr} at ringside"},
			{"kind": "any", "match": "triple", "foes": ["goon2", "client"], "manager": {"role": "mgr", "side": "them"},
				"note": "Triple Threat: {you} vs {client} vs {goon2}",
				"scene": [["you", "{mgr}, keep sending them. I'll keep beating them."]]},
			{"kind": "ppv", "match": "gimmick", "foes": ["client"], "manager": {"role": "mgr", "side": "them"},
				"note": "{you} vs {client}: the last one",
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
	"stable_feud": {
		"name": "You Said No to {group}",
		"beats": [
			{"kind": "any", "match": "standard", "foes": ["villain"], "run_in": {"role": "goon", "side": "them"},
				"scene": [["villain", "Nobody turns down {group}, {you}."]]},
			{"kind": "any", "match": "fatal4", "foes": ["villain", "goon", "goon2"], "note": "Four Corners: {group} is coming for you"},
			{"kind": "any", "match": "tag", "partner": "ally", "foes": ["villain", "goon"], "note": "Teaming with {ally}",
				"scene": [["ally", "You can't fight all of them on your own. I've got your back."]]},
			{"kind": "ppv", "match": "tag", "partner": "ally", "foes": ["villain", "goon"], "note": "{you} & {ally} vs {group}",
				"after_win": [["ally", "That's the end of {group}."]],
				"win": {"pop": 3, "points": 2}, "loss": {"pop": 1}},
		],
	},
}


## Make this week's offer (sets Career.event, and the pitch as a scene).
static func offer(c: Career) -> void:
	var options := []
	var contender := _contender(c)
	if not contender.is_empty():
		_put(c, contender)  # Number one: the champion comes to you.
		return
	var weights := []
	for kind in WEIGHTS:
		var e := _make(c, kind)
		if not e.is_empty():
			options.append(e)
			weights.append(float(WEIGHTS[kind]))
	if options.is_empty():
		var id := CareerStory.random_arc(c)
		if id != "":
			CareerStory.start(c, id)
		return
	var total := 0.0
	for w in weights:
		total += w
	var roll := randf() * total
	var e: Dictionary = options[-1]
	for i in options.size():
		roll -= weights[i]
		if roll <= 0.0:
			e = options[i]
			break
	_put(c, e)


static func _put(c: Career, e: Dictionary) -> void:
	c.event = e
	var pitch: Array = e.get("pitch", [])
	if not pitch.is_empty():
		c.scene.append([e["who"], CareerStory.fill(c, pitch[0])])


## You're number one for a belt (the World title first): its champion comes
## to see you.
static func _contender(c: Career) -> Dictionary:
	for belt in ["world", "hardcore", "tv", "house"]:
		var champs := c.champion_of(belt)
		if c.rank_of(belt) != 1 or c.holds(belt) or champs.is_empty() or champs.has(c.partner):
			continue
		var champ: String = champs[0]
		var short: String = Career.BELT_SHORT[belt]
		var e := _event("title", champ, "You're the number one contender. %s, the %s champion, has come to see you." % [Career.name_of(champ), short],
				["Take the shot", "Not yet"], "So you're number one now, {you}. You want the %s title? Come and take it." % short)
		e["belt"] = belt
		return e
	return {}


## Someone free, of `align` ("" for any), on your brand if possible. With
## `legends`, most of the time someone with a storyline of their own.
static func _someone(c: Career, align: String, legends := true) -> String:
	var pool: Array = c._free([]).filter(func(id): return align == "" or Roster.alignment(id) == align)
	if pool.is_empty():
		return ""
	if legends and randf() < LEGEND_PICK:
		var with_story: Array = pool.filter(func(id): return legend_arc(c, id) != "")
		if not with_story.is_empty():
			pool = with_story
	var mine: Array = pool.filter(func(id): return c.brand_of(id) == c.brand)
	return (mine if not mine.is_empty() else pool).pick_random()


## Their own storyline as your rival ("" if they haven't got one, or you've had it).
static func legend_arc(c: Career, id: String) -> String:
	var arc := "legend_" + id
	return arc if CareerLegends.ARCS.has(arc) and not arc in c.arcs_done and id != c.wrestler else ""


## The offer of `kind` for now (empty if it can't come up).
static func _make(c: Career, kind: String) -> Dictionary:
	var other: String = Career.BRANDS[1 - Career.BRANDS.find(c.brand)]
	var opposite := "heel" if c.alignment == "face" else "face"
	match kind:
		"team":
			if c.partner != "":
				return {}
			var x := _someone(c, c.alignment)
			for i in 6:
				if x == "" or not c._holds_any(x):
					break
				x = _someone(c, c.alignment)  # (Not a champion: they've got their own partner.)
			if x == "" or c._holds_any(x):
				return {}
			return _event(kind, x, "%s wants to team up with you." % Career.name_of(x), ["Team up", "No thanks"],
					"{you}, you and me would make one hell of a team. What do you say?")
		"tag_gold":
			if c.partner == "" or c.holds("tag") or c.champion_of("tag").has(c.partner):
				return {}
			return _event(kind, c.partner, "%s wants the two of you to go after the Tag Team titles." % Career.name_of(c.partner),
					["Let's do it", "Not yet"], "We've been teaming long enough, {you}. Let's go and get the gold.")
		"turn":
			if CareerStory.held_belt(c) != "":
				return {}  # (A champion gets the boss's offer instead.)
			var x := _someone(c, opposite)
			if x == "":
				return {}
			if c.alignment == "face":
				return _event(kind, x, "%s wants you to turn heel and join forces." % Career.name_of(x), ["Turn heel", "No"],
						"They'll never love you the way you deserve, {you}. Join me.")
			return _event(kind, x, "%s thinks there's still some good in you." % Career.name_of(x), ["Turn face", "No"],
					"This isn't who you are, {you}. Come back to the right side.")
		"mentor":
			if c.popularity >= 45:
				return {}
			var x := _someone(c, c.alignment)
			if x == "":
				return {}
			return _event(kind, x, "%s offers to show you how this business works." % Career.name_of(x), ["Accept", "No thanks"],
					"Kid, you've got something. Let me show you the ropes.")
		"manager":
			if c.manager != "" or c.popularity < 15:
				return {}
			var mgrs: Array = Managers.ids()
			if mgrs.is_empty():
				return {}
			var m: String = mgrs.pick_random()
			var turns := Managers.alignment(m) != c.alignment
			var e := _event(kind, m, "%s wants to manage you%s." % [Managers.name_of(m), " (you'd turn %s)" % Managers.alignment(m) if turns else ""],
					["Turn %s and sign" % Managers.alignment(m) if turns else "Sign", "No thanks"],
					"{you}, with me in your corner, there's no stopping you.")
			e["turns"] = turns
			return e
		"stable":
			if not c.stable.is_empty() or c.popularity < 25:
				return {}
			var picks := []
			for key in TagTeams.STABLES:
				var members := _stable_members(c, key)
				if members.size() >= 2 and members.all(func(id): return Roster.alignment(id) == c.alignment):
					picks.append(key)
			if picks.is_empty():
				return {}
			var key: String = picks.pick_random()
			var members := _stable_members(c, key)
			var group: String = TagTeams.group(key)["name"]
			var e := _event(kind, members[0], "%s want you in %s." % [Career.name_of(members[0]), group], ["Join", "No thanks"],
					"%s is looking for one more, {you}. We want you." % group)
			e["members"] = members
			e["name"] = group
			return e
		"boss":
			if CareerStory.held_belt(c) != "" or (c.alignment == "face" and c.popularity < 35):
				return {}
			var e := _event(kind, Career.BOSS, "%s wants you to be his guy%s." % [Career.name_of(Career.BOSS), " (you'd turn heel)" if c.alignment == "face" else ""],
					["Turn heel" if c.alignment == "face" else "Shake his hand", "Refuse"],
					"{you}. Work for me, and I'll make you the biggest star in this company.")
			return e
		"brand":
			if c.popularity < 40 or c.contract <= 2:
				return {}
			var pool: Array = c._free([]).filter(func(id): return c.brand_of(id) == other)
			if pool.is_empty():
				return {}
			var x: String = pool.pick_random()
			return _event(kind, x, "%s wants you to jump to %s." % [Career.name_of(x), other], ["Jump ship", "Stay put"],
					"%s is where the real action is, {you}. Come over." % other)
	return {}


static func _stable_members(c: Career, key: String) -> Array:
	return (TagTeams.STABLES[key]["members"] as Array).filter(func(id): return Roster.has(id) and id != Career.BOSS and id != c.wrestler and id != "shay")


static func _event(kind: String, who: String, text: String, choices: Array, pitch: String) -> Dictionary:
	return {"id": "offer", "kind": kind, "who": who, "text": text, "choices": choices, "pitch": [pitch]}


## You answered the offer (`yes`: the first button).
static func answer(c: Career, e: Dictionary, yes: bool) -> void:
	var x: String = e.get("who", "")
	match String(e.get("kind", "")):
		"team":
			if yes:
				CareerStory.start(c, "tag_team", {"friend": x}, {"belt": "tag"})
			else:
				_rival(c, x)
		"tag_gold":
			if yes:
				CareerStory.start(c, "tag_team", {"friend": x}, {"belt": "tag"})
			else:
				c.news.append("%s didn't take that well." % Career.name_of(x))
				CareerStory.start(c, "betrayal", {"friend": x})
		"title":
			var belt: String = e.get("belt", "world")
			c.shots.erase(belt)  # (The storyline books it.)
			if yes:
				CareerStory.start(c, "title_shot", {}, {"belt": belt})
			else:
				CareerStory.start(c, "title_spurned", {}, {"belt": belt})
		"turn":
			if yes:
				_turn(c)
				CareerStory.start(c, "heel_turn" if c.alignment == "heel" else "face_turn", {"ally": x})
			else:
				_rival(c, x)
		"mentor":
			if yes:
				CareerStory.start(c, "mentor", {"mentor": x})
			else:
				_rival(c, x)
		"manager":
			if yes and e.get("turns", false):
				_turn(c)
			var own := _manager_arc(x, yes)
			if yes:
				if own != "":
					CareerStory.start(c, own)
				else:
					CareerStory.start(c, "managed", {"mgr": x})
			elif own != "":
				CareerStory.start(c, own)
			else:
				var clients: Array = Managers.clients(x).filter(func(id): return id != c.wrestler)
				CareerStory.start(c, "client_feud", {"mgr": x, "client": clients[0]} if not clients.is_empty() else {"mgr": x})
		"stable":
			var members: Array = e.get("members", [])
			if yes:
				c.stable = {"name": e.get("name", Career.STABLE_NAMES[0]), "members": members}
				if c.rival in members:
					c.rival = ""
					c.heat = 0
				c.news.append("You're in %s now." % c.stable["name"])
				CareerStory.start(c, "stable_war")
			else:
				CareerStory.start(c, "stable_feud", {"villain": members[0], "goon": members[1]}, {"group": e.get("name", "them")})
		"boss":
			if yes:
				if c.alignment == "face":
					_turn(c)
				c.boss_favor = clampi(c.boss_favor + 30, -100, 100)
				CareerStory.start(c, "boss_man")
			else:
				c.boss_favor = clampi(c.boss_favor - 30, -100, 100)
				CareerStory.start(c, "boss")
		"brand":
			if yes:
				c._switch_brand()
				CareerStory.start(c, "invasion")
			else:
				CareerStory.start(c, "invasion", {"invader": x})


## Turned down by you: their own storyline if they have one, or the usual.
static func _rival(c: Career, x: String) -> void:
	var own := legend_arc(c, x)
	if own != "":
		CareerStory.start(c, own)
	else:
		CareerStory.start(c, "spurned", {"rival": x})


## A real manager's own storyline: the one where they manage you (`with`),
## or the one where they're against you.
static func _manager_arc(m: String, with: bool) -> String:
	for id in CareerStory.ARCS:
		var arc: Dictionary = CareerStory.ARCS[id]
		if arc.get("manager", "") == m and arc.has("start") == with:
			return id
	return ""


## Career.turn() without its booking and saving (the answer does those).
static func _turn(c: Career) -> void:
	var keep := c.news.duplicate()
	c.turn()
	keep.append_array(c.news)
	c.news = keep
