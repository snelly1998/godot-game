class_name StoryChapter17
extends StoryBout
## Chapter 17, "Lights, Camera, Boulder": the Boulder is shooting an action
## movie backstage and stays in character the whole time. A Backstage Brawl
## on the set: crates, a prop car, a craft services table. Partway in,
## Dazzlin' Duke comes through the set and elbow drops Cole off a crate.

const DUKE_CRATE := Vector2(1060.0, -320.0)   ## (x, depth) of the crate he dives off.

var boulder: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "boulder", "character": "boulder", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "backstage"


func hero_sheet() -> String:
	return HERO["sheet"]  # Street clothes.


## The set: crates to go through, a prop car to stand on, the craft
## services table, and things lying about.
func build_venue(floor_y: float) -> bool:
	_main._add_prop("crate", Vector2(DUKE_CRATE.x, floor_y - 90.0), Vector2(90.0, 90.0), DUKE_CRATE.y, 90.0, true)
	_main._add_prop("crate", Vector2(930.0, floor_y - 80.0), Vector2(80.0, 80.0), -340.0, 80.0, true)
	_main._add_prop("car", Vector2(380.0, floor_y - 120.0), Vector2(280.0, 120.0), -280.0, 140.0, false)
	var start := {Item.Kind.TABLE: [700.0, -230.0], Item.Kind.CHAIR: [560.0, 120.0], Item.Kind.KENDO: [880.0, 220.0],
			Item.Kind.TRASH_CAN: [260.0, 160.0]}
	for kind in start:
		_main.spawn_item(kind, Vector2(start[kind][0], floor_y - 5.0), start[kind][1])
	return true


func _build_set() -> void:
	StorySets.movie_set(_main.arena, _mat(0, 0).y)


func setup(main: Node) -> void:
	super(main)
	boulder = cast["boulder"]
	falls_to_lose = 2


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Backstage Brawl: pin him or make him tap. Use the set."


func _fight_music() -> String:
	return "theme_boulder"


func _intro() -> void:
	_unbench(boulder, Vector2(640, -200), 1)
	_bench(hero)
	boulder.pose_override = "point"
	_shot(_at(boulder) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "tilt": 0.15})
	await _title_card("CHAPTER 17", "LIGHTS, CAMERA, BOULDER")
	await _fade_to(0.0, 0.6)
	await _say("DIRECTOR", "Rolling... and ACTION!")
	await _say("BOULDER", "Whoever you are out there... it doesn't MATTER who you are!")
	_hide_box()
	# Cole walks onto the set.
	_unbench(hero, Vector2(160, 60), 1)
	_walk(hero, Vector2(420, 20))
	_shot(_between(hero, boulder) + Vector3(0, 1.0, 0), 5.2, {"side": 0.2, "tilt": 0.18})
	await _until_arrived(hero, 3.0)
	_face_each_other(hero, boulder)
	boulder.pose_override = "point"
	await _say("BOULDER", "Carter. You just walked into the wrong scene.")
	hero.pose_override = "point"
	await _say("COLE", "Then let's shoot it.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	await _title_card("BACKSTAGE BRAWL", "On the movie set. Pin him or make him tap.")


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 20), 1], "boulder": [Vector2(820, 20), -1]}


func _fight_started() -> void:
	_twist(func(): return fight_time > 25.0 or boulder.percent >= 80.0 or hero.percent >= 90.0, _duke_drops_in, true)


func _duke_drops_in() -> void:
	_stand(hero)
	_stand(boulder)
	var floor_y: float = _floor_y
	_place(hero, Vector2(DUKE_CRATE.x - 120.0, DUKE_CRATE.y + 60.0), 1)
	_place(boulder, Vector2(DUKE_CRATE.x - 360.0, DUKE_CRATE.y + 160.0), 1)
	boulder.pose_override = "hurt"
	var top := Arena.to_3d(Vector2(DUKE_CRATE.x, floor_y - 90.0), DUKE_CRATE.y)
	var duke := _roster_puppet("duke", top, -1, "point_up")
	_music("theme_duke")
	_shot(_between_points(top, _at(hero)) + Vector3(0, 1.0, 0), 4.8, {"cut": true, "side": 0.3, "tilt": 0.15})
	await _say("DUKE", "OHHH YEAHHH!")
	_hide_box()
	# Off the crate, elbow first.
	duke.pose("elbow_drop")
	var land := _at(hero) + Vector3(0.1, 0, 0)
	var dive := create_tween()
	dive.tween_property(duke, "position", land + Vector3(0, 0.3, 0), 0.05 if _skipping else 0.45)
	await dive.finished
	await _hit(duke, hero, "elbow_drop", 18.0)
	_main._show_message("ELBOW DROP!", 1.0)
	await _say("ANNOUNCER", "Dazzlin' Duke! Off the crate, right onto Carter!")
	_hide_box()
	duke.pose("idle")
	await _walk_puppet(duke, _mat(1400, 100), 2.4)
	duke.hide()
	_music("theme_boulder")


func _between_points(a: Vector3, b: Vector3) -> Vector3:
	return (a + b) / 2.0


func _outro() -> void:
	_stand(boulder)
	_place(boulder, Vector2(760, 20), -1)
	boulder.pose_override = "lie_up"
	_place(hero, Vector2(620, 20), 1)
	hero.pose_override = "point"
	_shot(_mat(690, 20) + Vector3(0, 0.9, 0), 4.0, {"cut": true, "side": 0.3, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter puts the Boulder down, on his own movie set!")
	hero.pose_override = "idle"
	await _say("COLE", "Duke! You want me? Next week. You and me.")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 17 COMPLETE", "Next week: Dazzlin' Duke."]
