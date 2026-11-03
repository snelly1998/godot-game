class_name Referee
extends Node
## The referee in the ring. Never fights, never gets hit: hangs back behind
## the action, slides in to count pins (slapping the mat on 1, 2 and 3),
## kneels by submissions to ask if they give up, and walks over to break
## up a pin or hold when someone gets a foot on the ropes. And when someone
## sets up a top-rope finisher out on the floor, he fetches them a ladder
## from under the ring (bring_ladder(), see LadderRun).
##
## Distractions: anyone who isn't in the match right now takes his eye off
## it. A manager up on the apron yelling at him (distract()), or an outsider
## in the ring: a tag partner who climbed in, a run-in, a stablemate
## (Wrestler.in_ring_illegally()). He goes over and scolds them (scold():
## finger wagging, "GET OUT OF THE RING!"), then sends the partners back to
## their corners. While he's distracted (distracted()) nothing counts: no
## pin counts, no taps, no count-outs, no DQs, no corner counts.
##
## Gameplay is 2D like everything else (feet position + depth); the sprite
## is a StoryPuppet in the 3D arena. Wrestlers ask ready_for() before the
## count starts and call_rope_break() instead of breaking a hold themselves.

const SHEET := "res://art/story_ref.png"
const WALK_SPEED := 220.0        ## Pixels a second, following the action.
const HURRY_SPEED := 750.0       ## Sliding in for a count or a rope break.
const BEHIND := 110.0            ## Following: this far behind the wrestlers (in depth)...
const ASIDE := 130.0             ## ...and off to one side, so he's not in the way.
const COVER_SPOT := Vector2(72.0, -30.0)   ## Counting: past their head (x, the way they face) and just behind (depth).
const HOLD_SPOT := Vector2(30.0, -45.0)    ## Checking a submission.
const BREAK_TIME := 0.45         ## Rope break: how long he's in there pulling them apart.
const SLAP_TIME := 0.15          ## How long the hand's on the mat for each count.
const SIGNAL_TIME := 1.4         ## Calling for the bell after a 3-count or a tap.
const CORNER_COUNT_TIME := 0.75  ## Tag team: each count of five when a partner holds someone in the corner.
const CORNER_SPOT := Vector2(70.0, 45.0)   ## Counting that: into the ring from the post (x), in front (depth).
const SCOLD_TIME := 3.5          ## Scolding an outsider in the ring, before he sends them out...
const SCOLD_MORE := 1.5          ## ...longer for each one who joins them...
const SCOLD_MAX := 7.0           ## ...up to this.
const SCOLD_AGAIN := 4.0         ## Seconds before he'll go after the same one again (run-ins stay a while).
const NOTICE_TIME := 1.2         ## An outsider's been in the ring this long before he goes after them (just cutting across is fine)...
const NOTICE_STORMED := 0.2      ## ...but climbing in off the apron, he sees right away.
const SCOLD_SPOT := 50.0         ## Scolding: this far in front of them, between them and the fight.
const WAG_TIME := 0.22           ## The finger wag: each pose of it.
const SCOLD_LINES := ["GET OUT OF THE RING!", "YOU'RE NOT LEGAL!", "BACK TO YOUR CORNER!"]
const ARGUE_LINES := ["WHAT?!", "GET DOWN FROM THERE!", "I'M WARNING YOU!"]

var main: Node
var position := Vector2.ZERO     ## Feet, in the 2D gameplay space.
var depth := 0.0
var facing := 1
var puppet: StoryPuppet

