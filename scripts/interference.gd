class_name Interference
extends Node
## Run-ins: sometimes, partway through a Vs or Tournament match, a wrestler
## from the back hits the ring to the sound of their music, brawls for a bit,
## then heads back up the ramp. GameSettings.interference is the chance (in %)
## that it happens in a match. main.gd adds this node when it's on.
##
## A stablemate or tag partner of someone in the match (scripts/tag_teams.gd)
## usually comes to back them up. Otherwise they side with their own kind
## (Roster.alignment()): a face runs in to help
## a face, a heel to help a heel, and they fight for that wrestler's team.
## If everyone in the match is a face, a heel runs in and attacks them all
## (and the other way round).
##
## A run-in isn't in the match: they can't pin anyone or make them tap, they
## can't be pinned (Wrestler.run_in), and they never count for the win. Make
## them tap out and they're gone early.

## The match types it can happen in. (Not the Rumble or the Gauntlet, where
## people keep coming anyway, or inside a locked cage or cell.)
const ALLOWED := ["standard", "tag", "cash", "backstage", "tencount", "iron", "tapout", "tlc", "triple", "fatal4", "tornado", "nhb", "casket", "staple", "barbed", "fca", "hardcore"]
const DELAY := Vector2(30.0, 75.0)  ## Seconds into the fight they come out.
const STAY := Vector2(15.0, 22.0)   ## How long they brawl before leaving.
const LEAVE_TIME := 10.0            ## If they can't get to the exit by then, they're gone anyway.
const AGAINST_EVERYONE := 99        ## Their team when there's nobody to help.
const STABLEMATE_CHANCE := 0.6      ## A run-in is someone's stablemate or tag partner this often (when there's one free).

var main: Node
var chance: int = 20       ## In %.
var wrestler: Wrestler     ## The one who ran in (once they have).
var helping: Wrestler      ## Who they came to help (null: against everyone).
var _time_left: float = -1.0  ## Fight seconds until they come out (-1: not this match).
var _stay_left: float = 0.0
var _leaving := false
var _leave_time := 0.0
var _exit_x := 0.0
var _done := false
## Career mode books some run-ins: {id, side ("you": helping Player 1's team,
## "them": against it)}. Empty for the usual random one.
var planned: Dictionary = {}


## Roll for it: will someone run in this match? With `plan` (see planned),
## that one comes out for sure.
func setup(the_main: Node, percent: int, plan: Dictionary = {}) -> void:
	main = the_main
	chance = 100 if not plan.is_empty() else percent
	planned = plan
	if randf() * 100.0 < float(chance):
		_time_left = randf_range(DELAY.x, DELAY.y)
	main.match_ended.connect(func(_winner, _how): _leave())


func will_happen() -> bool:
	return _time_left >= 0.0 or wrestler != null


func _process(delta: float) -> void:
	if _done or not main._started:
		return
	if wrestler == null:
		if _time_left < 0.0 or main._game_over:
			return
		_time_left -= delta
		if _time_left <= 0.0:
			run_in()
		return
	if not _leaving:
		_stay_left -= delta
		if _stay_left <= 0.0:
			_leave()
		return
	_leave_time += delta
	if absf(wrestler.global_position.x - _exit_x) < 40.0 or _leave_time > LEAVE_TIME:
		_gone()


## Bring someone out now (tests call this to skip the wait). Returns them,
## or null if there's nobody left in the back.
func run_in() -> Wrestler:
	_time_left = -1.0
	var pick := _pick()
	if pick.is_empty():
		_done = true
		return null
	helping = pick["helping"]
	var i: int = main.wrestlers.size()
	var w: Wrestler = main._new_wrestler(i)
	wrestler = w
	var side := [-1.0, 1.0].pick_random() as float
	_exit_x = 640.0 + side * (Wrestler.BARRICADE_X - 60.0)
	if main._no_ring() or (main.rules and main.rules.backstage):  # (No Holds Barred: they find you backstage.)
		_exit_x = (main.walls.position.x + 60.0) if side < 0.0 else (main.walls.end.x - 60.0)
		w.position = Vector2(_exit_x, main._start_y() if main._no_ring() else main.get_node("Gameplay/Floor").global_position.y)
	else:
		w.position = Vector2(_exit_x, main.get_node("Gameplay/Floor").global_position.y)
	w.start_facing = -int(side)
	w.facing = w.start_facing
	w.blast_zone = main.blast_zone
	w.set_meta("exit", main.p1.get_meta("exit", Vector2.INF))
	w.respawn_position = w.position
	w.ring = main.ring
	w.ringside = main.get_node("Gameplay/Floor")
	w.walls = main.walls
	if main._no_ring():
		w.wall_name = "WALL"
	w.team = helping.team if helping else AGAINST_EVERYONE
	w.run_in = true
	w.pins_allowed = false
	w.rope_breaks = main.p1.rope_breaks
	w.stocks = 1
	w.infinite_stocks = false
	w.body_color = Color(0.85, 0.85, 0.85)
	w.brain = CpuBrain.new("normal")
	w.brain.match_type = "standard"  # Here to fight, not to climb for the briefcase.
	main._apply_look(w, pick["id"])
	w.tag = Roster.info(pick["id"])["tag"]  # Over their head.
	w.got_hit.connect(func(damage: float): main.arena.camera.add_shake(damage * 0.035))
	w.slammed.connect(func(strength: float): main.arena.camera.add_shake(strength / 1200.0))
	w.eliminated.connect(_gone)  # Made to tap out: back to the locker room.
	main.arena.add_wrestler(w)
	w.can_act = true
	w._invincible_left = 1.0
	_stay_left = randf_range(STAY.x, STAY.y)
	var name: String = Roster.info(pick["id"])["tag"]
	if helping:
		main._show_message("%s RUNS IN TO HELP %s!" % [name, Roster.info(helping.character)["tag"]], 2.0)
	else:
		main._show_message("%s RUNS IN!" % name, 2.0)
	main.arena.cheer()
	var audio := get_node_or_null("/root/Audio")
	if audio:
		audio.play_music(Roster.theme(pick["id"]), 0.0)
		audio.crowd("pop")
	return w


