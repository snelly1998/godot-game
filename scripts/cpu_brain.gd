class_name CpuBrain
extends RefCounted
## A computer player. Each frame it looks at the match and decides which
## "buttons" to hold, and the wrestler reads those instead of the keyboard.
## So the CPU plays by exactly the same rules as a person.
##
## Difficulty changes how often it thinks, how well it defends, and how
## smart its choices are. "bag" never presses anything (training dummy).

const SETTINGS := {
	#  think every N frames, shield chance, parry chance (a well-timed tap of shield), reversal chance (once per time
	#  we're grabbed: reverse the grab or their throw), mash per frame, mistakes, smart throws,
	#  recovers with knee, chance to jump with a grabbed opponent for an air throw,
	#  chance to back off and catch a breath after an attack,
	#  chance to take a grabbed opponent to a nearby table, chance to go and fetch a weapon,
	#  chance to follow a jab with the rest of the combo (hook, then the finisher of the string),
	#  chance to run to the ropes behind us and springboard at them, and to dive over the top onto them outside
	#  (both less for the big men: see _flyer()),
	#  and how many frames it takes to see a strike coming and react to it (a person needs about 15)
	"easy":   {"think": 34, "shield": 0.0,  "parry": 0.03, "reversal": 0.03, "mash": 0.04, "mistakes": 0.5,  "smart": false, "knee": false, "air_throw": 0.1,  "rest": 0.4, "tables": 0.35, "weapons": 0.3, "combo": 0.2, "springboard": 0.04, "dive_out": 0.15, "react": 24},
	"normal": {"think": 12, "shield": 0.25, "parry": 0.1, "reversal": 0.1, "mash": 0.08, "mistakes": 0.2,  "smart": false, "knee": true,  "air_throw": 0.25, "rest": 0.1, "tables": 0.8,  "weapons": 0.6, "combo": 0.5, "springboard": 0.12, "dive_out": 0.35, "react": 16},
	"hard":   {"think": 5,  "shield": 0.55, "parry": 0.25, "reversal": 0.2, "mash": 0.15, "mistakes": 0.05, "smart": true,  "knee": true,  "air_throw": 0.4,  "rest": 0.0, "tables": 0.95, "weapons": 0.8, "combo": 0.8, "springboard": 0.2, "dive_out": 0.5, "react": 11},
	"bag":    {"think": 9999, "shield": 0.0, "parry": 0.0, "reversal": 0.0, "mash": 0.0, "mistakes": 1.0,  "smart": false, "knee": false, "air_throw": 0.0, "rest": 0.0, "tables": 0.0, "weapons": 0.0, "combo": 0.0, "springboard": 0.0, "dive_out": 0.0, "react": 99},
}
## The ref's count-out (scripts/count_out.gd): [get back in the ring by this
## number, stay in the ring and let him count them out from this number].
const COUNT_OUT := {"easy": [8, 99], "normal": [6, 7], "hard": [5, 4]}
const ATTACK_RANGE := 70.0
const COMBO_TAP := 7          ## Frames between strike presses in a jab combo (each lands mid-hit).
const SUB_ROPE_CLEARANCE := 220.0  ## Tap Out: only crank a hold with them at least this far from the ropes.
const LINE_UP := 22.0       ## Get within this much of their depth before swinging.
const TABLE_SEEK := 320.0  ## Grab someone this close to a table and we take them to it.
const WEAPON_SEEK := 420.0 ## Go and fetch a weapon lying this close.
const TAUNT_CHANCE := 0.012 ## Each frame a CPU could taunt over a downed foe.
const THROW_AIM_CHANCE := 0.35 ## Aim a throw (8 ways) instead of throwing it the way we face.
const PARRY_LEAD := 0.04    ## Tap shield this long before their strike comes out.
const FULL_JUMP_FRAMES := 10 ## Hold jump this long for a full jump (past Wrestler.SHORT_HOP_WINDOW).
const SHORT_HOP_CHANCE := 0.1 ## Now and then, short hop and swing in the air instead of a ground move.
const REACT_SPREAD := 4     ## Reactions take up to this many frames longer, now and then.
const REACH_MARGIN := 6.0   ## Only throw a move with them at least this far inside its reach.
const ELBOW_DROP_LEAD := 0.5  ## Seconds from the jump to an elbow drop landing: they have to stay down that long.
## Chance, getting up with the foe right there, to do something about it:
## kick out from the mat or roll away (Wrestler._wake_up_choice()).
const WAKE_UP := {"easy": 0.1, "normal": 0.35, "hard": 0.6}
const WAKE_UP_RANGE := 150.0
## Chance, when we see them left open right next to us, to roll them up.
const ROLL_UP := {"easy": 0.04, "normal": 0.1, "hard": 0.18}
const ROLL_UP_FRAMES := 20.0  ## (Spread over about this many frames of them being open.)

var _tacks_target: Item = null   ## The thumbtacks we're dragging someone over to (see _tacks_plan()).
var difficulty: String
var match_type: String = "standard"  ## Set by main.gd: "tag", "rumble" and "cash" change the plan (Wood & Steel plays like "cash").
var calm: float = 1.0      ## Over 1: waits longer between attacks and backs off more (early story chapters).
var _cfg: Dictionary
var _wants_tag: bool = false  ## Tag team: heading to our corner to tag out.
const TAG_CORNER_WHIP := 0.3  ## Tag team: chance a throw is a whip into our own corner (partner on the apron holds them).
var _held := {}            ## action -> frames left to hold it.
var _was_held := {}        ## What was held last frame, for "just pressed".
var _queue: Array = []     ## Planned presses: [frames_from_now, action, hold_frames].
var _cooldown: int = 0     ## Frames until the next decision.
var _still_frames: int = 0       ## How long we've stood on the same spot (to notice being stuck).
var _last_spot := Vector2.ZERO
var _saw_attack: bool = false  ## Already decided how to react to their current attack.
var _react_left: int = -1      ## Frames until we've seen their strike coming and can do something about it.
var _parry_foe: Wrestler = null   ## Going to parry this wrestler's strike: tap shield just before it lands.
var parry_tap: bool = false       ## This shield press is a parry try (Wrestler._start_shield() reads it).
var _was_grabbed: bool = false
var _woke: bool = false           ## Already picked how to get up this time.
var _rev_plan: int = -1           ## This hold, we'll reverse: the grab itself (Wrestler.State.HOLDING) or their throw (THROWING).
var _escape_wall := Vector2.ZERO  ## Steel Cage: the wall we're making for ((1, 0) right...).
var _use_door: bool = false       ## ...or the door.
var _go_up: bool = false          ## Satan's Shed: taking it up to the roof...
var _roof_wait: int = 0           ## ...and frames spent up there waiting for them to follow.
var _table: Node2D = null         ## Holding someone: the table we're taking them to (an announce table or a table item).
var _was_holding: bool = false
var _fetch: Item = null           ## The weapon we're walking over to pick up.
var _fetch_think: int = 0         ## Frames until we next think about fetching one.
var _set_up: Item = null          ## A folded-up table we're going to open up and stand somewhere...
var _set_up_think: int = 0        ## ...frames until we next think about it...
var carrying: bool = false        ## ...and this grab is for picking it up (Wrestler reads it).
var no_weapons: bool = false      ## A weapon shot's a DQ in this match (CountOut): never pick one up.
var _break_up: Wrestler = null    ## Triple Threat / Four Corners: the one covering someone else, who we're stopping...
var _break_up_seen: Wrestler = null  ## ...and the last cover we decided about (once each).
var _trip_in: int = randi_range(900, 1800)  ## No Holds Barred: frames until we think about taking it backstage (or back)...
var _heading_out: int = 0         ## ...frames left on the way to the gate (or the door)...
var _trip_exit := Vector2.INF     ## ...and where it is (a new one means we went through).
var _spring_rope := Vector2.ZERO  ## Heading for these ropes to springboard off them at the foe...
var _spring_frames: int = 0       ## ...giving up after this many frames.
var _spring_think: int = 0        ## Frames until we next think about a springboard.
var _foe_was_out: bool = false    ## They were outside the ring last frame.
var _dive_out: bool = false       ## They went outside: we're diving over the top onto them.


func _init(level: String = "normal") -> void:
	difficulty = level
	_cfg = SETTINGS.get(level, SETTINGS["normal"])


# --- What the wrestler asks ---

func is_pressed(action: String) -> bool:
	return _held.has(action)


func is_just_pressed(action: String) -> bool:
	return _held.has(action) and not _was_held.has(action)


func axis() -> float:
	return (1.0 if is_pressed("right") else 0.0) - (1.0 if is_pressed("left") else 0.0)


## Down (toward the camera) is +1, up is -1. Same as Wrestler._depth_dir().
func depth_axis() -> float:
	return (1.0 if is_pressed("down") else 0.0) - (1.0 if is_pressed("up") else 0.0)


