class_name StoryChapter16
extends StoryBout
## Chapter 16, "Lightning in a Cage": Bigsby books Cole in a steel cage
## without naming his opponent. The bell rings with Cole and the referee
## alone inside. The ref locks the door, rips off his striped shirt and pulls
## on a mask: he's El Rayo. First one out of the cage wins.

const REVEAL_AT := 2.0       ## Seconds into the match.

var rayo: Wrestler
var ref: StoryPuppet
var revealed: bool = false


func cast_list() -> Array[Dictionary]:
	return [{"id": "rayo", "character": "rayo", "team": 1, "level": "normal", "bench": true}]


func match_type() -> String:
	return "cage"


func setup(main: Node) -> void:
	super(main)
	rayo = cast["rayo"]


func controls_hint(p1_keys: String) -> String:
	if not revealed:
		return p1_keys + "     Steel cage. Where's your opponent?"
	return p1_keys + "     Steel cage: first one out wins. Climb, or go out the door. Drag him down when he climbs."


func _fight_music() -> String:
	return "theme_rayo" if revealed else "theme_mcmann"


func _intro() -> void:
	_bench(hero)
	var room := _office_scene()
	var boss := _puppet(BOSS_SHEET, room["desk"] + Vector3(-1.6, 0, 0.3), 1)
	_shot(room["desk"] + Vector3(-0.6, 1.3, 0), 4.2, {"cut": true, "tilt": 0.2})
	await _title_card("CHAPTER 16", "LIGHTNING IN A CAGE")
	await _fade_to(0.0, 0.5)
	boss.pose("point")
	await _say("BIGSBY", "Carter. Steel cage, next week. Your opponent? You'll find out when the door shuts.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	boss.hide()
	await _title_card("STEEL CAGE", "First one out wins.")


func _before_fight() -> void:
	ref = _puppet(REF_SHEET, _mat(820, 40), -1)


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1]}


func _fight_started() -> void:
	_twist(func(): return fight_time > REVEAL_AT, _the_reveal, true)


func _the_reveal() -> void:
	_stand(hero)
	_shot(ref.position + Vector3(-0.4, 1.0, 0), 3.8, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _say("ANNOUNCER", "The cage is locked, and Carter's opponent still isn't here.")
	ref.pose("point")
	await _say("ANNOUNCER", "Wait... the ref's ripping his shirt off!")
	_hide_box()
	_sound("whoosh_heavy_1")
	await _fade_to(0.85, 0.15)
	var at := ref.position
	ref.queue_free()
	ref = null
	_run_in(rayo, Vector2(at.x * Arena.PIXELS_PER_METER + Arena.ORIGIN_2D.x, at.z * Arena.PIXELS_PER_METER), -1)
	rayo.pins_allowed = false
	rayo.pose_override = "taunt"
	_direct(rayo)
	await _fade_to(0.0, 0.15)
	_pop()
	_music("theme_rayo")
	_main.arena.camera.add_shake(0.3)
	await _say("ANNOUNCER", "It's EL RAYO! The ref was El Rayo the whole time!")
	_hide_box()
	revealed = true
	_main._update_controls_label()


func _cheat_win() -> void:
	_main._on_escaped(hero)


func _outro() -> void:
	_bench(rayo)
	_unbench(hero, Vector2(1180, 300), -1, FLOOR_Y)
	hero.pose_override = "point_up"
	_pop()
	_shot(_at(hero) + Vector3(-0.4, 1.0, 0), 4.0, {"cut": true, "side": 0.35, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter's out! He beat El Rayo to the floor!")
	_hide_box()
	await _wait(0.6)


func _end_card() -> Array:
	return ["CHAPTER 16 COMPLETE", "Next week: Sunny Tavita, on the set of his new movie."]
