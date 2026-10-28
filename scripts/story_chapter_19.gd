class_name StoryChapter19
extends StoryBout
## Chapter 19, "Acknowledge Me": Ronan the Ruler's two cousins jump Cole on
## his way to the ring, so he starts the match hurt. A handicap match, 1 vs.
## 3: Ronan and one cousin in the ring, the cousins tagging in and out.
## Pin a cousin and he's done; pin Ronan to win. After the bell, Shay McMann
## slides in and hits Cole with a chair.

const COUSIN_SHEET := "res://art/ronan_b.png"
const TAG_EVERY := 14.0              ## Seconds between the cousins tagging.

var ronan: Wrestler
var cousins: Array[Wrestler] = []
var _in_cousin: int = 0
var _next_tag: float = TAG_EVERY


func cast_list() -> Array[Dictionary]:
	return [{"id": "ronan", "character": "ronan", "team": 1, "level": "normal"},
			{"id": "tavita", "sheet": COUSIN_SHEET, "tag": "TAVITA", "team": 1, "level": "easy", "stocks": 1,
				"scale": 0.95, "tint": Color(0.85, 0.75, 0.65)},
			{"id": "loa", "sheet": COUSIN_SHEET, "tag": "LOA", "team": 1, "level": "easy", "stocks": 1,
				"scale": 0.95, "tint": Color(0.7, 0.8, 0.9)}]


func setup(main: Node) -> void:
	super(main)
	ronan = cast["ronan"]
	cousins = [cast["tavita"], cast["loa"]]
	start_percent = 40.0
	falls_to_lose = 2


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Handicap, 1 vs. 3: the cousins tag in and out. Pin Ronan to win."


func _fight_music() -> String:
	return "theme_ronan"


func _intro() -> void:
	_bench(hero)
	for w in [ronan] + cousins:
		_bench(w)
	var ruler := _roster_puppet("ronan", _mat(760, 20), -1, "point")
	_music("")
	var cole := _puppet(RING_SHEET, _stage(), -1)
	var a := _puppet(COUSIN_SHEET, _stage() + Vector3(1.6, 0, 0.4), -1, "idle", 0.95)
	var b := _puppet(COUSIN_SHEET, _stage() + Vector3(2.0, 0, -0.3), -1, "idle", 0.95)
	a.modulate = Color(0.85, 0.75, 0.65)
	b.modulate = Color(0.7, 0.8, 0.9)
	_stage_shot(Vector3(-0.8, 1.3, 0), 4.6, true)
	await _title_card("CHAPTER 19", "ACKNOWLEDGE ME")
	await _fade_to(0.0, 0.6)
	_pop()
	_walk_puppet(cole, _floor_at(1080, 220), 1.4)
	await _wait(0.8)
	# From behind.
	_walk_puppet(b, _floor_at(1150, 180), 3.4)
	await _walk_puppet(a, _floor_at(1140, 250), 3.4)
	a.pose("lariat")
	_sound("hit_heavy_1")
	_main.arena.camera.add_shake(0.5)
	cole.pose("hurt")
	await _wait(0.3)
	b.pose("stomp")
	_sound("hit_heavy_3")
	cole.pose("lie_down")
	_gasp()
	await _say("ANNOUNCER", "The cousins! They jumped Carter on his way to the ring!")
	_hide_box()
	_music("theme_ronan")
	_shot(ruler.position + Vector3(0, 1.1, 0), 3.6, {"cut": true, "side": 0.3, "tilt": 0.15})
	await _say("RONAN", "Acknowledge me, Carter. Or my family puts you down.")
	_hide_box()
	for p in [cole, a, b, ruler]:
		p.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("HANDICAP MATCH", "1 vs. 3. Pin Ronan to win.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 0), 1], "ronan": [Vector2(820, 0), -1], "tavita": [Vector2(900, -120), -1]}


func _fight_started() -> void:
	_in_cousin = 0
	_set_panel(cousins[1], false)
	_bench(cousins[1])


## The cousins tag every so often (the one who's waiting comes in).
func _fight_tick() -> void:
	if fight_time < _next_tag:
		return
	_next_tag = fight_time + TAG_EVERY
	var now := cousins[_in_cousin]
	var other := cousins[1 - _in_cousin]
	if other.stocks <= 0 or now.state != Wrestler.State.NORMAL:
		return
	var at := Vector2(now.global_position.x, now.depth)
	_send_off(now)
	_run_in(other, at, now.facing)
	other.pins_allowed = true
	_in_cousin = 1 - _in_cousin
	_main._show_message("TAG!", 0.6)


## Pin a cousin and he's out (Ronan's the one who counts).
func _on_foe_fall(w: Wrestler) -> void:
	if w == ronan:
		return
	foe_falls -= 1
	_main._show_message("%s IS DONE!" % w.tag, 1.0)
	_send_off.call_deferred(w)
	var other := cousins[1 - cousins.find(w)]
	if other.stocks > 0 and other.global_position.x < -1000.0:
		_in_cousin = cousins.find(other)
		_run_in.call_deferred(other, Vector2(1000, -120), -1)
		_next_tag = fight_time + TAG_EVERY


func _cheat_win() -> void:
	while phase == Phase.FIGHT and foe_falls < falls_to_win:
		if ronan.is_in_play():
			ronan._lose_stock()
		await get_tree().create_timer(0.1).timeout


func _outro() -> void:
	for w in [ronan] + cousins:
		_bench(w)
	_unbench(hero, Vector2(600, 30), 1)
	hero.pose_override = "point_up"
	_pop()
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.8, {"cut": true, "side": 0.4, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter pins the Ruler! He beat all three of them!")
	_hide_box()
	# Shay, with a chair.
	_music("theme_shay")
	var kid := _roster_puppet("shay", _mat(900, 30), -1, "chair_windup")
	await _walk_puppet(kid, _at(hero) + Vector3(0.7, 0, 0), 3.4)
	kid.pose("chair_windup")
	await _wait(0.3)
	_sound("chair_hit_1")
	await _hit(kid, hero, "chair_swing", 15.0)
	hero.pose_override = "lie_down"
	_gasp()
	await _say("ANNOUNCER", "SHAY McMANN! With a steel chair!")
	kid.pose("point")
	await _say("SHAY", "Enjoy that win, Carter. Next week, everything changes.")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 19 COMPLETE", "Next week: Shay McMann. A ladder match, for the company."]
