class_name StoryChapter21
extends StoryBout
## Chapter 21, "You're Fired": with 51% of the company, Cole is technically
## McMann's boss. McMann challenges him to a fight in his office: a
## Backstage Brawl through the desk and the trophy shelf. Security pile in
## partway through. McMann loses and books the Rasslemadness Royale.

var mcmann: Wrestler
var guards: Array[Wrestler] = []


func cast_list() -> Array[Dictionary]:
	return [{"id": "mcmann", "character": "mcmann", "team": 1, "level": "normal"},
			{"id": "guard_a", "sheet": "res://art/thug_tank.png", "tag": "SECURITY", "team": 1, "level": "easy",
				"bench": true, "tint": Color(0.45, 0.45, 0.5)},
			{"id": "guard_b", "sheet": "res://art/thug_mouse.png", "tag": "SECURITY", "team": 1, "level": "easy",
				"bench": true, "tint": Color(0.45, 0.45, 0.5)}]


func match_type() -> String:
	return "backstage"


func hero_sheet() -> String:
	return HERO["sheet"]


## McMann's office: his desk, the trophy shelf, a filing cabinet, and
## things to hit him with.
func build_venue(floor_y: float) -> bool:
	_main._add_prop("desk", Vector2(700.0, floor_y - 80.0), Vector2(220.0, 80.0), -250.0, 110.0, true)
	_main._add_prop("crate", Vector2(1080.0, floor_y - 150.0), Vector2(90.0, 150.0), -330.0, 70.0, true)
	_main._add_prop("road_case", Vector2(220.0, floor_y - 110.0), Vector2(100.0, 110.0), -320.0, 80.0, false)
	var start := {Item.Kind.CHAIR: [560.0, 120.0], Item.Kind.TRASH_CAN: [880.0, 200.0], Item.Kind.EXTINGUISHER: [300.0, 60.0]}
	for kind in start:
		_main.spawn_item(kind, Vector2(start[kind][0], floor_y - 5.0), start[kind][1])
	return true


func _build_set() -> void:
	var y := _mat(0, 0).y
	StorySets.label(_main.arena, "MR. McMANN", Vector3(0.6, y + 2.6, -3.9), Color(0.95, 0.8, 0.35), 90)
	# The trophy shelf on top of the tall case.
	var shelf := Arena.to_3d(Vector2(1080.0, _floor_y - 150.0), -330.0)
	for i in 3:
		StorySets.box(_main.arena, Vector3(0.12, 0.3, 0.12), shelf + Vector3(-0.25 + i * 0.25, 0.15, 0), Color(0.9, 0.75, 0.3), 0.3)


func setup(main: Node) -> void:
	super(main)
	mcmann = cast["mcmann"]
	guards = [cast["guard_a"], cast["guard_b"]]
	falls_to_lose = 1


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Backstage Brawl in McMann's office: pin him or make him tap."


func _fight_music() -> String:
	return "theme_mcmann"


func _intro() -> void:
	_unbench(mcmann, Vector2(700, -150), 1)
	_bench(hero)
	_music("theme_mcmann")
	_shot(_at(mcmann) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "tilt": 0.15})
	await _title_card("CHAPTER 21", "YOU'RE FIRED")
	await _fade_to(0.0, 0.6)
	_unbench(hero, Vector2(160, 60), 1)
	_walk(hero, Vector2(440, 40))
	_shot(_mat(560, 0) + Vector3(0, 1.0, 0), 5.2, {"side": 0.2, "tilt": 0.18})
	await _until_arrived(hero, 3.0)
	_face_each_other(hero, mcmann)
	mcmann.pose_override = "point"
	await _say("MCMANN", "Fifty-one percent. You think that makes you my BOSS? This is MY office, Carter.")
	hero.pose_override = "point"
	await _say("COLE", "Not for long.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("BACKSTAGE BRAWL", "Through McMann's office. Pin him or make him tap.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 40), 1], "mcmann": [Vector2(820, 40), -1]}


func _fight_started() -> void:
	_twist(func(): return fight_time > 20.0 or mcmann.percent >= 70.0, _security, true)


func _security() -> void:
	_stand(hero)
	_stand(mcmann)
	_place(hero, Vector2(600, 60), 1)
	_place(mcmann, Vector2(760, 60), -1)
	mcmann.pose_override = "point"
	_shot(_mat(760, 40) + Vector3(0, 1.0, 0), 5.0, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _say("MCMANN", "SECURITY!")
	_hide_box()
	_run_in(guards[0], Vector2(1180, 120), -1)
	_run_in(guards[1], Vector2(1200, -60), -1)
	_direct(guards[0])
	_direct(guards[1])
	_walk(guards[0], Vector2(880, 100))
	_walk(guards[1], Vector2(900, -20))
	await _until_arrived(guards[0], 2.0)
	await _say("ANNOUNCER", "McMann's security are piling in!")
	_hide_box()


func _outro() -> void:
	for w in guards:
		_bench(w)
	_stand(mcmann)
	_place(mcmann, Vector2(760, 40), -1)
	mcmann.pose_override = "lie_up"
	_place(hero, Vector2(620, 40), 1)
	hero.pose_override = "point"
	_shot(_mat(690, 40) + Vector3(0, 0.9, 0), 4.0, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _wait(0.6)
	mcmann.pose_override = "sit_up"
	await _say("MCMANN", "Fine. FINE! Rasslemadness. Every wrestler I've got, all at once.")
	await _say("MCMANN", "Win, and you keep the title. Lose, and you're FIRED.")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 21 COMPLETE", "Next: the Rasslemadness Royale."]
