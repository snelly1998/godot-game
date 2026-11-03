class_name CareerShow
extends RefCounted
## Career mode: the rest of the show. Every show has other matches on the
## card besides yours (Career.undercard): a couple on the weekly show, more
## at the big show, where the champions defend against their number one
## contenders. You can watch any of them (a CPU match: its result counts);
## the rest are decided when your match is over, and a challenger who wins
## is the new champion. The last show's results stay up (Career.last_show).
##
## Each match: {a, b (Roster ids: one, or two for the Tag Team titles),
## match, title (a belt, or ""), winner ("a", "b", or "" until it's
## decided), stars, watched}.

const SIZE := [2, 4]      ## Other matches on the weekly show, and on the big show.
## Match types for the matches that aren't for a title (mostly standard).
const TYPES := ["standard", "standard", "standard", "standard", "tapout", "tencount", "nhb", "cage", "backstage"]
const UPSET := 0.1        ## The chance a challenger takes the champion's belt (the old odds of a title change)...
const HARDCORE_UPSET := 0.25  ## ...the Hardcore title changes hands more.


static func bout(a: Array, b: Array, type: String, title: String) -> Dictionary:
	return {"a": a, "b": b, "match": type, "title": title, "winner": "", "stars": 0.0, "watched": false}


## Book (or top up) this show's other matches around your match. Matches
## already on it stay, unless someone in them is in your match now.
static func book(c: Career) -> void:
	var key := "%d-%d-%d" % [c.year, c.month, c.week]
	var taken: Array = _yours(c)
	var kept: Array = []
	if c.undercard_show == key:
		for m in c.undercard:
			if not (m["a"] + m["b"]).any(func(id): return id in taken):
				kept.append(m)
				taken.append_array(m["a"] + m["b"])
	c.undercard = kept
	c.undercard_show = key
	var ppv := c.is_ppv()
	var size: int = SIZE[int(ppv)]
	if ppv:
		for belt in Career.BELTS:
			if c.undercard.size() >= size:
				break
			if c.holds(belt) or c.card.get("title", "") == belt or c.undercard.any(func(m): return m["title"] == belt):
				continue
			var champs := c.champion_of(belt)
			if champs.is_empty() or champs.any(func(id): return id in taken or not Roster.has(id)):
				continue
			var n := 2 if belt == "tag" else 1
			var them: Array = []
			for id in c.rankings.get(belt, []):
				if id != c.wrestler and not id in taken and not id in champs and Roster.has(id):
					them = [id]
					break
			if them.size() < n:
				them = _two_free(c, n, taken + champs, "")
			if them.size() < n:
				continue
			var type: String = {"tag": "tag", "hardcore": Career.HARDCORE_MATCH}.get(belt, "standard")
			c.undercard.append(bout(champs.duplicate(), them, type, belt))
			taken.append_array(champs + them)
	while c.undercard.size() < size:
		var pair := _two_free(c, 2, taken, "" if ppv else c.brand)
		if pair.size() < 2:
			break
		c.undercard.append(bout([pair[0]], [pair[1]], TYPES.pick_random(), ""))
		taken.append_array(pair)


## Everyone in your match (and you).
static func _yours(c: Career) -> Array:
	var out: Array = [c.wrestler, Career.BOSS] + c.foes()
	if c.card.get("partner", "") != "":
		out.append(c.card["partner"])
	if not c.card.get("run_in", {}).is_empty():
		out.append(c.card["run_in"]["id"])
	return out


## `n` different free wrestlers (on `brand` if there are enough), or fewer.
static func _two_free(c: Career, n: int, taken: Array, brand: String) -> Array:
	var pool: Array = Roster.ids().filter(func(id): return not id in taken and id != c.wrestler and id != Career.BOSS)
	pool.shuffle()
	if brand != "":
		var mine: Array = pool.filter(func(id): return c.brand_of(id) == brand)
		if mine.size() >= n:
			pool = mine
	return pool.slice(0, n)


## "HANK vs DUKE  ·  Steel Cage  ·  for the TV title".
static func line(m: Dictionary) -> String:
	var bits: Array[String] = ["%s vs %s" % [_side(m["a"]), _side(m["b"])]]
	if m["match"] != "standard" and m["match"] != "tag":
		bits.append(GameSettings.MATCH_NAMES.get(m["match"], m["match"]))
	if m["title"] != "":
		bits.append("for the %s title" % Career.BELT_SHORT.get(m["title"], m["title"]))
	return "  ·  ".join(bits)