# --- Thinking ---

func think(me: Wrestler, _delta: float) -> void:
	_advance_buttons()
	parry_tap = false  # Only counts the frame we tap.
	if difficulty == "bag" or not me.can_act or me.opponent == null:
		return
	var foe := me.opponent
	_cooldown -= 1
	if _react_left > 0:
		_react_left -= 1
	if me._escaping:
		return  # Over the cage and dropping outside: hands off, or we'd steer back in.
	if _parry_foe and _try_parry(me):
		return
	# Just got hold of someone: is there a table nearby to put them through?
	var holding := me.state == Wrestler.State.HOLDING
	if holding and not _was_holding:
		_table = _nearest_table(me) if randf() < float(_cfg["tables"]) / calm else null
		if match_type == "casket" and foe.toll() >= 30.0 and randf() < 0.85:
			_table = _casket(me)  # Into the casket with them!
	_was_holding = holding
	# Just got grabbed: one roll for the whole hold, and which part to reverse.
	var grabbed := me.state == Wrestler.State.GRABBED
	if grabbed and not _was_grabbed:
		_rev_plan = -1
		if randf() < float(_cfg.get("reversal", 0.0)) / calm:
			_rev_plan = [Wrestler.State.HOLDING, Wrestler.State.THROWING].pick_random()
	_was_grabbed = grabbed

	if me.state != Wrestler.State.GETUP:
		_woke = false
	match me.state:
		Wrestler.State.GETUP when not _woke:
			_wake_up(me, foe)
		Wrestler.State.SUBMITTED when me.rope_breaks and me.ring:
			_crawl_to_ropes(me)
			if randf() < float(_cfg["mash"]):
				_tap(["attack", "jump", "grab"].pick_random(), 2)
		Wrestler.State.GRABBED when me.reversal_button() != "":
			# A window to reverse it: if this is the one we picked, press the same button.
			if me._holder.state == _rev_plan:
				_rev_plan = -1
				_plan(randi_range(1, 4), me.reversal_button(), 2)
		Wrestler.State.GRABBED, Wrestler.State.KNOCKDOWN, Wrestler.State.PINNED, Wrestler.State.SUBMITTED, \
				Wrestler.State.GROUND_HELD, Wrestler.State.LOCKUP:
			if randf() < float(_cfg["mash"]):  # Mash to escape / get up.
				_tap(["attack", "jump", "grab"].pick_random(), 2)
		Wrestler.State.HOLDING:
			if me.finisher_ready():
				_tap("finisher")
			elif _table and _table_plan(me, foe):
				pass
			elif _tacks_plan(me, foe):
				pass
			elif me._corner_hold and _cooldown <= 0:
				_tap("attack")  # Superplex!
				_cooldown = _cfg["think"]
			elif _cooldown <= 0 and me.is_on_floor():
				if randf() < float(_cfg["air_throw"]) and me.can_lift(foe):
					_tap("jump")  # Leap with them, then throw on the way up.
					_plan(14, _pick_air_throw(me, foe), 2)
					_cooldown = 40
				else:
					var pick := _pick_throw(me, foe)
					if pick == "grab" and randf() < 0.5:
						_hold(["up", "down"].pick_random(), 3)  # Whip them into a corner (a diagonal).
						_hold("right" if me.facing == 1 else "left", 3)
					_tap(pick)
					_cooldown = _cfg["think"]
		Wrestler.State.GROUND_HOLD:
			# Holding them on the mat: cover, crank a submission, or drag them up for a throw.
			# Tap Out: they'd just crawl to the ropes from here, so drag them to the middle first.
			if me.submissions_only and me.rope_breaks and me.ring and _rope_dist(foe) < SUB_ROPE_CLEARANCE \
					and me._hold_timer < me._ground_hold_left * 0.6:
				_drag_to_middle(me)
				return
			if match_type == "casket" and _cooldown <= 0:
				_tap("grab")  # Haul them up and over to the casket.
				_cooldown = _cfg["think"]
				return
			if _cooldown <= 0:
				var roll := randf()
				if roll < 0.35:
					_tap("attack")  # A few punches first.
					_cooldown = 20
					return
				if foe.toll() > 60.0 and roll < 0.7 and not me.submissions_only and _pin_counts(me, foe):
					_hold("down", 3)
					_tap("grab")
				elif roll < 0.8 or me.submissions_only:  # (Tap Out: holds are the only way to win.)
					_hold(["left", "up", "right"].pick_random(), 3)  # Pick a hold.
					_tap("heavy")
				else:
					_tap("grab")
				_cooldown = _cfg["think"]
		Wrestler.State.NORMAL, Wrestler.State.RUNNING:
			_neutral(me, foe)
		Wrestler.State.CLIMBING:
			_climb(me)


## Getting up with them standing over us: sometimes kick out from the mat
## (if they're in front of us) or roll away from them.
func _wake_up(me: Wrestler, foe: Wrestler) -> void:
	_woke = true
	var dx := foe.global_position.x - me.global_position.x
	if absf(dx) > WAKE_UP_RANGE or absf(foe.depth - me.depth) > 40.0 or not foe.is_in_play() \
			or foe.is_lying() or randf() >= float(WAKE_UP.get(difficulty, 0.0)) / calm:
		return
	if absf(dx) < 100.0 and randf() < 0.55:
		_hold("heavy", 3)  # Kick them off us as we come up.
	else:
		var frames := int(me._getup_left * 60.0) + 4  # (Held until we're up.)
		_hold("shield", frames)
		_hold("right" if dx < 0.0 else "left", frames)  # Roll away from them.


