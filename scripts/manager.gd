class_name Manager
extends Node
## A manager at ringside (who's who is in scripts/managers.gd). They walk out
## behind their wrestler in the entrance, wait on the floor at ringside on
## their man's side of the ring, and every so often get involved:
##
##  - their wrestler's being pinned: up on the apron to distract the ref
##    (no count while he argues), and they do it now and then anyway, so
##    nobody sees what happens behind his back
##  - a weapon slid in under the bottom rope (their own, or a chair)
##  - a cheap shot with what they carry, at whoever's by the ropes or out on
##    the floor near them; a slap from the apron; a trip as they run the ropes
##  - salt in the eyes (Mr. Asama)
##  - banging on the apron, the crowd behind their man: he fires up
##
## The other guy can knock them off the apron, and if the ref turns round and
## catches them cheating he sends them to the back. Like the referee they
## never fight and can't be pinned: gameplay is a spot on the 2D floor (x,
## feet y, depth) and the sprite is a StoryPuppet in the 3D arena.

signal trick(kind: String)  ## Just did one of Managers.TRICKS (tests listen).
signal ejected               ## The ref sent them to the back.

const WALK_SPEED := 190.0        ## Pixels a second, walking round ringside...
const HURRY_SPEED := 420.0       ## ...and getting somewhere in a hurry.
const FLOOR_OUT := 100.0         ## Where they wait: this far out from the side of the ring...
const SLOT_GAP := 110.0          ## ...and a second manager on the same side further along.
const KEEP_CLEAR := 130.0        ## Anyone fighting this close: they get out of the way.
const FIRST_TRICK := Vector2(12.0, 20.0)  ## Seconds into the fight before they get involved...
const TRICK_EVERY := Vector2(9.0, 16.0)   ## ...and between tricks after that.
const SAVE_GAP := 6.0            ## A pin save at most this often.
const SAVE_CHANCE := 0.75        ## Their man's pinned: the chance they jump up on the apron.
const DISTRACT_TIME := 3.2       ## Arguing with the ref.
const APPROACH_TIME := 2.5       ## Can't get there in this long: forget it.
const REACH := 95.0              ## A cheap shot reaches someone this close (in x, from the apron's edge or on the floor).
const REACH_DEPTH := 80.0
const SALT_RANGE := 140.0
const SALT_DAZE := 1.8
const SHOT_DAMAGE := 9.0
const SLAP_DAMAGE := 4.0
const TRIP_DAMAGE := 5.0
const RALLY_FROM := 45.0         ## Their man's toll() before a rally does anything.
const KNOCKED_OFF := 2.6         ## Knocked off the apron: down on the floor this long.
const EJECT_CHANCE := 0.07       ## The ref's looking: the chance he catches them cheating...
const WARNINGS := 2              ## ...after he's let this many go with a warning.
const DQ_WEAPON_CHANCE := 0.35   ## Standard rules (no weapons in the ring): how often they slide one in anyway.
const HOP_TIME := 0.3            ## Up onto the apron (or down).
const ACT_TIME := 0.55           ## How long a trick's pose lasts.
const CHEATS := ["shot", "salt", "trip", "slap", "weapon"]
const POSES := {"shot": "chair_swing", "slap": "jab", "salt": "toss", "trip": "crouch", "weapon": "crouch",
		"rally": "taunt", "distract": "point"}

var main: Node
var id: String
var client: Wrestler             ## Who they came out with.
var against := false             ## Turned on their own man (career): they help the other side.
var puppet: StoryPuppet
var position := Vector2.ZERO     ## Feet, in the 2D gameplay space.
var depth := 0.0
var facing := 1
var mode := "ringside"           ## "escort", "ringside", "approach", "act", "apron", "down", "leaving", "gone".
var has_item := true             ## Still carrying it (Managers "item"): it's slid in once a match.
var tricks_done := 0

var _side := -1.0                ## Their man's side of the ring.
var _slot := 0                   ## Second manager on the same side waits further along.
var _home := Vector2.ZERO        ## Their spot on the floor: x, depth (it moves along to keep clear of a fight).
var _base_z := 0.0               ## Where it starts.
var _timer := 0.0                ## Until the next trick.
var _save_left := 0.0
var _warnings := 0               ## Times the ref's caught them and let it go (WARNINGS).
var _act := ""
var _act_left := 0.0
var _act_target: Wrestler = null
var _approach_left := 0.0
var _hop_left := 0.0
var _hop_from := 0.0
var _down_left := 0.0
var _floor_y := 620.0
var _celebrate := ""
var _escort_started := false


