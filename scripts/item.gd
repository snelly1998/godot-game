class_name Item
extends Node2D
## A weapon that drops into the match: a steel chair, a table or a ladder.
## Like the wrestlers, it lives on the flat 2D plane, and the 3D arena shows
## it as a pixel sprite (see Arena.add_item_view()).
##
##  Chair  - lies folded flat on the mat. Walk up and press grab to pick it
##           up. Strike swings it (the chair itself is the hitbox), heavy
##           throws it, grab drops it. It bends out of shape after a few shots.
##  Table  - stands where it lands. Slam someone (or knock them flat) on top
##           of it and they go straight through it, which hurts a lot.
##           Grab next to it (with nobody in reach) to fold it up and carry
##           it: strike swings it (a table shot), heavy throws it, grab sets
##           it up again in front of you. Set it up in a corner and it leans
##           against the turnbuckle, for an Irish whip through it.
##  Ladder - an A-frame. Dropped into a match it comes in folded up: grab
##           it to carry it, then grab again to open it up and stand it in
##           front of you (or lean it in a corner, or against the ropes, for
##           an Irish whip into it). Strike swings it, heavy throws it.
##           Standing open: jump next to either
##           side to climb that leg, then jump off the top. The higher you
##           dive from, the harder you hit. Hit it enough (a few jabs, or one
##           dropkick) and it topples over, throwing off whoever's on it.
##
## Backstage there are more weapons, handled just like the chair (see WEAPONS):
##  Lead pipe     - hits hardest, never breaks.
##  Kendo stick   - light, snaps after a few shots.
##  Trash can     - a big dented clang.
##  Extinguisher  - a heavy swing, and heavy sprays a cloud that leaves
##                  whoever's in front of you dazed.
##
## Story mode has two more. Jukebox Johnny's acoustic guitar:
##  Guitar        - one almighty swing, and it smashes to pieces.
## And the Hardcore Gun Match's:
##  Pistol        - picked up like a chair, but it starts empty. Hold grab
##                  (standing still) for GUN_LOAD_TIME to load it, then strike
##                  fires it (Wrestler.gun_fired; story mode decides who's hit).
##                  Unloaded, strike is a pistol-whip. Drop it, or get hit,
##                  before it's loaded and the loading starts over.
##
## The Staple Gun and Barbed Wire matches have theirs:
##  Staple gun    - a short jab that barely moves them, but it leaves them
##                  frozen in pain for a moment (STAPLE_STUN). A few staples in it.
##  Barbed wire bat - a baseball bat wrapped in wire. Hits hard.
##  Barbed wire board - a plank wrapped in wire: heavy, and breaks up quicker.
##
## And the managers slide theirs in from ringside (scripts/manager.gd):
##  Urn           - Mortimer Gloom's: solid gold, one big clonk.
##  Megaphone     - Lenny Loud's: light, and caves in after a few shots.
##  Cane          - Mr. Asama's: quick, and snaps eventually.
##  Sledgehammer  - Bunny Bigsby brings Royce's: hits like the pipe.
##
## And the hardcore matches have one more:
##  Thumbtacks    - a bag of them. Strike gives them a feeble swat with it,
##                  but heavy pours the lot out onto the mat in front of you
##                  (a TACKS spill). Slam someone (or knock them flat) onto
##                  the tacks and they shoot straight back up off them,
##                  screaming, and stay down longer (Wrestler._check_tacks()).
##                  The spill stays put for a few bumps (TACK_BUMPS).

enum Kind { CHAIR, TABLE, LADDER, TURNBUCKLE, PIPE, KENDO, TRASH_CAN, EXTINGUISHER, GUN, GUITAR,
		STAPLE_GUN, BARBED_BAT, BARBED_BOARD, URN, MEGAPHONE, CANE, SLEDGEHAMMER,
		THUMBTACKS, TACKS }  ## Turnbuckles are the ring's corners: always there, never drawn. TACKS: a spilled bag.
enum Mode { FALLING, RESTING, CARRIED, THROWN, BROKEN, TOPPLING, HAULED }  ## HAULED: a ladder being fetched for a finisher (LadderRun moves it).

signal toppled                         ## A ladder hit the mat.
signal broke                           ## A table (or a chair...) just broke apart.