func _neutral(me: Wrestler, foe: Wrestler) -> void:
	var dx := foe.global_position.x - me.global_position.x
	var dz := foe.depth - me.depth
	var toward := "right" if dx > 0.0 else "left"
	var away := "left" if dx > 0.0 else "right"
	var ring := me.ring

	# Knocked them flat with time to spare: play to the crowd now and then.
	if foe.state == Wrestler.State.KNOCKDOWN and foe._down_left > Wrestler.TAUNT_TIME + 0.3 \
			and me.state == Wrestler.State.NORMAL and me.is_on_floor() and absf(dx) > 50.0 and randf() < TAUNT_CHANCE:
		_tap("taunt")
		return

	# Left open right in front of us: now and then, roll them up.
	if me.state == Wrestler.State.NORMAL and _cooldown <= 0 and me.roll_up_target() == foe \
			and randf() < float(ROLL_UP.get(difficulty, 0.0)) / ROLL_UP_FRAMES / calm:
		_hold("down", 3)
		_tap("grab")
		_cooldown = _cfg["think"]
		return

	# 0. Stood on one spot for two seconds (walking into a wall, after
	# something we can't reach): give up on the plan and go after them.
	var spot := Vector2(me.global_position.x, me.depth)
	_still_frames = _still_frames + 1 if spot.distance_to(_last_spot) < 1.0 else 0
	_last_spot = spot
	if _still_frames > 120 and not me.on_shed_roof():  # (Up there, standing still is waiting for them.)
		_still_frames = 0
		_wants_tag = false
		_hold(toward, 30)
		_hold("down" if dz > 0.0 else "up", 30)
		_tap("jump")
		return

	# 1. Falling toward the pit: get back.
	if not me.in_shed() and not me.is_on_floor() and (me.global_position.x < me.walls.position.x + 80.0 or me.global_position.x > me.walls.end.x - 80.0
			or me.global_position.y > 600.0 or me.depth > 620.0):
		_recover(me)
		return

	if match_type == "shed" and _shed_plan(me, foe):
		return
	if (me.break_ups or me.brawling) and _break_up_plan(me):
		return
	if match_type in MatchRules.BACKSTAGE_TRIPS and _nhb_plan(me, foe):
		return
	if match_type == "casket" and _casket_plan(me, foe):
		return

	# 2. Down on the ringside floor while they're in the ring: climb back in.
	var me_in := _on_ring(me)
	var foe_in := _on_ring(foe)
	if me.brawling and foe_in and not me_in:
		return  # Tag team: came down to brawl. The ring's for the legal men.
	var counts: Array = COUNT_OUT.get(difficulty, [6, 99])
	var beat_the_count := me.count_out >= int(counts[0])  # (Before the ref gets to 10.)
	# Laid them out on the floor where a pin won't count: back in, and let
	# the count do the work (they'll have to come back in to us).
	var leave_them := me.pins_in_ring and not me.brawling and not foe_in and foe.is_lying() and not foe._laid_on and match_type != "rumble"
	beat_the_count = beat_the_count or leave_them
	if not me_in and (foe_in or _wants_tag or beat_the_count) and (me.is_on_floor() or beat_the_count):
		var out_x := absf(me.global_position.x - ring.global_position.x) - ring.width / 2.0
		var out_z := absf(me.depth) - ring.depth / 2.0
		if out_x > -20.0:
			_hold("right" if ring.global_position.x > me.global_position.x else "left", 3)
		if out_z > -20.0:
			_hold("up" if me.depth > 0.0 else "down", 3)
		if maxf(out_x, out_z) < 70.0:
			_tap("jump")
			_plan(14, "jump", 2)
		return
	# They went outside the ring: walk into the ropes after them to roll
	# under, or springboard over the top onto them. (Not in Over the Top:
	# whoever's outside is out, or on their way in.)
	if not foe_in and not _foe_was_out:
		_dive_out = randf() < float(_cfg.get("dive_out", 0.0)) * _flyer(me) / calm
	_foe_was_out = not foe_in
	if me_in and not foe_in and (foe.count_out >= int(counts[1]) or (leave_them and not _dive_out)):
		if me.state == Wrestler.State.NORMAL and me.is_on_floor() and randf() < TAUNT_CHANCE:
			_tap("taunt")
		return  # Stay in here and let the ref count them out.
	if me_in and not foe_in and me.is_on_floor() and match_type != "rumble":
		_hold(toward, 3)
		if absf(dz) > 10.0:
			_hold("down" if dz > 0.0 else "up", 3)
		var rope := me._rope_behind_push()
		if _dive_out and rope != Vector2.ZERO and me._outside_target(rope) and foe.is_on_floor():
			_dive_out = false
			_tap(["attack", "heavy"].pick_random())  # Over the top rope onto them!
		return

	if match_type == "tag" and _tag_plan(me):
		return
	if match_type == "cash" and _cash_plan(me, foe, dx):
		return
	if match_type == "cage" and _cage_plan(me, foe):
		return

	# Laid out on a table: jump up and drop a leg on them, through it.
	if foe._laid_on and foe.is_lying() and is_instance_valid(foe._laid_on) and me.is_on_floor() \
			and not (foe._laid_on is StageBlock and (foe._laid_on as StageBlock).kind == "casket"):
		_drop_through_table(me, dx, dz)
		return

	# Slumped in the corner: walk up and grab them for a superplex (or splash them).
	if foe.in_corner() and me.is_on_floor():
		if absf(dx) < 70.0 and absf(dz) < Wrestler.HIT_DEPTH and _cooldown <= 0:
			_tap("grab" if randf() < 0.6 else "heavy")
			_cooldown = _cfg["think"]
		else:
			_hold(toward, 3)
			_line_up(dz)
		return
	# They're down and we're next to them: go for the pin, or grab them
	# (a ground hold, then a submission or pulling them up).
	var hold_down := me.pins_allowed or me.submissions_only or match_type == "casket"  # (Casket: grab them, to haul them over to it.)
	if hold_down and foe.state == Wrestler.State.KNOCKDOWN and foe._down_on_mat and absf(dx) < Wrestler.PIN_RANGE - 10.0 \
			and absf(dz) < Wrestler.HIT_DEPTH and me.is_on_floor() and _cooldown <= 0 and randf() < 0.5:
		if foe.toll() > 60.0 and randf() < 0.75 and _pin_counts(me, foe):
			_hold("down", 3)  # Pin: more likely to stick at high %.
		_tap("grab")
		_cooldown = _cfg["think"]
		return
	# They're down further away: walk over for the cover (pins and submissions
	# are the only way to take a stock).
	if hold_down and foe.state == Wrestler.State.KNOCKDOWN and foe._down_on_mat and me.is_on_floor() \
			and absf(dx) < 400.0 and randf() < 0.8:
		if absf(dx) > Wrestler.PIN_RANGE - 30.0:
			_hold(toward, 3)
		_line_up(dz)
		return

	# Finisher ready and they're close: do it.
	# (It has to connect, so wait until they're in reach, in front, and not lying down.)
	if me.finisher_ready() and absf(dx) < Wrestler.FINISHER_RANGE - 10.0 and absf(dz) < Wrestler.HIT_DEPTH * 0.7 \
			and signf(dx) == me.facing and not foe.is_lying() and me.is_on_floor() and _cooldown <= 0:
		_tap("finisher")
		_cooldown = 10
		return
	if me.finisher_ready() and me.is_on_floor():
		_hold(toward, 3)  # Close in for it.
		_line_up(dz)

	if me.state == Wrestler.State.RUNNING:
		# Off the ropes: running lariat if they're in front, otherwise stop.
		if signf(dx) == me.facing and absf(dx) < 150.0:
			_tap("heavy")
		elif signf(dx) != me.facing:
			_tap(away if me.facing == 1 else toward)  # Tap back to brake.
		return

	# 3. Defend: shield when they wind up a strike at us. (Decided once per
	# attack, so a higher shield chance really means "reads you more often".)
	# Like a person, we only see it coming a moment after it starts: a quick
	# jab is in before we can react, a big lariat isn't.
	var foe_striking := foe.state == Wrestler.State.ATTACK and foe.current_move != "grab"
	if foe_striking and not _saw_attack and absf(dx) < 140.0:
		_saw_attack = true
		_react_left = int(_cfg.get("react", 16)) + randi_range(0, REACT_SPREAD)
	var still_coming := foe_striking and foe.move_time() < float(foe._move["startup"]) + float(foe._move["active"])
	if still_coming and _react_left == 0 and absf(dx) < 140.0 and me.is_on_floor():
		_react_left = -1
		if foe.current_move == "finisher_strike":
			# A finisher goes through a shield: the only answer is to get away.
			if randf() < float(_cfg["shield"]):
				_hold(away, 18)
				_tap("jump")
				_cooldown = 18
			return
		if randf() < float(_cfg.get("parry", 0.0)) / calm:
			_parry_foe = foe  # Read it: wait for the moment and tap shield (see _try_parry()).
			return
		if randf() < float(_cfg["shield"]):
			_hold("shield", 18)
			_cooldown = 18
			return
	if not foe_striking:
		_saw_attack = false
		_react_left = -1

	# Open up a table that's lying folded, so there's one to put them through.
	if _set_up_table(me, foe):
		return
	# Go and pick up a weapon lying about (a chair, a pipe...).
	if _fetch_weapon(me, foe):
		return
	# A fire extinguisher: spray them when they're close in front.
	if me.item and me.item.kind == Item.Kind.EXTINGUISHER and absf(dx) > 50.0 and absf(dx) < Item.SPRAY_RANGE - 30.0 \
			and absf(dz) < Wrestler.HIT_DEPTH and signf(dx) == me.facing and foe.can_be_dazed() and randf() < 0.08:
		_tap("heavy")
		return
	# A bag of thumbtacks: pour them out when they're close, then put them on them.
	if me.item and me.item.kind == Item.Kind.THUMBTACKS and absf(dx) < 260.0 and absf(dz) < 80.0 \
			and _tacks_near(me) == null and randf() < 0.25:
		_tap("heavy")
		return
	# Carrying a chair and they're far off: throw it at them sometimes.
	if me.item and me.item.kind != Item.Kind.EXTINGUISHER and me.item.kind != Item.Kind.THUMBTACKS and absf(dx) > 220.0 and absf(dx) < 480.0 and absf(foe.global_position.y - me.global_position.y) < 30.0 \
			and signf(dx) == me.facing and randf() < 0.03:
		_tap("heavy")
		return

	if _springboard_plan(me, foe, dx, dz):
		return

	# 4. Get in range, and lined up in depth.
	if absf(dz) > LINE_UP:
		_line_up(dz)
		if absf(dx) > ATTACK_RANGE:
			_hold(toward, 2)
		return
	if absf(dx) > ATTACK_RANGE:
		_hold(toward, 2)
		# They're coming off the ropes at us: lariat them on the way in.
		if foe.state == Wrestler.State.RUNNING and signf(foe.velocity.x) == -signf(dx) and absf(dx) < 170.0:
			_tap("heavy")
		return

	if foe._invincible_left > 0.0 and foe.state in [Wrestler.State.GETUP, Wrestler.State.NORMAL, Wrestler.State.DODGE]:
		return  # Getting up (or rolling): a swing now goes straight through them. Wait for it.
	if _cooldown > 0:
		return
	_cooldown = int(float(_cfg["think"]) * calm)
	if randf() < float(_cfg["mistakes"]):
		_hold(away, 8)  # Hesitate. Easy CPUs do this a lot.
		return
	if randf() < minf(float(_cfg["rest"]) * calm, 0.8):
		# Catch a breath: back off a step and wait, instead of swinging again.
		var rest := int(randf_range(20.0, 45.0) * calm)
		_hold(away, rest / 2)
		_cooldown += rest
		return

	# 5. Pick an attack. Holding a direction changes the move, so only hold
	# "toward" when we want a side move (or need to turn around).
	if signf(dx) != me.facing:
		_hold(toward, 2)
	if me.item:
		_tap("attack")  # Chair shot!
		return
	var dist := absf(dx)
	if foe.is_lying():
		# Only if it lands before they're up (getting up, nothing touches them).
		var down_for: float = foe._down_left if foe._down_on_mat else 0.0
		if dist < _reach(me, "stomp", true) and down_for > _startup(me, "stomp") + 0.05 and randf() < 0.5:
			_hold("down", 3)
			_tap("heavy")  # Stomp!
		elif dist < _reach(me, "elbow_drop", true) and down_for > ELBOW_DROP_LEAD:
			_tap("jump")
			_plan(12, "down", 4)  # (Only briefly: down also walks toward the camera.)
			_plan(14, "attack", 2)  # Elbow drop!
		# (Otherwise they'd be up before it lands: wait for them.)
	elif foe.global_position.y < me.global_position.y - 60.0:
		if dist < _reach(me, "uppercut"):
			_hold("up", 3)
			_tap(["heavy", "attack"].pick_random())  # Uppercut or headbutt someone above us.
	elif randf() < SHORT_HOP_CHANCE and me.is_on_floor() and foe.is_on_floor() and dist < _reach(me, "flying_elbow"):
		_tap("jump", 2)  # Short hop...
		_plan(4, ["attack", "heavy"].pick_random(), 2)  # ...flying elbow or dropkick.
	else:
		# Out on the floor near a table: grab them, to put them through it.
		var grab_chance := 0.3
		if not _on_ring(me) and _nearest_table(me):
			grab_chance += 0.4 * float(_cfg["tables"]) / calm
		# Each attack, how often we'd pick it, and which way to hold for it.
		# Only the ones that reach them from here.
		var picks := [
			["grab", grab_chance, ""], ["jab", 0.12, ""], ["big_boot", 0.12, toward], ["leg_sweep", 0.08, "down"],
			["lariat", 0.14, ""], ["spear", 0.12, toward], ["uppercut", 0.12, "up"],
		]
		var full := me.meter >= Wrestler.METER_MAX  # (Heavy is the signature then, whichever way we hold.)
		var total := 0.0
		for pick in picks:
			var move: String = me.signature if full and pick[0] in HEAVIES else pick[0]
			if (pick[0] == "grab" and not foe.is_on_floor()) or dist > _reach(me, move):
				pick[1] = 0.0
			total += pick[1]
		if total <= 0.0:
			_hold(toward, 6)  # Nothing reaches from here: step in.
			return
		var r := randf() * total
		for pick in picks:
			r -= pick[1]
			if r > 0.0 or pick[1] <= 0.0:
				continue
			if pick[2] != "":
				_hold(pick[2], 3)
			if pick[0] == "grab":
				_tap("grab")
			elif pick[0] in HEAVIES:
				_tap("heavy")  # Lariat, spear or uppercut.
			else:
				_tap("attack")  # Jab, big boot or leg sweep.
			if pick[0] == "jab" and randf() < float(_cfg.get("combo", 0.0)):
				_plan(COMBO_TAP, "attack", 2)  # ...hook...
				if randf() < float(_cfg.get("combo", 0.0)) + 0.2:
					_plan(COMBO_TAP * 2 + 2, "attack", 2)  # ...and the kick.
			break


