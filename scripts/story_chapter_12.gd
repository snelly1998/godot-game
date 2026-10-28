class_name StoryChapter12
extends StoryBout
## Chapter 12, "One Hit Wonder": Jukebox Johnny sings in the ring and calls
## out Cole and Brent. Tag team: Cole and Brent Hartley against Johnny and
## Switchblade Santos. Partway in, Johnny rolls out and pulls an acoustic
## guitar from under the ring (a weapon that smashes on the first hit).
## Backstage after, Brent says he did all the work tonight; Cole's already
## out the door.

var brent: Wrestler
var johnny: Wrestler
var santos: Wrestler
var guitar: Item


func cast_list() -> Array[Dictionary]:
	return [{"id": "brent", "character": "brent", "team": 0, "level": "normal"},
			{"id": "johnny", "character": "johnny", "team": 1, "level": "normal"},
			{"id": "santos", "character": "santos", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "tag"


func setup(main: Node) -> void:
	super(main)
	brent = cast["brent"]
	johnny = cast["johnny"]
	santos = cast["santos"]


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Tag team: tag Hartley at your corner (grab). Pin Johnny or Santos."


func _fight_music() -> String:
	return "theme_johnny"


func _intro() -> void:
	_bench(hero)
	_bench(brent)
	_unbench(johnny, Vector2(640, 20), 1)
	_unbench(santos, Vector2(820, -120), -1)
	johnny.pose_override = "strum"
	_music("theme_johnny")
	_shot(_at(johnny) + Vector3(0, 1.0, 0), 4.0, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _title_card("CHAPTER 12", "ONE HIT WONDER")
	await _fade_to(0.0, 0.6)
	await _wait(1.2)
	johnny.pose_override = "point"
	await _say("JOHNNY", "Carter! Hartley! Get out here and see the greatest of all time!")
	_hide_box()
	# Down the ramp, together.
	_music("theme_brent")
	var cole := _puppet(RING_SHEET, _stage(), -1)
	var friend := _roster_puppet("brent", _stage() + Vector3(0.7, 0, -0.4), -1)
	_stage_shot(Vector3(-1.0, 1.3, 0), 4.6, true)
	_pop()
	_walk_puppet(friend, _floor_at(1080, 220), 1.8)
	await _walk_puppet(cole, _floor_at(1020, 260), 1.8)
	await _say("ANNOUNCER", "Carter and Hartley, together, against Jukebox Johnny and Switchblade Santos!")
	_hide_box()
	cole.hide()
	friend.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("TAG TEAM", "Tag Hartley at your corner. Pin Johnny or Santos.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1], "brent": [Vector2(300, -260), 1],
			"johnny": [Vector2(820, 0), -1], "santos": [Vector2(980, -260), -1]}


func _fight_started() -> void:
	_twist(_johnny_in_trouble, _under_the_ring, true)


## Johnny's been in long enough, or he's taking a beating.
func _johnny_in_trouble() -> bool:
	return fight_time > 18.0 or johnny.percent >= 60.0 or santos.percent >= 80.0


func _under_the_ring() -> void:
	for w in [hero, brent, johnny, santos]:
		_stand(w)
	var front: float = _main.ring.depth / 2.0
	# Johnny rolls out to the floor and reaches under the apron.
	_place(johnny, Vector2(1080, front + 60.0), -1, FLOOR_Y)
	johnny.pose_override = "kneel_both"
	_place(hero, Vector2(900, front - 40.0), 1)
	_place(santos, Vector2(700, front - 60.0), 1)
	santos.pose_override = "dizzy"
	_shot(_floor_at(1040, front + 60.0) + Vector3(0, 1.0, 0), 4.2, {"cut": true, "side": 0.35, "tilt": 0.2})
	await _say("ANNOUNCER", "Johnny's reaching under the ring...")
	guitar = _main.spawn_item(Item.Kind.GUITAR, Vector2(1080, FLOOR_Y - 5.0), front + 60.0)
	await get_tree().physics_frame
	if guitar.pick_up(johnny):
		johnny.item = guitar
	johnny.pose_override = "guitar_up"
	_pop()
	await _say("ANNOUNCER", "He's got a GUITAR!")
	_hide_box()
	johnny.pose_override = ""


func _outro() -> void:
	for w in [johnny, santos, brent, hero]:
		_bench(w)
	_crowd(false)
	var room := StorySets.locker_room(_main.arena)
	var cole := _puppet(HERO["sheet"], room["bench"] + Vector3(-0.4, 0, 0.3), 1)
	var friend := _roster_puppet("brent", room["bench"] + Vector3(0.9, 0, 0.4), -1)
	_shot(room["bench"] + Vector3(0.3, 1.2, 0.2), 4.4, {"cut": true, "tilt": 0.2})
	await _fade_to(0.0, 0.4)
	await _say("COLE", "Good match, partner. See you next week.")
	_hide_box()
	await _walk_puppet(cole, room["door"] + Vector3(0, 0, 0.6), 2.0)
	cole.hide()
	await _wait(0.6)
	friend.pose("idle")
	_shot(friend.position + Vector3(0, 1.1, 0), 3.0, {"tilt": 0.15})
	await _say("BRENT", "...I did all the work tonight.")
	_hide_box()
	await _wait(0.6)


func _end_card() -> Array:
	return ["CHAPTER 12 COMPLETE", "Next week: back to the alley, against Ice Cold Clint."]