## "DUKE won (3 1/2)", or "" if it hasn't happened yet.
static func result(m: Dictionary) -> String:
	if m["winner"] == "":
		return ""
	if m.get("how", "") == "AMBUSH":
		return "You laid out %s" % _side(m["b"].slice(0, 1))
	if m.get("how", "") == "FOUGHT OFF":
		return "%s fought you off" % _side(m["b"].slice(0, 1))
	var who := _side(m[m["winner"]])
	var how := "won"
	if m["title"] != "":
		how = "kept the title" if m["winner"] == "a" else "won the title"
	return "%s %s  (%s)" % [who, how, MatchRating.stars_text(float(m["stars"]))]


static func _side(ids: Array) -> String:
	var names: Array[String] = []
	for id in ids:
		names.append(Career.tag_of(id))
	return " & ".join(names)


## Your match's over: decide the rest of the card, crown any new
## champions, and keep it all as the last show's results. Returns the belts
## that were on the line (Career._other_title_changes leaves those alone).
static func finish(c: Career, show_name: String, ppv: bool, you: Dictionary) -> Array:
	var defended := []
	var yours := _yours(c)
	c.undercard = c.undercard.filter(func(m): return not (m["a"] + m["b"]).any(func(id): return id in yours))  # (Can't be in two.)
	for m in c.undercard:
		if m["winner"] == "":
			var upset: float = 0.5
			if m["title"] != "":
				upset = HARDCORE_UPSET if m["title"] == "hardcore" else UPSET
			m["winner"] = "b" if randf() < upset else "a"
			m["stars"] = clampf(snappedf(randf_range(1.25, 3.5) + (0.5 if ppv else 0.0), 0.25), 0.0, MatchRating.MAX_STARS)
		if m["title"] != "":
			defended.append(m["title"])
			if m["winner"] == "b" and c.champion_of(m["title"]) == m["a"]:
				c.title_change(m["title"], m["b"])
	c.last_show = {"show": show_name, "when": c.when(), "matches": [you] + c.undercard}
	c.undercard = []
	c.undercard_show = ""
	return defended


## Watch match `i`: its card stands in for yours until it's over (not
## saved: back on the career screen, yours is next again).
static func watch(c: Career, i: int) -> void:
	var m: Dictionary = c.undercard[i]
	c.your_card = c.card
	c.card = {"kind": c.card.get("kind", "tv"), "match": m["match"], "foes": m["b"], "partner": "",
			"title": m["title"], "run_in": {}, "note": line(m), "watch": i}


## The match you watched is over: `a_won`, and how good it was.
static func watched(c: Career, a_won: bool, stars: float) -> void:
	var i := int(c.card.get("watch", -1))
	c.card = c.your_card
	c.your_card = {}
	if i < 0 or i >= c.undercard.size():
		return
	var m: Dictionary = c.undercard[i]
	m["winner"] = "a" if a_won else "b"
	m["stars"] = stars
	m["watched"] = true
	c.save()


## The match you're watching, the way main.gd's _lineup() wants it: side a
## is team 0 (Player 1's spot), all computer-controlled.
static func lineup(c: Career) -> Array[Dictionary]:
	var m: Dictionary = c.undercard[int(c.card["watch"])]
	var level := "normal" if c.level == "easy" else c.level
	var list: Array[Dictionary] = []
	var a: Array = m["a"]
	var b: Array = m["b"]
	list.append({"slot": 0, "level": level, "character": a[0], "team": 0, "manager": Managers.AUTO})
	list.append({"slot": 1, "level": level, "character": b[0], "team": 1, "manager": Managers.AUTO})
	if a.size() > 1 and b.size() > 1:
		list.append({"slot": 2, "level": level, "character": a[1], "team": 0})
		list.append({"slot": 3, "level": level, "character": b[1], "team": 1})
	return list


## "HANK vs DUKE" for the broadcast.
static func matchup(c: Career) -> String:
	var m: Dictionary = c.undercard[int(c.card["watch"])]
	var a: Array[String] = []
	var b: Array[String] = []
	for id in m["a"]:
		a.append(Career.name_of(id))
	for id in m["b"]:
		b.append(Career.name_of(id))
	return "%s vs %s" % [" & ".join(a), " & ".join(b)]