## Size on the 2D plane (feet at the bottom middle, like a wrestler).
## A folding chair, a full-size wrestling table, and an A-frame ladder well over a wrestler's height.
const SIZES := {Kind.CHAIR: Vector2(55, 55), Kind.TABLE: Vector2(150, 58), Kind.LADDER: Vector2(130, 240),
		Kind.TURNBUCKLE: Vector2(20, 110), Kind.PIPE: Vector2(80, 10), Kind.KENDO: Vector2(100, 10),
		Kind.TRASH_CAN: Vector2(40, 50), Kind.EXTINGUISHER: Vector2(24, 55), Kind.GUN: Vector2(24, 12),
		Kind.GUITAR: Vector2(90, 28), Kind.STAPLE_GUN: Vector2(24, 16), Kind.BARBED_BAT: Vector2(85, 12),
		Kind.BARBED_BOARD: Vector2(95, 20), Kind.URN: Vector2(22, 36), Kind.MEGAPHONE: Vector2(30, 40),
		Kind.CANE: Vector2(80, 8), Kind.SLEDGEHAMMER: Vector2(95, 20), Kind.THUMBTACKS: Vector2(30, 36),
		Kind.TACKS: Vector2(110, 4)}
## Everything you can pick up and swing. "swing" changes the chair shot's
## damage and knockback (Wrestler.MOVES["chair_shot"], same swing and timing);
## "hits" is how many shots it takes to wreck it.
const WEAPONS := {
	Kind.CHAIR: {"name": "STEEL CHAIR", "hits": 4, "swing": {}},
	Kind.PIPE: {"name": "LEAD PIPE", "hits": 99,
		"swing": {"damage": 16.0, "base_knockback": 360.0, "knockback_growth": 7.5}},
	Kind.KENDO: {"name": "KENDO STICK", "hits": 6,
		"swing": {"damage": 9.0, "base_knockback": 250.0, "knockback_growth": 5.0}},
	Kind.TRASH_CAN: {"name": "TRASH CAN", "hits": 3,
		"swing": {"damage": 12.0, "base_knockback": 320.0, "knockback_growth": 6.5}},
	Kind.EXTINGUISHER: {"name": "FIRE EXTINGUISHER", "hits": 3,
		"swing": {"damage": 14.0, "base_knockback": 330.0, "knockback_growth": 7.0}},
	Kind.GUN: {"name": "PISTOL", "hits": 999,
		"swing": {"damage": 7.0, "base_knockback": 240.0, "knockback_growth": 4.5}},
	Kind.GUITAR: {"name": "GUITAR", "hits": 1,
		"swing": {"damage": 18.0, "base_knockback": 400.0, "knockback_growth": 8.0}},
	Kind.STAPLE_GUN: {"name": "STAPLE GUN", "hits": 6,
		"swing": {"damage": 7.0, "base_knockback": 60.0, "knockback_growth": 0.8}},
	Kind.BARBED_BAT: {"name": "BARBED WIRE BAT", "hits": 5,
		"swing": {"damage": 15.0, "base_knockback": 340.0, "knockback_growth": 7.0}},
	Kind.BARBED_BOARD: {"name": "BARBED WIRE BOARD", "hits": 3,
		"swing": {"damage": 17.0, "base_knockback": 360.0, "knockback_growth": 7.5}},
	Kind.URN: {"name": "THE URN", "hits": 99,
		"swing": {"damage": 15.0, "base_knockback": 330.0, "knockback_growth": 7.0}},
	Kind.MEGAPHONE: {"name": "MEGAPHONE", "hits": 4,
		"swing": {"damage": 11.0, "base_knockback": 290.0, "knockback_growth": 6.0}},
	Kind.CANE: {"name": "CANE", "hits": 5,
		"swing": {"damage": 10.0, "base_knockback": 260.0, "knockback_growth": 5.5}},
	Kind.SLEDGEHAMMER: {"name": "SLEDGEHAMMER", "hits": 99,
		"swing": {"damage": 16.0, "base_knockback": 360.0, "knockback_growth": 7.5}},
	Kind.THUMBTACKS: {"name": "BAG OF THUMBTACKS", "hits": 3,
		"swing": {"damage": 5.0, "base_knockback": 200.0, "knockback_growth": 3.5}},
}
const STAPLE_STUN := 0.9               ## Stapled: frozen in pain this long (a free shot).
const SPRAY_RANGE := 170.0             ## The extinguisher's cloud reaches this far in front...
const SPRAY_DAZE := 1.4                ## ...and leaves you seeing nothing for this long.
const SPRAYS := 3                      ## Sprays in an extinguisher.
const TACK_SPILL_OUT := 75.0           ## Thumbtacks get poured out this far in front of you...
const TACK_REACH := Vector2(55, 35)    ## ...and cover this much mat (half: left/right, in depth).
const TACK_BUMPS := 4                  ## Bumps onto the tacks before they're all stuck in people.
const TACK_DAMAGE := 10.0              ## Extra damage for landing on them...
const TACK_DOWN_TIME := 0.6            ## ...and extra time down, picking them out.
const TACK_JOLT := 340.0               ## How high they shoot back up off them.
const GUN_LOAD_TIME := 3.0             ## Seconds of holding grab to load the pistol.
const LADDER_FOOT := 65.0              ## Where a climber starts, out from the middle, on either side.
const GRAVITY := 1900.0
const CHAIR_HITS := 4                  ## Chair shots before the chair is wrecked.
const THROWN_CHAIR := {                ## A thrown chair hits like this.
	"type": "strike", "damage": 10.0, "base_knockback": 300.0, "knockback_growth": 6.0, "angle": 30.0,
}
const TABLE_DAMAGE := 8.0              ## Extra damage for going through a table...
const TABLE_DOWN_TIME := 0.6           ## ...and extra time lying in the wreckage.
const TABLE_SHOTS := 3                 ## Table shots (with it folded up) before it breaks.
const TABLE_SWING := {"damage": 15.0, "base_knockback": 350.0, "knockback_growth": 7.0}
const TABLE_SET_OUT := 95.0            ## Setting a table up: this far in front of you.
const CORNER_REACH := 110.0            ## Set up this close to a turnbuckle: it leans in the corner.
const ROPE_REACH := 80.0               ## A ladder set up this close to the ropes leans on them.
const LADDER_SWING := {"damage": 14.0, "base_knockback": 360.0, "knockback_growth": 7.0}
const LADDER_TOPPLE_DAMAGE := 9.0      ## Damage that knocks a ladder over: three jabs, or one dropkick.
const LADDER_FALL := {                 ## Thrown off a toppling ladder. More the higher you were.
	"type": "strike", "damage": 6.0, "base_knockback": 380.0, "knockback_growth": 3.0, "angle": 55.0,
}
const LADDER_CRASH := {                ## Standing where a ladder comes down.
	"type": "strike", "damage": 8.0, "base_knockback": 250.0, "knockback_growth": 4.0, "angle": 60.0,
}

