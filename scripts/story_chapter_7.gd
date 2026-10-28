class_name StoryChapter7
extends StoryBout
## Chapter 7, "Snake Eyes": Silas the Serpent, with a snake bag at ringside.
## If Silas wins a fall, he drops the python on Cole. Halfway through, Wee
## Clover pops out from under the ring and trips Cole: payback for chapter 5.

const BAG_AT := Vector2(1090.0, 330.0)  ## The snake bag, on the floor (x, depth).

var silas: Wrestler
var _bag: Node3D


func cast_list() -> Array[Dictionary]:
	return [{"id": "silas", "character": "silas", "team": 1, "level": "normal"}]


func setup(main: Node) -> void:
	super(main)
	silas = cast["silas"]
	falls_to_win = 1


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Pin him or make him tap, twice. Don't let him win a fall: there's a snake in that bag."


func _fight_music() -> String:
	return "theme_silas"


func _build_set() -> void:
	_bag = StorySets.snake_bag(_main.arena, _floor_at(BAG_AT.x, BAG_AT.y))


func _intro() -> void:
	_bench(silas)
	_unbench(hero, Vector2(500, 30), 1)
	_lights(0.2, 0.0)
	var snake := _roster_puppet("silas", _mat(820, 20), -1, "shush")
	var spot := OmniLight3D.new()
	spot.light_color = Color(0.7, 1.0, 0.7)
	spot.light_energy = 2.0
	spot.omni_range = 3.0
	_main.arena.add_child(spot)
	spot.global_position = snake.position + Vector3(0, 2.0, 0.8)
	_shot(snake.position + Vector3(0, 1.2, 0), 3.2, {"cut": true, "side": -0.3, "tilt": 0.15})
	await _title_card("CHAPTER 7", "SNAKE EYES")
	await _fade_to(0.0, 0.6)
	_music("theme_silas")
	await _say("SILAS", "Carter... trust is a funny thing.")
	await _say("SILAS", "You never hear the snake... until it BITES.")
	_hide_box()
	_shot(_floor_at(BAG_AT.x, BAG_AT.y) + Vector3(0, 0.6, 0), 2.4, {"side": -0.4, "tilt": 0.2})
	await _wait(1.0)
	_main.arena.camera.add_shake(0.15)  # Something in the bag moved.
	await _wait(0.8)
	_lights(1.0, 0.6)
	spot.queue_free()
	snake.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("SNAKE EYES", "Pin him or make him tap.")


func _fight_started() -> void:
	_twist(func(): return our_falls >= 1, _the_python)
	_twist(func(): return foe_falls >= 1 or silas.percent >= 70.0, _clover_trips, true)


## Silas won a fall: out comes the python, dropped on Cole.
func _the_python() -> void:
	await _wait(0.6)
	_stand(hero)
	_stand(silas)
	_place(hero, Vector2(1000, 200), 1, FLOOR_Y)
	hero.pose_override = "lie_up"
	_place(silas, Vector2(BAG_AT.x, BAG_AT.y - 40.0), -1, FLOOR_Y)
	silas.pose_override = "present"
	_shot(_at(hero) + Vector3(0.4, 0.6, 0), 3.4, {"cut": true, "side": 0.4, "tilt": 0.25})
	await _say("ANNOUNCER", "He's got the bag... NO! NOT THE SNAKE!")
	_hide_box()
	var python := StorySets.python(_main.arena, _at(hero) + Vector3(0, 0.25, 0.05))
	hero.percent += 20.0
	hero.percent_changed.emit(hero.percent)
	hero.pose_override = "hurt"
	_main.arena.camera.add_shake(0.4)
	_main._show_message("THE PYTHON!", 1.0)
	await _wait(1.6)
	python.queue_free()
	_place(hero, Vector2(1000, 200), 1, FLOOR_Y)


## From under the ring: Wee Clover, and a trip.
func _clover_trips() -> void:
	_stand(hero)
	_stand(silas)
	var at := Vector2(clampf(hero.global_position.x, 380.0, 900.0), 40.0)
	_place(hero, at, 1)
	_place(silas, at + Vector2(260, 0), -1)
	# Out from under the apron, and in under the bottom rope.
	var wx := clampf(at.x - 300.0, 330.0, 880.0)
	var wee := _roster_puppet("clover", _floor_at(wx, 230.0), 1, "crouch")  # Under the ring, out of sight.
	_shot(_at(hero) + Vector3(-1.0, 0.6, 0), 4.0, {"cut": true, "side": 0.4, "tilt": 0.2})
	if not _skipping:
		create_tween().tween_property(wee, "position", _floor_at(wx, 350.0), 0.35)
		await _wait(0.4)
	wee.position = _floor_at(wx, 350.0)
	await _walk_puppet(wee, _mat(wx + 40.0, 240.0), 4.0)
	await _walk_puppet(wee, _mat(at.x - 60.0, 40.0), 4.0)
	wee.pose("leg_sweep")
	_sound("hit_medium_1")
	_floor(hero, 6.0, Vector2(-80.0, -160.0))
	_main._show_message("WEE CLOVER!", 1.0)
	await _say("ANNOUNCER", "Wee Clover tripped him from under the ring!")
	_hide_box()
	wee.pose("jig")
	await _wait(0.5)
	# Back out under the ropes, and under the ring again.
	await _walk_puppet(wee, _floor_at(wx, 350.0), 3.0)
	wee.pose("crouch")
	if not _skipping:
		create_tween().tween_property(wee, "position", _floor_at(wx, 230.0), 0.35)
		await _wait(0.4)
	wee.hide()

func _outro() -> void:
	_bench(silas)
	_unbench(hero, Vector2(600, 40), 1)
	_hold_up_belt(hero)
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter beats the Serpent! And the bag stays shut!")
	_hide_box()
	await _wait(0.8)


func _end_card() -> Array:
	return ["CHAPTER 7 COMPLETE", "Next week: Dandy Rex Royal."]
