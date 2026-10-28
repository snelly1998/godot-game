class_name StoryChapter4
extends StoryBout
## Chapter 4, "Rest in Pieces": straight on from chapter 3. The Gravedigger
## climbs out of the coffin and cashes in his briefcase, and Cole has to
## defend the title he won five minutes ago, already hurt. The first time
## the Gravedigger is beaten, he sits bolt upright and the match goes on:
## put him down twice.

const COFFIN_AT := StoryChapter2.COFFIN_AT

var digger: Wrestler
var coffin: Node3D
var _glow: OmniLight3D


func cast_list() -> Array[Dictionary]:
	return [{"id": "digger", "character": "digger", "team": 1, "level": "normal"}]


func setup(main: Node) -> void:
	super(main)
	digger = cast["digger"]
	falls_to_win = 1
	falls_to_lose = 1
	start_percent = 60.0


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Title match: pin him (down + grab on him while he's down) or make him tap (grab him while he's down, then heavy)."


func _build_set() -> void:
	coffin = StorySets.coffin(_main.arena, COFFIN_AT)
	(coffin.get_node("Lid") as Node3D).rotation.x = -2.3  # Still open from last week... five minutes ago.


func _fight_music() -> String:
	return "theme_digger"


func _intro() -> void:
	_bench(digger)
	_unbench(hero, Vector2(600, 60), 1)
	_hold_up_belt(hero)
	_lights(0.15, 0.0)
	_glow = OmniLight3D.new()
	_glow.light_color = Color(0.55, 0.65, 1.0)
	_glow.light_energy = 2.5
	_glow.omni_range = 5.0
	_main.arena.add_child(_glow)
	_glow.global_position = COFFIN_AT + Vector3(0, 2.2, 1.0)
	var body := _roster_puppet("digger", COFFIN_AT + Vector3(0, 0.08, 0.05), -1, "sit_up")
	var case := _briefcase_prop()
	case.position = body.position + Vector3(0.0, 1.45, 0.08)
	_shot(COFFIN_AT + Vector3(0, 1.0, 0), 4.0, {"cut": true, "side": 0.4, "tilt": 0.2})
	await _title_card("CHAPTER 4", "REST IN PIECES")
	await _fade_to(0.0, 0.8)
	_sound("gong")
	await _say("ANNOUNCER", "The Gravedigger is cashing in! Cole Carter has to defend the title RIGHT NOW!")
	# He climbs out. Slowly.
	body.pose("idle")
	case.hide()
	_shot(COFFIN_AT + Vector3(0.6, 1.0, 0), 4.0, {"side": 0.4, "tilt": 0.2})
	await _walk_puppet(body, COFFIN_AT + Vector3(1.4, 0, -0.6), 0.6)
	await _fade_to(1.0, 0.3)
	body.position = _mat(880, 40)  # In the ring.
	body.facing = -1
	_shot(body.position + Vector3(0, 1.3, 0), 3.2, {"cut": true, "side": 0.3, "tilt": 0.12})
	await _fade_to(0.0, 0.3)
	body.pose("throat_slash")
	await _say("DIGGER", "Carter... I'm cashing in this briefcase. For YOUR title.")
	await _say("DIGGER", "Tonight... you REST... IN... PIECES.")
	_drop_belt()
	hero.pose_override = ""
	_shot(_at(hero) + Vector3(0, 0.9, 0), 3.2, {"side": -0.4})
	await _say("COLE", "I've been champ for five minutes. You're not taking it.")
	_hide_box()
	body.hide()
	_lights(1.0, 0.8)
	await _fade_to(1.0, 0.5)
	await _title_card("REST IN PIECES", "Pin him or make him tap.")


func _fight_started() -> void:
	if _glow:
		_glow.queue_free()
		_glow = null
	_lights(1.0, 0.0)
	_twist(func(): return foe_falls >= 1, _sits_up, true)


## Down once... and he sits straight back up.
func _sits_up() -> void:
	await _wait(0.6)
	_stand(digger)
	_place(digger, Vector2(700, 40), -1)
	digger.pose_override = "lie_up"
	_place(hero, Vector2(520, 40), 1)
	_lights(0.3, 0.3)
	_shot(_at(digger) + Vector3(0, 0.5, 0), 3.2, {"side": 0.4, "tilt": 0.2})
	await _wait(0.8)
	_sound("gong")
	_main.arena.camera.add_shake(0.6)
	digger.pose_override = "sit_up"
	digger.percent = 0.0
	digger.percent_changed.emit(0.0)
	await _wait(0.5)
	await _say("ANNOUNCER", "HE SAT UP! The Gravedigger SAT RIGHT UP!")
	_hide_box()
	digger.pose_override = "throat_slash"
	await _wait(0.8)
	_lights(1.0, 0.4)


func _outro() -> void:
	_bench(digger)
	_unbench(hero, Vector2(600, 40), 1)
	_hold_up_belt(hero)
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "COLE CARTER BURIED THE GRAVEDIGGER! AND HE'S STILL CHAMPION!")
	_hide_box()
	await _fade_to(1.0, 0.5)
	# Backstage: McMann takes it well.
	var room := _office_scene()
	_drop_belt()
	_bench(hero)
	var boss := _puppet(BOSS_SHEET, room["desk"] + Vector3(-1.6, 0, 0.3), 1)
	_shot(room["desk"] + Vector3(-0.6, 1.3, 0), 4.2, {"cut": true, "tilt": 0.2})
	await _fade_to(0.0, 0.5)
	boss.pose("point")
	await _say("MCMANN", "Fine. If I can't fire him... I'll book him to DEATH.")
	boss.pose("present")
	var binder := StorySets.box(_main.arena, Vector3(0.5, 0.08, 0.36), room["desk"] + Vector3(0.4, 0.94, -0.6), Color(0.1, 0.1, 0.12))
	StorySets.label(binder, "THE GAUNTLET", Vector3(0, 0.05, 0), Color(0.95, 0.8, 0.35), 40).rotation.x = -PI / 2.0
	await _say("MCMANN", "Every week. Somebody worse. Until he QUITS.")
	_hide_box()
	await _wait(0.6)


func _end_card() -> Array:
	return ["CHAPTER 4 COMPLETE", "Still champion. McMann's opened the binder."]