var kind: Kind = Kind.CHAIR
var mode: Mode = Mode.FALLING
var velocity := Vector2.ZERO
var depth: float = 0.0                 ## Toward the camera (+) or away, like Wrestler.depth.
var holder: Wrestler = null            ## Who's carrying it (chairs only).
var thrower: Wrestler = null           ## Who threw it, so it can't hit them.
var hits_left: int = CHAIR_HITS
var sprays_left: int = SPRAYS          ## Extinguishers.
var load_time: float = 0.0             ## Pistol: seconds spent loading it so far...
var loaded: bool = false               ## ...and whether it's ready to fire.
var spin: float = 0.0                  ## Rotation while flying, for the 3D view.
var hold_angle: float = 0.0            ## Carried: 0 points straight up, more tips it toward where the holder faces.
var stages: Array = []                 ## The ring and the floor, to land on. Set by main.gd.
var _broken_time: float = 0.0
var shake: float = 0.0                 ## A ladder wobbles for this long after a hit.
var topple_dir: int = 1                ## Which way a ladder is falling.
var _ladder_damage: float = 0.0
var _topple_speed: float = 0.0
var _toppled_by: Wrestler = null
var folded: bool = false               ## A table folded up flat (carried, or thrown and lying there).
var propped: Item = null               ## A table (or ladder) stood up in a corner, leaning on this turnbuckle.
var rope_lean := Vector2.ZERO          ## A ladder leaning on the ropes: which ones (+x right, +y the front).
var tacks_left: int = TACK_BUMPS       ## A tack spill: bumps left before it's done.


