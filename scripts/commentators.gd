class_name Commentators
extends Node
## The two commentators at the front announce table, in suits and headsets.
## No voices and no text: they just sit there calling the match (looking
## over at the action, pointing now and then), jump up and get out of the
## way when the fight comes to them, and go back to their seats once it's
## moved on. When someone goes through the table they leap up, throw their
## arms in the air, and from then on stand around beside the wreck.
##
## Like the referee they never fight and can't be hit: gameplay is a 2D spot
## (x, plus depth) and the sprite is a StoryPuppet in the 3D arena.

const SHEETS := ["res://art/commentator_a.png", "res://art/commentator_b.png"]
## Their own frames on the sheet (see tools/gen_story.py).
const SEATED := 1
const SEATED_POINT := 2
const ARMS_UP := 3
const SEAT_OFFSET := 75.0        ## The seats: this far left and right of the table's middle...
const SEAT_IN := 10.0            ## ...on the ring side of the table, just in front of the chair.
const DANGER_X := 170.0          ## A wrestler this close (in x)...
const DANGER_DEPTH := 100.0      ## ...and this close in depth (a fight at the front ropes is fine): get up and get out of the way.
const SAFE_DISTANCE := 260.0     ## Where they go to stand: this far from every wrestler, if they can.
const SPOT_DEPTH := 470.0        ## Standing spots: between the table's ends and the front barricade.
const CALM_TIME := 2.0           ## Nobody near the seat for this long: sit back down.
const WALK_SPEED := 180.0        ## Pixels a second, going back to the seat.
const HURRY_SPEED := 420.0       ## Getting out of the way.
const SHOCK_TIME := 1.1          ## The table just broke: arms in the air this long.
const HOP_TIME := 0.35           ## The jump out of the chair.
const HOP_HEIGHT := 0.25         ## Meters.

var main: Node
var table: StageBlock
var people: Array[Dictionary] = []  ## One each: puppet, seat, spot, at, depth, seated, calm, shock, hop, point.


func _init(match_node: Node = null, announce_table: StageBlock = null) -> void:
	main = match_node
	table = announce_table


## The announce table at the front of the ring (the one facing the camera),
## or null if this venue doesn't have one.
static func front_table(props: Array) -> StageBlock:
	var best: StageBlock = null
	for block in props:
		if block.kind == "announce_table" and block.width >= block.depth \
				and (best == null or block.depth_center > best.depth_center):
			best = block
	return best


func _ready() -> void:
	var side := signf(table.depth_center) if table.depth_center != 0.0 else 1.0
	var seat_depth := table.depth_center - side * (table.depth / 2.0 + SEAT_IN)
	for i in 2:
		var puppet := StoryPuppet.new(load(SHEETS[i]))
		puppet.shaded = false  # Lit like the wrestlers, so their dark suits don't vanish at ringside.
		main.arena.add_child(puppet)
		var seat := Vector2(table.global_position.x + (i * 2 - 1) * SEAT_OFFSET, seat_depth)
		people.append({"puppet": puppet, "seat": seat, "spot": seat, "at": seat, "seated": true,
				"calm": 0.0, "shock": 0.0, "hop": 0.0, "point": randf_range(2.0, 5.0)})
	table.broke.connect(_on_table_broken)
	_place_all(0.0)


## The puppets (the instant replay records them).
func puppets() -> Array:
	return people.map(func(p): return p["puppet"])


func seated_count() -> int:
	return people.filter(func(p): return p["seated"]).size()


func _on_table_broken() -> void:
	for p in people:
		if p["seated"]:
			p["hop"] = HOP_TIME
		p["seated"] = false
		p["shock"] = SHOCK_TIME
		p["spot"] = _find_spot(p)


func _physics_process(delta: float) -> void:
	for p in people:
		_think(p, delta)
	_place_all(delta)


