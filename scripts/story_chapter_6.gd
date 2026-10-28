class_name StoryChapter6
extends StoryBout
## Chapter 6, "The Big Turn": McMann books Cole in a tag match against two
## of the Wrecking Crew, with no partner. The Colossus walks out and offers
## to team with him. When Cole goes for the winning pin, the Colossus breaks
## it up and turns on him; the Crew roll out, and it's Cole vs. the Colossus.

var colossus: Wrestler
var tank: Wrestler
var razor: Wrestler
var turned: bool = false


func cast_list() -> Array[Dictionary]:
	return [{"id": "colossus", "character": "colossus", "team": 0, "level": "normal"},
			{"id": "tank", "sheet": "res://art/thug_tank.png", "tag": "TANK", "team": 1, "level": "easy", "scale": 1.08},
			{"id": "razor", "sheet": "res://art/thug_razor.png", "tag": "RAZOR", "team": 1, "level": "easy"}]


func match_type() -> String:
	return "tag"


func setup(main: Node) -> void:
	super(main)
	colossus = cast["colossus"]
	tank = cast["tank"]
	razor = cast["razor"]
	falls_to_win = 1
	falls_to_lose = 1


func controls_hint(p1_keys: String) -> String:
	if turned:
		return p1_keys + "     He turned on you. Pin the Colossus or make him tap."
	return p1_keys + "     Tag team: tag your partner at your corner (grab). Pin one of the Crew to win."


func _fight_music() -> String:
	return "theme_colossus" if turned else "theme_boulder"


func _intro() -> void:
	_bench(colossus)
	_unbench(hero, Vector2(460, 20), 1)
	_unbench(tank, Vector2(800, -30), -1)
	_unbench(razor, Vector2(880, 60), -1)
	_shot(_mat(640, 20) + Vector3(0, 1.0, 0), 5.6, {"cut": true, "side": 0.3, "tilt": 0.2})
	await _title_card("CHAPTER 6", "THE BIG TURN")
	await _fade_to(0.0, 0.6)
	await _say("ANNOUNCER", "Cole Carter versus the Wrecking Crew, in a TAG match... and Carter doesn't have a partner!")
	await _say("TANK", "Remember us, pretty boy?")
	_hide_box()
	_music("theme_colossus")
	var big := _roster_puppet("colossus", _stage(), -1)
	_stage_shot(Vector3(-1.0, 1.4, 0), 4.5)
	await _walk_puppet(big, _floor_at(1080, 160), 1.6)
	_pop()
	big.pose("point")
	await _say("COLOSSUS", "Carter! I got your back tonight, champ.")
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.2, {"side": -0.4})
	await _say("COLE", "...Alright, big man. Let's go.")
	_hide_box()
	big.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("THE BIG TURN", "Tag your partner at your corner. Pin one of the Crew.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1], "colossus": [Vector2(300, -260), 1],
			"tank": [Vector2(820, 0), -1], "razor": [Vector2(980, -260), -1]}


func _fight_started() -> void:
	colossus.pins_allowed = false  # The win has to be Cole's.
	_twist(_going_for_the_win, _the_turn, true)


## The Colossus as Cole's partner: he never pins (that's Cole's), and he
## tags Cole back in a few seconds after he's tagged in.
func _brain_for(id: String, w: Wrestler) -> CpuBrain:
	if id == "colossus":
		return _pace(PartnerBrain.new(_level("normal")))
	return super(id, w)


## Cole's got one of them beat: a pin at two, or a hold nearly done. (Only
## while Cole's the one in there: the Colossus beating on them doesn't count.)
func _going_for_the_win() -> bool:
	if hero.state == Wrestler.State.APRON or not hero.is_in_play():
		return false
	if hero.state == Wrestler.State.PINNING and hero._hold_count >= 2:
		return true
	if hero.state == Wrestler.State.SUBMITTING and hero.hold_progress() > 0.6:
		return true
	return tank.percent >= 140.0 or razor.percent >= 140.0


func _the_turn() -> void:
	var victim := tank if _dist(hero, tank) < _dist(hero, razor) else razor
	for w in [hero, colossus, tank, razor]:
		_stand(w)
	_place(victim, Vector2(700, 20), -1)
	victim.pose_override = "lie_up"
	_place(hero, Vector2(660, 20), 1)
	hero.pose_override = "lie_down"
	_place(colossus, Vector2(520, 20), 1)
	_shot(_mat(640, 20) + Vector3(0, 0.8, 0), 4.6, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _wait(0.5)
	_main._show_message("2...", 0.5)
	await _wait(0.4)
	# He breaks up his own partner's pin.
	await _hit(colossus, hero, "stomp", 10.0)
	_main._show_message("HE BROKE UP THE PIN!", 1.0)
	await _say("ANNOUNCER", "The Colossus broke up the pin! On his OWN partner!")
	_place(hero, Vector2(600, 20), 1)
	hero.pose_override = "hurt"
	await _hit(colossus, hero, "choke_lift", 14.0)
	_music("theme_colossus")
	_shot(_at(colossus) + Vector3(0, 1.0, 0), 3.4, {"side": -0.4, "tilt": 0.2})
	colossus.pose_override = "point"
	await _say("COLOSSUS", "Sorry, champ. Mr. McMann pays better.")
	_hide_box()
	# The Crew roll out of there: it's Carter and the Colossus now.
	_send_off(tank)
	_send_off(razor)
	hero.partner = null
	colossus.partner = null
	colossus.team = 1
	colossus.pins_allowed = true
	var b := _pace(CpuBrain.new(_level("normal")))
	b.match_type = "standard"
	_directed.erase(colossus)
	colossus.brain = b
	turned = true
	foe_falls = 0
	_main._update_controls_label()
	(_main._panels[1]["name"] as Label).text = "COLOSSUS"


func _outro() -> void:
	for w in [tank, razor, colossus]:
		_bench(w)
	_unbench(hero, Vector2(560, 40), 1)
	hero.pose_override = "kneel_both"
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.6, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter beat the Colossus! But what was THAT about?!")
	_hide_box()
	# Up the ramp: the Colossus, and McMann waiting for him.
	var big := _roster_puppet("colossus", _floor_at(1000, 200), 1)
	var boss := _puppet(BOSS_SHEET, _stage() + Vector3(0.6, 0, 0.2), -1)
	_stage_shot(Vector3(-0.6, 1.3, 0), 4.6, true)
	await _walk_puppet(big, _stage() + Vector3(-0.6, 0, 0), 1.6)
	boss.pose("present")
	var envelope := StorySets.box(_main.arena, Vector3(0.26, 0.16, 0.02), boss.position + Vector3(-0.35, 1.0, 0.1), Color(0.95, 0.9, 0.75))
	await _say("MCMANN", "Money well spent.")
	_hide_box()
	envelope.queue_free()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 6 COMPLETE", "The Colossus took McMann's money."]


# ------------------------------------------------------------ brains

class PartnerBrain extends CpuBrain:
	const TAG_BACK := 300  ## Frames in the ring before he goes to tag Cole back in.
	var _legal_frames: int = 0

	func _init(level: String) -> void:
		super(level)
		match_type = "tag"

	func think(me: Wrestler, delta: float) -> void:
		var p := me.partner
		if p and p.state == Wrestler.State.APRON and me.is_in_play():
			_legal_frames += 1
			if _legal_frames >= TAG_BACK:
				_wants_tag = true
		else:
			_legal_frames = 0
		super.think(me, delta)