const HEAVIES := ["lariat", "spear", "uppercut"]


## How far in front of us (middle to middle) `move` reaches someone,
## standing or lying down: its hitbox, their body, and how far its lunge
## carries us before it's over.
static func _reach(me: Wrestler, move: String, lying: bool = false) -> float:
	var m := Wrestler.move_data(Archetypes.version(me.archetype, move))
	var hitbox: Vector2 = m["hitbox_offset"]
	var size: Vector2 = m["hitbox_size"]
	var body := (Wrestler.LYING_HURTBOX if lying else Wrestler.STAND_HURTBOX).size.x / 2.0
	var t := float(m["startup"]) + float(m["active"])
	var lunge := float(m.get("lunge", 0.0))
	var slow := me.ground_accel * 0.5  # (How fast a lunge slides to a stop: Wrestler._state_attack().)
	var carried := lunge * lunge / (2.0 * slow) if lunge / slow < t else lunge * t - slow * t * t / 2.0
	return hitbox.x + size.x / 2.0 + body + carried - REACH_MARGIN


static func _startup(me: Wrestler, move: String) -> float:
	return float(Wrestler.move_data(Archetypes.version(me.archetype, move))["startup"])


## Light, quick wrestlers fly off the ropes a lot more than the big men.
func _flyer(me: Wrestler) -> float:
	return clampf(1.7 - me.weight, 0.25, 1.0)


## Now and then, with them a little way off: back up to the ropes behind us
## and springboard off them at them (a moonsault, a crossbody, a cutter, a
## 450 if they're down). Returns true while busy with it.
func _springboard_plan(me: Wrestler, foe: Wrestler, dx: float, dz: float) -> bool:
	var ring := me.ring
	if ring == null or me.state != Wrestler.State.NORMAL or not me.is_on_floor() or me.item \
			or not _on_ring(me) or not _on_ring(foe) or me.cage or match_type == "rumble":
		_spring_rope = Vector2.ZERO
		return false
	if _spring_rope == Vector2.ZERO:
		_spring_think -= 1
		if _cooldown > 0 or _spring_think > 0 or absf(dx) < 130.0 or absf(dx) > 420.0 or absf(dz) > 120.0:
			return false
		_spring_think = 30
		var back_gap := (me.global_position.x - ring.rope_left()) if dx > 0.0 else (ring.rope_right() - me.global_position.x)
		if back_gap > 170.0 or randf() >= float(_cfg.get("springboard", 0.0)) * _flyer(me) / calm:
			return false
		_spring_rope = Vector2(-signf(dx), 0)
		_spring_frames = 70
	_spring_frames -= 1
	if _spring_frames <= 0 or absf(dx) < 70.0 or signf(dx) == _spring_rope.x:
		_spring_rope = Vector2.ZERO  # They closed in (or got round us): forget it.
		return false
	_hold("right" if _spring_rope.x > 0.0 else "left", 3)
	if me._rope_behind_push() == _spring_rope:
		_spring_rope = Vector2.ZERO
		_cooldown = int(float(_cfg["think"]) * calm)
		if foe.is_lying():
			_tap("heavy")  # 450 splash
		else:
			_tap(["attack", "heavy", "grab"].pick_random())  # Crossbody, moonsault or cutter.
	return true


## Casket Match: the casket (a prop by the ring), or null.
func _casket(me: Wrestler) -> StageBlock:
	for block in me._props():
		if block.kind == "casket":
			return block
	return null


## Casket Match: they're lying in the casket, so go and stand by it (that
## shuts the lid). Returns true while doing that.
func _casket_plan(me: Wrestler, foe: Wrestler) -> bool:
	var c := _casket(me)
	if c == null or not foe.is_lying() or not c.covers(foe.global_position.x, foe.depth) \
			or absf(foe.global_position.y - c.global_position.y) > 8.0 or _on_ring(me):
		return false
	var side := 1.0 if me.global_position.x > c.global_position.x else -1.0
	_walk_to(me, Vector2(c.global_position.x + side * (c.width / 2.0 + 40.0), c.depth_center))
	return true


## No Holds Barred: now and then, with them down (or just because), head
## for the way out (the gate behind the ring, or the corridor's ARENA door)
## and walk into it: the fight goes through with us. Returns true while
## heading there.
func _nhb_plan(me: Wrestler, foe: Wrestler) -> bool:
	_trip_in -= 1
	var exit: Vector2 = me.get_meta("exit", Vector2.INF)
	if exit == Vector2.INF:
		return false
	if exit != _trip_exit:
		_trip_exit = exit  # (Just went through: forget about it for now.)
		_heading_out = 0
	if _heading_out <= 0:
		if _trip_in > 0 or not me.is_on_floor() or (foe.state != Wrestler.State.KNOCKDOWN and randf() > 0.01):
			return false
		_trip_in = randi_range(1500, 3000)
		_heading_out = 600
	_heading_out -= 1
	var ring := me.ring
	var x := me.global_position.x
	if _on_ring(me):
		# Out under the back ropes first (walking into them rolls us under).
		_walk_to(me, Vector2(clampf(x, ring.rope_left() + 60.0, ring.rope_right() - 60.0), ring.rope_back() - 60.0))
		return true
	# The ring's in the way of the gate: round the side of it first.
	if ring.width > 0.0 and absf(x - ring.global_position.x) < ring.width / 2.0 + 50.0 and me.depth > ring.rope_back() - 40.0 \
			and absf(exit.x - ring.global_position.x) < ring.width / 2.0:
		var side := 1.0 if x > ring.global_position.x else -1.0
		_walk_to(me, Vector2(ring.global_position.x + side * (ring.width / 2.0 + 90.0), me.depth - 40.0))
		return true
	_walk_to(me, Vector2(exit.x, exit.y))
	if absf(x - exit.x) < 50.0:
		_hold("up", 3)
	return true