func _think(p: Dictionary, delta: float) -> void:
	p["shock"] = maxf(p["shock"] - delta, 0.0)
	p["hop"] = maxf(p["hop"] - delta, 0.0)
	if p["seated"]:
		if _threatened(p["seat"]):
			p["seated"] = false
			p["hop"] = HOP_TIME
			p["calm"] = 0.0
			p["spot"] = _find_spot(p)
		return
	# Standing: keep clear of the fight, and go back to the seat once it's moved on.
	if not table.broken:
		p["calm"] = 0.0 if _threatened(p["seat"]) else p["calm"] + delta
		if p["calm"] >= CALM_TIME:
			p["spot"] = p["seat"]
	if _threatened(p["spot"]) or (table.broken and _threatened(p["at"])):
		p["spot"] = _find_spot(p)
	if p["shock"] > 0.0:
		return  # Frozen for a moment: "Oh my God!"
	var to: Vector2 = p["spot"]
	var at: Vector2 = p["at"]
	var speed := WALK_SPEED if to == p["seat"] else HURRY_SPEED
	p["at"] = at.move_toward(to, speed * delta)
	if p["at"] == p["seat"] and to == p["seat"] and not table.broken:
		p["seated"] = true


## Is anyone fighting close to this spot?
func _threatened(spot: Vector2) -> bool:
	for w in main.wrestlers:
		if is_instance_valid(w) and w.visible and w.state != Wrestler.State.RESPAWNING and w.state != Wrestler.State.OUT \
				and absf(w.global_position.x - spot.x) < DANGER_X and absf(w.depth - spot.y) < DANGER_DEPTH:
			return true
	return false


func _nearest_wrestler(spot: Vector2) -> float:
	var best := INF
	for w in main.wrestlers:
		if is_instance_valid(w) and w.visible and w.state != Wrestler.State.OUT:
			best = minf(best, Vector2(w.global_position.x - spot.x, (w.depth - spot.y) * 1.2).length())
	return best


## Somewhere to stand out of harm's way: off the end of the table, on their
## own side if it's clear, and not on top of the other commentator.
func _find_spot(p: Dictionary) -> Vector2:
	var walls: Rect2 = main.walls
	var x0 := walls.position.x + 40.0
	var x1 := walls.end.x - 40.0
	var spot_depth := minf(SPOT_DEPTH, maxf(walls.position.y, walls.end.y) - 30.0)
	var home := Vector2(table.global_position.x + signf(p["seat"].x - table.global_position.x) * (table.width / 2.0 + 60.0), spot_depth)
	var other: Dictionary = people[1 - people.find(p)] if people.size() == 2 else {}
	var best := home
	var best_score := INF
	var x := x0
	while x <= x1:
		var spot := Vector2(x, spot_depth)
		x += 40.0
		if absf(spot.x - table.global_position.x) < table.width / 2.0 + 30.0:
			continue  # That's the table (or what's left of it).
		var score := absf(spot.x - home.x)
		var clear := _nearest_wrestler(spot)
		if clear < SAFE_DISTANCE:
			score += 4000.0 - clear * 5.0
		if not other.is_empty() and absf((other["spot"] as Vector2).x - spot.x) < 60.0:
			score += 200.0
		if score < best_score:
			best_score = score
			best = spot
	return best


func _place_all(delta: float) -> void:
	var floor_y: float = table.global_position.y + table.thickness
	for p in people:
		var puppet: StoryPuppet = p["puppet"]
		var at: Vector2 = p["at"]
		var hop := sin(PI * (1.0 - p["hop"] / HOP_TIME)) * HOP_HEIGHT if p["hop"] > 0.0 else 0.0
		var target := Arena.to_3d(Vector2(at.x, floor_y), at.y) + Vector3(0, hop, 0)
		var moving: bool = not p["seated"] and p["shock"] <= 0.0 and at != p["spot"]
		if moving:
			puppet.step_toward(Arena.to_3d(Vector2((p["spot"] as Vector2).x, floor_y), p["spot"].y), 0.0, delta)
		else:
			puppet.stop()
			_face_action(p)
		puppet.position = target
		if moving:
			continue
		if p["seated"]:
			p["point"] -= delta
			if p["point"] < -0.8:
				p["point"] = randf_range(2.5, 6.0)
			puppet.frame = SEATED_POINT if p["point"] < 0.0 else SEATED
		elif p["shock"] > 0.0 or p["hop"] > 0.0:
			puppet.frame = ARMS_UP
		else:
			puppet.pose("idle")


## Look over at the fight.
func _face_action(p: Dictionary) -> void:
	var sum := 0.0
	var n := 0
	for w in main.wrestlers:
		if is_instance_valid(w) and w.visible and w.is_in_play():
			sum += w.global_position.x
			n += 1
	var x: float = (p["at"] as Vector2).x
	if n > 0 and absf(sum / n - x) > 10.0:
		(p["puppet"] as StoryPuppet).facing = 1 if sum / n > x else -1
