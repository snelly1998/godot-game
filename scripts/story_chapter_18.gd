class_name StoryChapter18
extends StoryBout
## Chapter 18, "Dazzled": Dazzlin' Duke jumps Cole in the parking lot as he
## arrives, still mad about the leg drop Hank gave him on TV in chapter 2.
## Then a Hardcore match in the ring: chairs, tables and ladders keep
## dropping in, and Cole starts it hurt.

var duke: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "duke", "character": "duke", "team": 1, "level": "normal"}]


func items_drop() -> bool:
	return true


func setup(main: Node) -> void:
	super(main)
	duke = cast["duke"]
	start_percent = 35.0
	falls_to_lose = 2


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Hardcore: anything goes, and the weapons keep coming. Pin him or make him tap."


func _fight_music() -> String:
	return "theme_duke"


func _intro() -> void:
	_bench(duke)
	_bench(hero)
	_crowd(false)
	var lot := StorySets.parking_lot(_main.arena)
	var cole := _puppet(HERO["sheet"], lot["car"] + Vector3(-2.0, 0, 1.4), 1)
	var mad := _roster_puppet("duke", lot["car"] + Vector3(0.6, 0, -0.6), 1)
	mad.hide()
	_shot(lot["car"] + Vector3(0, 1.2, 1.0), 5.0, {"cut": true, "tilt": 0.2})
	await _title_card("CHAPTER 18", "DAZZLED")
	await _fade_to(0.0, 0.6)
	await _walk_puppet(cole, lot["car"] + Vector3(0.2, 0, 1.2), 1.6)
	# From behind the car.
	mad.show()
	_music("theme_duke")
	await _walk_puppet(mad, cole.position + Vector3(0.6, 0, 0), 3.2)
	mad.pose("lariat")
	_sound("hit_heavy_2")
	_main.arena.camera.add_shake(0.5)
	cole.pose("lie_down")
	await _wait(0.4)
	mad.pose("point")
	await _say("DUKE", "Your boy Hank leg dropped me on TV, yeah! You're gonna pay for him, Carter! OHHH YEAH!")
	_hide_box()
	await _fade_to(1.0, 0.4)
	cole.hide()
	mad.hide()
	# Into the arena, still going.
	_crowd(true)
	_unbench(hero, Vector2(480, 20), 1)
	hero.pose_override = "dizzy"
	_unbench(duke, Vector2(780, 20), -1)
	duke.pose_override = "point"
	_shot(_mat(630, 20) + Vector3(0, 1.0, 0), 4.6, {"cut": true, "side": 0.3, "tilt": 0.2})
	await _fade_to(0.0, 0.4)
	await _say("ANNOUNCER", "They've fought all the way from the parking lot! Get the weapons in here!")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("HARDCORE", "Anything goes. Pin him or make him tap.")


func _outro() -> void:
	_bench(duke)
	_unbench(hero, Vector2(600, 30), 1)
	var down := _roster_puppet("duke", _mat(720, 40), -1, "lie_up")
	hero.pose_override = "point_up"
	_pop()
	_shot(_mat(660, 30) + Vector3(0, 0.9, 0), 3.8, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter survives the Dazzlin' Duke!")
	_hide_box()
	await _wait(0.4)
	# Up on the stage: Ronan, watching.
	_music("theme_ronan")
	var ruler := _roster_puppet("ronan", _stage(), -1, "point")
	_stage_shot(Vector3(-0.6, 1.3, 0), 4.0, true)
	await _say("RONAN", "Carter. Next week, you'll acknowledge me. Me, and my family.")
	_hide_box()
	ruler.hide()
	down.hide()
	await _wait(0.3)


func _end_card() -> Array:
	return ["CHAPTER 18 COMPLETE", "Next week: Ronan the Ruler, and his cousins."]
