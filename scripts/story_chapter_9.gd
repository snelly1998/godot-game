class_name StoryChapter9
extends StoryBout
## Chapter 9, "The Bodyslam Challenge": Over the Top, tag team: Cole and Brent
## Hartley against Jacques the Giant and the Colossus, all four in the ring.
## Go over the top rope and you're out; the last team with someone left
## wins. Jacques is very heavy, so wear him down first.

var brent: Wrestler
var jacques: Wrestler
var colossus: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "brent", "character": "brent", "team": 0, "level": "normal", "stocks": 1},
			{"id": "jacques", "character": "jacques", "team": 1, "level": "normal", "stocks": 1},
			{"id": "colossus", "character": "colossus", "team": 1, "level": "normal", "stocks": 1}]


func setup(main: Node) -> void:
	super(main)
	brent = cast["brent"]
	jacques = cast["jacques"]
	colossus = cast["colossus"]
	hero.stocks = 1  # Out is out.
	falls_to_win = 2
	falls_to_lose = 99  # (Only Cole going out loses it: _on_hero_beaten.)
	for w in main.wrestlers:
		w.went_over_top.connect(_on_over_top.bind(w))
		w.rope_break_speed = main.rumble_rope_break  # People fly out like in the Rumble.


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Over the Top: throw them both over the top rope. Don't go over yourself."


func _fight_music() -> String:
	return "theme_jacques"


func _brain_for(_id: String, w: Wrestler) -> CpuBrain:
	var b := _pace(CpuBrain.new(_level(w.get_meta("level", "normal"))))
	b.match_type = "rumble"  # Go for the throw out of the ring.
	return b


func _on_over_top(w: Wrestler) -> void:
	if phase != Phase.FIGHT or _interrupting or w.stocks <= 0:
		return
	_main._show_message("%s IS ELIMINATED!" % w.tag, 1.0)
	_main.arena.cheer()
	w._lose_stock()


func _intro() -> void:
	_unbench(hero, Vector2(460, 20), 1)
	_unbench(brent, Vector2(380, -80), 1)
	_bench(jacques)
	_bench(colossus)
	_shot(_mat(500, 0) + Vector3(0, 1.0, 0), 4.6, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _title_card("CHAPTER 9", "THE BODYSLAM CHALLENGE")
	await _fade_to(0.0, 0.6)
	_music("theme_jacques")
	var giant := _roster_puppet("jacques", _stage(), -1)
	var big := _roster_puppet("colossus", _stage() + Vector3(0.6, 0, -0.5), -1)
	_stage_shot(Vector3(-1.0, 1.6, 0), 5.0)
	_walk_puppet(big, _floor_at(1140, 60), 1.4)
	await _walk_puppet(giant, _floor_at(1080, 200), 1.2)
	giant.pose("point")
	await _say("JACQUES", "Carter. You need a babysitter now?")
	await _say("COLOSSUS", "Over the top, champ. Both of you.")
	_shot(_between(hero, brent) + Vector3(0, 0.6, 0), 4.0, {"side": 0.4})
	await _say("BRENT", "We'll see who's going over, big man.")
	_hide_box()
	giant.hide()
	big.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("OVER THE TOP", "Throw them both over the top rope. Stay in yourself.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(470, 40), 1], "brent": [Vector2(430, -120), 1],
			"jacques": [Vector2(810, 40), -1], "colossus": [Vector2(850, -120), -1]}


func _cheat_win() -> void:
	for w in [jacques, colossus]:
		if phase == Phase.FIGHT and w.stocks > 0:
			_on_over_top(w)
			await get_tree().create_timer(0.1).timeout


func _outro() -> void:
	for w in [jacques, colossus]:
		_bench(w)
	_unbench(hero, Vector2(560, 30), 1)
	_unbench(brent, Vector2(700, 30), -1)
	_pop()
	_shot(_between(hero, brent) + Vector3(0, 0.6, 0), 4.0, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter and Hartley threw out the giants!")
	hero.pose_override = "point"
	brent.pose_override = "point"
	await _say("BRENT", "Told you. I've got your back.")
	_hide_box()
	await _wait(0.6)


func _end_card() -> Array:
	return ["CHAPTER 9 COMPLETE", "Next week: Hell in a Cell with the Mangler."]