## The nearest unbroken table to us, down on the floor with it: an announce
## table (or a crate, backstage) or a table item standing there. Null if
## there isn't one within TABLE_SEEK, or we're up in the ring.
## Waiting to parry: tap shield a moment before their strike comes out.
## True while we're still waiting (so nothing else gets pressed).
func _try_parry(me: Wrestler) -> bool:
	var foe := _parry_foe
	if not is_instance_valid(foe) or foe.state != Wrestler.State.ATTACK or me.state != Wrestler.State.NORMAL \
			or not me.is_on_floor():
		_parry_foe = null
		return false
	if foe.move_time() >= float(foe._move.get("startup", 0.0)) - PARRY_LEAD:
		_parry_foe = null
		parry_tap = true
		_tap("shield")
	return true


func _nearest_table(me: Wrestler) -> Node2D:
	if not me.is_on_floor() or (me.ring and _on_ring(me)):
		return null
	var best: Node2D = null
	var best_d := TABLE_SEEK
	for block in me._props():
		if not block.breakable or block.broken or block.kind == "roof" \
				or me.global_position.y < block.global_position.y + 20.0:
			continue
		var gx := maxf(absf(me.global_position.x - block.global_position.x) - block.width / 2.0, 0.0)
		var gz := maxf(absf(me.depth - block.depth_center) - block.depth / 2.0, 0.0)
		if gx + gz < best_d:
			best = block
			best_d = gx + gz
	for node in me.get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.kind != Item.Kind.TABLE or not t.is_standing() or absf(t.global_position.y - me.global_position.y) > 40.0:
			continue
		var d := maxf(absf(me.global_position.x - t.global_position.x) - t.size().x / 2.0, 0.0) + absf(me.depth - t.depth)
		if d < best_d:
			best = t
			best_d = d
	return best


## Holding someone, with a table picked out (_table): drag them over to it and
## slam them through it, or Irish whip them into it to lay them out on top.
## Returns true while busy with that (false: forget the table, throw as usual).
func _table_plan(me: Wrestler, foe: Wrestler) -> bool:
	var block := _table as StageBlock
	var item := _table as Item
	if not is_instance_valid(_table) or (block and block.broken) or (item and not item.is_standing()) \
			or me.hold_left_ratio() < 0.2 or not me.is_on_floor():
		_table = null
		return false
	var x := foe.global_position.x
	var z := foe.depth
	if block:
		# Right beside it: slam them down and they go through it.
		if foe._table_beside() == block:
			if _cooldown <= 0:
				_tap("heavy" if randf() < 0.6 else "finisher")  # DDT, or the gorilla press.
				_table = null
				_cooldown = _cfg["think"]
			return true
		# Lined up with its side: whip them into it (it lays them out on top).
		var side := 1 if block.global_position.x > x else -1
		var gap := absf(block.global_position.x - x) - block.width / 2.0
		# (Always whip if we're the one between them and it: dragging would only
		# walk us into the table, and the hold would run out.)
		var in_the_way := absf(block.global_position.x - me.global_position.x) < absf(block.global_position.x - x)
		if absf(z - block.depth_center) < block.depth / 2.0 - 12.0 and gap > 0.0 and gap < 450.0 \
				and (in_the_way or me.hold_left_ratio() < 0.45 or (_cooldown <= 0 and randf() < 0.5)):
			_whip(side)
			_table = null
			_cooldown = _cfg["think"]
			return true
		# Otherwise drag them over to it (or until they're lined up for the whip).
		var tx := clampf(x, block.global_position.x - block.width / 2.0 - 20.0, block.global_position.x + block.width / 2.0 + 20.0)
		var tz := clampf(z, block.depth_center - block.depth / 2.0 + 15.0, block.depth_center + block.depth / 2.0 - 15.0)
		if absf(tx - x) > 4.0:
			_hold("right" if tx > x else "left", 2)
		if absf(tz - z) > 4.0:
			_hold("down" if tz > z else "up", 2)
		return true
	# A table item: line them up with it, then whip them into it.
	var gap_x := absf(item.global_position.x - x) - item.size().x / 2.0
	if absf(item.depth - z) < 25.0:
		if gap_x > 0.0 and gap_x < 450.0 and _cooldown <= 0:
			_whip(1 if item.global_position.x > x else -1)
			_table = null
			_cooldown = _cfg["think"]
	else:
		_hold("down" if item.depth > z else "up", 2)
		if gap_x < 30.0:
			_hold("right" if x > item.global_position.x else "left", 2)  # Off to one side of it first.
	return true


## Irish whip them left (-1) or right (1). Nothing up or down held, or it goes
## into a corner.
func _whip(dir: int) -> void:
	_held.erase("up")
	_held.erase("down")
	_held.erase("left" if dir == 1 else "right")
	_hold("right" if dir == 1 else "left", 3)
	_tap("grab")


## They're laid out on a table: get beside it, jump up and leg drop them through it.
func _drop_through_table(me: Wrestler, dx: float, dz: float) -> void:
	var toward := "right" if dx > 0.0 else "left"
	if absf(dx) > 80.0 or absf(dz) > 110.0:
		if absf(dx) > 40.0:
			_hold(toward, 2)
		_line_up(dz)
		return
	if _cooldown > 0:
		return
	_cooldown = 50
	# Jump onto (over) them, steering in the air, and come down with the leg drop.
	_tap("jump")
	_hold(toward, 10)
	if absf(dz) > 6.0:
		_hold("down" if dz > 0.0 else "up", 14)
	_plan(16, "down", 6)
	_plan(18, "heavy", 2)


## Walk over and pick up a weapon lying nearby, when they're not right on
## top of us (or they're down). Returns true while on the way.
func _fetch_weapon(me: Wrestler, foe: Wrestler) -> bool:
	if me.item or not me.is_on_floor() or no_weapons:
		_fetch = null
		return false
	var foe_down := foe.is_lying() or foe.state in [Wrestler.State.GETUP, Wrestler.State.DIZZY, Wrestler.State.RESPAWNING]
	var foe_near := absf(foe.global_position.x - me.global_position.x) < 100.0 and absf(foe.depth - me.depth) < 60.0
	if foe_near and not foe_down:
		_fetch = null
		return false
	if _fetch and not (is_instance_valid(_fetch) and _fetch.can_pick_up()):
		_fetch = null
	_fetch_think -= 1
	if _fetch == null and _fetch_think <= 0:
		_fetch_think = 90
		if randf() < float(_cfg["weapons"]) / calm:
			_fetch = _weapon_near(me)
	if _fetch == null:
		return false
	var cdx := _fetch.global_position.x - me.global_position.x
	var cdz := _fetch.depth - me.depth
	if absf(cdx) < Wrestler.PICKUP_RANGE - 12.0 and absf(cdz) < Wrestler.HIT_DEPTH - 10.0:
		_tap("grab")
		return true
	if absf(cdx) > Wrestler.PICKUP_RANGE - 16.0:
		_hold("right" if cdx > 0.0 else "left", 2)
	if absf(cdz) > 10.0:
		_hold("down" if cdz > 0.0 else "up", 2)
	return true


## A table lying folded up nearby: walk over, pick it up, and set it up (as
## often as we'd go for a table). Returns true while busy with it.
func _set_up_table(me: Wrestler, foe: Wrestler) -> bool:
	carrying = false
	if me.item and (me.item.kind == Item.Kind.TABLE or me.item.kind == Item.Kind.LADDER):
		_set_up = null
		_tap("grab")  # Got it: open it up right here.
		return true
	if me.item or not me.is_on_floor():
		_set_up = null
		return false
	var foe_near := absf(foe.global_position.x - me.global_position.x) < 140.0 and absf(foe.depth - me.depth) < 80.0
	if foe_near and not (foe.is_lying() or foe.state == Wrestler.State.DIZZY):
		_set_up = null
		return false
	if _set_up and not (is_instance_valid(_set_up) and _set_up.folded and _set_up.can_carry()):
		_set_up = null
	_set_up_think -= 1
	if _set_up == null and _set_up_think <= 0:
		_set_up_think = 150
		if randf() < float(_cfg["tables"]) / calm * 0.5:
			var best_d := WEAPON_SEEK
			for node in me.get_tree().get_nodes_in_group("items"):
				var it := node as Item
				if it.kind != Item.Kind.TABLE or not it.folded or not it.can_carry() \
						or absf(it.global_position.y - me.global_position.y) > 30.0:
					continue
				var d := absf(it.global_position.x - me.global_position.x) + absf(it.depth - me.depth)
				if d < best_d:
					_set_up = it
					best_d = d
	if _set_up == null:
		return false
	var cdx := _set_up.global_position.x - me.global_position.x
	var cdz := _set_up.depth - me.depth
	if absf(cdx) < 40.0 and absf(cdz) < Wrestler.HIT_DEPTH - 10.0:
		carrying = true
		_tap("grab")
		return true
	if absf(cdx) > 30.0:
		_hold("right" if cdx > 0.0 else "left", 2)
	if absf(cdz) > 10.0:
		_hold("down" if cdz > 0.0 else "up", 2)
	return true


