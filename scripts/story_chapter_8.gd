class_name StoryChapter8
extends StoryBout
## Chapter 8, "Robes and Regrets": Dandy Rex Royal cheats. His pins count
## fast (feet on the ropes) and he goes for the eyes. When Cole has him
## beat, Jacques the Giant and the Colossus come down and stomp Cole, until
## Brent Hartley runs in with a chair. No contest: McMann books a tag match.

const GOUGE_CHANCE := 0.3

var rex: Wrestler
var jacques: Wrestler
var colossus: Wrestler
var brent: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "rex", "character": "rex", "team": 1, "level": "normal"},
			{"id": "jacques", "character": "jacques", "team": 1, "bench": true},
			{"id": "colossus", "character": "colossus", "team": 1, "bench": true},
			{"id": "brent", "character": "brent", "team": 0, "bench": true}]


func setup(main: Node) -> void:
	super(main)
	rex = cast["rex"]
	jacques = cast["jacques"]
	colossus = cast["colossus"]
	brent = cast["brent"]
	falls_to_win = 1


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Pin him or make him tap. He cheats: his pins count fast."


func _fight_music() -> String:
	return "theme_rex"


func _intro() -> void:
	_bench(rex)
	_unbench(hero, Vector2(480, 30), 1)
	_shot(_mat(560, 30) + Vector3(0, 1.0, 0), 4.8, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _title_card("CHAPTER 8", "ROBES AND REGRETS")
	await _fade_to(0.0, 0.6)
	_music("theme_rex")
	var dandy := _roster_puppet("rex", _stage(), -1, "strut")
	_stage_shot(Vector3(-0.8, 1.3, 0), 4.0)
	await _walk_puppet(dandy, _floor_at(1060, 170), 1.2)
	_pop()
	dandy.pose("strut")
	await _say("REX", "WOOO! To be the man, you gotta BEAT the man!")
	_shot(_at(hero) + Vector3(0.6, 0.9, 0), 4.0, {"side": -0.4})
	await _say("REX", "And you, Carter? You're a NOBODY in a nice belt.")
	_hide_box()
	dandy.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("ROBES AND REGRETS", "Pin him or make him tap.")


func _fight_started() -> void:
	rex.pin_speed = 1.6
	hero.got_hit.connect(_maybe_gouge)
	_twist(_rex_beat, _the_run_in, true)


## Rex goes for the eyes now and then.
func _maybe_gouge(_damage: float) -> void:
	if phase != Phase.FIGHT or _interrupting or hero.opponent != rex or _dist(hero, rex) > 90.0:
		return
	if randf() < GOUGE_CHANCE and hero.can_be_dazed():
		hero.state = Wrestler.State.DIZZY
		hero._stun_left = 1.0
		_main._show_message("EYE GOUGE!", 0.8)


func _rex_beat() -> bool:
	if hero.state == Wrestler.State.PINNING and hero._hold_count >= 2:
		return true
	if hero.state == Wrestler.State.SUBMITTING and hero.hold_progress() > 0.6:
		return true
	return rex.percent >= 120.0


## Jacques and the Colossus stomp Cole. Brent Hartley makes the save.
func _the_run_in() -> void:
	for w in [hero, rex]:
		_stand(w)
	_place(hero, Vector2(620, 20), 1)
	hero.pose_override = "lie_up"
	_place(rex, Vector2(900, 120), -1)
	rex.pose_override = "lie_down"
	_unbench(jacques, Vector2(520, 20), 1)
	_unbench(colossus, Vector2(720, 20), -1)
	_shot(_mat(620, 20) + Vector3(0, 0.9, 0), 4.6, {"cut": true, "side": 0.4, "tilt": 0.2})
	_music("theme_jacques")
	await _say("ANNOUNCER", "Jacques and the Colossus! They're stomping Carter!")
	for i in 3:
		jacques.pose_override = "stomp"
		colossus.pose_override = "stomp"
		_sound("hit_heavy_%d" % (i + 1))
		_main.arena.camera.add_shake(0.4)
		hero.percent += 4.0
		await _wait(0.3)
		jacques.pose_override = "idle"
		colossus.pose_override = "idle"
		await _wait(0.2)
	hero.percent_changed.emit(hero.percent)
	# Brent Hartley, with a chair.
	_music("theme_brent")
	_unbench(brent, Vector2(980, 20), -1)
	brent.pose_override = "chair_windup"
	_pop()
	_shot(_mat(800, 20) + Vector3(0, 1.0, 0), 5.0, {"side": -0.3, "tilt": 0.2})
	await _wait(0.5)
	brent.pose_override = "chair_swing"
	_sound("chair_hit_1")
	_floor(colossus, 10.0, Vector2(-200.0, -260.0))
	await _wait(0.5)
	_place(brent, Vector2(640, 20), -1)
	brent.pose_override = "chair_swing"
	_sound("chair_hit_2")
	_floor(jacques, 10.0, Vector2(-200.0, -260.0))
	await _say("ANNOUNCER", "BRENT HARTLEY! Hartley's cleaning house!")
	_hide_box()
	await _wait(0.6)
	no_contest = true


func _outro() -> void:
	for w in [rex, jacques, colossus]:
		_bench(w)
	_unbench(hero, Vector2(560, 30), 1)
	_unbench(brent, Vector2(700, 30), -1)
	_shot(_between(hero, brent) + Vector3(0, 0.6, 0), 4.0, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("BRENT", "Two on one? Not on my watch. I've got your back, kid.")
	await _say("COLE", "...Thanks, Hartley.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	var room := _office_scene()
	_bench(hero)
	_bench(brent)
	var boss := _puppet(BOSS_SHEET, room["desk"] + Vector3(-1.6, 0, 0.3), 1, "point")
	_shot(room["desk"] + Vector3(-0.6, 1.3, 0), 4.2, {"cut": true, "tilt": 0.2})
	await _fade_to(0.0, 0.4)
	await _say("MCMANN", "Hartley wants to play hero? Fine. Carter and Hartley, against Jacques and the Colossus. Over the top!")
	_hide_box()
	boss.hide()


func _end_card() -> Array:
	return ["CHAPTER 8 COMPLETE", "Brent Hartley has Cole's back."]
