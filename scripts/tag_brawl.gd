class_name TagBrawl
extends Node
## Tag team: when the fight spills out of the ring, the partners on the
## apron hop down and brawl too. Once the legal men are both back in the
## ring, the brawlers head back to their corners (see Wrestler.join_brawl()
## and end_brawl()). main.gd adds one in a tag match.
##
## And when a partner climbs into the ring when they're not legal
## (Wrestler.storm_in()), the ref goes over to scold them, and sometimes the
## other team's partner comes in after them (OTHER_JOINS).

const SPILL_TIME := 1.0      ## A legal man's been out on the floor this long: here come the partners.
const BACK_IN_TIME := 1.2    ## Both legal men back in the ring this long: brawl's over.
const MAX_BRAWL := 15.0      ## ...or after this long anyway.
const COOLDOWN := 15.0       ## Seconds before the next brawl can start.
const OTHER_JOINS := 0.4     ## A partner stormed in: the other team's partner comes in too.
const JOIN_DELAY := 0.7      ## ...this long after.

var main: Node
var active: bool = false
var _out_for := 0.0
var _in_for := 0.0
var _brawl_time := 0.0
var _cooldown := 0.0
var other_joins := OTHER_JOINS


func _init(match_node: Node = null) -> void:
	main = match_node


func _physics_process(delta: float) -> void:
	if not main._started or main.ring == null:
		return
	_cooldown -= delta
	var spilled := false
	for w: Wrestler in _legal():
		if _outside(w):
			spilled = true
	if not active:
		_out_for = _out_for + delta if spilled else 0.0
		if _out_for >= SPILL_TIME and _cooldown <= 0.0:
			_start()
		return
	_brawl_time += delta
	_in_for = 0.0 if spilled else _in_for + delta
	if _in_for >= BACK_IN_TIME or _brawl_time >= MAX_BRAWL:
		_finish()


## Everyone fighting for their team right now (not on the apron, not brawling).
func _legal() -> Array[Wrestler]:
	var list: Array[Wrestler] = []
	for w: Wrestler in main.wrestlers:
		if is_instance_valid(w) and w.partner and w.is_in_play() and not w.brawling:
			list.append(w)
	return list


## Down on the floor, outside the ring.
func _outside(w: Wrestler) -> bool:
	var ring: StageBlock = main.ring
	return not ring.covers(w.global_position.x, w.depth) or w.global_position.y > ring.global_position.y + 20.0


func _start() -> void:
	var joined := 0
	for w: Wrestler in main.wrestlers:
		if is_instance_valid(w) and w.state == Wrestler.State.APRON and w.partner and w.partner.is_in_play():
			w.join_brawl()
			joined += 1
	if joined == 0:
		_cooldown = COOLDOWN
		return
	active = true
	_in_for = 0.0
	_brawl_time = 0.0
	main.arena.cheer()
	main._show_message("THE PARTNERS ARE IN IT!", 1.0)


## `w` climbed into the ring off the apron: the crowd loves it, and maybe the
## other team's partner won't stand for it either.
func stormed_in(w: Wrestler) -> void:
	main.arena.cheer()
	if randf() >= other_joins:
		return
	await get_tree().create_timer(JOIN_DELAY, false).timeout
	for other: Wrestler in main.wrestlers:
		if is_instance_valid(other) and other.state == Wrestler.State.APRON and other.is_foe(w) \
				and other.partner and other.partner.is_in_play() and is_instance_valid(w) and w.brawling:
			other.storm_in()
			main._show_message("HERE COMES %s TOO!" % main._display_name(other), 0.9)


func _finish() -> void:
	active = false
	_out_for = 0.0
	_cooldown = COOLDOWN
	for w: Wrestler in main.wrestlers:
		if is_instance_valid(w) and w.brawling:
			w.end_brawl()