## Where to draw it: carried, it moves smoothly with whoever's carrying it
## (Wrestler.smooth_position()).
func smooth_position() -> Vector2:
	if holder and is_instance_valid(holder):
		return global_position + holder.smooth_position() - holder.global_position
	return global_position


func smooth_depth() -> float:
	if holder and is_instance_valid(holder):
		return depth + holder.smooth_depth() - holder.depth
	return depth


func _ready() -> void:
	if WEAPONS.has(kind):
		hits_left = WEAPONS[kind]["hits"]
	elif kind == Kind.TABLE:
		hits_left = TABLE_SHOTS
	elif kind == Kind.LADDER:
		hits_left = 999  # Ladder shots don't wreck it.
	if kind == Kind.TURNBUCKLE:
		add_to_group("turnbuckles")  # Not an "item": doesn't count toward spawns.
		mode = Mode.RESTING
	elif kind == Kind.TACKS:
		add_to_group("tacks")  # Not an "item" either: nobody picks a spill back up.
	else:
		add_to_group("items")


func size() -> Vector2:
	return SIZES[kind]


## The top of the ladder, where a climber's feet end up.
func top_y() -> float:
	return global_position.y - size().y


## Where someone climbing the ladder's leg on `side` (-1 left, 1 right)
## stands at height `y`. The legs lean in and meet at the top.
func climb_x(side: int, y: float) -> float:
	if kind == Kind.TURNBUCKLE:
		return global_position.x
	var up := clampf((global_position.y - y) / size().y, 0.0, 1.0)
	return global_position.x + side * LADDER_FOOT * (1.0 - up)


func can_pick_up() -> bool:
	return is_weapon() and mode == Mode.RESTING


## Something you pick up and swing (a chair, a pipe...).
func is_weapon() -> bool:
	return WEAPONS.has(kind)


func is_standing() -> bool:
	return mode == Mode.RESTING and not folded and propped == null and rope_lean == Vector2.ZERO


## A table we can fold up and carry off: lying or standing about, with
## nobody laid out on it.
func can_carry() -> bool:
	if (kind != Kind.TABLE and kind != Kind.LADDER) or mode != Mode.RESTING:
		return false
	for node in get_tree().get_nodes_in_group("wrestlers"):
		if (node as Wrestler)._laid_on == self or (node as Wrestler).ladder == self:
			return false
	return true


## Carrying a table (or a ladder): put it down, opened up, just in front of
## `by`. In a corner of the ring it stands up against the turnbuckle instead,
## and a ladder by the ropes leans on them.
func set_up(by: Wrestler) -> void:
	holder = null
	folded = false
	propped = null
	rope_lean = Vector2.ZERO
	var ring := by.ring
	var in_ring := ring != null and ring.inside_ropes(by.global_position.x, by.depth) \
			and absf(by.global_position.y - ring.global_position.y) < 10.0
	var corner := by._nearest_turnbuckle_within(CORNER_REACH) if in_ring else null
	if corner:
		propped = corner
		folded = kind == Kind.LADDER  # (Leaned up folded, like a plank.)
		# Its foot just out from the buckle, toward the middle of the ring.
		var out := Vector2(ring.global_position.x - corner.global_position.x, -corner.depth).normalized()
		global_position = Vector2(corner.global_position.x + out.x * 30.0, ring.global_position.y)
		depth = corner.depth + out.y * 30.0
		velocity = Vector2.ZERO
		mode = Mode.RESTING
		return
	if kind == Kind.LADDER and in_ring:
		# Up against the ropes: whichever we're closest to (in front of us first).
		var gaps := {Vector2(1, 0): ring.rope_right() - by.global_position.x, Vector2(-1, 0): by.global_position.x - ring.rope_left(),
				Vector2(0, 1): ring.rope_front() - by.depth, Vector2(0, -1): by.depth - ring.rope_back()}
		var best := Vector2.ZERO
		for side in gaps:
			if gaps[side] < ROPE_REACH and (best == Vector2.ZERO or gaps[side] < gaps[best] or side.x == by.facing):
				best = side
		if best != Vector2.ZERO:
			rope_lean = best
			folded = true
			if best.x != 0.0:
				global_position = Vector2((ring.rope_right() if best.x > 0.0 else ring.rope_left()) - best.x * 45.0, ring.global_position.y)
				depth = by.depth
			else:
				global_position = Vector2(by.global_position.x, ring.global_position.y)
				depth = (ring.rope_front() if best.y > 0.0 else ring.rope_back()) - best.y * 45.0
			velocity = Vector2.ZERO
			mode = Mode.RESTING
			return
	global_position = Vector2(by.global_position.x + by.facing * TABLE_SET_OUT, by.global_position.y - 4.0)
	depth = by.depth
	velocity = Vector2.ZERO
	mode = Mode.FALLING  # Down onto whatever's below (off the apron, it drops to the floor).