func _init(match_node: Node = null, manager_id: String = "", for_wrestler: Wrestler = null, slot := 0) -> void:
	main = match_node
	id = manager_id
	client = for_wrestler
	_slot = slot


func _ready() -> void:
	_floor_y = main.get_node("Gameplay/Floor").global_position.y
	puppet = StoryPuppet.new(Managers.sheet(id))
	puppet.shaded = false  # Lit like the wrestlers, so dark suits don't vanish at ringside.
	main.arena.add_child(puppet)
	has_item = int(Managers.info(id)["item"]) >= 0
	_side = -1.0 if client.global_position.x < main.ring.global_position.x else 1.0
	_base_z = main.ring.depth_center + 40.0 - _slot * SLOT_GAP
	_home = Vector2(_edge_x() + _side * FLOOR_OUT, _base_z)
	position = Vector2(_home.x, _floor_y)
	depth = _home.y
	facing = -int(_side)
	_timer = randf_range(FIRST_TRICK.x, FIRST_TRICK.y)
	main.match_ended.connect(_on_match_ended)
	_place()


func _physics_process(delta: float) -> void:
	if mode == "gone":
		return
	_save_left = maxf(_save_left - delta, 0.0)
	match mode:
		"escort": _escort(delta)
		"ringside": _wait(delta)
		"approach": _approach(delta)
		"act": _acting(delta)
		"apron": _on_apron(delta)
		"down": _lying(delta)
		"leaving": _leave(delta)
	_place()


# ------------------------------------------------------------ the entrance

## Walking out behind their man: a step behind down the runway and round
## to the ring, then they wait at ringside while he climbs in.
func _escort(delta: float) -> void:
	if not is_instance_valid(main.entrance):
		# The entrances are over (or skipped): straight to their spot.
		if Vector2(position.x - _home.x, depth - _home.y).length() > 200.0:
			position = Vector2(_home.x, _floor_y)
			depth = _home.y
		mode = "ringside"
		return
	puppet.visible = client.state != Wrestler.State.OUT
	if not puppet.visible:
		_escort_started = false
		return
	var behind := Vector3(client.global_position.x - client.facing * 50.0, client.global_position.y, client.depth - 34.0)
	var to := Vector3(_home.x, _floor_y, _home.y)
	if client.depth < main.arena.gate_depth() + 30.0:
		behind = Vector3(client.global_position.x - 20.0, client.global_position.y, client.depth - 55.0)  # On the runway.
		to = behind
	elif absf(client.global_position.y - _floor_y) < 3.0:
		to = behind
	if not _escort_started:
		_escort_started = true  # They come out of the tunnel together.
		position = Vector2(behind.x, behind.y)
		depth = behind.z
	_walk_to(to, maxf(WALK_SPEED, Vector2(to.x - position.x, to.z - depth).length() * 4.0), delta)
	position.y = to.y if to == behind else _floor_y


# ------------------------------------------------------------ at ringside

func _wait(delta: float) -> void:
	if is_instance_valid(main.entrance) and not main._started:
		mode = "escort"  # Walking out with him.
		return
	puppet.visible = true
	_keep_clear()
	_walk_to(Vector3(_home.x, _floor_y, _home.y), WALK_SPEED, delta)
	if not _can_act():
		return
	_timer -= delta
	var ally := _ally()
	if ally and ally.state == Wrestler.State.PINNED and main.referee and _save_left <= 0.0 \
			and not main.referee.distracted() and not against:
		_save_left = SAVE_GAP
		if randf() < SAVE_CHANCE:
			_start("distract", null)  # "Ref! Ref! Look over here!"
			return
	if _timer <= 0.0:
		_timer = randf_range(TRICK_EVERY.x, TRICK_EVERY.y)
		_pick_trick()