var _call: Wrestler = null       ## Who we're officiating right now (the one on top).
var _mode := ""                  ## "", "pin", "sub", "rope", "corner" or "ladder".
var _break_left := 0.0
var _signal_left := 0.0
var _signal_pose := ""
var _present_left := 0.0         ## Holding the title up in the middle of the ring, before the bell.
var _run: LadderRun = null       ## Fetching a ladder.
var _count_time := 0.0           ## Corner count: time since he got there.
var _counted := 0
var _counting := false           ## Down there and counting this pin (see ready_for()).
var _distract_left := 0.0        ## Arguing with a manager on the apron...
var _distract_spot := Vector3.ZERO  ## ...standing here (x, feet y, depth)...
var _distract_face := 1          ## ...facing them.
var _scolding: Array[Wrestler] = []  ## Outsiders in the ring he's telling off (empty: it's a manager, or nobody).
var _scolded_at := {}            ## Wrestler -> seconds since he last scolded them.
var _in_ring_for := {}           ## Outsider -> seconds they've been in the ring.
var _bubble: Label3D              ## What he's yelling, over his head.
var _wag := 0.0


func _init(match_node: Node = null) -> void:
	main = match_node


func _ready() -> void:
	puppet = StoryPuppet.new(load(SHEET))
	main.arena.add_child(puppet)
	var ring: StageBlock = main.ring
	position = Vector2(ring.global_position.x, ring.global_position.y)
	depth = ring.rope_back() + 40.0
	for w in main.wrestlers:
		watch(w)
	_bubble = Label3D.new()
	_bubble.pixel_size = 0.005
	_bubble.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_bubble.no_depth_test = true
	_bubble.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_bubble.font_size = 48
	_bubble.outline_size = 12
	_bubble.modulate = Color(1.0, 0.35, 0.3)
	_bubble.render_priority = 12
	_bubble.outline_render_priority = 11
	_bubble.position = Vector3(0, 2.1, 0)
	_bubble.visible = false
	puppet.add_child(_bubble)
	_place()


## Keep an eye on this wrestler (everyone in the match).
func watch(w: Wrestler) -> void:
	w.referee = self
	if not w.pin_won.is_connected(_call_for_bell):
		w.pin_won.connect(_call_for_bell.bind("point_up"))
		w.submission_won.connect(_call_for_bell.bind("wave"))


## The pinner asks every frame: is the ref down there counting yet?
func ready_for(pinner: Wrestler) -> bool:
	if _mode == "ladder" or distracted():
		return false  # Back in a moment.
	if _mode != "rope" or _call != pinner:
		if _call != pinner or _mode != "pin":
			_counting = false
		_call = pinner
		_mode = "pin"
	# Once his hand's started coming down, he keeps the count going at the same
	# pace (shuffling back into place as they shift doesn't hold it up).
	_counting = _mode == "pin" and (_counting or _arrived())
	return _counting


## Someone on the bottom of a pin or hold has a foot on the ropes: go and
## break it up. Calling it again while we're on our way does nothing.
func call_rope_break(holder: Wrestler) -> void:
	if (_mode == "rope" and _call == holder) or _mode == "ladder":
		return
	_call = holder
	_mode = "rope"
	_break_left = BREAK_TIME


## Tag team: `holder` on the apron is holding someone in their corner.
## Go over and count them out of there: on five, they have to let go.
## Does nothing while he's busy (the holder lets go on their own, later).
func call_corner_count(holder: Wrestler) -> void:
	if _mode != "" or _run:
		return
	_call = holder
	_mode = "corner"
	_count_time = 0.0
	_counted = 0


## Is the ref on the way to (or breaking up) a rope break on `holder`?
func breaking(holder: Wrestler) -> bool:
	return _mode == "rope" and _call == holder and not distracted()


## A manager on the apron at (x, depth) yells at him: he goes over and argues
## for `seconds` (or until stop_distraction()), and counts nothing meanwhile.
func distract(x: float, at_depth: float, seconds: float) -> void:
	var ring: StageBlock = main.ring
	var side := 1.0 if x > ring.global_position.x else -1.0  # Just inside the ropes, facing them.
	_distract_spot = Vector3(clampf(x - side * 55.0, ring.rope_left() + 25.0, ring.rope_right() - 25.0), ring.global_position.y,
			clampf(at_depth - 10.0, ring.rope_back() + 25.0, ring.rope_front() - 25.0))
	_distract_face = 1 if x >= _distract_spot.x else -1
	_distract_left = seconds
	_scolding.clear()
	_say(ARGUE_LINES.pick_random())


