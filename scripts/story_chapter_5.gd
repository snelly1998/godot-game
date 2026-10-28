class_name StoryChapter5
extends StoryBout
## Chapter 5, "Wee Problem": first page of McMann's Gauntlet. Wee Clover is
## tiny, light and has a triple jump, and every so often he rolls under the
## ring and pops out somewhere else.

const HIDE_EVERY := Vector2(9.0, 14.0)  ## Seconds between disappearing acts.
const HIDE_TIME := 2.2                  ## Seconds he's gone.

var clover: Wrestler
var _hide_left: float = 12.0
var _hidden_left: float = 0.0


func cast_list() -> Array[Dictionary]:
	return [{"id": "clover", "character": "clover", "team": 1, "level": "normal"}]


func setup(main: Node) -> void:
	super(main)
	clover = cast["clover"]
	falls_to_win = 2


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Pin him or make him tap, twice. He hides under the ring: watch the floor."


func _fight_music() -> String:
	return "theme_clover"


func _intro() -> void:
	_bench(clover)
	_unbench(hero, Vector2(480, 30), 1)
	var boss := _puppet(BOSS_SHEET, _mat(700, 30), -1)
	_shot(_mat(590, 30) + Vector3(0, 1.0, 0), 4.6, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _title_card("CHAPTER 5", "WEE PROBLEM")
	await _fade_to(0.0, 0.6)
	boss.pose("present")
	await _say("MCMANN", "Carter. As a reward for keeping MY title...")
	await _say("MCMANN", "...tonight, you face... WEE CLOVER!")
	_hide_box()
	_music("theme_clover")
	# Up from under the apron, and over the top rope.
	var pup := _roster_puppet("clover", _floor_at(1080, 300), -1, "crouch")
	_shot(_floor_at(1000, 280) + Vector3(0, 0.9, 0), 3.4, {"side": -0.4, "tilt": 0.2})
	await _wait(0.6)
	pup.pose("apex")
	if not _skipping:
		var tween := create_tween()
		tween.tween_property(pup, "position", _mat(900, 60) + Vector3(0, 1.4, 0), 0.4)
		tween.tween_property(pup, "position", _mat(900, 60), 0.25)
		await _wait(0.7)
	pup.position = _mat(900, 60)
	pup.pose("jig")
	_pop()
	_shot(_mat(690, 40) + Vector3(0, 0.7, 0), 5.0, {"side": 0.3, "tilt": 0.2})
	await _say("COLE", "...You want me to fight HIM?")
	await _say("MCMANN", "I want you to LOSE to him. Ring the bell!")
	_hide_box()
	pup.hide()
	boss.hide()
	await _fade_to(1.0, 0.5)
	await _title_card("WEE PROBLEM", "Pin him or make him tap. Twice.")


func _fight_started() -> void:
	_hide_left = randf_range(HIDE_EVERY.x, HIDE_EVERY.y)


## Every so often he ducks out of the ring, rolls under it, and pops out
## on the floor somewhere else.
func _fight_tick() -> void:
	var dt := get_physics_process_delta_time()
	if _hidden_left > 0.0:
		_hidden_left -= dt
		if _hidden_left <= 0.0:
			var side := -1.0 if hero.global_position.x > 640.0 else 1.0
			var at := Vector2(640.0 - side * 480.0, randf_range(-250.0, 300.0))
			_unbench(clover, at, int(side), FLOOR_Y)
			clover.can_act = true
			clover._invincible_left = 0.8
			_set_panel(clover, true)
			_main._show_message("THERE HE IS!", 0.8)
		return
	_hide_left -= dt
	if _hide_left <= 0.0 and clover.state == Wrestler.State.NORMAL and clover.is_on_floor() and _dist(clover, hero) > 160.0:
		_hide_left = randf_range(HIDE_EVERY.x, HIDE_EVERY.y)
		_hidden_left = HIDE_TIME
		_bench(clover)
		_set_panel(clover, false)
		_main._show_message("WHERE'S CLOVER?", 1.0)


func _foes() -> Array[Wrestler]:
	return [clover] as Array[Wrestler]


func _outro() -> void:
	_bench(clover)
	_unbench(hero, Vector2(600, 40), 1)
	_hold_up_belt(hero)
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "Cole Carter survives the Wee Problem!")
	_hide_box()
	await _fade_to(1.0, 0.4)
	var room := _office_scene()
	_drop_belt()
	var boss := _puppet(BOSS_SHEET, room["desk"] + Vector3(-1.6, 0, 0.3), 1, "point")
	_shot(room["desk"] + Vector3(-0.6, 1.3, 0), 4.2, {"cut": true, "tilt": 0.2})
	await _fade_to(0.0, 0.4)
	await _say("MCMANN", "Next page. A tag match. Carter versus the Wrecking Crew.")
	await _say("MCMANN", "His partner? NOBODY.")
	_hide_box()
	boss.hide()


func _end_card() -> Array:
	return ["CHAPTER 5 COMPLETE", "Next week: a tag match, with no partner."]