## Pick something from their bag of tricks that makes sense right now.
func _pick_trick() -> void:
	var options: Array = (Managers.info(id)["tricks"] as Array).duplicate()
	options.shuffle()
	# A weapon shot's a DQ here, so nothing gets dropped in the ring (main.gd):
	# the manager slides one in now and then, and always when the ref's busy.
	if main.count_out != null and options.has("weapon") and _allowed("weapon") \
			and ((main.referee and main.referee.distracted()) or randf() < DQ_WEAPON_CHANCE):
		_start("weapon", null)
		return
	for kind: String in options:
		var target := _target_for(kind)
		if kind in ["shot", "salt", "trip", "slap"] and target == null:
			continue
		if not _allowed(kind):
			continue
		_start(kind, target)
		return


func _allowed(kind: String) -> bool:
	var ally := _ally()
	var caged: bool = main.match_type in ["cage", "shed"]  # Can't get at anyone through the steel.
	match kind:
		"distract":
			return main.referee != null and not main.referee.distracted() and not against
		"weapon":
			return not caged and ally != null and ally.item == null and ally.is_in_play() \
					and (has_item or int(Managers.info(id)["item"]) == Item.Kind.CHAIR or main.count_out != null)
		"shot":
			return not caged and has_item
		"salt", "trip", "slap":
			return not caged
		"rally":
			return ally != null and ally.toll() >= RALLY_FROM and not ally.is_fired_up() and not against
	return false


## Who a trick would hit: someone on the other side, close enough.
func _target_for(kind: String) -> Wrestler:
	if not kind in ["shot", "salt", "trip", "slap"]:
		return null
	var best: Wrestler = null
	var best_d := INF
	for w in _victims():
		if not w.can_be_dazed():
			continue
		var in_ring: bool = main.ring.inside_ropes(w.global_position.x, w.depth)
		var by_ropes: bool = in_ring and absf(w.global_position.x - _edge_x()) < Wrestler.ROPE_REACH + StageBlock.ROPE_INSET + 20.0
		var on_floor := not in_ring and absf(w.global_position.y - _floor_y) < 6.0 \
				and Vector2(w.global_position.x - position.x, w.depth - depth).length() < 320.0
		match kind:
			"slap", "trip":
				if not by_ropes or (kind == "trip" and w.state != Wrestler.State.RUNNING and w.state != Wrestler.State.NORMAL):
					continue
			"shot":
				if not (by_ropes or on_floor):
					continue
			"salt":
				if not (on_floor or by_ropes):
					continue
		var d := absf(w.depth - depth) + absf(w.global_position.x - position.x) * 0.5
		if d < best_d:
			best_d = d
			best = w
	return best


func _start(kind: String, target: Wrestler) -> void:
	_act = kind
	_act_target = target
	_approach_left = APPROACH_TIME
	mode = "approach"


# ------------------------------------------------------------ doing it

func _approach(delta: float) -> void:
	_approach_left -= delta
	if not _can_act() or _approach_left <= 0.0 or (_act_target and not _act_target.can_be_dazed() \
			and _act_target.state != Wrestler.State.DIZZY):
		_back_to_ringside()
		return
	var to := _act_spot()
	if _act in ["distract", "slap"]:
		# Up onto the apron first: walk to the edge, then hop up.
		if absf(position.y - _floor_y) < 1.0 and _hop_left <= 0.0 \
				and not _walk_to(Vector3(_lane_x(), _floor_y, to.z), HURRY_SPEED, delta):
			return
		if _hop_left <= 0.0 and absf(position.y - main.ring.global_position.y) > 1.0:
			_hop(true)
		if _hop_left > 0.0:
			_hopping(delta, Vector3(to.x, main.ring.global_position.y, to.z))
			return
	elif not _walk_to(to, HURRY_SPEED, delta):
		return
	mode = "act"
	_act_left = ACT_TIME
	facing = -int(_side) if _act_target == null else (1 if _act_target.global_position.x > position.x else -1)
	puppet.stop()
	puppet.pose(POSES.get(_act, "point"))
	if _act == "distract":
		main.referee.distract(position.x, depth, DISTRACT_TIME)
		_say("%s HAS THE REF DISTRACTED!" % Managers.tag_of(id))
		mode = "apron"
		_act_left = DISTRACT_TIME
		_did(_act)
	elif _act == "rally":
		_do_rally()