func _physics_process(delta: float) -> void:
	if kind == Kind.TURNBUCKLE:
		return
	match mode:
		Mode.FALLING, Mode.THROWN:
			velocity.y += GRAVITY * (0.5 if mode == Mode.THROWN else 1.0) * delta
			var before := global_position
			global_position += velocity * delta
			spin += delta * 12.0 * signf(velocity.x) if mode == Mode.THROWN else 0.0
			if mode == Mode.THROWN:
				_check_thrown_hit()
			var ground := _ground_below(before.y)
			if velocity.y > 0.0 and not is_nan(ground) and global_position.y >= ground:
				global_position.y = ground
				_land()
			elif global_position.y > 1400.0:
				queue_free()  # Fell off the edge of the world.
		Mode.CARRIED:
			if holder == null or not is_instance_valid(holder):
				drop()
				return
			# In the holder's hands. The grip is the chair's bottom end (the legs).
			var hold: Array = holder.chair_hold()
			global_position = holder.global_position + hold[0]
			depth = holder.depth
			hold_angle = hold[1]
		Mode.TOPPLING:
			_topple_speed += 9.0 * delta  # Slow to tip, then faster and faster.
			spin += _topple_speed * delta * topple_dir
			if absf(spin) >= PI / 2.0:
				spin = PI / 2.0 * topple_dir
				_crash()
		Mode.RESTING:
			shake = maxf(shake - delta, 0.0)
		Mode.BROKEN:
			_broken_time += delta
			if _broken_time > 0.8:
				queue_free()  # (A table's wreckage stays: see TableView.)


## The highest stage surface under us that we were above last frame.
func _ground_below(previous_y: float) -> float:
	var best := NAN
	for s in stages:
		var block := s as StageBlock
		if not block.covers(global_position.x, depth):
			continue
		var top := block.global_position.y
		if previous_y <= top + 1.0 and (is_nan(best) or top < best):
			best = top
	return best


func _land() -> void:
	velocity = Vector2.ZERO
	spin = 0.0
	if mode == Mode.THROWN:
		thrower = null
	mode = Mode.RESTING


func _check_thrown_hit() -> void:
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if w == thrower or not w.is_in_play() or (thrower and not thrower.is_foe(w)):
			continue
		if absf(w.depth - depth) > Wrestler.HIT_DEPTH:
			continue
		var r := Rect2(w.global_position - Vector2(22, 100), Vector2(44, 100))
		if r.has_point(global_position + Vector2(0, -size().y / 2.0)):
			var fake_attacker := thrower if thrower else w
			if w.receive_hit(THROWN_CHAIR, fake_attacker):
				if thrower and is_weapon() and w.state != Wrestler.State.SHIELD:
					thrower.weapon_hit.emit(w)
				_use_up_hit()
				velocity = Vector2(-velocity.x * 0.2, -250.0)
				mode = Mode.FALLING
				thrower = null
			return


## How far along loading the pistol is, 0 to 1.
func load_ratio() -> float:
	return 1.0 if loaded else clampf(load_time / GUN_LOAD_TIME, 0.0, 1.0)


## Pick up (chairs, or a table, folded up). Returns true if it worked.
func pick_up(by: Wrestler) -> bool:
	if not (can_pick_up() or can_carry()):
		return false
	holder = by
	mode = Mode.CARRIED
	if kind == Kind.TABLE:
		folded = true
		propped = null
	return true


