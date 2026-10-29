class_name StoryChapter13
extends StoryBout
## Chapter 13, "Back Alley Beer Bash": Bigsby books Cole against Hard Luck
## Hollis in the back street from chapter 1, no ref, and only one of them gets
## paid this week. Hollis drives in on a beer truck and hoses Bigsby down.
## A street fight: no pins. Knock Hollis down hard and he stays down.

const CLINT_BEATEN := 110.0
const HERO_BEATEN := 150.0
const TRUCK_DEPTH := -90.0           ## Where the truck pulls up: behind the fight, clear of the dumpster.

var clint: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "clint", "character": "clint", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "street"


func walls() -> Variant:
	return StoryChapter1.STREET_WALLS


func hero_sheet() -> String:
	return HERO["sheet"]  # Street clothes.


## The chapter 1 street: the dumpster, two crates, trash cans and a pipe.
func build_venue(floor_y: float) -> bool:
	_main._add_prop("dumpster", Vector2(250.0, floor_y - 110.0), Vector2(150.0, 110.0), -235.0, 90.0, false)
	_main._add_prop("crate", Vector2(1000.0, floor_y - 80.0), Vector2(80.0, 80.0), -255.0, 80.0, true)
	_main._add_prop("crate", Vector2(1085.0, floor_y - 80.0), Vector2(80.0, 80.0), -250.0, 80.0, true)
	var items := [[Item.Kind.TRASH_CAN, 430.0, -230.0], [Item.Kind.TRASH_CAN, 160.0, 200.0], [Item.Kind.PIPE, 900.0, 120.0]]
	for it in items:
		_main.spawn_item(it[0], Vector2(it[1], floor_y - 5.0), it[2])
	return true


func setup(main: Node) -> void:
	super(main)
	clint = cast["clint"]
	falls_to_win = 1
	falls_to_lose = 1
	for w in main.wrestlers:
		w.wall_name = "WALL"


func _build_set() -> void:
	_main.arena.camera.min_distance = 5.0


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Street fight, no ref: no pins. Knock Hollis down hard and he stays down."


func _fight_music() -> String:
	return "theme_clint"


func _intro() -> void:
	_bench(clint)
	_unbench(hero, Vector2(460, 60), 1)
	var boss := _puppet(BOSS_SHEET, _mat(700, 80), -1)
	_shot(_between_points(_at(hero), boss.position) + Vector3(0, 0.9, 0), 4.8, {"cut": true, "side": 0.2, "tilt": 0.2})
	await _title_card("CHAPTER 13", "BACK ALLEY BEER BASH")
	await _fade_to(0.0, 0.6)
	boss.pose("point")
	await _say("BIGSBY", "Remember this alley, Carter? No ref. No rules. You and Hollis, and only ONE of you gets paid this week.")
	_hide_box()
	# A beer truck comes down the road and pulls up at the curb.
	_music("theme_clint")
	var truck := StorySets.beer_truck(_main.arena, _mat(-900, TRUCK_DEPTH))
	_shot(_mat(640, 40) + Vector3(0, 1.4, 0), 7.0, {"side": 0.1, "tilt": 0.22})
	_sound("whoosh_heavy_2")
	var drive := create_tween()
	drive.tween_property(truck, "position", _mat(700, TRUCK_DEPTH), 0.1 if _skipping else 2.2) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await drive.finished
	_main.arena.camera.add_shake(0.3)
	var ice := _roster_puppet("clint", truck.position + Vector3(0.2, 2.4, 0), 1, "toast")
	boss.pose("hurt")
	await _wait(0.5)
	# The hose, right at Bigsby.
	var from := ice.position + Vector3(0.5, 0.9, 0)
	var jet := StorySets.spray(_main.arena, from, (boss.position + Vector3(0, 1.2, 0) - from).normalized())
	jet.emitting = true
	boss.pose("block")
	await _say("ANNOUNCER", "Hard Luck Hollis! He's hosing Bigsby down with BEER!")
	jet.emitting = false
	_hide_box()
	await _walk_puppet(boss, _mat(1300, 120), 3.0)
	boss.hide()
	# Down off the truck and into the alley.
	ice.hide()
	_unbench(clint, Vector2(780, 140), -1)
	_face_each_other(hero, clint)
	_shot(_between(hero, clint) + Vector3(0, 0.9, 0), 4.2, {"cut": true, "side": 0.3, "tilt": 0.18})
	clint.pose_override = "point"
	await _say("HOLLIS", "Only one of us gets paid, Carter. And it ain't you.")
	_hide_box()
	await _fade_to(1.0, 0.4)
	truck.queue_free()
	await _title_card("STREET FIGHT", "No ref, no pins. Knock him down hard and he stays down.")


func _between_points(a: Vector3, b: Vector3) -> Vector3:
	return (a + b) / 2.0


func _spots() -> Dictionary:
	return {"cole": [Vector2(460, 60), 1], "clint": [Vector2(820, 60), -1]}


func _fight_tick() -> void:
	if clint.state == Wrestler.State.KNOCKDOWN and clint._down_on_mat and clint.percent >= CLINT_BEATEN:
		foe_falls += 1
		_main._show_message("HOLLIS IS DOWN!", 1.0)
		_main.arena.camera.add_shake(0.4)
		_check_result()
	elif hero.state == Wrestler.State.KNOCKDOWN and hero._down_on_mat and hero.percent >= HERO_BEATEN:
		our_falls += 1
		_check_result()


func _lost_title() -> String:
	return "HOLLIS GETS PAID"


func _outro() -> void:
	_stand(clint)
	_place(clint, Vector2(760, 80), -1)
	clint.pose_override = "lie_up"
	_place(hero, Vector2(640, 80), 1)
	hero.pose_override = "point"
	_shot(_mat(760, 100) + Vector3(0, 0.8, 0), 4.6, {"cut": true, "side": 0.3, "tilt": 0.2})
	await _wait(0.8)
	# Bigsby, soaked, pays up.
	var boss := _puppet(BOSS_SHEET, _mat(1100, 120), -1)
	await _walk_puppet(boss, _mat(820, 140), 1.6)
	boss.pose("present")
	var envelope := StorySets.box(_main.arena, Vector3(0.26, 0.16, 0.02), boss.position + Vector3(-0.35, 1.0, 0.1),
			Color(0.95, 0.9, 0.75))
	await _say("BIGSBY", "...Fine. Carter gets paid.")
	_hide_box()
	envelope.queue_free()
	hero.pose_override = "idle"
	await _say("BIGSBY", "Enjoy it. Next week the binder's out of strangers.")
	_hide_box()
	await _wait(0.4)


func _end_card() -> Array:
	return ["CHAPTER 13 COMPLETE", "Next week: Golden Gage and Dandy Rex want Carter and Steele."]