## Where to stand for the trick: x, feet y, depth.
func _act_spot() -> Vector3:
	var t := _act_target
	var ally := _ally()
	match _act:
		"distract":
			return Vector3(_edge_x(), main.ring.global_position.y, _along(depth))
		"rally", "weapon":  # Banging on the apron (or sliding it in) by their man.
			return Vector3(_lane_x(), _floor_y, _along(ally.depth if ally else depth))
		"slap":
			return Vector3(_edge_x(), main.ring.global_position.y, _along(t.depth))
	# Shot, salt, trip: on the floor by the apron next to them, or beside them out on the floor.
	if main.ring.inside_ropes(t.global_position.x, t.depth):
		return Vector3(_lane_x(), _floor_y, _along(t.depth))
	var from := -1.0 if position.x < t.global_position.x else 1.0
	return Vector3(t.global_position.x + from * 55.0, _floor_y, t.depth)


func _acting(delta: float) -> void:
	_act_left -= delta
	if _act_left > ACT_TIME * 0.5 or _act == "":
		return
	var kind := _act
	_act = ""  # It lands halfway through the pose.
	match kind:
		"shot": _land(SHOT_DAMAGE, false, "%s WITH A CHEAP SHOT!" % Managers.tag_of(id))
		"trip": _land(TRIP_DAMAGE, true, "%s TRIPS HIM UP!" % Managers.tag_of(id))
		"slap": _land(SLAP_DAMAGE, false, "%s SLAPS HIM!" % Managers.tag_of(id))
		"salt": _throw_salt()
		"weapon": _slide_weapon()
	await get_tree().create_timer(ACT_TIME * 0.5, false).timeout
	if mode == "act":
		_back_to_ringside()


func _on_apron(delta: float) -> void:
	_act_left -= delta
	if _hop_left > 0.0:
		_hopping(delta, Vector3(_lane_x(), _floor_y, depth))
		if _hop_left <= 0.0:
			mode = "ringside"
		return
	if _knocked_off():
		return
	puppet.pose("point" if fmod(_act_left, 0.8) < 0.5 else "taunt")  # Yelling at the ref.
	if _act_left <= 0.0:
		if main.referee:
			main.referee.stop_distraction()
		_hop(false)


## A hit from the apron or the floor: lands if they're still in reach.
func _land(damage: float, down: bool, text: String) -> void:
	var t := _act_target
	if t == null or not is_instance_valid(t):
		return
	var close := absf(t.depth - depth) < REACH_DEPTH and absf(t.global_position.x - position.x) < REACH + 30.0
	if close and t.cheap_shot(damage, position.x, down):
		_say(text)
		_did("shot" if damage == SHOT_DAMAGE else ("trip" if down else "slap"))
		_caught()


func _throw_salt() -> void:
	var t := _act_target
	if t and absf(t.depth - depth) < REACH_DEPTH * 1.4 and absf(t.global_position.x - position.x) < SALT_RANGE + 40.0 \
			and t.blind(SALT_DAZE, facing * 40.0):
		main.arena.puff_cloud(position + Vector2(facing * 20.0, -60.0), depth, facing)  # A handful of white, in their face.
		_say("SALT IN THE EYES!")
		_did("salt")
		_caught()


func _slide_weapon() -> void:
	var kind: int = int(Managers.info(id)["item"])
	if not has_item:
		kind = Item.Kind.CHAIR
	var where := Vector2(_edge_x() - _side * 45.0, main.ring.global_position.y - 30.0)
	var it: Item = main.spawn_item(kind as Item.Kind, where, _along(depth))
	it.velocity = Vector2(-_side * 160.0, -60.0)  # Under the bottom rope, toward their man.
	if kind == int(Managers.info(id)["item"]) and has_item:
		has_item = false
		puppet.texture = Managers.sheet(id, true)  # Empty-handed now.
	var what: String = Item.WEAPONS[kind]["name"]
	_say("%s SLIDES %s INTO THE RING!" % [Managers.tag_of(id), what if what.begins_with("THE ") else "A " + what])
	_did("weapon")
	_caught()


func _do_rally() -> void:
	var ally := _ally()
	if ally and ally.fire_up():
		main.arena.cheer()
		var audio := get_node_or_null("/root/Audio")
		if audio:
			audio.crowd("cheer")
		_say("%s GETS THE CROWD BEHIND HIM!" % Managers.tag_of(id))
		_did("rally")
	mode = "act"
	_act = ""
	_act_left = ACT_TIME * 1.6
	await get_tree().create_timer(ACT_TIME * 1.6, false).timeout
	if mode == "act":
		_back_to_ringside()