func drop() -> void:
	holder = null
	if not loaded:
		load_time = 0.0  # Half-loaded doesn't count.
	if mode == Mode.CARRIED:
		mode = Mode.FALLING
		velocity = Vector2(0, -100)


func throw_from(by: Wrestler) -> void:
	holder = null
	if not loaded:
		load_time = 0.0
	thrower = by
	mode = Mode.THROWN
	global_position = by.global_position + Vector2(30.0 * by.facing, -60.0)
	depth = by.depth
	velocity = Vector2(1000.0 * by.facing, -120.0)  # Flat and fast, about half the ring.


## A chair shot landed. Chairs only take so many.
func _use_up_hit() -> void:
	hits_left -= 1
	if hits_left <= 0:
		smash()


func chair_shot_landed() -> void:
	_use_up_hit()


## Break apart (a table someone went through, or a wrecked chair).
func smash() -> void:
	if mode == Mode.BROKEN:
		return
	if holder:
		holder.lose_item()
	holder = null
	mode = Mode.BROKEN
	_broken_time = 0.0
	remove_from_group("items")
	remove_from_group("tacks")
	broke.emit()


## A strike hit this ladder. Enough of them and over it goes, away from
## whoever hit it.
func take_hit(damage: float, from: Wrestler) -> void:
	if kind != Kind.LADDER or not is_standing():
		return
	_ladder_damage += damage
	shake = 0.25
	if _ladder_damage >= LADDER_TOPPLE_DAMAGE:
		_topple(from)


func _topple(from: Wrestler) -> void:
	topple_dir = from.facing
	_toppled_by = from
	mode = Mode.TOPPLING
	spin = 0.0
	_topple_speed = 0.6
	# Tip over the far foot: that's where it pivots.
	global_position.x += topple_dir * LADDER_FOOT * 0.77
	# Anyone climbing it gets thrown off. The higher up, the more it hurts.
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if w.ladder == self:
			var height := clampf((global_position.y - w.global_position.y) / size().y, 0.0, 1.0)
			var hit := LADDER_FALL.duplicate()
			hit["damage"] = LADDER_FALL["damage"] + 10.0 * height
			hit["base_knockback"] = LADDER_FALL["base_knockback"] + 250.0 * height
			w.ladder = null
			w.state = Wrestler.State.NORMAL
			w.receive_hit(hit, from)


## The ladder hits the mat: anyone standing where it lands gets flattened.
func _crash() -> void:
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if w == _toppled_by or not w.is_in_play() or not w.is_on_floor() or absf(w.depth - depth) > Wrestler.HIT_DEPTH:
			continue
		var along := (w.global_position.x - global_position.x) * topple_dir
		if along > 0.0 and along < size().y and absf(w.global_position.y - global_position.y) < 30.0:
			w.receive_hit(LADDER_CRASH, _toppled_by)
	toppled.emit()
	smash()
	_broken_time = -1.2  # Lie there a moment before fading out.


## Knocked down out of the corner (or off the ropes) by whoever got whipped
## into it: the ladder falls flat, folded up, ready to be picked up again.
func fall_flat(away: int) -> void:
	propped = null
	rope_lean = Vector2.ZERO
	folded = true
	global_position.x += away * 40.0
	global_position.y -= 2.0
	velocity = Vector2(away * 80.0, -150.0)
	mode = Mode.FALLING


## A tack spill: is `w` (lying down, feet position) on top of it?
func tacks_under(w: Wrestler) -> bool:
	return kind == Kind.TACKS and mode == Mode.RESTING and tacks_left > 0 \
			and absf(w.global_position.x - global_position.x) < TACK_REACH.x \
			and absf(w.depth - depth) < TACK_REACH.y \
			and absf(w.global_position.y - global_position.y) < 30.0


## Someone landed on this tack spill. A few bumps and they're all stuck in
## someone's back.
func tacks_bumped() -> void:
	tacks_left -= 1
	if tacks_left <= 0:
		smash()


## Is `w` (lying down at their feet position) on top of this table?
func is_under(w: Wrestler) -> bool:
	return kind == Kind.TABLE and is_standing() \
			and absf(w.global_position.x - global_position.x) < size().x / 2.0 + 10.0 \
			and absf(w.depth - depth) < 50.0 \
			and absf(w.global_position.y - global_position.y) < 40.0
