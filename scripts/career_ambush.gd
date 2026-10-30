class_name CareerAmbush
extends Node
## Career storylines: some beats have you run in on somebody else's match
## (Career.card "ambush": who you're after). They're in the ring with
## someone else (foes[1]) and you're in the back. Press Taunt (or wait) and
## you come out to your music, the referee throws the match out, the other
## guy clears off, and it's you and them. Lay them out (LAY_OUT % of damage)
## before BRAWL_TIME runs out, or they fight you off.
##
## main.gd adds this node in a career ambush, in place of the usual run-ins
## and count-outs.

const READY_AFTER := 4.0             ## Seconds into their match before you can come out.
const AUTO_AFTER := 25.0             ## You come out on your own by then.
const BRAWL_TIME := 45.0             ## How long you get to lay them out.
const LAY_OUT := 30.0                ## The damage (in %) that lays them out.
const LEAVE_TIME := 8.0              ## The other guy's gone by then, one way or another.

var main: Node
var you: Wrestler
var target: Wrestler                 ## Who you're after.
var other: Wrestler                  ## Who they were wrestling.
var ran_in := false
var _wait := 0.0
var _brawl_left := BRAWL_TIME
var _target_start := 0.0
var _exit_x := 0.0
var _leave_left := LEAVE_TIME
var _done := false
var _hint_shown := false


func setup(the_main: Node) -> void:
	main = the_main
	you = main.wrestlers[0]
	target = main.wrestlers[1] if main.wrestlers.size() > 1 else null
	other = main.wrestlers[2] if main.wrestlers.size() > 2 else null
	for w: Wrestler in main.wrestlers:
		w.pins_allowed = false  # Nobody's winning this one.
	_hide(you)


## Out of the picture until it's time (or for good, for the other guy).
func _hide(w: Wrestler) -> void:
	w.state = Wrestler.State.OUT
	w.can_act = false
	w.velocity = Vector2.ZERO
	w.depth_velocity = 0.0
	w.global_position = Vector2(-2000.0, 0.0)
	if main.arena and main.arena.camera:
		main.arena.camera.wrestlers.erase(w)


func _process(delta: float) -> void:
	if _done or main._game_over:
		return
	if not ran_in:
		if you.state != Wrestler.State.OUT:
			_hide(you)  # (The countdown let everybody go.)
		you.can_act = false
		if not main._started:
			return
		_wait += delta
		if _wait >= 0.7 and not _hint_shown:
			_hint_shown = true
			main._show_message(waiting_text())  # (Stays up until you're out.)
		if _wait >= AUTO_AFTER or (_wait >= READY_AFTER and _pressed()):
			run_in()
		return
	_leaving(delta)
	if target == null or target.percent - _target_start >= LAY_OUT:
		_finish(true)
		return
	_brawl_left -= delta
	if _brawl_left <= 0.0:
		_finish(false)


func _pressed() -> bool:
	for action in ["taunt", "attack", "grab"]:
		var a: String = you.player_prefix + action
		if InputMap.has_action(a) and Input.is_action_just_pressed(a):
			return true
	return false


## The hint on screen while you wait in the back.
func waiting_text() -> String:
	return "%s is in the ring. Press Taunt to run in!" % Career.tag_of(target.character if target else "")


## Out you come: to the barricade, music up, and the other guy goes.
func run_in() -> void:
	if ran_in:
		return
	ran_in = true
	var side := [-1.0, 1.0].pick_random() as float
	var floor_node: Node2D = main.get_node("Gameplay/Floor")
	you.global_position = Vector2(640.0 + side * (Wrestler.BARRICADE_X - 60.0), floor_node.global_position.y)
	you.respawn_position = you.global_position
	you.start_facing = -int(side)
	you.facing = you.start_facing
	you.state = Wrestler.State.NORMAL
	you.can_act = true
	you._invincible_left = 1.0
	main.arena.camera.wrestlers.append(you)
	_target_start = target.percent if target else 0.0
	main._show_message("%s RUNS IN!\nLay out %s before the time runs out" % [Career.tag_of(you.character).to_upper(),
			Career.tag_of(target.character if target else "")], 3.0)
	main.arena.cheer()
	var audio := main.get_node_or_null("/root/Audio")
	if audio:
		audio.play_music(Roster.theme(you.character), 0.0)
		audio.crowd("pop")
	if other and other.state != Wrestler.State.OUT:
		_exit_x = 640.0 - side * (Wrestler.BARRICADE_X - 60.0)  # Out the other way.
		var b := Interference.Leaving.new("normal")
		b.exit_x = _exit_x
		other.brain = b
		other.team = Interference.AGAINST_EVERYONE + 1  # Nobody's business now.
	if target and target.brain:
		target.brain.match_type = "standard"


## The other guy heads for the back.
func _leaving(delta: float) -> void:
	if other == null or other.state == Wrestler.State.OUT:
		return
	_leave_left -= delta
	if absf(other.global_position.x - _exit_x) < 40.0 or _leave_left <= 0.0:
		_hide(other)


func _finish(won: bool) -> void:
	_done = true
	main._end_match(you if won else target, "AMBUSH" if won else "FOUGHT OFF")