func _did(kind: String) -> void:
	tricks_done += 1
	trick.emit(kind)


## The ref saw that (if he's not busy arguing): off to the back.
func _caught() -> bool:
	var ref: Referee = main.referee
	if ref == null or ref.distracted():
		return false
	if _warnings < WARNINGS:
		if randf() < EJECT_CHANCE * 3.0:  # He saw it, but it's just a warning.
			_warnings += 1
			_say("THE REF WARNS %s!" % Managers.tag_of(id))
		return false
	if randf() >= EJECT_CHANCE:
		return false
	ref.stop_distraction()
	_say("THE REF SENDS %s TO THE BACK!" % Managers.tag_of(id))
	mode = "leaving"
	if absf(position.y - _floor_y) > 1.0:
		position.y = _floor_y
	ejected.emit()
	return true


# ------------------------------------------------------------ knocked about

## Someone on the other side swings at them on the apron: off they go.
func _knocked_off() -> bool:
	for w in _victims():
		if w.state == Wrestler.State.ATTACK and absf(w.depth - depth) < 70.0 \
				and absf(w.global_position.x - position.x) < 80.0:
			if main.referee:
				main.referee.stop_distraction()
			mode = "down"
			_down_left = KNOCKED_OFF
			position = Vector2(_lane_x() + _side * 30.0, _floor_y)
			puppet.stop()
			puppet.pose("lie_up")
			main.arena.cheer()
			_say("%s KNOCKED OFF THE APRON!" % Managers.tag_of(id))
			return true
	return false


func _lying(delta: float) -> void:
	_down_left -= delta
	if _down_left < 0.6:
		puppet.pose("getup")
	if _down_left <= 0.0:
		_back_to_ringside()


## Ejected: up the aisle and gone.
func _leave(delta: float) -> void:
	var gate := Vector3(main.ring.global_position.x, _floor_y, main.arena.gate_depth() + 40.0) \
			if main.arena.has_method("gate_depth") else Vector3(position.x + _side * 400.0, _floor_y, depth)
	if _walk_to(gate, WALK_SPEED, delta):
		mode = "gone"
		puppet.visible = false


func _back_to_ringside() -> void:
	_act = ""
	_act_target = null
	if absf(position.y - _floor_y) > 1.0:
		mode = "apron"  # Down off the apron first.
		_hop(false)
		return
	mode = "ringside"


func _hop(_up: bool) -> void:
	_hop_left = HOP_TIME
	_hop_from = position.y


func _hopping(delta: float, to: Vector3) -> void:
	_hop_left = maxf(_hop_left - delta, 0.0)
	var k := 1.0 - _hop_left / HOP_TIME
	position.x = lerpf(position.x, to.x, minf(k * 1.5, 1.0))
	depth = lerpf(depth, to.z, minf(k * 1.5, 1.0))
	position.y = lerpf(_hop_from, to.y, k) - 30.0 * 4.0 * k * (1.0 - k)
	puppet.pose("rise" if k < 0.5 else "crouch")


# ------------------------------------------------------------ helpers

## The one they're there to help (null if they're out of it).
func _ally() -> Wrestler:
	if against:
		var foes := client.foes()
		return foes[0] if not foes.is_empty() else null
	return client if is_instance_valid(client) and client.is_in_play() else null


## Who they'd cheat against.
func _victims() -> Array[Wrestler]:
	var list: Array[Wrestler] = []
	if against:
		if is_instance_valid(client) and client.is_in_play():
			list.append(client)
		return list
	return client.foes() if is_instance_valid(client) else list


## Can they get involved right now? Not before the bell, not during a
## finisher, not once it's over.
func _can_act() -> bool:
	if not main._started or main._game_over or is_instance_valid(main.entrance):
		return false
	for w in main.wrestlers:
		if is_instance_valid(w) and (w.state == Wrestler.State.FINISHER or w.state == Wrestler.State.FINISHED):
			return false
	return true


## The ring's edge on their side (its x)...
func _edge_x() -> float:
	return main.ring.global_position.x + _side * (main.ring.width / 2.0 - 4.0)


## ...and the floor right by it.
func _lane_x() -> float:
	return _edge_x() + _side * 30.0


