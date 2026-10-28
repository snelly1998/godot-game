class_name StoryChapter20
extends StoryBout
## Chapter 20, "Hostile Takeover": Shay McMann says he's taking the company
## from his dad. A Cash Grab ladder match, and the briefcase holds 51% of
## the company. Ronan's cousins come out to hold the ladder for Shay, and
## Cole has to knock them off.

const COUSIN_SHEET := StoryChapter19.COUSIN_SHEET

var shay: Wrestler
var cousins: Array[Wrestler] = []


func cast_list() -> Array[Dictionary]:
	return [{"id": "shay", "character": "shay", "team": 1, "level": "normal"},
			{"id": "tavita", "sheet": COUSIN_SHEET, "tag": "TAVITA", "team": 1, "level": "easy", "bench": true,
				"scale": 0.95, "tint": Color(0.85, 0.75, 0.65)},
			{"id": "loa", "sheet": COUSIN_SHEET, "tag": "LOA", "team": 1, "level": "easy", "bench": true,
				"scale": 0.95, "tint": Color(0.7, 0.8, 0.9)}]


func match_type() -> String:
	return "cash"


func setup(main: Node) -> void:
	super(main)
	shay = cast["shay"]
	cousins = [cast["tavita"], cast["loa"]]


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Cash Grab: climb the ladder and pull down the briefcase. 51% of the company is in it."


func _fight_music() -> String:
	return "theme_shay"


func _intro() -> void:
	_bench(hero)
	_unbench(shay, Vector2(700, 20), -1)
	_music("theme_shay")
	_shot(_at(shay) + Vector3(0, 1.4, 0), 4.6, {"cut": true, "side": 0.3, "tilt": 0.25})
	await _title_card("CHAPTER 20", "HOSTILE TAKEOVER")
	await _fade_to(0.0, 0.6)
	shay.pose_override = "point_up"
	await _say("SHAY", "My dad's had his run. That briefcase up there? Fifty-one percent of this company.")
	shay.pose_override = "point"
	await _say("SHAY", "Whoever pulls it down owns it. Get out here, Carter.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("CASH GRAB", "Pull down the briefcase. Winner owns 51% of the company.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 20), 1], "shay": [Vector2(820, 20), -1]}


func _fight_started() -> void:
	_twist(_shay_climbing, _the_cousins, true)


func _shay_climbing() -> bool:
	if shay.state == Wrestler.State.CLIMBING and shay.ladder != null and shay.ladder.kind == Item.Kind.LADDER:
		return true
	if hero.state == Wrestler.State.CLIMBING and hero.ladder != null and hero.ladder.kind == Item.Kind.LADDER \
			and hero.global_position.y < hero.ladder.top_y() + 90.0:
		return true
	return fight_time > 30.0


func _the_cousins() -> void:
	_stand(hero)
	hero.ladder = null
	_stand(shay)
	shay.ladder = null
	_place(hero, Vector2(460, 40), 1)
	hero.pose_override = "hurt"
	_place(shay, Vector2(700, 0), -1)
	var a := _puppet(COUSIN_SHEET, _floor_at(1150, 260), -1, "idle", 0.95)
	var b := _puppet(COUSIN_SHEET, _floor_at(1200, 200), -1, "idle", 0.95)
	a.modulate = Color(0.85, 0.75, 0.65)
	b.modulate = Color(0.7, 0.8, 0.9)
	_music("theme_ronan")
	_shot(_mat(760, 40) + Vector3(0, 1.2, 0), 5.6, {"cut": true, "side": 0.3, "tilt": 0.2})
	_walk_puppet(b, _mat(780, -40), 3.2)
	await _walk_puppet(a, _mat(820, 60), 3.2)
	a.pose("grab")
	b.pose("grab")
	await _say("ANNOUNCER", "Ronan's cousins! They're holding the ladder for Shay!")
	_hide_box()
	# They're in it now: knock them off.
	a.hide()
	b.hide()
	_run_in(cousins[0], Vector2(820, 60), -1)
	_run_in(cousins[1], Vector2(780, -40), -1)
	_music("theme_shay")


func _cheat_win() -> void:
	_main._on_briefcase_grabbed(hero)


func _outro() -> void:
	for w in [shay] + cousins:
		_bench(w)
	_unbench(hero, Vector2(600, 30), 1)
	var case := _briefcase_prop()
	case.position = _at(hero) + Vector3(0, 1.45, 0.08)
	hero.pose_override = "press_up"
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "Cole Carter owns fifty-one percent of the company!")
	_hide_box()
	# Up on the stage, McMann's seen it.
	_music("theme_mcmann")
	var boss := _puppet(BOSS_SHEET, _stage(), -1, "point")
	_stage_shot(Vector3(-0.6, 1.3, 0), 4.0, true)
	await _say("MCMANN", "Carter! You want my company? Then come take it. My office. Next week.")
	_hide_box()
	boss.hide()
	case.queue_free()
	await _wait(0.3)


func _end_card() -> Array:
	return ["CHAPTER 20 COMPLETE", "Next week: Mr. McMann, in his office."]
