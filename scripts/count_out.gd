class_name CountOut
extends Node
## The referee's count-outs and DQs. In the matches with normal rules
## (TYPES), once a
## wrestler in the match is out on the floor the ref starts counting, one
## number every COUNT_TIME. Get back in the ring before 10 or you lose (a
## fall in an Iron Man). Everyone back inside stops the count, and the next
## time someone goes out he starts again from 1. If everyone's still out at
## 10 the ref won't have a double count-out: he orders them back in and
## starts again. The count waits while a finisher plays out, he's off
## fetching a ladder, or he's distracted (Referee.distracted()).
##
## A distracted ref doesn't see weapon shots either: no DQ.
##
## Disqualification: hit someone with a weapon (swing it, throw it, spray
## the extinguisher in their face) and you lose by DQ (in an Iron Man, a
## fall for them). Tables, ladders and the announce table are fine. The
## first time a player picks a weapon up, they're warned. CPUs leave
## weapons alone here (CpuBrain.no_weapons).
##
## Tag teams: only the legal men count. A partner on the apron isn't
## counted, and nor is one who's come down to brawl (Wrestler "brawling").
##
## main.gd adds one of these (outside story mode and Training) and sets
## Wrestler.pins_in_ring: pins only count in the ring, except in the
## hardcore matches (PINS_ANYWHERE).

const TYPES := ["standard", "tag", "iron", "gauntlet"]  ## (Not Tap Out: only a submission ends that.)
const PINS_ANYWHERE := ["backstage", "shed", "nhb", "chamber", "staple", "barbed", "fca", "hardcore"]
const COUNT_TIME := 1.2   ## Seconds per number of the count.
const COUNT_TO := 10

var main: Node
var count: float = 0.0    ## Seconds the ref's been counting (0: he isn't).
var _label: Label
var _dq_pending: bool = false
var _warned := {}         ## Players told that weapons are a DQ in here.


func setup(match_main: Node) -> void:
	main = match_main
	_label = Label.new()
	_label.position = Vector2(0, 206)
	_label.size = Vector2(1280, 30)
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.add_theme_font_size_override("font_size", 24)
	_label.add_theme_color_override("font_color", Color(1.0, 0.85, 0.3))
	_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_label.add_theme_constant_override("outline_size", 6)
	_label.hide()
	main.get_node("HUD").add_child(_label)
	for w: Wrestler in main.wrestlers:
		_watch(w)
	main.entrant_entered.connect(func(w: Wrestler, _n: int): _watch(w))


func _watch(w: Wrestler) -> void:
	w.weapon_hit.connect(_disqualify.bind(w))
	if w.brain:
		w.brain.no_weapons = true


func _process(delta: float) -> void:
	if not main._started or main._game_over:
		if count > 0.0:
			_stop()
		return
	_warn_players()
	var out := outside()
	if out.is_empty():
		_stop()
		return
	if _waiting():
		if _ref_distracted() and count > 0.0:
			_label.text = "COUNT-OUT: %d  (THE REF IS DISTRACTED!)" % number_now()
		return
	var before := count
	count += delta
	var number := number_now()
	for w: Wrestler in main.wrestlers:
		w.count_out = number if w in out else 0
	_label.text = "COUNT-OUT: %d" % number if number > 0 else "THE REF STARTS THE COUNT..."
	_label.show()
	if number > int(before / COUNT_TIME):
		main.arena.camera.add_shake(0.04)
		if number >= COUNT_TO:
			_ten(out)
		elif number >= 7:
			main._show_message("%d!" % number, 0.6)  # Getting close: big on screen.


## A player's just picked up a weapon: tell them what it'll cost (once).
func _warn_players() -> void:
	for w: Wrestler in main.wrestlers:
		if w.brain == null and w.item and w.item.is_weapon() and not _warned.has(w):
			_warned[w] = true
			main._show_message("HIT THEM WITH THAT AND IT'S A DQ!", 1.2)


## `attacker` hit `victim` with a weapon: disqualified.
func _disqualify(victim: Wrestler, attacker: Wrestler) -> void:
	if _dq_pending or main._game_over or not is_counted(attacker) or not attacker.is_foe(victim):
		return
	if _ref_distracted():
		main._show_message("THE REF DIDN'T SEE IT!", 0.9)
		return
	_dq_pending = true
	main.arena.camera.add_shake(0.3)
	main._show_message("DING DING DING! %s IS DISQUALIFIED!" % main._display_name(attacker), 1.4)
	if main.referee:
		main.referee._call_for_bell("wave")
	await get_tree().create_timer(1.0, false).timeout
	_dq_pending = false
	if main._game_over or not attacker.is_in_play():
		return
	if main.match_type == "iron" and main.rules:
		main.rules._on_fall(victim)
	main._last_fall = "DISQUALIFICATION"
	attacker._lose_stock()


## How far the ref has counted.
func number_now() -> int:
	return int(count / COUNT_TIME)


## The wrestlers the ref is counting: in the match, and off the ring.
func outside() -> Array[Wrestler]:
	var list: Array[Wrestler] = []
	var ring: StageBlock = main.ring
	if ring == null or ring.width <= 0.0:
		return list
	for w: Wrestler in main.wrestlers:
		if is_counted(w) and not on_ring(w):
			list.append(w)
	return list


## In the match right now: not waiting for a tag, not respawning, and not a
## tag partner who's down brawling on the floor.
static func is_counted(w: Wrestler) -> bool:
	return w.is_in_play() and not w.run_in and w.get("brawling") != true


## On the ring (the mat or the apron), or in the air over it.
static func on_ring(w: Wrestler) -> bool:
	var ring := w.ring
	return ring != null and ring.covers(w.global_position.x, w.depth) \
			and w.global_position.y <= ring.global_position.y + 20.0


## The count waits while a finisher (or a signature) plays out, or the ref's
## gone for a ladder.
func _waiting() -> bool:
	for w: Wrestler in main.wrestlers:
		if w.state in [Wrestler.State.FINISHER, Wrestler.State.FINISHED]:
			return true
	return main.referee != null and (main.referee._mode == "ladder" or main.referee.distracted())


func _ref_distracted() -> bool:
	return main.referee != null and main.referee.distracted()


func _stop() -> void:
	count = 0.0
	_label.hide()
	for w: Wrestler in main.wrestlers:
		w.count_out = 0


func _ten(out: Array[Wrestler]) -> void:
	var inside: Array[Wrestler] = []
	for w: Wrestler in main.wrestlers:
		if is_counted(w) and not w in out:
			inside.append(w)
	if inside.is_empty():
		main._show_message("10! THEY'RE BOTH OUT THERE...\nTHE REF WANTS A WINNER: BACK IN THE RING!", 1.6)
		count = 0.0
		return
	_stop()
	main.arena.cheer()
	main._last_fall = "COUNT-OUT"
	var names: Array[String] = []
	for w in out:
		names.append(main._display_name(w))
	main._show_message("10! %s %s COUNTED OUT!" % [" & ".join(names), "IS" if out.size() == 1 else "ARE"], 1.2)
	for w in out:
		var winner: Wrestler = null
		for other in inside:
			if other.is_foe(w):
				winner = other
				break
		if winner == null:
			continue  # (Only their own partner's in there: nobody to win it.)
		if main.match_type == "iron" and main.rules:
			main.rules._on_fall(winner)
		w._lose_stock()