## The closest weapon lying on our level within WEAPON_SEEK, or null.
func _weapon_near(me: Wrestler) -> Item:
	var best: Item = null
	var best_d := WEAPON_SEEK
	for node in me.get_tree().get_nodes_in_group("items"):
		var it := node as Item
		if not it.can_pick_up() or absf(it.global_position.y - me.global_position.y) > 30.0:
			continue
		var d := absf(it.global_position.x - me.global_position.x) + absf(it.depth - me.depth)
		if d < best_d:
			best = it
			best_d = d
	return best


## Walk toward their depth (up is away from the camera, down toward it).
## Triple Threat / Four Corners / Tornado Tag: someone else is pinning (or
## holding) a third wrestler (our partner, in a Tornado Tag), and that pin
## wins them the match. Run over and stomp them
## off it. (Easy CPUs don't always notice.)
const BREAK_UP_CHANCE := {"easy": 0.4, "normal": 0.8, "hard": 1.0}

func _break_up_plan(me: Wrestler) -> bool:
	var pinner: Wrestler = null
	for w in me.foes():
		if w.state in [Wrestler.State.PINNING, Wrestler.State.SUBMITTING, Wrestler.State.GROUND_HOLD] \
				and w._hold_target != me:
			pinner = w
			break
	if pinner == null:
		_break_up = null
		_break_up_seen = null
		return false
	if pinner != _break_up_seen:
		_break_up_seen = pinner
		_break_up = pinner if randf() < float(BREAK_UP_CHANCE.get(difficulty, 0.8)) else null
	if _break_up == null:
		return false
	var dx := pinner.global_position.x - me.global_position.x
	var dz := pinner.depth - me.depth
	if not me.is_on_floor():
		return true
	_line_up(dz)
	if absf(dx) > 45.0 or absf(dz) > LINE_UP:
		_hold("right" if dx > 0.0 else "left", 2)
		return true
	if signf(dx) != me.facing and absf(dx) > 8.0:
		_hold("right" if dx > 0.0 else "left", 2)
		return true
	_hold("down", 3)
	_tap("heavy")  # Stomp them off it.
	return true


func _line_up(dz: float) -> void:
	if absf(dz) > 6.0:
		_hold("down" if dz > 0.0 else "up", 2)


## Would a cover on them count? (Not out on the floor, unless it's a
## hardcore match: Wrestler.pins_in_ring.)
func _pin_counts(me: Wrestler, foe: Wrestler) -> bool:
	return not me.pins_in_ring or me.ring == null or me.ring.width <= 0.0 or me._in_ring(foe)


## Standing in the ring (not out on the floor)?
func _on_ring(w: Wrestler) -> bool:
	return w.ring.covers(w.global_position.x, w.depth) and w.global_position.y <= w.ring.global_position.y + 20.0


## Ground throws are on buttons: strike German suplex, heavy DDT, grab Irish
## whip, finisher gorilla press, shield hip toss.
## The standing throw on each button (Wrestler._state_holding()).
const TACKS_REACH := 220.0      ## A tack spill this close: throw them onto it...
const TACKS_THROW_CHANCE := 0.8 ## ...this often...
const TACKS_THROW_FROM := 70.0  ## ...once we've dragged them this close to it.
const THROW_BUTTONS := {"attack": "german_suplex", "heavy": "ddt", "finisher": "gorilla_press", "shield": "hip_toss"}


func _pick_throw(me: Wrestler, foe: Wrestler) -> String:
	if match_type == "rumble" and foe.toll() >= 25.0 and randf() > float(_cfg["mistakes"]):
		_aim(_nearest_ropes(me))  # Hip toss them at the nearest ropes, and over.
		return "shield"
	if _cfg["smart"] and foe.toll() >= 110.0:
		_aim(_nearest_ropes(me))
		return "shield"  # Hip toss: the throw that can win a ring-out.
	if match_type == "tag" and me.partner and me.partner.state == Wrestler.State.APRON and me.partner.brain \
			and me.ring and me.ring.inside_ropes(me.global_position.x, me.depth) and randf() < TAG_CORNER_WHIP:
		_aim(Vector2(me.corner, -1))  # Whip them into our corner: our partner holds them there.
		return "grab"
	var pick: String = ["attack", "heavy", "grab", "finisher", "shield"].pick_random()
	if me.favorites.get("german_suplex", 1.0) >= 1.4 and randf() < 0.6:
		pick = "attack"  # A German suplex fan: one more trip to German suplexes.
	if not me.can_lift(foe) and randf() > float(_cfg["mistakes"]):
		# A Giant: don't try picking them up (most of the time).
		var lifts := []
		for b in THROW_BUTTONS:
			if Archetypes.version(me.archetype, THROW_BUTTONS[b]) in Archetypes.LIFTS:
				lifts.append(b)
		if pick in lifts:
			pick = ["grab", "shield"].pick_random()
	if pick != "grab" and randf() < THROW_AIM_CHANCE:
		# Aim it somewhere (any of 8 ways): turn round with them first if we have to.
		_aim(Vector2(randi_range(-1, 1), randi_range(-1, 1)))
	return pick


## Holding them with thumbtacks on the mat nearby: drag them over, then
## powerbomb them (aimed that way) onto the tacks.
func _tacks_plan(me: Wrestler, foe: Wrestler) -> bool:
	var tacks := _tacks_near(me)
	if tacks == null or me.hold_left_ratio() < 0.15 or not me.is_on_floor() or not me.can_lift(foe):
		return false
	if _tacks_target != tacks:
		_tacks_target = tacks
		if randf() > TACKS_THROW_CHANCE:
			_tacks_target = null  # Not this time.
	if _tacks_target == null:
		return false
	var to := Vector2(tacks.global_position.x - me.global_position.x, tacks.depth - me.depth)
	if to.length() < TACKS_THROW_FROM:
		if _cooldown <= 0:
			_aim(Vector2(signf(roundf(to.x / 25.0)), signf(roundf(to.y / 25.0))))
			_tap("heavy")  # The powerbomb lands them just in front of us.
			_tacks_target = null
			_cooldown = _cfg["think"]
		return true
	if absf(to.x) > 10.0:
		_hold("right" if to.x > 0.0 else "left", 2)
	if absf(to.y) > 10.0:
		_hold("down" if to.y > 0.0 else "up", 2)
	return true


## A tack spill close enough to throw someone onto.
func _tacks_near(me: Wrestler) -> Item:
	for node in me.get_tree().get_nodes_in_group("tacks"):
		var t := node as Item
		if t.mode == Item.Mode.RESTING and absf(t.global_position.x - me.global_position.x) < TACKS_REACH \
				and absf(t.depth - me.depth) < TACKS_REACH and absf(t.global_position.y - me.global_position.y) < 30.0:
			return t
	return null


## Hold the stick this way (x: left/right, y: up/down the ring) as we pick
## a throw, so it lands that way. See Wrestler._aim_throw().
func _aim(way: Vector2) -> void:
	if way.x != 0.0:
		_hold("right" if way.x > 0.0 else "left", 3)
	if way.y != 0.0:
		_hold("down" if way.y > 0.0 else "up", 3)


## Which ropes are nearest: left/right (x) or back/front (y).
func _nearest_ropes(me: Wrestler) -> Vector2:
	var r := me.ring
	if r == null:
		return Vector2.ZERO
	var x := me.global_position.x
	var options := {Vector2.LEFT: x - r.rope_left(), Vector2.RIGHT: r.rope_right() - x,
			Vector2.UP: me.depth - r.rope_back(), Vector2.DOWN: r.rope_front() - me.depth}
	var best := Vector2.LEFT
	for k in options:
		if options[k] < options[best]:
			best = k
	return best


## Air throws: strike air suplex, heavy powerbomb, grab air toss, finisher sky toss.
func _pick_air_throw(me: Wrestler, foe: Wrestler) -> String:
	if match_type == "rumble" and _rope_ahead(me):
		return "grab"  # Air toss, over the top rope.
	if _cfg["smart"] and foe.toll() >= 100.0:
		return "grab"  # Air toss: hurl them out of the ring.
	return ["attack", "heavy", "grab", "finisher"].pick_random()


