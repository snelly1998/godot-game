class_name StoryChapter10
extends StoryBout
## Chapter 10, "Sock It to Me": Hell in a Cell (Satan's Shed) with the
## Mangler, who climbs to the roof to dive off it whenever he can.

var mangler: Wrestler


func cast_list() -> Array[Dictionary]:
	return [{"id": "mangler", "character": "mangler", "team": 1, "level": "normal"}]


func match_type() -> String:
	return "shed"


func setup(main: Node) -> void:
	super(main)
	mangler = cast["mangler"]
	falls_to_win = 2


func controls_hint(p1_keys: String) -> String:
	return p1_keys + "     Hell in a Cell: pin him or make him tap, twice. Climb the walls to the roof (and mind the holes)."


func _fight_music() -> String:
	return "theme_mangler"


func _intro() -> void:
	_bench(mangler)
	_unbench(hero, Vector2(460, 20), 1)
	var man := _roster_puppet("mangler", _mat(820, 20), -1, "claw")
	_shot(_mat(640, 20) + Vector3(0, 1.4, 0), 6.5, {"cut": true, "side": 0.3, "tilt": 0.3})
	await _title_card("CHAPTER 10", "SOCK IT TO ME")
	await _fade_to(0.0, 0.6)
	_music("theme_mangler")
	await _say("ANNOUNCER", "The cell is lowered! There's no way out of Satan's Shed!")
	_shot(man.position + Vector3(0, 1.2, 0), 3.2, {"side": -0.3, "tilt": 0.15})
	await _say("MANGLER", "Hell in a Cell, Cole. Just you, me... and twenty feet of steel.")
	await _say("MANGLER", "Have a nice day!")
	_hide_box()
	man.hide()
	await _fade_to(1.0, 0.4)
	await _title_card("HELL IN A CELL", "Pin him or make him tap. Twice.")


func _outro() -> void:
	_bench(mangler)
	_unbench(hero, Vector2(520, 30), 1)
	_hold_up_belt(hero)
	_pop()
	_shot(_at(hero) + Vector3(0, 1.1, 0), 3.8, {"cut": true, "side": 0.5, "tilt": 0.18})
	await _say("ANNOUNCER", "Carter survived the Cell!")
	_hide_box()
	# The medics wheel the Mangler out.
	var bed := StorySets.stretcher(_main.arena, _mat(800, 60))
	var man := _roster_puppet("mangler", _mat(800, 60) + Vector3(0, 0.85, 0), -1, "lie_up")
	var medic := _puppet(REF_SHEET, _mat(920, 60), -1)
	medic.modulate = Color(0.8, 1.0, 0.85)
	_shot(_mat(820, 60) + Vector3(0, 1.0, 0), 4.0, {"side": -0.3, "tilt": 0.2})
	await _wait(0.8)
	await _say("ANNOUNCER", "They're stretchering the Mangler out!")
	_hide_box()
	if not _skipping:
		var tween := create_tween().set_parallel()
		tween.tween_property(bed, "position", bed.position + Vector3(3.0, 0, 0), 2.0)
		tween.tween_property(man, "position", man.position + Vector3(3.0, 0, 0), 2.0)
		tween.tween_property(medic, "position", medic.position + Vector3(3.0, 0, 0), 2.0)
	await _wait(2.0)


func _end_card() -> Array:
	return ["CHAPTER 10 COMPLETE", "Next week: a ladder match with Switchblade Santos."]