## Who comes out, and who they're there for: {id, helping}. Empty if
## everyone's already in the match.
func _pick() -> Dictionary:
	if not planned.is_empty():
		return _planned_pick()
	var in_match := {}
	var faces: Array[Wrestler] = []
	var heels: Array[Wrestler] = []
	for w: Wrestler in main.wrestlers:
		in_match[w.character] = true
		if w.state == Wrestler.State.OUT or w.character == "":
			continue
		if Roster.alignment(w.character) == "heel":
			heels.append(w)
		else:
			faces.append(w)
	var spare: Array = Roster.ids().filter(func(id): return not in_match.has(id))
	if spare.is_empty():
		return {}
	# A stablemate (or tag partner) of someone in there comes to back them up
	# more often than not (scripts/tag_teams.gd).
	var mates: Array = []
	for w: Wrestler in faces + heels:
		for id in spare:
			if TagTeams.stablemates(w.character, id) or TagTeams.team_of(w.character, id) != "":
				mates.append({"id": id, "helping": w})
	if not mates.is_empty() and randf() < STABLEMATE_CHANCE:
		return mates.pick_random()
	var side := ["face", "heel"].pick_random() as String
	var ally: Wrestler = null
	if not faces.is_empty() and not heels.is_empty():
		ally = (faces if side == "face" else heels).pick_random()
	elif not faces.is_empty():
		side = "heel"  # All good guys in there: a bad guy comes to spoil it.
	elif not heels.is_empty():
		side = "face"  # ...and the other way round.
	var same_side: Array = spare.filter(func(id): return Roster.alignment(id) == side)
	if same_side.is_empty():
		return {"id": spare.pick_random(), "helping": null}  # Nobody of theirs left: whoever's free, against everyone.
	return {"id": same_side.pick_random(), "helping": ally}


## The booked run-in: they help whoever's team they're on, Player 1's or
## the other side's (whoever's still standing there).
func _planned_pick() -> Dictionary:
	var id: String = planned.get("id", "")
	if not Roster.has(id) or main.wrestlers.any(func(w: Wrestler): return w.character == id):
		return {}
	var mine := String(planned.get("side", "them")) == "you"
	var you: Wrestler = main.wrestlers[0]
	var ally: Wrestler = null
	for w: Wrestler in main.wrestlers:
		if w.state != Wrestler.State.OUT and (w.team == you.team) == mine:
			ally = w
			break
	return {"id": id, "helping": ally}


## Time's up (or the match is over): head for the exit.
func _leave() -> void:
	if wrestler == null:
		_done = true  # Too late now.
		return
	if _leaving or _done:
		return
	_leaving = true
	_leave_time = 0.0
	var b := Leaving.new("normal")
	b.exit_x = _exit_x
	wrestler.brain = b
	wrestler.team = AGAINST_EVERYONE + 1  # Nobody's ally now, and they won't stop to fight.


## Off to the back, out of the picture.
func _gone() -> void:
	if _done or wrestler == null:
		return
	_done = true
	var audio := get_node_or_null("/root/Audio")
	if audio and audio.has_method("music_playing") and audio.music_playing() == Roster.theme(wrestler.character):
		audio.stop_music()
	wrestler.lose_item()
	wrestler.state = Wrestler.State.OUT
	wrestler.velocity = Vector2.ZERO
	wrestler.depth_velocity = 0.0
	wrestler.global_position = Vector2(-2000.0, 0.0)
	main.arena.camera.wrestlers.erase(wrestler)


## Walks to the side barricade (rolling out under the ropes on the way) and
## doesn't stop to fight. Still mashes out of anything they get caught in.
class Leaving extends CpuBrain:
	var exit_x: float = 0.0

	func think(me: Wrestler, _delta: float) -> void:
		_advance_buttons()
		if not me.can_act:
			return
		match me.state:
			Wrestler.State.NORMAL, Wrestler.State.RUNNING:
				_walk_to(me, Vector2(exit_x, me.depth))
			_:
				if randf() < float(_cfg["mash"]):
					_tap(["attack", "jump", "grab"].pick_random(), 2)