## Someone who isn't in the match is in the ring: go over and tell them off
## for `seconds`, then send them back where they came from. Anyone else who
## comes in meanwhile gets told off too (and it takes him longer).
func scold(w: Wrestler, seconds := SCOLD_TIME) -> void:
	_scolded_at[w] = 0.0
	if not _scolding.is_empty() and distracted():
		if not w in _scolding:
			_scolding.append(w)
			_distract_left = minf(_distract_left + SCOLD_MORE, SCOLD_MAX)
		return
	_scolding = [w]
	_distract_left = seconds
	_say(SCOLD_LINES[0])
	if main.has_method("_show_message"):
		main._show_message("THE REF IS DISTRACTED: %s IS IN THE RING" % _name(w), 1.0, "distracted")


func stop_distraction() -> void:
	_distract_left = 0.0
	_scolding.clear()


## Who he's telling off right now (outsiders in the ring).
func scolding() -> Array[Wrestler]:
	return _scolding


func distracted() -> bool:
	return _distract_left > 0.0


## Go and get a ladder (and bring it where `run` says).
func bring_ladder(run: LadderRun) -> void:
	_run = run
	_mode = "ladder"
	_call = null


func _call_for_bell(pose: String) -> void:
	_signal_left = SIGNAL_TIME
	_signal_pose = pose


## A title match: stand in the middle and hold the belt up for the crowd
## (the caller hangs a BeltProp on the puppet) for `seconds`, before the bell.
func present_belt(seconds: float) -> void:
	_present_left = seconds
	_signal_left = seconds
	_signal_pose = "press_up"
	var to := _spot()
	position = Vector2(to.x, to.y)
	depth = to.z
	facing = 1
	_place()


func _physics_process(delta: float) -> void:
	_present_left -= delta
	_distract_left = maxf(_distract_left - delta, 0.0)
	_watch_outsiders(delta)
	puppet.visible = (main._started or _present_left > 0.0) and main.ring != null
	if _run:
		_fetch_ladder(delta)
		return
	_check_call()
	var to := _spot()
	var speed := HURRY_SPEED if _mode != "" or distracted() else WALK_SPEED
	var gap := Vector2(to.x - position.x, to.z - depth)
	var step := minf(gap.length(), speed * delta)
	if step > 0.5:
		var d := gap.normalized() * step
		position.x += d.x
		depth += d.y
		if absf(d.x) > 0.1:
			facing = 1 if d.x > 0.0 else -1
	# Hop up onto the ring (or down off it) at the apron.
	var floor_y: float = main.get_node("Gameplay/Floor").global_position.y
	position.y = move_toward(position.y, LadderRun.ground_y(main.ring, floor_y, position.x, depth), LadderRun.HOP_SPEED * delta) \
			if main.ring.width > 0.0 else to.y
	_signal_left -= delta
	_pose(delta, step > 0.5 and gap.length() > 3.0)
	_place()


func _fetch_ladder(delta: float) -> void:
	var before := Vector3(position.x, position.y, depth)
	var p := _run.step(before, delta)
	position = Vector2(p.x, p.y)
	depth = p.z
	facing = _run.facing
	if _run.pose == "run" and Vector2(p.x - before.x, p.z - before.z).length() > 0.5:
		puppet.step_toward(Arena.to_3d(position + Vector2(p.x - before.x, 0.0) * 10.0, depth + (p.z - before.z) * 10.0), 0.0, delta)
	else:
		puppet.stop()
		puppet.pose(_run.pose)
	if _run.done():
		_run = null
		_mode = ""
	_place()