## Stuck in a submission: drag ourselves toward the nearest rope.
func _crawl_to_ropes(me: Wrestler) -> void:
	var r := me.ring
	var x := me.global_position.x
	var options := {"left": x - r.rope_left(), "right": r.rope_right() - x,
			"up": me.depth - r.rope_back(), "down": r.rope_front() - me.depth}
	var best := "left"
	for k in options:
		if options[k] < options[best]:
			best = k
	_hold(best, 2)


## How far `w` is from the nearest rope.
func _rope_dist(w: Wrestler) -> float:
	var r := w.ring
	var x := w.global_position.x
	return minf(minf(x - r.rope_left(), r.rope_right() - x), minf(w.depth - r.rope_back(), r.rope_front() - w.depth))


## In a ground hold: drag them toward the middle of the ring.
func _drag_to_middle(me: Wrestler) -> void:
	var r := me.ring
	var mid_x := (r.rope_left() + r.rope_right()) / 2.0
	var mid_z := (r.rope_back() + r.rope_front()) / 2.0
	if absf(me.global_position.x - mid_x) > 40.0:
		_hold("right" if mid_x > me.global_position.x else "left", 2)
	if absf(me.depth - mid_z) > 40.0:
		_hold("down" if mid_z > me.depth else "up", 2)


## Are the ropes we're facing nearer than the ones behind us?
func _rope_ahead(me: Wrestler) -> bool:
	var to_right := me.ring.rope_right() - me.global_position.x
	var to_left := me.global_position.x - me.ring.rope_left()
	return (to_right < to_left) == (me.facing == 1)


## Tag team: tired (high %) with a fresher partner on the apron? Walk to our
## corner and tag them in. Returns true while busy doing that.
func _tag_plan(me: Wrestler) -> bool:
	var p := me.partner
	if p == null or p.state != Wrestler.State.APRON:
		_wants_tag = false
		return false
	if not _wants_tag:
		var tired := me.toll() > 60.0 and me.toll() > p.toll() + 35.0
		# Our partner's calling for the tag: go and make it (a player's call, nearly always).
		var called := p.calling_for_tag() and randf() < (0.08 if p.brain == null else 0.03)
		if not called and (not tired or randf() > 0.03):
			return false
		_wants_tag = true
	if not me.is_on_floor() or not _on_ring(me):
		return false  # Tags happen from inside the ring.
	if me._foe_within(Wrestler.PICKUP_RANGE + 20.0):
		return false  # They're on us: fight them off first.
	if me.can_tag():
		_tap("grab")
		_wants_tag = false
		return true
	_hold("right" if me.apron_spot().x > me.global_position.x else "left", 2)
	_line_up(Wrestler.APRON_DEPTH - me.depth)
	return true


## Cash Grab: get to the ladder under the briefcase and climb it, or stop
## whoever's climbing it. Returns true while busy with the ladder.
func _cash_plan(me: Wrestler, foe: Wrestler, dx: float) -> bool:
	var ladder := _briefcase_ladder(me)
	if ladder == null or not me.is_on_floor() or me.item:
		return false
	# Anyone at all on the ladder comes first, not just whoever's nearest.
	var climber: Wrestler = null
	for w in me.foes():
		if w.state == Wrestler.State.CLIMBING and w.ladder == ladder:
			climber = w
	var foe_climbing := climber != null
	if climber:
		foe = climber
	var foe_busy := foe.is_lying() or foe.state in [Wrestler.State.HITSTUN, Wrestler.State.DIZZY,
			Wrestler.State.RESPAWNING, Wrestler.State.GETUP]
	if not foe_climbing and not foe_busy and absf(dx) < 160.0:
		return false  # Deal with them first.
	var lx := ladder.global_position.x - me.global_position.x
	var on_ring := absf(me.global_position.y - ladder.global_position.y) < 10.0
	if not on_ring:
		return false  # Get back in the ring first (handled above).
	var lz := ladder.depth - me.depth
	if absf(lx) > Wrestler.LADDER_RANGE - 15.0 or absf(lz) > LINE_UP:
		if absf(lx) > Wrestler.LADDER_RANGE - 15.0:
			_hold("right" if lx > 0.0 else "left", 2)
		_line_up(lz)
		return true
	if _cooldown > 0:
		return true
	_cooldown = _cfg["think"]
	if foe_climbing and foe.global_position.y < ladder.global_position.y - 130.0 and randf() < 0.45:
		# They're nearly at the top: knock the ladder over.
		if signf(lx) != me.facing:
			_hold("right" if lx > 0.0 else "left", 2)
		_tap("attack")
	else:
		_tap("jump")  # Climb!
	return true


## Steel Cage: drag down (or punch) anyone escaping, and make a break for it
## ourselves when they're down. Returns true while busy with that.
func _cage_plan(me: Wrestler, foe: Wrestler) -> bool:
	if not me.is_on_floor() or me.item:
		return false
	# Someone's getting out: stop them.
	for w in me.foes():
		if w.state == Wrestler.State.CLIMBING and w.cage_wall != Vector2.ZERO:
			_escape_wall = Vector2.ZERO
			var cx := w.global_position.x - me.global_position.x
			var cz := w.depth - me.depth
			var high := w.global_position.y < me.global_position.y - Wrestler.CAGE_PULL_HEIGHT + 10.0
			if absf(cx) < Wrestler.CAGE_PULL_RANGE - 15.0 and absf(cz) < Wrestler.CAGE_PULL_RANGE - 15.0:
				if _cooldown <= 0:
					_cooldown = _cfg["think"]
					if randf() < float(_cfg["mistakes"]):
						pass  # Too slow.
					elif not high:
						_tap("grab")  # By the leg, and down they come.
					elif randf() < 0.5:
						_tap("jump")  # Leap up and dropkick them off it.
						_plan(10, "heavy", 2)
						_cooldown = 40
					else:
						# Climb up after them (beside them) and punch them off.
						_hold("right" if w.cage_wall.x > 0.0 else ("left" if w.cage_wall.x < 0.0 else ("down" if w.cage_wall.y > 0.0 else "up")), 3)
						_plan(2, "jump", 2)
						_cooldown = 30
			else:
				if absf(cx) > 12.0:
					_hold("right" if cx > 0.0 else "left", 2)
				_line_up(cz)
			return true
	# Our turn to escape? When they're down or dazed, and sometimes when
	# they're far away. Stick with the plan once started.
	var foe_down := foe.is_lying() or foe.state in [Wrestler.State.GETUP, Wrestler.State.DIZZY, Wrestler.State.RESPAWNING]
	var far := absf(foe.global_position.x - me.global_position.x) + absf(foe.depth - me.depth) > 380.0
	if _escape_wall == Vector2.ZERO and not _use_door and _cooldown <= 0 and (foe_down or (far and randf() < 0.05)):
		_pick_exit(me, foe)
	if _escape_wall == Vector2.ZERO and not _use_door:
		return false
	if not foe_down and me._foe_within(Wrestler.PICKUP_RANGE + 30.0):
		_escape_wall = Vector2.ZERO  # They're on us: fight first.
		_use_door = false
		return false
	var ring := me.ring
	if _use_door:
		var tz := -me.depth
		if absf(tz) > 10.0:
			_line_up(tz)
		_hold("right", 3)
		if ring.rope_right() - me.global_position.x < Wrestler.SPRINGBOARD_RANGE and absf(me.depth) < Wrestler.DOOR_WIDTH / 2.0:
			_hold("grab", 3)
		return true
	# Walk to the wall and jump at it.
	var w := _escape_wall
	var dir := "right" if w.x > 0.0 else ("left" if w.x < 0.0 else ("down" if w.y > 0.0 else "up"))
	_hold(dir, 3)
	var gap := (ring.rope_right() - me.global_position.x) if w.x > 0.0 else \
			((me.global_position.x - ring.rope_left()) if w.x < 0.0 else \
			((ring.rope_front() - me.depth) if w.y > 0.0 else (me.depth - ring.rope_back())))
	if gap < Wrestler.SPRINGBOARD_RANGE - 5.0:
		_tap("jump")
	return true


## The closest wall, away from the foe (or the door, if it's close).
func _pick_exit(me: Wrestler, foe: Wrestler) -> void:
	var ring := me.ring
	var options := {
		Vector2(1, 0): ring.rope_right() - me.global_position.x,
		Vector2(-1, 0): me.global_position.x - ring.rope_left(),
		Vector2(0, 1): ring.rope_front() - me.depth,
		Vector2(0, -1): me.depth - ring.rope_back(),
	}
	var best := Vector2.ZERO
	var best_d := INF
	for w in options:
		var d: float = options[w]
		# Don't climb out right over them.
		var foe_gap: float = (foe.global_position.x - me.global_position.x) * w.x + (foe.depth - me.depth) * w.y
		if foe_gap > 0.0 and foe_gap < d:
			d += 300.0
		if d < best_d:
			best = w
			best_d = d
	_use_door = best == Vector2(1, 0) and absf(me.depth) < 120.0 and foe.is_lying() and randf() < 0.5
	_escape_wall = Vector2.ZERO if _use_door else best


