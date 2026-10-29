extends SceneTree
## Writes every Career storyline as a readable script (Markdown): who says
## what, before and after each match, and what each match is.
##   godot --headless -s tools/dump_storylines.gd -- OUT.md

const KINDS := {"tv": "Weekly TV", "ppv": "Big show", "any": "Next match"}

## What each offer leads to (CareerOffers.answer), for the opening section.
const OFFERS := [
	["team", "Someone on your side", "Team up", "@tag_team", "No thanks", "Their own storyline if they have one, otherwise @spurned"],
	["tag_gold", "Your tag partner", "Let's do it", "@tag_team", "Not yet", "@betrayal"],
	["turn", "Someone on the other side", "Turn", "@heel_turn / @face_turn", "No", "Their own storyline if they have one, otherwise @spurned"],
	["mentor", "A veteran on your side (popularity under 45)", "Accept", "@mentor", "No thanks", "Their own storyline if they have one, otherwise @spurned"],
	["manager", "A manager", "Sign", "That manager's own storyline, otherwise @managed", "No thanks", "That manager's feud storyline, otherwise @client_feud"],
	["stable", "A real stable (popularity 25+)", "Join", "@stable_war", "No thanks", "@stable_feud"],
	["boss", "Mr. McMann (popularity 35+ for faces)", "Shake his hand / Turn heel", "@boss_man", "Refuse", "@boss"],
	["brand", "Someone on the other brand (popularity 40+)", "Jump ship", "@invasion, on the other brand", "Stay put", "@invasion, they invade"],
	["title", "The champion, when you're #1 in the rankings", "Take the shot", "@title_shot", "Not yet", "@title_spurned"],
]

var out := PackedStringArray()


func _init() -> void:
	var path := "user://storylines.md"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		path = args[0]
	_w("# Career storylines: the script")
	_w("")
	_w("Every Career storyline in the game, line by line. Generated from `scripts/career_story.gd`, `scripts/career_offers.gd` and `scripts/career_legends.gd` by `tools/dump_storylines.gd`.")
	_w("")
	_w("How to read it: names in [brackets] are cast when the storyline starts (someone who fits your alignment and brand), and real names are always that wrestler. [You] is your wrestler. Each match is one week's match. \"Weekly TV\" waits for a TV week, \"Big show\" waits for the monthly big show, and \"Next match\" is whichever comes first. The last match of every storyline is always at the big show. You're only ever in one storyline at a time.")
	_w("")
	_offers()
	_section("Storylines from the offers", CareerOffers.ARCS, func(id): return true)
	_section("Main storylines", CareerStory.ARCS, func(id): return not CareerStory.ARCS[id].has("manager"))
	_section("Managers' storylines", CareerStory.ARCS, func(id): return CareerStory.ARCS[id].has("manager"))
	_section("Wrestlers' own storylines", CareerLegends.ARCS, func(id): return true)
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(out) + "\n")
	f.close()
	print("wrote ", ProjectSettings.globalize_path(path), " (", out.size(), " lines)")
	quit()


func _w(s: String) -> void:
	out.append(s)


func _offers() -> void:
	_w("## How a storyline starts")
	_w("")
	_w(_ids("Any week you're not in a storyline, somebody walks up to you backstage with an offer, and both answers start one. At #1 in a title's rankings, the champion comes to you first. When you're a champion, Mr. McMann may come with his own offer (@boss_offer / @boss_corner)."))
	_w("")
	_w("| Offer | Who comes | Yes | Then | No | Then |")
	_w("|---|---|---|---|---|---|")
	for o in OFFERS:
		_w(_ids("| %s | %s | %s | %s | %s | %s |" % o))
	_w("")
	_w("What they say when they walk up:")
	_w("")
	_w("- Team up: \"[You], you and me would make one hell of a team. What do you say?\"")
	_w("- Tag gold: \"We've been teaming long enough, [You]. Let's go and get the gold.\"")
	_w("- Turn heel: \"They'll never love you the way you deserve, [You]. Join me.\"")
	_w("- Turn face: \"This isn't who you are, [You]. Come back to the right side.\"")
	_w("- Mentor: \"Kid, you've got something. Let me show you the ropes.\"")
	_w("- Manager: \"[You], with me in your corner, there's no stopping you.\"")
	_w("- Stable: \"[Stable] is looking for one more, [You]. We want you.\"")
	_w("- The boss: \"[You]. Work for me, and I'll make you the biggest star in this company.\"")
	_w("- Other brand: \"[Other brand] is where the real action is, [You]. Come over.\"")
	_w("- Title (you're #1): \"So you're number one now, [You]. You want the [Belt] title? Come and take it.\"")
	_w("")


func _section(title: String, arcs: Dictionary, keep: Callable) -> void:
	_w("## " + title)
	_w("")
	for id in arcs:
		if keep.call(id):
			_arc(id, arcs[id])


