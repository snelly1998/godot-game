class_name StoryChapter14
extends StoryBout
## Chapter 14, "Heartbreak Kid Gloves": Heartthrob Hayden and Dandy Rex
## challenge Cole and Brent to a tag match. When Cole reaches for the tag,
## Brent drops off the apron and walks up the ramp: 1 vs. 2 for the rest of
## it. After the bell, Brent comes back and locks Cole in the Sharpshooter
## until the refs pull him off.

var brent: Wrestler
var hayden: Wrestler
var rex: Wrestler
var walked_out: bool = false


func cast_list() -> Array[Dictionary]:
	return [{"id": "brent", "character": "brent", "team": 0, "level": "normal"},
			{"id": "hayden", "character": "hayden", "team": 1, "level": "normal"},
			{"id": "rex", "character": "rex", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "tag"


func setup(main: Node) -> void:
	super(main)
	brent = cast["brent"]
	hayden = cast["hayden"]
	rex = cast["rex"]
	falls_to_lose = 1


func controls_hint(p1_keys: String) -> String:
	if walked_out:
		return p1_keys + "     Hartley walked out. It's 2 on 1: pin Hayden or Rex."
	return p1_keys + "     Tag team: tag Hartley at your corner (grab). Pin Hayden or Rex."


func _fight_music() -> String:
	return "theme_hayden"


func _intro() -> void:
	_bench(hero)
	_bench(brent)
	_unbench(hayden, Vector2(700, 20), -1)
	_unbench(rex, Vector2(820, -60), -1)
	_music("theme_hayden")
	_shot(_mat(760, 0) + Vector3(0, 1.0, 0), 4.4, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _title_card("CHAPTER 14", "HEARTBREAK KID GLOVES")
	await _fade_to(0.0, 0.6)
	hayden.pose_override = "point"
	await _say("HAYDEN", "Carter! Hartley! You two think you're a tag team? Get in here and prove it.")
	rex.pose_override = "strut"
	await _say("REX", "WOOO!")
	_hide_box()
	_music("theme_brent")
	var cole := _puppet(RING_SHEET, _stage(), -1)
	var friend := _roster_puppet("brent", _stage() + Vector3(0.7, 0, -0.4), -1)
	_stage_shot(Vector3(-1.0, 1.3, 0), 4.6, true)
	_pop()
	_walk_puppet(friend, _floor_at(1080, 220), 1.8)
	await _walk_puppet(cole, _floor_at(1020, 260), 1.8)
	await _say("ANNOUNCER", "Carter and Hartley accept!")
	_hide_box()
	cole.hide()
	friend.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("TAG TEAM", "Tag Hartley at your corner. Pin Hayden or Rex.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1], "brent": [Vector2(300, -260), 1],
			"hayden": [Vector2(820, 0), -1], "rex": [Vector2(980, -260), -1]}


func _fight_started() -> void:
	_twist(_reaching_for_the_tag, _the_walk_out, true)


## Cole's in his corner going for the tag (or he's been in there long enough,
## or he's hurting).
func _reaching_for_the_tag() -> bool:
	if hero.partner != brent or brent.state != Wrestler.State.APRON:
		return fight_time > 30.0 or hero.percent >= 70.0
	return hero.can_tag() or fight_time > 30.0 or hero.percent >= 70.0


func _the_walk_out() -> void:
	for w in [hero, hayden, rex]:
		_stand(w)
	# Cole's in the corner (Brent's on the apron, or back on it).
	var spot := hero.apron_spot()
	_place(hero, Vector2(spot.x + 60.0, Wrestler.APRON_DEPTH), -1)
	hero.pose_override = "grab"
	var legal := hayden if hayden.is_in_play() else rex
	_place(legal, Vector2(spot.x + 260.0, Wrestler.APRON_DEPTH + 60.0), -1)
	legal.pose_override = "hurt"
	var friend := _roster_puppet("brent", Arena.to_3d(spot, Wrestler.APRON_DEPTH), 1)
	brent.state = Wrestler.State.OUT
	brent.global_position = Vector2(-2000.0, 0.0)
	_set_panel(brent, false)
	_shot(_at(hero) + Vector3(-0.6, 1.0, 0), 3.6, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _wait(0.8)
	friend.facing = -1
	await _say("ANNOUNCER", "Carter reaches for the tag... and Hartley drops off the apron!")
	await _walk_puppet(friend, _floor_at(spot.x - 90.0, -200.0), 2.0)
	_gasp()
	# Down the side of the ring and out past the front.
	_shot(_floor_at(spot.x - 60.0, 120.0) + Vector3(0, 1.1, 0), 5.0, {"cut": true, "side": 0.25, "tilt": 0.18})
	_walk_puppet(friend, _floor_at(spot.x - 120.0, 520.0), 1.6)
	hero.pose_override = "point"
	await _say("COLE", "BRENT! Where are you going?!")
	await _say("ANNOUNCER", "He's walking out on him! Carter's on his own!")
	_hide_box()
	friend.hide()
	# 2 on 1 now: no more tags, both of them in at once.
	walked_out = true
	hero.partner = null
	brent.partner = null
	for w in [hayden, rex]:
		w.partner = null
		var b := _pace(CpuBrain.new(_level("normal")))
		b.match_type = "standard"
		_directed.erase(w)
		w.brain = b
	if rex.state == Wrestler.State.APRON:
		rex.enter_from_apron()
	elif hayden.state == Wrestler.State.APRON:
		hayden.enter_from_apron()
	_set_panel(hayden, true)
	_set_panel(rex, true)
	_main._update_controls_label()
	_music("theme_hayden")


func _outro() -> void:
	for w in [hayden, rex, brent]:
		_bench(w)
	_unbench(hero, Vector2(600, 30), 1)
	hero.pose_override = "kneel_both"
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.8, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter beat them BOTH, on his own!")
	_hide_box()
	# Brent's back, and he's not here to celebrate.
	_music("theme_brent")
	var friend := _roster_puppet("brent", _mat(860, 40), -1)
	await _walk_puppet(friend, _mat(680, 30), 2.4)
	await _hit(friend, hero, "lariat", 10.0)
	hero.pose_override = "lie_down"
	friend.position = _at(hero) + Vector3(0.35, 0, 0.05)
	friend.facing = -1
	friend.pose("sharpshoot")
	_gasp()
	_shot(_at(hero) + Vector3(0, 0.8, 0), 3.4, {"cut": true, "side": 0.3, "tilt": 0.2})
	await _say("ANNOUNCER", "The Sharpshooter! After the bell!")
	# The refs pull him off.
	var ref_a := _puppet(REF_SHEET, _mat(1000, 0), -1)
	var ref_b := _puppet(REF_SHEET, _mat(1040, 80), -1)
	_walk_puppet(ref_b, friend.position + Vector3(0.6, 0, 0.3), 3.0)
	await _walk_puppet(ref_a, friend.position + Vector3(0.6, 0, -0.2), 3.0)
	ref_a.pose("grab")
	ref_b.pose("grab")
	friend.pose("point")
	await _say("BRENT", "I CARRIED you for months, kid! Months!")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 14 COMPLETE", "Next week: Carter vs. Hartley. A submission match."]