## Spot anyone in the ring who shouldn't be, and go and tell them off.
## Once the time's up, the tag partners go back to their corners.
func _watch_outsiders(delta: float) -> void:
	for w in _scolded_at.keys():
		_scolded_at[w] += delta
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var o := node as Wrestler
		if o and o.in_ring_illegally():
			_in_ring_for[o] = float(_in_ring_for.get(o, 0.0)) + delta
		else:
			_in_ring_for.erase(o)
	if not _scolding.is_empty():
		var still: Array[Wrestler] = []
		for w in _scolding:
			if is_instance_valid(w) and w.in_ring_illegally():
				still.append(w)
		if still.is_empty():
			stop_distraction()  # They got out on their own.
		elif _distract_left <= 0.0:
			for w in still:
				if w.brawling:
					w.end_brawl()  # "Back to your corner!"
			_scolding.clear()
			_say("")
		else:
			_scolding = still
	if _run or _present_left > 0.0 or not main._started or main._game_over:
		return
	if distracted() and _scolding.is_empty():
		return  # Arguing with a manager already.
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if w and _in_ring_for.has(w) and not w in _scolding and float(_scolded_at.get(w, INF)) >= SCOLD_AGAIN \
				and float(_in_ring_for[w]) >= (NOTICE_STORMED if w.stormed else NOTICE_TIME):
			scold(w)


func _say(text: String) -> void:
	if _bubble:
		_bubble.text = text
		_bubble.visible = text != ""


func _name(w: Wrestler) -> String:
	return main._display_name(w) if main.has_method("_display_name") else w.name


## Drop the call once it's over (kicked out, let go, thrown...).
func _check_call() -> void:
	if _call == null:
		return
	if not is_instance_valid(_call):
		_call = null
		_mode = ""
		return
	match _mode:
		"pin":
			if _call.state != Wrestler.State.PINNING:
				_mode = ""
		"rope":
			if _call.state != Wrestler.State.PINNING and _call.state != Wrestler.State.SUBMITTING:
				_mode = ""
		"":
			if _call.state == Wrestler.State.SUBMITTING:
				_mode = "sub"
		"sub":
			if _call.state != Wrestler.State.SUBMITTING:
				_mode = ""
		"corner":
			if not _call.is_gripping_in_corner():
				_mode = ""
	if _mode == "":
		_call = null
	# Someone else just went into a submission: go and check on it.
	if _call == null:
		for w in main.wrestlers:
			if is_instance_valid(w) and w.state == Wrestler.State.SUBMITTING:
				_call = w
				_mode = "sub"
				break


## Where we're heading: (x, feet y, depth).
func _spot() -> Vector3:
	var ring: StageBlock = main.ring
	if _present_left > 0.0:
		return Vector3(ring.global_position.x, ring.global_position.y, ring.rope_back() + 70.0)
	if distracted() and not _scolding.is_empty():
		# Right in their face, between them and the fight.
		var w: Wrestler = _scolding[0]
		var side := 1.0 if ring.global_position.x > w.global_position.x else -1.0
		return Vector3(clampf(w.global_position.x + side * SCOLD_SPOT, ring.rope_left() + 25.0, ring.rope_right() - 25.0),
				ring.global_position.y, clampf(w.depth, ring.rope_back() + 25.0, ring.rope_front() - 25.0))
	if distracted():
		return _distract_spot
	if _call and _mode == "corner":
		var post: Vector2 = _call.corner_grip_spot()
		return Vector3(post.x - _call.corner * CORNER_SPOT.x, ring.global_position.y, post.y + CORNER_SPOT.y)
	if _call and _mode != "" and _call._hold_target:
		var t: Wrestler = _call._hold_target
		var off := COVER_SPOT if _mode == "pin" else HOLD_SPOT
		# Past their head for a pin (it points the way they face), past the hold otherwise.
		var x := t.global_position.x + off.x * (t.facing if _mode == "pin" else _call.facing)
		return Vector3(x, t.global_position.y, t.depth + off.y)
	# Hang back behind whoever's in the ring, on the far side from the camera.
	var sum := Vector2.ZERO
	var zs := 0.0
	var n := 0
	for w in main.wrestlers:
		if is_instance_valid(w) and w.is_in_play():
			sum += w.global_position
			zs += w.depth
			n += 1
	var x := ring.global_position.x
	var z := ring.rope_back() + 30.0
	if n > 0:
		x = sum.x / n
		x += ASIDE if x < ring.global_position.x else -ASIDE  # The roomier side.
		z = zs / n - BEHIND
	if main.rules and main.rules.backstage:
		# No Holds Barred: he's followed them out the back, onto the floor.
		var walls: Rect2 = main.walls
		x = clampf(x, walls.position.x + 40.0, walls.end.x - 40.0)
		z = clampf(z, walls.position.y + 30.0, walls.end.y - 30.0)
		return Vector3(x, main.get_node("Gameplay/Floor").global_position.y, z)
	x = clampf(x, ring.rope_left() + 30.0, ring.rope_right() - 30.0)
	z = clampf(z, ring.rope_back() + 25.0, ring.rope_front() - 25.0)
	return Vector3(x, ring.global_position.y, z)