## A depth along the side of the ring (not off the ends).
func _along(z: float) -> float:
	return clampf(z, main.ring.rope_back() + 30.0, main.ring.rope_front() - 30.0)


## Somewhere along their side that's clear of any fight out on the floor.
func _keep_clear() -> void:
	var best := _home.y
	var best_score := -INF
	var z := _along(-1000.0)
	while z <= _along(1000.0):
		var room := INF
		for w in main.wrestlers:
			if is_instance_valid(w) and w.is_in_play() and not main.ring.inside_ropes(w.global_position.x, w.depth):
				room = minf(room, Vector2(w.global_position.x - _home.x, (w.depth - z) * 1.3).length())
		var score := minf(room, KEEP_CLEAR * 2.0) - absf(z - _base_z) * 0.3
		if score > best_score:
			best_score = score
			best = z
		z += 40.0
	_home.y = best


## The next point on the way to `to` on the floor: round the ring, never through it.
func _route(to: Vector3) -> Vector3:
	if absf(position.y - _floor_y) > 1.0 or absf(to.y - _floor_y) > 1.0:
		return to  # (On the apron, or the runway: straight there.)
	var ring: StageBlock = main.ring
	var box := Rect2(ring.global_position.x - ring.width / 2.0 - 20.0, ring.depth_center - ring.depth / 2.0 - 20.0,
			ring.width + 40.0, ring.depth + 40.0)
	var crosses := false
	for k in range(1, 10):
		var p := Vector2(position.x, depth).lerp(Vector2(to.x, to.z), k / 10.0)
		if box.has_point(p):
			crosses = true
			break
	if not crosses:
		return to
	# Out to the nearest side of the ring, then along it.
	var lane_x := box.position.x - 25.0 if position.x < ring.global_position.x else box.end.x + 25.0
	if absf(position.x - lane_x) > 2.0 and depth > box.position.y and depth < box.end.y:
		return Vector3(lane_x, _floor_y, depth)
	if absf(position.x - lane_x) > 2.0:
		var lane_z := box.position.y - 25.0 if depth < ring.depth_center else box.end.y + 25.0
		return Vector3(position.x, _floor_y, lane_z) if absf(depth - lane_z) > 2.0 else Vector3(lane_x, _floor_y, lane_z)
	return Vector3(lane_x, _floor_y, to.z)


## A step toward `to`; true once they're there.
func _walk_to(goal: Vector3, speed: float, delta: float) -> bool:
	var to := _route(goal)
	var gap := Vector2(to.x - position.x, to.z - depth)
	var step := minf(gap.length(), speed * delta)
	if step > 0.5:
		var d := gap.normalized() * step
		position.x += d.x
		depth += d.y
		if absf(d.x) > 0.1:
			facing = 1 if d.x > 0.0 else -1
		puppet.step_toward(Arena.to_3d(Vector2(to.x, to.y), to.z), 0.0, delta)  # (Just the walk cycle.)
		return false
	position.x = to.x
	depth = to.z
	position.y = to.y
	if to != goal:
		return false  # Round the corner, then on.
	puppet.stop()
	if mode == "ringside" or mode == "escort":
		puppet.pose(_celebrate if _celebrate != "" else "idle")
		var look: float = main.ring.global_position.x
		facing = 1 if look > position.x else -1
	return true


func _say(text: String) -> void:
	main._show_message(text, 1.4)


func _on_match_ended(winner: Wrestler, _how: String) -> void:
	if mode == "gone" or mode == "leaving":
		return
	if main.referee:
		main.referee.stop_distraction()
	var ally := client if not against else null
	var won: bool = winner != null and ally != null and winner.team == ally.team
	_celebrate = "point_up" if won else "hurt"
	if mode != "down":
		_back_to_ringside()


func _place() -> void:
	puppet.position = Arena.to_3d(position, depth)
	puppet.facing = facing
	# Getting involved: the camera pulls back to show it.
	var camera: RingCamera = main.arena.camera
	if mode in ["approach", "act", "apron", "down"] and not main._game_over:
		camera.guests[self] = puppet.position + Vector3(0, 0.6, 0)
	else:
		camera.guests.erase(self)


func _exit_tree() -> void:
	if is_instance_valid(main) and main.arena and is_instance_valid(main.arena.camera):
		main.arena.camera.guests.erase(self)
