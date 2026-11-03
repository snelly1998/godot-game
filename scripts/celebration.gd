class_name Celebration
extends Node
## After the bell: the winners celebrate. Everyone stops fighting, and once
## the winners are back on their feet they play to the crowd with their own
## entrance poses (Entrance.entrance_of), then raise their arms. The camera
## comes in close and the crowd pops. A big win (a title, a tournament final,
## a big show's match in Career) brings confetti and fireworks in the
## winner's pyro color. A title winner holds the belt up instead of posing
## (main._hold_up_belts).
##
## main.gd adds one (not in Story mode: the chapters end their own way).

const SETTLE_WAIT := 0.5   ## After the bell, before everyone stops.
const STAND_WAIT := 2.5    ## How long to wait for a winner to get up.
const POSE_TIME := 2.6     ## Their poses, sped up or slowed down to fit.
const ARMS_UP := "point_up"

var main: Node
var big := false           ## Confetti and fireworks.
var poses_played: Array[String] = []  ## (Tests: who celebrated.)


func setup(match_main: Node) -> void:
	main = match_main
	main.match_ended.connect(_on_match_ended)


func _on_match_ended(winner: Wrestler, how: String) -> void:
	if winner == null or not is_instance_valid(winner) or how == "ELIMINATED":
		return
	var title: bool = main.title_belt != ""
	big = title or (main.tournament != null and main.tournament.is_final()) \
			or (main.career != null and main.career.is_ppv() and main.career.match_type() != "rumble")
	await get_tree().create_timer(SETTLE_WAIT, false).timeout
	if not is_inside_tree():
		return
	var winners: Array[Wrestler] = []
	for w: Wrestler in main.wrestlers:
		w.can_act = false  # The fight's over.
		if w.team == winner.team and w.character != "" and w.state != Wrestler.State.OUT:
			winners.append(w)
	if winners.is_empty():
		return
	var arena: Node = main.arena
	if big:
		_confetti_and_fireworks(winners[0])
	if title:
		return  # They hold the belt up (main._hold_up_belts).
	var at := Arena.to_3d(winners[0].global_position, winners[0].depth)
	arena.camera.shot = {"focus": at + Vector3(0, 0.8, 0), "distance": 6.0, "tilt": 0.22, "speed": 1.6}
	arena.spotlight_on(at, POSE_TIME + 1.0)
	arena.cheer()
	for w in winners:
		_celebrate(w)


## Wait for them to stand, then their poses, then arms up.
func _celebrate(w: Wrestler) -> void:
	var waited := 0.0
	while is_instance_valid(w) and not (w.state == Wrestler.State.NORMAL and w.is_on_floor()) and waited < STAND_WAIT:
		await get_tree().process_frame
		waited += get_process_delta_time()
	if not is_instance_valid(w) or not is_inside_tree() or w.state != Wrestler.State.NORMAL:
		return
	poses_played.append(w.character)
	w.facing = 1 if w.global_position.x < main.ring.global_position.x else -1  # Toward the middle of the ring.
	var poses: Array = Entrance.entrance_of(w.character)["poses"]
	var total := 0.0
	for p in poses:
		total += float(p[1])
	for p in poses:
		if not is_instance_valid(w):
			return
		w.pose_override = str(p[0])
		await get_tree().create_timer(float(p[1]) / maxf(total, 0.001) * POSE_TIME, false).timeout
	if is_instance_valid(w) and w.state == Wrestler.State.NORMAL:
		w.pose_override = ARMS_UP


func _confetti_and_fireworks(w: Wrestler) -> void:
	var arena: Node = main.arena
	if arena == null or arena.fx == null:
		return
	var over := Arena.to_3d(main.ring.global_position, 0.0)
	arena.fx.confetti(over + Vector3(0, 3.4, 0.5))
	var c: Array = Entrance.PYRO_COLORS.get(Entrance.entrance_of(w.character)["pyro"], Entrance.PYRO_COLORS["Fire"])
	var pyro := Color8(c[0], c[1], c[2])
	for k in 7:
		var where := over + Vector3(randf_range(-3.5, 3.5), randf_range(4.5, 6.5), randf_range(-2.0, 0.5))
		var color := pyro if k % 3 != 2 else Color8(255, 210, 70)
		get_tree().create_timer(0.2 + k * 0.25, false).timeout.connect(func():
			if is_instance_valid(arena):
				arena.fx._sparks(where, 40, 0, color, 6.0)
				arena.fx._flash(where, 1.8, color, 0.35))