## On a ladder (or a turnbuckle, or the cage). In the Cash Grab: climb, punch
## anyone on the other side, and pull the briefcase down. In the Steel Cage:
## climb over. Otherwise hop off.
func _climb(me: Wrestler) -> void:
	if me.shed_wall != Vector2.ZERO:
		if me._rival_on_shed() and _cooldown <= 0:
			_cooldown = _cfg["think"]
			_tap("attack")
		elif randf() > float(_cfg["mistakes"]) * 0.05:
			_hold(_dir_name(me.shed_wall), 3)  # Into the wall climbs (and gets us onto the roof).
		return
	if me.cage_wall != Vector2.ZERO:
		_escape_wall = Vector2.ZERO
		if me._rival_on_cage() and _cooldown <= 0:
			_cooldown = _cfg["think"]
			_tap("attack")
		elif randf() > float(_cfg["mistakes"]) * 0.05:
			# Up (into the front wall: down) climbs, and swings over at the top.
			_hold("down" if me.cage_wall.y > 0.0 else "up", 3)
		return
	var ladder := me.ladder
	if me.briefcase == null or ladder == null or ladder.kind != Item.Kind.LADDER:
		_tap("jump")  # CPUs don't do ladder dives (yet): hop off.
		return
	if me._rival_on_ladder() and _cooldown <= 0:
		_cooldown = _cfg["think"]
		_tap("attack")
	elif me.can_reach_briefcase():
		if randf() > float(_cfg["mistakes"]) * 0.3:
			_hold("grab", 3)
	elif me.global_position.y > ladder.top_y() + 1.0:
		_hold("up", 3)
	else:
		_tap("jump")  # Up here but it's out of reach: get down.


## Satan's Shed: where we are. "in" (under the roof), "out" (round the
## outside), "roof", or "climbing" the outside wall.
static func _shed_level(w: Wrestler) -> String:
	if w.state == Wrestler.State.CLIMBING and w.shed_wall != Vector2.ZERO:
		return "climbing"
	if w.on_shed_roof():
		return "roof"
	return "in" if w.inside_shed() else "out"


static func _dir_name(v: Vector2) -> String:
	if v.x != 0.0:
		return "right" if v.x > 0.0 else "left"
	return "down" if v.y > 0.0 else "up"


## Satan's Shed: go wherever they are (through the door, up the outside wall,
## off the roof or down a hole in it), and now and then take it up top.
## Returns true while on the way.
func _shed_plan(me: Wrestler, foe: Wrestler) -> bool:
	if not me.is_on_floor() or me.item:
		return false
	var mine := _shed_level(me)
	var theirs := _shed_level(foe)
	if theirs == "climbing":
		# Pull them back down by the leg if we're under them.
		if mine == "out" and me._cage_climber_in_reach() == foe:
			if _cooldown <= 0:
				_cooldown = _cfg["think"]
				if randf() > float(_cfg["mistakes"]):
					_tap("grab")
			return true
		if mine == "roof":
			return true  # Let them come up (don't walk off the edge toward them).
		theirs = "roof"
	var target := theirs
	_roof_wait = _roof_wait + 1 if mine == "roof" and mine != theirs else 0
	if mine == "roof":
		_go_up = false
		if _roof_wait > 0 and _roof_wait < 300:
			return true  # Stand up here and wait for them to come and get us.
	elif not _go_up and mine == theirs and _cooldown <= 0 and not foe.is_lying() and randf() < 0.005:
		_go_up = true
	if _go_up:
		if mine == theirs and me._foe_within(Wrestler.PICKUP_RANGE + 30.0) and randf() < 0.01:
			_go_up = false  # Changed our mind: hit them instead.
			return false
		target = "roof"
	elif mine == theirs:
		if mine == "roof":
			# Fighting up top: don't wander off the edge by accident.
			var inward := Vector2.ZERO
			if me.global_position.x - me.shed.position.x < 45.0: inward.x = 1.0
			elif me.shed.end.x - me.global_position.x < 45.0: inward.x = -1.0
			if me.depth - me.shed.position.y < 45.0: inward.y = 1.0
			elif me.shed.end.y - me.depth < 45.0: inward.y = -1.0
			if inward != Vector2.ZERO and randf() < 0.5:
				if inward.x != 0.0: _hold("right" if inward.x > 0.0 else "left", 4)
				if inward.y != 0.0: _hold("down" if inward.y > 0.0 else "up", 4)
				return true
		return false
	var shed := me.shed
	var x := me.global_position.x
	var z := me.depth
	match mine:
		"in":
			_walk_to(me, Vector2(me.shed_door_x, shed.end.y - 20.0))
			if absf(x - me.shed_door_x) < Wrestler.SHED_DOOR_WIDTH / 2.0 - 8.0 and shed.end.y - z < 40.0:
				_hold("down", 3)
		"out":
			if target == "in":
				_walk_to(me, Vector2(me.shed_door_x, shed.end.y + 24.0))
				if absf(x - me.shed_door_x) < Wrestler.SHED_DOOR_WIDTH / 2.0 - 8.0 and z - shed.end.y < 40.0:
					_hold("up", 3)
				return true
			# Climb the nearest wall.
			var wall := Vector2.ZERO
			if z >= shed.end.y:
				wall = Vector2(0, -1)
			elif z <= shed.position.y:
				wall = Vector2(0, 1)
			else:
				wall = Vector2(1, 0) if x < shed.position.x else Vector2(-1, 0)
			if wall.y != 0.0 and (x < shed.position.x + 40.0 or x > shed.end.x - 40.0):
				_hold("right" if x < shed.position.x + 40.0 else "left", 3)  # Round the corner first.
			if wall.x != 0.0 and (z < shed.position.y + 40.0 or z > shed.end.y - 40.0):
				_hold("down" if z < shed.position.y + 40.0 else "up", 3)
			_hold(_dir_name(wall), 3)
			if me.velocity.length() < 5.0 or randf() < 0.1:
				_tap("jump")
		"roof":
			# Down a hole if there is one and they're inside, otherwise off the
			# front edge (toward them if they're round the outside).
			var hole: StageBlock = null
			if target == "in":
				for block in me._props():
					if block.kind == "roof" and block.broken:
						hole = block
			if hole:
				_walk_to(me, Vector2(hole.global_position.x, hole.depth_center))
			elif target == "out":
				_walk_to(me, Vector2(foe.global_position.x, foe.depth))
				if absf(foe.global_position.x - x) < 30.0 and absf(foe.depth - z) < 30.0:
					_hold("down", 3)
			else:
				_hold("down", 3)
	return true


func _walk_to(me: Wrestler, where: Vector2) -> void:
	var dx := where.x - me.global_position.x
	if absf(dx) > 10.0:
		_hold("right" if dx > 0.0 else "left", 3)
	_line_up(where.y - me.depth)


## The standing ladder the briefcase can be reached from, if there is one.
func _briefcase_ladder(me: Wrestler) -> Item:
	for node in me.get_tree().get_nodes_in_group("items"):
		var it := node as Item
		if it.kind == Item.Kind.LADDER and it.is_standing() \
				and absf(it.global_position.x - me.briefcase.global_position.x) < Wrestler.BRIEFCASE_REACH:
			return it
	return null


func _recover(me: Wrestler) -> void:
	var to_center := "right" if me.global_position.x < me.walls.get_center().x else "left"
	_hold(to_center, 3)
	_line_up(-me.depth)
	if me.velocity.y > 0.0 and me._jumps_left > 0:
		_tap("jump")
	elif me.velocity.y > 0.0 and _cfg["knee"] and not me._rising_knee_used:
		_hold("up", 3)
		_tap("heavy")  # Rising knee for extra height.


# --- Button helpers ---

func _hold(action: String, frames: int) -> void:
	_held[action] = maxi(int(_held.get(action, 0)), frames)


## A tap must be released first, or it won't count as a new press. Jump is
## held a little longer by default, so it's a full jump: tap it for a short
## hop with _tap("jump", 2).
func _tap(action: String, frames: int = -1) -> void:
	if frames < 0:
		frames = FULL_JUMP_FRAMES if action == "jump" else 2
	if not _was_held.has(action):
		_hold(action, frames)


func _plan(delay: int, action: String, frames: int) -> void:
	_queue.append([delay, action, frames])


func _advance_buttons() -> void:
	_was_held = _held.duplicate()
	for action in _held.keys():
		_held[action] -= 1
		if _held[action] <= 0:
			_held.erase(action)
	for step in _queue.duplicate():
		step[0] -= 1
		if step[0] <= 0:
			_hold(step[1], step[2])
			_queue.erase(step)