func _arrived() -> bool:
	var to := _spot()
	return Vector2(to.x - position.x, to.z - depth).length() < 4.0


func _pose(delta: float, moving: bool) -> void:
	if not distracted() and _bubble and _bubble.visible:
		_say("")
	if moving:
		var to := _spot()
		puppet.step_toward(Arena.to_3d(Vector2(to.x, to.y), to.z), 0.0, delta)  # (Just the walk cycle: we move ourselves.)
		return
	puppet.stop()
	if distracted():
		# Finger wagging in their face, then pointing them out: "Get out of here!"
		_wag += delta
		var step := int(_wag / WAG_TIME)
		puppet.pose(["point", "wave", "point", "shush"][step % 4] if step % 12 < 9 else "point_up")
		var lines: Array = SCOLD_LINES if not _scolding.is_empty() else ARGUE_LINES
		_say(lines[(step / 9) % lines.size()])
		if not _scolding.is_empty() and is_instance_valid(_scolding[0]):
			facing = 1 if _scolding[0].global_position.x > position.x else -1
		else:
			facing = _distract_face
	elif _call and _mode == "pin":
		# Arm up, then down on the mat as each count lands.
		var t: float = _call._hold_timer
		var k := fmod(t, Wrestler.PIN_COUNT_TIME)
		puppet.pose("kneel_over" if t >= Wrestler.PIN_COUNT_TIME and k < SLAP_TIME else "kneel_both")
		facing = _call.facing
	elif _call and _mode == "sub":
		puppet.pose("kneel_both")  # "Ask him, ref!"
		facing = -_call.facing
	elif _call and _mode == "corner":
		_corner_count(delta)
	elif _call and _mode == "rope":
		_break_left -= delta
		puppet.pose("point" if _break_left > BREAK_TIME * 0.5 else "grab")
		facing = _call.facing
		if _break_left <= 0.0:
			var holder := _call
			_call = null
			_mode = ""
			holder.ref_broke_hold()
	elif _signal_left > 0.0:
		puppet.pose(_signal_pose)
	else:
		puppet.pose("idle")
		var foe_x := 0.0
		var n := 0
		for w in main.wrestlers:
			if is_instance_valid(w) and w.is_in_play():
				foe_x += w.global_position.x
				n += 1
		if n > 0 and absf(foe_x / n - position.x) > 4.0:
			facing = 1 if foe_x / n > position.x else -1


## Five fingers up, one at a time, then pull them apart.
func _corner_count(delta: float) -> void:
	var holder := _call
	if not is_instance_valid(holder) or not holder.is_gripping_in_corner():
		_call = null
		_mode = ""
		return
	puppet.pose("point")
	facing = holder.corner
	_count_time += delta
	var count := int(_count_time / CORNER_COUNT_TIME)
	if count > _counted and count <= 5:
		_counted = count
		if main.has_method("_show_message"):
			main._show_message("%d!" % count, CORNER_COUNT_TIME * 0.8, "corner", "THE REF'S COUNT: %d" % count)
	if _count_time >= CORNER_COUNT_TIME * 5.5:
		_call = null
		_mode = ""
		holder._release_corner_grip()


func _place() -> void:
	puppet.position = Arena.to_3d(position, depth)
	puppet.facing = facing
	if distracted() and not puppet.walking:
		puppet.position.y += absf(sin(_wag * PI / WAG_TIME)) * 0.06  # Up on his toes, yelling.
