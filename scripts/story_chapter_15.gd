class_name StoryChapter15
extends StoryBout
## Chapter 15, "Rulebook": Cole vs. Brent Hartley, his old partner, in a
## submission match. Pins don't count, only taps. Brent goes after the leg
## (his CPU goes for holds whenever Cole is down). Brent taps, and the refs
## carry him out still shouting that Cole owes him.

var brent: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "brent", "character": "brent", "team": 1, "level": "hard"}]


func setup(main: Node) -> void:
	super(main)
	brent = cast["brent"]
	falls_to_win = 1
	falls_to_lose = 1


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Submission match: pins don't count. Grab him while he's down and make him tap."


func _fight_music() -> String:
	return "theme_brent"


func _intro() -> void:
	_unbench(brent, Vector2(760, 20), -1)
	_unbench(hero, Vector2(500, 20), 1)
	_music("theme_brent")
	_shot(_at(brent) + Vector3(0, 1.0, 0), 3.8, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _title_card("CHAPTER 15", "RULEBOOK")
	await _fade_to(0.0, 0.6)
	brent.pose_override = "point"
	await _say("BRENT", "I MADE you, Carter. Every win you've got, I handed you.")
	await _say("BRENT", "I made you. And I can break you.")
	_shot(_between(hero, brent) + Vector3(0, 0.9, 0), 4.4, {"side": -0.3, "tilt": 0.18})
	hero.pose_override = "point"
	await _say("COLE", "Then quit talking and do it.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("SUBMISSION MATCH", "Pins don't count. Make him tap.")


func _fight_started() -> void:
	for w in [hero, brent]:
		w.submissions_only = true
		w.pins_allowed = false


func _lost_title() -> String:
	return "YOU TAPPED OUT"


func _outro() -> void:
	_bench(brent)
	_unbench(hero, Vector2(560, 30), 1)
	var friend := _roster_puppet("brent", _mat(680, 30), -1, "lie_up")
	hero.pose_override = "point"
	_shot(_mat(620, 30) + Vector3(0, 0.9, 0), 3.8, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Hartley TAPS! Carter wins!")
	_hide_box()
	# The refs carry him out.
	var ref_a := _puppet(REF_SHEET, _mat(900, 0), -1)
	var ref_b := _puppet(REF_SHEET, _mat(940, 80), -1)
	_walk_puppet(ref_b, friend.position + Vector3(0.5, 0, 0.3), 3.0)
	await _walk_puppet(ref_a, friend.position + Vector3(0.5, 0, -0.2), 3.0)
	ref_a.pose("grab")
	ref_b.pose("grab")
	friend.pose("carried")
	friend.position += Vector3(0, 0.5, 0)
	var out := _floor_at(1200, 300) + Vector3(0, 0.5, 0)
	_walk_puppet(ref_a, out + Vector3(0.4, -0.5, -0.4), 1.4)
	_walk_puppet(ref_b, out + Vector3(0.4, -0.5, 0.4), 1.4)
	_walk_puppet(friend, out, 1.4)
	await _wait(0.6)
	await _say("BRENT", "You OWE me, Carter! You hear me? You OWE me!")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 15 COMPLETE", "Next week: a steel cage. McMann won't say who's in it."]
