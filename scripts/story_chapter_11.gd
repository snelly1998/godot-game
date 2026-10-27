class_name StoryChapter11
extends StoryBout
## Chapter 11, "Hey, Yo, Ladder": Santos and Jukebox Johnny jump Cole in
## the locker room before the match, so he starts the Cash Grab ladder
## match hurt. As Cole climbs for the briefcase, Johnny runs in with a
## guitar, and Brent Hartley chases him off.

var santos: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "santos", "character": "santos", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "cash"


func setup(main: Node) -> void:
	super(main)
	santos = cast["santos"]
	start_percent = 40.0


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Cash Grab: climb the ladder and hold grab under the briefcase to pull it down."


func _fight_music() -> String:
	return "theme_santos"


func _intro() -> void:
	_bench(santos)
	_bench(hero)
	var room := StorySets.locker_room(_main.arena)
	var cole := _puppet(HERO["sheet"], room["bench"] + Vector3(0.6, 0, 0.3), -1)
	var bad := _roster_puppet("santos", room["door"] + Vector3(0, 0, 0.6), -1)
	var juke := _roster_puppet("johnny", room["door"] + Vector3(0.6, 0, 1.0), -1)
	_shot(room["bench"] + Vector3(0.6, 1.2, 0), 4.6, {"cut": true, "tilt": 0.2})
	await _title_card("CHAPTER 11", "HEY, YO, LADDER")
	await _fade_to(0.0, 0.6)
	_walk_puppet(juke, cole.position + Vector3(1.6, 0, 0.3), 2.6)
	await _walk_puppet(bad, cole.position + Vector3(1.0, 0, 0), 2.6)
	bad.pose("lariat")
	_sound("hit_heavy_1")
	_main.arena.camera.add_shake(0.5)
	cole.pose("hurt")
	await _wait(0.4)
	juke.pose("guitar_smash")
	_sound("table_break")
	_main.arena.camera.add_shake(0.6)
	cole.pose("lie_down")
	await _say("SANTOS", "Hey, yo. See you in the ring, chico.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	for p in [cole, bad, juke]:
		p.hide()
	# Out in the arena: the briefcase hangs over the ring.
	_unbench(santos, Vector2(820, 20), -1)
	_unbench(hero, Vector2(460, 20), 1)
	hero.pose_override = "dizzy"
	_music("theme_santos")
	_shot(_mat(640, 0) + Vector3(0, 1.6, 0), 5.4, {"cut": true, "tilt": 0.25})
	await _fade_to(0.0, 0.4)
	await _say("ANNOUNCER", "Carter can barely stand, and that briefcase is up for grabs!")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("CASH GRAB", "Climb the ladder. Hold grab under the briefcase to pull it down.")


func _fight_started() -> void:
	_twist(_climbing_for_it, _guitar_run_in, true)


func _climbing_for_it() -> bool:
	return hero.state == Wrestler.State.CLIMBING and hero.ladder != null and hero.ladder.kind == Item.Kind.LADDER \
			and hero.global_position.y < hero.ladder.top_y() + 90.0


func _guitar_run_in() -> void:
	_stand(hero)
	hero.ladder = null
	_stand(santos)
	_place(hero, Vector2(640, 30), 1)
	_place(santos, Vector2(900, 120), -1)
	santos.pose_override = "lie_down"
	var juke := _roster_puppet("johnny", _mat(520, 30), 1, "guitar_up")
	_shot(_mat(600, 30) + Vector3(0, 1.0, 0), 4.0, {"cut": true, "side": 0.4, "tilt": 0.2})
	_music("theme_johnny")
	await _wait(0.6)
	juke.pose("guitar_smash")
	_sound("table_break")
	_floor(hero, 15.0, Vector2(150.0, -240.0))
	_main._show_message("GUITAR SHOT!", 1.0)
	await _say("ANNOUNCER", "Jukebox Johnny! Right over Carter's head!")
	_hide_box()
	# Here comes Hartley.
	var hero2 := _roster_puppet("brent", _floor_at(1150, 250), -1)
	_shot(_mat(700, 60) + Vector3(0, 1.0, 0), 5.4, {"side": -0.3, "tilt": 0.2})
	_music("theme_brent")
	_walk_puppet(hero2, _mat(600, 40), 3.0)
	await _wait(0.6)
	await _walk_puppet(juke, _floor_at(80, 300), 3.4)
	await _say("ANNOUNCER", "Brent Hartley's chasing Johnny out of here!")
	_hide_box()
	juke.hide()
	hero2.hide()
	_music("theme_santos")


func _cheat_win() -> void:
	_main._on_briefcase_grabbed(hero)


func _outro() -> void:
	_bench(santos)
	_unbench(hero, Vector2(600, 30), 1)
	var case := _briefcase_prop()
	case.position = _at(hero) + Vector3(0, 1.45, 0.08)
	hero.pose_override = "press_up"
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "Cole Carter grabs the briefcase!")
	var friend := _roster_puppet("brent", _mat(760, 30), -1)
	await _say("BRENT", "Johnny wants a fight? Let's give him two. You and me, kid. Tag team.")
	_hide_box()
	await _wait(0.4)
	friend.hide()
	case.queue_free()


func _end_card() -> Array:
	return ["CHAPTER 11 COMPLETE", "Next week: Carter and Hartley against Johnny and Santos."]