func _arc(id: String, arc: Dictionary) -> void:
	_w("### %s" % _fill(arc.get("name", id)))
	_w("")
	var meta := ["`%s`" % id]
	if arc.has("manager"):
		meta.append("manager: %s" % _name(arc["manager"]))
	var start: Dictionary = arc.get("start", {})
	for key in start:
		var v = start[key]
		match key:
			"rival": meta.append("%s becomes your rival" % _name(v))
			"partner": meta.append("%s becomes your tag partner" % _name(v))
			"manager": meta.append("%s becomes your manager" % _name(v))
			"crown": meta.append("%s is made World champion" % _name(v))
			"favor": meta.append("the boss's favor %+d" % int(v))
	_w("_%s_" % ", ".join(meta))
	_w("")
	var list: Array = arc["beats"]
	for i in list.size():
		var beat: Dictionary = list[i]
		var kind: String = beat.get("kind", "any")
		if i == list.size() - 1 and not beat.has("choice"):
			kind = "ppv"
		_w("**Match %d of %d (%s): %s**" % [i + 1, list.size(), KINDS.get(kind, kind), _match(beat)])
		_w("")
		_lines(beat.get("scene", []), "")
		_lines(beat.get("after_win", []), "If you win: ")
		_lines(beat.get("after_loss", []), "If you lose: ")
		var fx := _effects(beat.get("win", {}), "win") + _effects(beat.get("loss", {}), "loss")
		if beat.get("end_on_loss", false):
			fx.append("a loss ends the storyline")
		if not fx.is_empty():
			_w("_%s._" % _cap("; ".join(fx)))
			_w("")
	_w("")


func _lines(raw: Array, prefix: String) -> void:
	if raw.is_empty():
		return
	for line in raw:
		_w("- %s**%s:** %s" % [prefix, _name(line[0]), _fill(line[1])])
	_w("")


func _match(beat: Dictionary) -> String:
	var type: String = beat.get("match", "standard")
	var kind := ""
	match type:
		"show": kind = "the big show's match (one on one)"
		"gimmick": kind = "a gimmick match (cage, ladder, Hell in a Cell...)"
		"title": kind = "the title match"
		_: kind = GameSettings.MATCH_NAMES.get(type, type)
	var parts := [kind]
	var foes: Array = beat.get("foes", [])
	if not foes.is_empty():
		var names := []
		for f in foes:
			names.append(_name(f))
		var with := ""
		if beat.has("partner"):
			with = " & " + _name(beat["partner"])
		parts.append("[You]%s vs %s" % [with, " & ".join(names)])
	if beat.has("title"):
		var t: String = beat["title"]
		match t:
			"held": parts.append("defending your belt")
			"chase": parts.append("for the storyline's belt")
			"world_story": parts.append("for the World title")
			_: parts.append("for the %s title" % Career.BELT_SHORT.get(t, t))
	if beat.has("run_in"):
		var r: Dictionary = beat["run_in"]
		parts.append("%s runs in %s" % [_name(r["role"]), "to help you" if r.get("side", "") == "you" else "to attack you"])
	if beat.has("manager"):
		var m: Dictionary = beat["manager"]
		parts.append("%s at ringside in %s corner" % [_name(m["role"]), "your" if m.get("side", "") == "you" else "their"])
	if beat.get("crowd", "") == "chairs":
		parts.append("if you win, the crowd throws chairs into the ring")
	if beat.get("screwjob", false):
		parts.append("the boss calls for the bell as soon as you get him in a hold")
	if beat.has("note"):
		parts.append("card says \"%s\"" % _fill(beat["note"]))
	return ", ".join(parts)


func _effects(fx: Dictionary, when: String) -> Array:
	var out_fx := []
	for key in fx:
		var v = fx[key]
		match key:
			"betray": out_fx.append("on a %s, %s turns on you" % [when, _name(v)])
			"drop_manager": out_fx.append("on a %s, your manager leaves you" % when)
			"leave": out_fx.append("on a %s, %s leaves for the other brand" % [when, _name(v)])
	return out_fx


func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


func _name(role: String) -> String:
	if role == "you":
		return "[You]"
	if role == "boss":
		return Career.name_of(Career.BOSS)
	if Managers.has(role) or Roster.has(role):
		return Career.name_of(role)
	var label := {"friend": "Partner", "champ": "Champion", "champ2": "Champion's partner", "mgr": "Manager",
			"goon": "Goon", "goon2": "Goon 2", "villain": "Rival", "mate": "Stablemate"}
	return "[%s]" % label.get(role, role.capitalize())


func _fill(text: String) -> String:
	var subs := {"{you}": "[You]", "{brand}": "[Your brand]", "{other}": "[Other brand]", "{stable}": "[Your stable]",
			"{next}": "[Next big show]", "{belt}": "[Belt]", "{group}": "[Stable]", "{shed}": GameSettings.MATCH_NAMES["shed"]}
	for k in subs:
		text = text.replace(k, subs[k])
	var re := RegEx.new()
	re.compile("\\{(\\w+)\\}")
	for m in re.search_all(text):
		text = text.replace(m.get_string(), _name(m.get_string(1)))
	return text


## "@tag_team" -> the arc's name.
func _ids(text: String) -> String:
	var re := RegEx.new()
	re.compile("@(\\w+)")
	for m in re.search_all(text):
		text = text.replace(m.get_string(), "\"%s\"" % _fill(CareerStory.info(m.get_string(1)).get("name", m.get_string(1))))
	return text
