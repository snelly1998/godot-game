class_name WrestlerView
extends Node3D
## Shows one Wrestler as a pixel-art sprite in the 3D arena. The real
## wrestler (physics, moves, hitboxes) lives on the flat 2D plane; this node
## just follows it every frame and picks the right sprite.

## Frames in the sprite sheet, left to right (see art/README.txt).
enum Frame { IDLE, WALK_A, WALK_B, RUN, AIR, JAB, LARIAT, UPPERCUT, KICK,
		ELBOW_DROP, GRAB, HURT, BLOCK, DIZZY, KNEE, BOUNCE, LIE_UP, LIE_DOWN, GETUP,
		CLINCH, SUPLEX_LIFT, BRIDGE, PRESS_UP, PRESS_THROW, HEADLOCK, DDT_FALL, TOSS, WHIP, CARRIED,
		BIG_BOOT, HEADBUTT, LEG_SWEEP, STOMP, LEG_DROP, CHAIR_SWING, CLIMB,
		CHAIR_WINDUP, CHAIR_FOLLOW, TAUNT,
		WALK_0, WALK_1, WALK_2, WALK_3, WALK_4, WALK_5, WALK_6, WALK_7,
		RUN_0, RUN_1, RUN_2, RUN_3, RUN_4, RUN_5, BREATHE,
		CROUCH, RISE, APEX, FALL, TUCK,
		JAB_WIND, LARIAT_WIND, UPPERCUT_WIND, BOOT_WIND, HEADBUTT_WIND, SWEEP_WIND,
		SPEAR_WIND, STOMP_WIND, GRAB_WIND, ELBOW_WIND, KICK_WIND, LEGDROP_WIND,
		SWING, SWING_KICK, DOUBLED, SPLASH, SIGN, FLEX, POINT, POINT_UP, PERCH, HULK, CRADLE, SLAM_KNEEL,
		CHOKE_LIFT, SHUSH, SIT_DROP, STUNNER_GRAB, TOAST, SIT_UP, THROAT_SLASH, KNEEL_BOTH, KNEEL_OVER, PRESENT, JIG,
		LEG_LOCK, WAVE, SHARPSHOOT, CLAW, STRUT, KNEE_UP, STRUM, GUITAR_UP, GUITAR_SMASH,
		JAB_RECOVER, LARIAT_PASS, LARIAT_FOLLOW, LARIAT_RECOVER, UPPERCUT_PASS, UPPERCUT_RECOVER,
		BOOT_RECOVER, HEADBUTT_RECOVER, GRAB_MISS, HURT_GUT, STAGGER, PUSH_UP, ALL_FOURS, GETUP_RISE,
		STANCE_BRAWLER, STANCE_BRAWLER_B, STANCE_GIANT, STANCE_GIANT_B, STANCE_BOXER, STANCE_BOXER_B,
		STANCE_SHOWMAN, STANCE_SHOWMAN_B, STANCE_LOW, STANCE_LOW_B, STANCE_DEAD, STANCE_DEAD_B,
		STRUT_0, STRUT_1, STRUT_2, STRUT_3, STRUT_4, STRUT_5,
		LUMBER_0, LUMBER_1, LUMBER_2, LUMBER_3, LUMBER_4, LUMBER_5,
		CHARGE_0, CHARGE_1, CHARGE_2, CHARGE_3, CHARGE_4, CHARGE_5,
		CHOP_WIND, CHOP, CHOP_FOLLOW, HAMMER_WIND, HAMMER, HAYMAKER_WIND, HAYMAKER,
		SUPERKICK_WIND, SUPERKICK, SHUFFLE_JAB, KIP_TUCK, KIP_SPRING, WORM_EAT, SPIT, SLEDGE_UP,
		SLEDGE_SWING, SALUTE,
		SPIN_KICK_WIND, SPIN_KICK, RUNNING_KNEE, CROSSBODY, DIVE, FOREARM_LEAP, EURO_UPPERCUT, TOE_HOLD,
		FULL_NELSON, DISCUS_WIND, HEAD_SMASH_WIND, HEAD_SMASH, FOREARM_WIND, FOREARM_SMASH, SHOULDER_TACKLE,
		GIANT_CHOP_WIND, GIANT_CHOP, PINNED, PIN_COVER, CRADLED, PIN_CRADLE,
		CRAWL_REACH, CRAWL_PULL, CRAWL_REACH_B, CRAWL_BACK_REACH, CRAWL_BACK_PULL, KNEEL_REACH }

## Sheets come two ways: the old one row of 48-pixel frames, or the realistic
## art (tools/gen_sprites_hd.py), a grid of 96-pixel frames SHEET_COLS across
## (one long row would be too wide for phone GPUs). Either works everywhere.
const SHEET_COLS := 16
const OLD_FRAME_PX := 48


## Width of one frame in a sheet, in sheet pixels.
static func frame_px(tex: Texture2D) -> int:
	if tex == null or tex.get_height() <= OLD_FRAME_PX:
		return OLD_FRAME_PX
	return tex.get_width() / SHEET_COLS


## Frames across and down a sheet.
static func sheet_grid(tex: Texture2D) -> Vector2i:
	if tex == null or tex.get_height() <= OLD_FRAME_PX:
		return Vector2i(Frame.size(), 1)
	return Vector2i(SHEET_COLS, tex.get_height() / frame_px(tex))


## Old 48-pixel-frame pixels per sheet pixel (0.5 for the realistic art), so
## offsets worked out in old pixels still land in the same place.
static func px_scale(tex: Texture2D) -> float:
	return float(OLD_FRAME_PX) / frame_px(tex)


## Puts a sheet on a sprite. old_pixel_size is the size of a pixel of an
## old 48-pixel frame (0.025 m for a normal-sized wrestler).
static func use_sheet(s: Sprite3D, tex: Texture2D, old_pixel_size: float) -> void:
	var g := sheet_grid(tex)
	s.frame = 0
	s.texture = tex
	s.vframes = g.y
	s.hframes = g.x
	s.pixel_size = old_pixel_size * px_scale(tex)


## Where a frame is in a sheet (for drawing it in menus).
static func frame_region(tex: Texture2D, index: int) -> Rect2:
	var px := frame_px(tex)
	var g := sheet_grid(tex)
	return Rect2((index % g.x) * px, (index / g.x) * px, px, px)


const WALK_CYCLE := [Frame.WALK_0, Frame.WALK_1, Frame.WALK_2, Frame.WALK_3,
		Frame.WALK_4, Frame.WALK_5, Frame.WALK_6, Frame.WALK_7]
const RUN_CYCLE := [Frame.RUN_0, Frame.RUN_1, Frame.RUN_2, Frame.RUN_3, Frame.RUN_4, Frame.RUN_5]

## Fighting styles: each wrestler's own stance, walk, run and versions of the
## basic strikes. Only the look changes; every move hits the same either way.
##   stance     - idle pose and its breathing frame (STANCES)
##   walk, run  - their own walk or run cycle (WALKS, RUNS)
##   walk_time  - steps take this much longer (heavy) or shorter
##   strikes    - move -> one of STRIKE_KITS, drawn instead of the usual frames
##                (the jab combo's "hook" and enders too)
##   combo      - the last hit of their jab combo (Wrestler.combo_ender(): a
##                kick unless set here, or an uppercut/hammer by stance)
##   kip_up     - springs up off their back instead of climbing up
##   sell       - how far hits snap them back (1 = normal)
## Roster.apply() sets wrestler.move_style; Create a Wrestler can borrow anyone's.
const STYLES := {
	"hank": {"stance": "brawler", "strikes": {"jab": "haymaker", "hook": "hammer"}, "sell": 1.2},
	"duke": {"stance": "showman", "walk": "strut", "strikes": {"jab": "hammer"}},
	"rayo": {"stance": "low", "kip_up": true, "walk_time": 0.9},
	"boulder": {"stance": "brawler", "walk": "strut", "run": "charge", "strikes": {"jab": "haymaker", "hook": "hammer"}},
	"colossus": {"stance": "giant", "walk": "lumber", "walk_time": 1.25, "sell": 0.6,
			"strikes": {"jab": "hammer", "signature_knockout": "haymaker"}},
	"jacques": {"stance": "giant", "walk": "lumber", "walk_time": 1.35, "sell": 0.5, "strikes": {"jab": "hammer"}},
	"clover": {"stance": "low", "kip_up": true, "walk_time": 0.85},
	"silas": {"stance": "low", "walk_time": 1.2},
	"clint": {"stance": "brawler", "strikes": {"jab": "haymaker", "hook": "hammer"}},
	"digger": {"stance": "dead", "walk": "lumber", "walk_time": 1.4, "sell": 0.7, "combo": "combo_hammer",
			"strikes": {"jab": "haymaker", "hook": "chop"}},
	"rex": {"stance": "showman", "walk": "strut", "sell": 1.5,
			"strikes": {"jab": "chop", "hook": "chop", "signature_chop": "chop"}},
	"mangler": {"stance": "brawler", "walk": "lumber", "walk_time": 1.1, "combo": "combo_hammer", "strikes": {"jab": "hammer"}},
	"santos": {"stance": "showman", "strikes": {"jab": "haymaker", "hook": "chop", "combo_kick": "superkick"}},
	"hayden": {"stance": "boxer", "kip_up": true, "sell": 1.6,
			"combo": "combo_kick",
			"strikes": {"jab": "chop", "big_boot": "superkick", "combo_kick": "superkick"}},
	"brent": {"stance": "boxer", "sell": 1.2},
	"hustle": {"stance": "boxer", "run": "charge", "strikes": {"jab": "shuffle", "hook": "shuffle"}},
	"ronan": {"stance": "brawler", "run": "charge", "combo": "combo_kick",
			"strikes": {"jab": "haymaker", "hook": "hammer", "combo_kick": "superkick", "signature_superman": "superman"}},
	"mcmann": {"stance": "showman", "walk": "strut", "walk_time": 0.9,
			"strikes": {"jab": "chop", "hook": "chop", "signature_slap": "chop"}},
	"shay": {"stance": "boxer", "kip_up": true, "strikes": {"jab": "shuffle", "hook": "shuffle", "signature_shuffle": "shuffle"}},
	"johnny": {"stance": "showman", "walk": "strut", "strikes": {"combo_kick": "superkick"}},
	"spike": {"stance": "boxer", "combo": "combo_kick", "strikes": {"combo_kick": "superkick", "signature_roundhouse": "superkick"}},
	"bjorn": {"stance": "brawler", "run": "charge", "sell": 0.7, "combo": "combo_hammer", "strikes": {"jab": "haymaker"}},
	"creeper": {"stance": "low", "walk": "lumber", "walk_time": 1.15, "combo": "combo_hammer",
			"strikes": {"jab": "hammer", "signature_club": "hammer"}},
	"sarge": {"stance": "brawler", "walk": "strut", "strikes": {"jab": "haymaker", "hook": "hammer"}},
	"vance": {"stance": "low", "walk_time": 1.15},
	"wildfire": {"stance": "brawler", "run": "charge", "walk_time": 0.85, "sell": 0.8, "strikes": {"jab": "hammer"}},
	"hunter": {"stance": "brawler", "walk": "strut", "strikes": {"jab": "haymaker", "hook": "hammer"}},
	"glitter": {"stance": "showman", "walk": "strut", "sell": 1.3, "strikes": {"combo_kick": "superkick"}},
	"inferno": {"stance": "giant", "walk": "lumber", "walk_time": 1.2, "sell": 0.6, "combo": "combo_uppercut",
			"strikes": {"jab": "hammer", "signature_flying_clothesline": "uppercut"}},
	"bastion": {"stance": "brawler", "run": "charge", "sell": 0.8, "combo": "combo_hammer", "strikes": {"jab": "haymaker"}},
	"kirk": {"stance": "low", "walk_time": 0.95, "sell": 1.2},
	"jace": {"stance": "low", "kip_up": true, "walk_time": 1.05, "sell": 1.3},
	"mack": {"stance": "boxer", "strikes": {"hook": "hammer"}},
	"goldbrick": {"stance": "brawler", "run": "charge", "walk_time": 0.9, "sell": 0.6, "combo": "combo_hammer",
			"strikes": {"jab": "hammer"}},
	"stingray": {"stance": "low", "walk_time": 1.1, "strikes": {"jab": "haymaker", "hook": "hammer"}},
	"shin": {"stance": "showman", "walk": "strut", "sell": 1.2, "combo": "combo_kick",
			"strikes": {"combo_kick": "superkick", "signature_good_vibrations": "superkick"}},
	"rusty": {"stance": "showman", "walk": "strut", "walk_time": 1.05, "sell": 1.2, "strikes": {"jab": "hammer", "signature_bionic_elbow": "hammer"}},
	"ricky": {"stance": "boxer", "kip_up": true, "strikes": {"jab": "chop", "hook": "chop", "signature_dragon_chops": "chop"}},
	"billion": {"stance": "showman", "walk": "strut", "strikes": {"jab": "haymaker"}},
	"flawless": {"stance": "boxer", "sell": 1.8, "strikes": {"jab": "chop"}},
	"yokohama": {"stance": "giant", "walk": "lumber", "walk_time": 1.4, "sell": 0.5, "combo": "combo_hammer",
			"strikes": {"jab": "hammer", "hook": "chop"}},
	"sheik": {"stance": "brawler", "walk": "lumber", "walk_time": 1.1, "strikes": {"jab": "hammer"}},
	"marty": {"stance": "boxer", "kip_up": true, "sell": 1.4, "combo": "combo_kick",
			"strikes": {"big_boot": "superkick", "combo_kick": "superkick"}},
	"anvil": {"stance": "brawler", "run": "charge", "walk_time": 1.05, "sell": 0.8, "combo": "combo_hammer",
			"strikes": {"jab": "hammer"}},
	"owen": {"stance": "boxer", "kip_up": true, "sell": 1.3, "combo": "combo_kick", "strikes": {"combo_kick": "superkick"}},
	"bulldog": {"stance": "brawler", "run": "charge", "sell": 0.9, "strikes": {"jab": "haymaker"}},
	"kojo": {"stance": "low", "kip_up": true, "walk_time": 0.95, "sell": 1.3, "combo": "combo_kick",
			"strikes": {"combo_kick": "superkick"}},
	"bigeli": {"stance": "brawler", "run": "charge", "sell": 0.8, "combo": "combo_hammer", "strikes": {"jab": "haymaker"}},
	"xander": {"stance": "boxer", "kip_up": true, "strikes": {"hook": "chop"}},
}
const NO_STYLE := {}
const STANCES := {
	"brawler": [Frame.STANCE_BRAWLER, Frame.STANCE_BRAWLER_B], "giant": [Frame.STANCE_GIANT, Frame.STANCE_GIANT_B],
	"boxer": [Frame.STANCE_BOXER, Frame.STANCE_BOXER_B], "showman": [Frame.STANCE_SHOWMAN, Frame.STANCE_SHOWMAN_B],
	"low": [Frame.STANCE_LOW, Frame.STANCE_LOW_B], "dead": [Frame.STANCE_DEAD, Frame.STANCE_DEAD_B],
}
const WALKS := {
	"strut": [Frame.STRUT_0, Frame.STRUT_1, Frame.STRUT_2, Frame.STRUT_3, Frame.STRUT_4, Frame.STRUT_5],
	"lumber": [Frame.LUMBER_0, Frame.LUMBER_1, Frame.LUMBER_2, Frame.LUMBER_3, Frame.LUMBER_4, Frame.LUMBER_5],
}
const RUNS := {
	"charge": [Frame.CHARGE_0, Frame.CHARGE_1, Frame.CHARGE_2, Frame.CHARGE_3, Frame.CHARGE_4, Frame.CHARGE_5],
}
## A strike drawn another way: the windup, the hit, then [pose, until this far
## through the recovery].
const STRIKE_KITS := {
	"chop": {"wind": Frame.CHOP_WIND, "hit": Frame.CHOP,
			"after": [[Frame.CHOP, 0.25], [Frame.CHOP_FOLLOW, 0.7], [Frame.JAB_RECOVER, 1.0]]},
	"hammer": {"wind": Frame.HAMMER_WIND, "hit": Frame.HAMMER, "after": [[Frame.HAMMER, 0.45], [Frame.JAB_RECOVER, 1.0]]},
	"haymaker": {"wind": Frame.HAYMAKER_WIND, "hit": Frame.HAYMAKER, "after": [[Frame.HAYMAKER, 0.35], [Frame.JAB_RECOVER, 1.0]]},
	"superman": {"wind": Frame.CROUCH, "hit": Frame.HAYMAKER, "after": [[Frame.HAYMAKER, 0.35], [Frame.JAB_RECOVER, 1.0]]},
	"superkick": {"wind": Frame.SUPERKICK_WIND, "hit": Frame.SUPERKICK, "after": [[Frame.SUPERKICK, 0.3], [Frame.BOOT_RECOVER, 1.0]]},
	"uppercut": {"wind": Frame.UPPERCUT_WIND, "hit": Frame.UPPERCUT,
			"after": [[Frame.UPPERCUT, 0.35], [Frame.UPPERCUT_RECOVER, 1.0]]},
	"shuffle": {"wind": Frame.STANCE_BOXER, "hit": Frame.SHUFFLE_JAB, "after": [[Frame.SHUFFLE_JAB, 0.3], [Frame.STANCE_BOXER, 1.0]]},
}
const KIP_HOP := 0.18                  ## How high (m) a kip-up springs off the mat.

## The thrower's poses for each throw, as [pose, until this far through].
## Past 1.0 is the recovery after the throw lands, which keeps the last pose.
const THROW_POSES := {
	"german_suplex": [[Frame.CLINCH, 0.2], [Frame.SUPLEX_LIFT, 0.6], [Frame.BRIDGE, 99.0]],
	# Archetypes' own throws (Archetypes.ARCHETYPES).
	"tornado_ddt": [[Frame.HEADLOCK, 0.72], [Frame.DDT_FALL, 99.0]],
	"dragon_suplex": [[Frame.FULL_NELSON, 0.35], [Frame.SUPLEX_LIFT, 0.6], [Frame.BRIDGE, 99.0]],
	"brainbuster": [[Frame.CLINCH, 0.15], [Frame.PRESS_UP, 0.65], [Frame.SIT_DROP, 99.0]],
	"piledriver": [[Frame.CLINCH, 0.7], [Frame.SIT_DROP, 99.0]],
	"military_press": [[Frame.CLINCH, 0.15], [Frame.PRESS_UP, 0.8], [Frame.PRESS_THROW, 99.0]],
	"powerbomb": [[Frame.CLINCH, 0.2], [Frame.PRESS_UP, 0.65], [Frame.SLAM_KNEEL, 99.0]],
	"chokeslam": [[Frame.CLINCH, 0.1], [Frame.CHOKE_LIFT, 0.6], [Frame.SLAM_KNEEL, 99.0]],
	"gorilla_press": [[Frame.CLINCH, 0.2], [Frame.PRESS_UP, 0.75], [Frame.PRESS_THROW, 99.0]],
	"ddt": [[Frame.HEADLOCK, 0.4], [Frame.DDT_FALL, 99.0]],
	"hip_toss": [[Frame.CLINCH, 0.35], [Frame.TOSS, 99.0]],
	"irish_whip": [[Frame.WHIP, 99.0]],
	"falling_powerbomb": [[Frame.PRESS_UP, 1.0], [Frame.PRESS_THROW, 99.0]],
	"sky_toss": [[Frame.CLINCH, 0.3], [Frame.PRESS_UP, 99.0]],
	"air_toss": [[Frame.CLINCH, 0.35], [Frame.TOSS, 99.0]],
	"air_suplex": [[Frame.CLINCH, 0.2], [Frame.SUPLEX_LIFT, 99.0]],
	"back_body_drop": [[Frame.CROUCH, 0.3], [Frame.PRESS_UP, 0.7], [Frame.BRIDGE, 99.0]],
	"spinebuster": [[Frame.CLINCH, 0.4], [Frame.SLAM_KNEEL, 99.0]],
	"superplex": [[Frame.CLINCH, 0.35], [Frame.SUPLEX_LIFT, 0.75], [Frame.BRIDGE, 99.0]],
}

## Where the thrown wrestler's body sits through each throw, so they're really
## in the thrower's arms. Keys are [t, spot, grip, turn]: at t (0 to 1 through
## the throw) the grip point on the held body (their CARRIED frame) sits on
## the spot on the thrower (the hands, mostly, in the pose THROW_POSES shows
## then), turned by `turn` half-turns (minus = back over the thrower's head).
## Both points are in sprite pixels: 48x48, facing right, feet on the bottom
## row (see the poses in tools/gen_sprites.py). Between keys it eases along.
## Throws not listed just use Wrestler.carry_pose().
const GRIP_STANDING := [[0.0, Vector2(37, 24), Vector2(27, 26), 0.0]]  # Clinched: hands on their chest.
const THROW_GRIPS := {
	"german_suplex": [
		GRIP_STANDING[0],
		[0.2, Vector2(37, 24), Vector2(27, 30), -0.05],  # Arms round the waist, off their feet...
		[0.45, Vector2(23, 4), Vector2(24, 31), -0.3],   # ...up over our head by the waist...
		[0.6, Vector2(14, 20), Vector2(24, 31), -0.6],   # ...over the top as we arch back...
		[1.0, Vector2(0, 44), Vector2(24, 8), -0.8],     # ...and their head and shoulders hit the mat behind us.
	],
	"superplex": [
		GRIP_STANDING[0],
		[0.35, Vector2(37, 24), Vector2(27, 30), -0.05],
		[0.6, Vector2(23, 4), Vector2(24, 31), -0.3],
		[0.75, Vector2(14, 20), Vector2(24, 31), -0.6],
		[1.0, Vector2(0, 44), Vector2(24, 8), -0.8],
	],
	"air_suplex": [
		GRIP_STANDING[0],
		[0.2, Vector2(37, 24), Vector2(27, 30), -0.05],
		[1.0, Vector2(23, 4), Vector2(24, 31), -0.6],    # Overhead and on the way over when we let go.
	],
	"back_body_drop": [
		[0.0, Vector2(28, 22), Vector2(24, 31), -0.4],   # Folded over our back as we duck...
		[0.3, Vector2(24, 4), Vector2(24, 31), -0.55],   # ...stood up under them, overhead...
		[0.7, Vector2(14, 20), Vector2(24, 31), -0.7],
		[1.0, Vector2(0, 44), Vector2(24, 8), -0.8],     # ...and flat on their back behind us.
	],
	"gorilla_press": [
		GRIP_STANDING[0],
		[0.2, Vector2(37, 24), Vector2(27, 30), 0.0],
		[0.45, Vector2(28, 8), Vector2(24, 27), 0.3],    # Pressed up, tipping flat...
		[0.65, Vector2(24.5, 0), Vector2(24, 26), 0.5],  # ...flat on our palms at full stretch...
		[0.75, Vector2(40, 18), Vector2(24, 26), 0.5],   # ...pushed out in front...
		[1.0, Vector2(50, 42), Vector2(24, 26), 0.5],    # ...and dropped face first.
	],
	"ddt": [
		GRIP_STANDING[0],
		[0.4, Vector2(36, 28), Vector2(24, 9), -0.45],   # Head tucked under our arm, bent over...
		[1.0, Vector2(31, 43), Vector2(24, 8), -0.75],   # ...and spiked into the mat as we fall back.
	],
	"spinebuster": [
		GRIP_STANDING[0],
		[0.3, Vector2(37, 22), Vector2(27, 34), -0.1],   # Scooped up round the waist...
		[0.4, Vector2(38, 26), Vector2(25, 32), -0.2],
		[1.0, Vector2(40, 41), Vector2(24, 31), -0.5],   # ...and driven flat on their back under our hands.
	],
	"hip_toss": [
		GRIP_STANDING[0],
		[0.35, Vector2(33, 28), Vector2(26, 30), -0.1],  # Loaded onto our hip...
		[0.7, Vector2(38, 11), Vector2(24, 31), 0.25],   # ...swung up and over...
		[1.0, Vector2(44, 8), Vector2(24, 31), 0.5],
	],
	"air_toss": [
		GRIP_STANDING[0],
		[0.35, Vector2(33, 28), Vector2(26, 30), -0.1],
		[0.7, Vector2(38, 11), Vector2(24, 31), 0.25],
		[1.0, Vector2(44, 8), Vector2(24, 31), 0.5],
	],
	"falling_powerbomb": [
		[0.0, Vector2(37, 24), Vector2(27, 28), 0.0],
		[0.6, Vector2(25, 2), Vector2(24, 31), 0.7],     # Up on our hands, hanging head down in front...
		[1.0, Vector2(25, 2), Vector2(24, 31), 0.75],    # ...till we land and drive them down.
	],
	"sky_toss": [
		[0.0, Vector2(37, 24), Vector2(27, 30), 0.0],
		[0.3, Vector2(30, 18), Vector2(24, 36), 0.0],
		[1.0, Vector2(25, 2), Vector2(24, 38), 0.0],     # Held up high by the thighs, then shoved skyward.
	],
}
const SPRITE_PX := 2.5                 ## Gameplay pixels per sprite pixel (pixel_size 0.025 m, 100 px a meter).
const COVER_NEARER := 0.04             ## A pinner sits this much nearer the camera (m), so they're on top.
const BODY_TURN := Vector2(0, -50)     ## The point a body turns round: the Pivot, 0.5 m up.


## Where a thrown wrestler's feet go, from their thrower's feet, and how far
## they're turned, `t` through `throw` (see THROW_GRIPS). Written as if thrown
## straight ahead along `facing`, like Wrestler.carry_pose(). Empty for a throw
## with no grips. Static so the pause menu's move list can line throws up too.
static func grip_pose(throw: String, t: float, facing: int, held_facing: int,
		thrower_scale: float = 1.0, held_scale: float = 1.0) -> Array:
	var keys: Array = THROW_GRIPS.get(throw, [])
	if keys.is_empty():
		return []
	var a: Array = keys[-1]
	var b: Array = keys[-1]
	var k := 0.0
	for i in keys.size() - 1:
		if t < keys[i + 1][0]:
			a = keys[i]
			b = keys[i + 1]
			k = Wrestler._ease(clampf((t - a[0]) / maxf(b[0] - a[0], 0.001), 0.0, 1.0))
			break
	var spot: Vector2 = (a[1] as Vector2).lerp(b[1], k)
	var grip: Vector2 = (a[2] as Vector2).lerp(b[2], k)
	var turn := lerpf(a[3], b[3], k) * PI * facing
	var hand := Vector2((spot.x - 24.0) * facing, spot.y - 48.0) * SPRITE_PX * thrower_scale
	var held := Vector2((grip.x - 24.0) * held_facing, grip.y - 48.0) * SPRITE_PX * held_scale
	return [hand - BODY_TURN - (held - BODY_TURN).rotated(turn), turn]


## Which frame each move uses.
const MOVE_FRAMES := {
	"jab": Frame.JAB, "lariat": Frame.LARIAT, "running_lariat": Frame.LARIAT,
	"hook": Frame.HAYMAKER, "combo_kick": Frame.BIG_BOOT, "combo_uppercut": Frame.UPPERCUT, "combo_hammer": Frame.HAMMER,
	"uppercut": Frame.UPPERCUT, "grab": Frame.GRAB, "flying_elbow": Frame.JAB,
	"elbow_drop": Frame.ELBOW_DROP, "dropkick": Frame.KICK,
	"rising_knee": Frame.KNEE, "spear": Frame.RUN, "running_spear": Frame.RUN,
	"getup_kick": Frame.LEG_SWEEP,
	"big_boot": Frame.BIG_BOOT, "headbutt": Frame.HEADBUTT, "leg_sweep": Frame.LEG_SWEEP,
	"stomp": Frame.STOMP, "leg_drop": Frame.LEG_DROP, "chair_shot": Frame.CHAIR_SWING,
	"signature_boot": Frame.BIG_BOOT, "signature_axe_handle": Frame.JAB, "signature_headscissors": Frame.JAB,
	"finisher_strike": Frame.LARIAT,
	"signature_peoples_elbow": Frame.GRAB, "signature_knockout": Frame.JAB, "signature_shin": Frame.BIG_BOOT,
	"signature_clothesline": Frame.LARIAT, "signature_press": Frame.SPLASH, "signature_old_school": Frame.CHAIR_FOLLOW,
	"signature_chop": Frame.LARIAT, "signature_giant_headbutt": Frame.HEADBUTT, "signature_double_arm_ddt": Frame.KICK,
	"signature_fallaway": Frame.LARIAT, "signature_five_moves": Frame.RUN, "signature_superman": Frame.JAB,
	"signature_flying_forearm": Frame.CHOP, "signature_slap": Frame.JAB, "signature_shuffle": Frame.JAB,
	"signature_legsweep": Frame.LEG_SWEEP, "signature_hip_attack": Frame.STRUT,
	"signature_roundhouse": Frame.BIG_BOOT, "signature_belly_to_belly": Frame.TOSS,
	"signature_club": Frame.HAMMER, "signature_sarge_cannon": Frame.LARIAT, "signature_rope_ddt": Frame.UPPERCUT,
	"signature_wild_clothesline": Frame.LARIAT, "signature_spinebuster": Frame.SLAM_KNEEL, "signature_bulldog": Frame.DDT_FALL,
	# Archetypes' own moves (Archetypes.ARCHETYPES).
	"spin_kick": Frame.SPIN_KICK, "flip_kick": Frame.KICK, "running_knee": Frame.RUNNING_KNEE,
	"flying_crossbody": Frame.CROSSBODY, "shooting_star": Frame.SPLASH, "running_dive": Frame.DIVE,
	"flying_forearm": Frame.FOREARM_LEAP, "euro_uppercut": Frame.EURO_UPPERCUT, "drop_toe_hold": Frame.TOE_HOLD,
	"big_right": Frame.HAYMAKER, "discus_lariat": Frame.LARIAT, "head_smash": Frame.HEAD_SMASH,
	"forearm_smash": Frame.FOREARM_SMASH, "shoulder_tackle": Frame.SHOULDER_TACKLE,
	"giant_chop": Frame.GIANT_CHOP, "giant_boot": Frame.BIG_BOOT, "skull_crush": Frame.HAMMER,
	"signature_flying_clothesline": Frame.UPPERCUT, "signature_rolling_germans": Frame.CLINCH, "signature_whisper": Frame.KICK,
	"signature_side_effect": Frame.LARIAT, "signature_brick_spear": Frame.RUN, "signature_stinger_splash": Frame.SPLASH,
	"signature_good_vibrations": Frame.BIG_BOOT, "signature_bionic_elbow": Frame.HAMMER, "signature_dragon_chops": Frame.CHOP,
	"signature_fist_drop": Frame.JAB, "signature_neck_snap": Frame.STUNNER_GRAB, "signature_samoan_drop": Frame.CLINCH,
	"signature_gutwrench": Frame.CLINCH,
}
## The pose held during each move's startup, before it can hit.
const WINDUP_FRAMES := {
	"jab": Frame.JAB_WIND, "flying_elbow": Frame.JAB_WIND,
	"hook": Frame.HAYMAKER_WIND, "combo_kick": Frame.BOOT_WIND, "combo_uppercut": Frame.UPPERCUT_WIND,
	"getup_kick": Frame.ALL_FOURS,
	"combo_hammer": Frame.HAMMER_WIND,
	"lariat": Frame.LARIAT_WIND, "running_lariat": Frame.LARIAT_WIND, "finisher_strike": Frame.LARIAT_WIND,
	"uppercut": Frame.UPPERCUT_WIND, "big_boot": Frame.BOOT_WIND, "headbutt": Frame.HEADBUTT_WIND,
	"leg_sweep": Frame.SWEEP_WIND, "spear": Frame.SPEAR_WIND, "running_spear": Frame.SPEAR_WIND,
	"stomp": Frame.STOMP_WIND, "grab": Frame.GRAB_WIND, "elbow_drop": Frame.ELBOW_WIND,
	"dropkick": Frame.KICK_WIND, "rising_knee": Frame.TUCK, "leg_drop": Frame.LEGDROP_WIND,
	"signature_knockout": Frame.LARIAT_WIND, "signature_shin": Frame.BOOT_WIND,
	"signature_clothesline": Frame.LARIAT_WIND, "signature_press": Frame.SPEAR_WIND,
	"signature_old_school": Frame.PRESS_UP, "signature_peoples_elbow": Frame.GRAB_WIND, "signature_chop": Frame.LARIAT_WIND,
	"signature_giant_headbutt": Frame.HEADBUTT_WIND, "signature_double_arm_ddt": Frame.KICK_WIND,
	"signature_fallaway": Frame.LARIAT_WIND, "signature_five_moves": Frame.SPEAR_WIND,
	"signature_superman": Frame.CROUCH, "signature_flying_forearm": Frame.CHOP_WIND, "signature_slap": Frame.JAB_WIND,
	"signature_shuffle": Frame.JAB_WIND, "signature_legsweep": Frame.SWEEP_WIND,
	"signature_hip_attack": Frame.JIG, "signature_roundhouse": Frame.BOOT_WIND, "signature_belly_to_belly": Frame.CLINCH,
	"signature_club": Frame.HAMMER_WIND, "signature_sarge_cannon": Frame.LARIAT_WIND, "signature_rope_ddt": Frame.UPPERCUT_WIND,
	"signature_wild_clothesline": Frame.LARIAT_WIND, "signature_spinebuster": Frame.GRAB_WIND, "signature_bulldog": Frame.HEADLOCK,
	"spin_kick": Frame.SPIN_KICK_WIND, "flip_kick": Frame.CROUCH, "running_knee": Frame.RUN_2,
	"flying_crossbody": Frame.TUCK, "shooting_star": Frame.RISE, "running_dive": Frame.CROUCH,
	"flying_forearm": Frame.CROUCH, "euro_uppercut": Frame.UPPERCUT_WIND, "drop_toe_hold": Frame.SWEEP_WIND,
	"big_right": Frame.HAYMAKER_WIND, "discus_lariat": Frame.DISCUS_WIND, "head_smash": Frame.HEAD_SMASH_WIND,
	"forearm_smash": Frame.FOREARM_WIND, "shoulder_tackle": Frame.SPEAR_WIND,
	"giant_chop": Frame.GIANT_CHOP_WIND, "giant_boot": Frame.BOOT_WIND, "skull_crush": Frame.HAMMER_WIND,
	"signature_flying_clothesline": Frame.UPPERCUT_WIND, "signature_rolling_germans": Frame.GRAB_WIND,
	"signature_whisper": Frame.KICK_WIND, "signature_side_effect": Frame.LARIAT_WIND, "signature_brick_spear": Frame.SPEAR_WIND,
	"signature_stinger_splash": Frame.LARIAT_WIND, "signature_good_vibrations": Frame.BOOT_WIND,
	"signature_bionic_elbow": Frame.HAMMER_WIND, "signature_dragon_chops": Frame.CHOP_WIND, "signature_fist_drop": Frame.JAB_WIND,
	"signature_neck_snap": Frame.GRAB_WIND, "signature_samoan_drop": Frame.GRAB_WIND, "signature_gutwrench": Frame.GRAB_WIND,
}
## The limb swinging through at the end of a strike's startup, from PASS_FROM
## of the way through it, so the windup doesn't jump straight to the hit.
const PASS_FRAMES := {
	"lariat": Frame.LARIAT_PASS, "running_lariat": Frame.LARIAT_PASS, "finisher_strike": Frame.LARIAT_PASS,
	"signature_clothesline": Frame.LARIAT_PASS, "signature_chop": Frame.LARIAT_PASS,
	"signature_fallaway": Frame.LARIAT_PASS, "uppercut": Frame.UPPERCUT_PASS, "combo_uppercut": Frame.UPPERCUT_PASS,
	"discus_lariat": Frame.LARIAT_WIND, "spin_kick": Frame.BOOT_WIND,  # Coming round to face them.
}
const PASS_FROM := 0.6
## After the hit: the follow-through and settling back, as [pose, until this
## far through the recovery]. Moves not listed hold their strike pose.
const LARIAT_AFTER := [[Frame.LARIAT_FOLLOW, 0.5], [Frame.LARIAT_RECOVER, 1.0]]
const BOOT_AFTER := [[Frame.BIG_BOOT, 0.3], [Frame.BOOT_RECOVER, 1.0]]
const SWEEP_AFTER := [[Frame.LEG_SWEEP, 0.4], [Frame.SWEEP_WIND, 0.75], [Frame.CROUCH, 1.0]]
const HEADBUTT_AFTER := [[Frame.HEADBUTT, 0.4], [Frame.HEADBUTT_RECOVER, 1.0]]
const FOLLOW_FRAMES := {
	"jab": [[Frame.JAB, 0.3], [Frame.JAB_RECOVER, 1.0]],
	"lariat": LARIAT_AFTER, "running_lariat": LARIAT_AFTER, "finisher_strike": LARIAT_AFTER,
	"signature_clothesline": LARIAT_AFTER, "signature_chop": LARIAT_AFTER, "signature_fallaway": LARIAT_AFTER,
	"uppercut": [[Frame.UPPERCUT, 0.35], [Frame.UPPERCUT_RECOVER, 1.0]],
	"combo_uppercut": [[Frame.UPPERCUT, 0.35], [Frame.UPPERCUT_RECOVER, 1.0]],
	"hook": [[Frame.HAYMAKER, 0.35], [Frame.JAB_RECOVER, 1.0]],
	"combo_kick": BOOT_AFTER, "combo_hammer": [[Frame.HAMMER, 0.45], [Frame.JAB_RECOVER, 1.0]],
	"big_boot": BOOT_AFTER, "signature_boot": BOOT_AFTER, "signature_shin": BOOT_AFTER,
	"headbutt": HEADBUTT_AFTER, "signature_giant_headbutt": HEADBUTT_AFTER,
	"leg_sweep": SWEEP_AFTER, "signature_legsweep": SWEEP_AFTER,
	"getup_kick": [[Frame.LEG_SWEEP, 0.45], [Frame.ALL_FOURS, 1.0]],  # Kicked out from the mat, then up.
	"grab": [[Frame.GRAB, 0.15], [Frame.GRAB_MISS, 1.0]],  # Only a missed grab gets this far.
	"spin_kick": [[Frame.SPIN_KICK, 0.3], [Frame.BOOT_RECOVER, 1.0]],
	"euro_uppercut": [[Frame.EURO_UPPERCUT, 0.35], [Frame.UPPERCUT_RECOVER, 1.0]],
	"drop_toe_hold": [[Frame.TOE_HOLD, 0.6], [Frame.ALL_FOURS, 1.0]],  # Scramble back up.
	"big_right": [[Frame.HAYMAKER, 0.35], [Frame.JAB_RECOVER, 1.0]],
	"discus_lariat": LARIAT_AFTER, "giant_boot": BOOT_AFTER, "head_smash": HEADBUTT_AFTER,
	"forearm_smash": [[Frame.FOREARM_SMASH, 0.4], [Frame.JAB_RECOVER, 1.0]],
	"giant_chop": [[Frame.GIANT_CHOP, 0.45], [Frame.JAB_RECOVER, 1.0]],
	"skull_crush": [[Frame.HAMMER, 0.45], [Frame.JAB_RECOVER, 1.0]],
	"shoulder_tackle": [[Frame.SHOULDER_TACKLE, 0.5], [Frame.LARIAT_RECOVER, 1.0]],
}
## A slam leaves the thrower on the mat: they get back up through these in
## the second half of the throw's recovery.
const THROW_GETUP := {
	Frame.BRIDGE: [[Frame.SIT_UP, 0.75], [Frame.GETUP, 1.0]],
	Frame.DDT_FALL: [[Frame.SIT_UP, 0.75], [Frame.GETUP, 1.0]],
	Frame.SLAM_KNEEL: [[Frame.GETUP_RISE, 1.0]],
	Frame.SIT_DROP: [[Frame.GETUP, 0.8], [Frame.GETUP_RISE, 1.0]],  # Sat out on a piledriver.
}
const HURT_SNAP_TIME := 0.14           ## Head snapped back (or doubled over) this long, then stagger.
const SIT_UP_TIME := 0.25              ## Start sitting up (or pushing up) this long before getting up.
const WALK_CYCLE_TIME := 0.64          ## One full walk cycle (both steps) at top speed.
const RUN_CYCLE_TIME := 0.42           ## One full stride running off the ropes.
const BREATHE_TIME := 0.7              ## Idle breathing: in, then out.
const LAND_TIME := 0.09                ## Crouch this long after landing.
const FLIP_TIME := 0.38                ## A double jump is a front flip this long.
const APEX_SPEED := 220.0              ## Slower than this up or down = top of the jump.
const GHOST_SPEED := 5.5               ## Moving faster than this (m/s) in a big move leaves afterimages.
const GHOST_EVERY := 0.035             ## Seconds between afterimages.
const GHOST_LIFE := 0.22
## Moves fast enough to leave afterimages behind.
const BLUR_MOVES := ["running_lariat", "spear", "running_spear", "dropkick", "flying_elbow",
		"finisher_strike", "signature_headscissors", "signature_axe_handle", "signature_press", "signature_old_school", "signature_five_moves",
		"signature_superman", "rising_knee", "leg_drop", "elbow_drop",
		"springboard_crossbody", "springboard_moonsault", "springboard_450", "springboard_cutter", "springboard_plancha",
		"spin_kick", "flip_kick", "running_knee", "flying_crossbody", "shooting_star", "running_dive", "flying_forearm",
		"discus_lariat", "shoulder_tackle", "giant_boot"]

var wrestler: Wrestler                ## Set by arena.gd.
var _cycle: float = 0.0               ## 0..1 through the walk or run cycle.
var _idle_time: float = 0.0
var _land_left: float = 0.0
var _flip_left: float = 0.0
var _was_on_floor: bool = true
var _last_vy: float = 0.0
var _last_facing: int = 1
var _sprite_y: float = 0.0            ## Sprite height that keeps the feet on the mat.
var _old_px: float = 0.025            ## Size of an old 48-pixel frame's pixel (see use_sheet).
var _recoil: float = 0.0              ## Head snapped back by a hit (radians), springs back.
var _shake: float = 0.0               ## How hard to rattle during hitlag (bigger hits, bigger rattle).
var _lunge: float = 0.0               ## Thrown forward into a strike (meters), eases back.
var _spin: float = 0.0                ## Tumbling through the air after a big launch.
var _was_active: bool = false         ## Our move's hitbox was out last frame.
var _last_state: int = -1
var _last_pos := Vector3.ZERO
var _ghost_left: float = 0.0
var _hurt_time: float = 0.0           ## Since the last hit landed on us.
var _hurt_gut: bool = false           ## Hits alternate head snapped back / doubled over.
const LIMP_STRIDE := 70.0             ## Pixels walked per step of a limp...
const LIMP_LEAN := 0.09               ## ...leaning this much onto the bad leg...
const LIMP_DIP := 0.05                ## ...and dipping this much.
var _limp_phase: float = 0.0
var _limp_dip: float = 0.0
var _hop: float = 0.0                 ## Sprite lifted off the mat this much (a kip-up).

@onready var pivot: Node3D = $Pivot
@onready var sprite: Sprite3D = $Pivot/Sprite3D
@onready var blood_sprite: Sprite3D = $Pivot/Sprite3D/Blood
@onready var shield: MeshInstance3D = $Pivot/Shield
@onready var tag: Label3D = $Tag
@onready var stars: Label3D = $Stars
@onready var shadow: MeshInstance3D = $Shadow
@onready var hitbox_debug: MeshInstance3D = $HitboxDebug
@onready var dust: CPUParticles3D = $Dust


func _ready() -> void:
	_old_px = sprite.pixel_size * wrestler.sprite_scale
	use_sheet(sprite, wrestler.sprite_sheet, _old_px)
	_sprite_y = 24.0 * _old_px
	sprite.position.y = _sprite_y - pivot.position.y  # Keep the feet on the mat.
	_last_facing = wrestler.facing
	tag.text = wrestler.tag
	tag.modulate = wrestler.body_color.lightened(0.3)
	# Each view needs its own debug material so the colors don't clash.
	hitbox_debug.material_override = hitbox_debug.material_override.duplicate()
	wrestler.slammed.connect(_on_slammed)
	wrestler.struck.connect(_on_struck)
	_build_escape_bar()
	_build_reversal_prompt()


# --- Escape bar: over the head of anyone grabbed, held down, pinned or in a
# hold. It fills as they mash (or as the hold runs out): full = free.

const BAR_SIZE := Vector2(0.7, 0.07)
var _bar_back: MeshInstance3D
var _bar_fill: MeshInstance3D


func _build_escape_bar() -> void:
	_bar_back = _bar_quad(BAR_SIZE + Vector2(0.04, 0.04), Color(0.05, 0.05, 0.08, 0.85), 10)
	_bar_fill = _bar_quad(BAR_SIZE, Color(1.0, 0.85, 0.25), 11)


func _bar_quad(size: Vector2, color: Color, priority: int) -> MeshInstance3D:
	var quad := QuadMesh.new()
	quad.size = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.no_depth_test = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = color
	mat.render_priority = priority
	quad.material = mat
	var m := MeshInstance3D.new()
	m.mesh = quad
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible = false
	add_child(m)
	return m


# --- Reversal prompt (the "Reversal Prompts" option): the button to press,
# over the head of a player who can reverse a grab or a throw right now.

const KEYPAD_SHORT := {"Subtract": "-", "Add": "+", "Multiply": "*", "Divide": "/", "Period": "."}
var _reversal_label: Label3D


func _build_reversal_prompt() -> void:
	_reversal_label = Label3D.new()
	_reversal_label.pixel_size = 0.006
	_reversal_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_reversal_label.no_depth_test = true
	_reversal_label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_reversal_label.font_size = 56
	_reversal_label.outline_size = 12
	_reversal_label.modulate = Color(0.45, 1.0, 1.0)
	_reversal_label.render_priority = 12
	_reversal_label.outline_render_priority = 11
	_reversal_label.visible = false
	add_child(_reversal_label)


func _update_reversal_prompt() -> void:
	var gs := get_node_or_null("/root/GameSettings")
	var button := wrestler.reversal_button() if gs and gs.reversal_prompts and wrestler.brain == null else ""
	if button == "" and wrestler.calling_for_tag():
		# Tag team: on the apron, arm out. "Tag me in!"
		_reversal_label.visible = true
		_reversal_label.text = "TAG ME IN!"
		_reversal_label.modulate = Color(1.0, 0.85, 0.3)
		_reversal_label.position = Vector3(0, tag.position.y + 0.45, 0)
		return
	_reversal_label.modulate = Color(0.45, 1.0, 1.0)
	_reversal_label.visible = button != ""
	if button == "":
		return
	var slot := clampi(wrestler.player_prefix.substr(1, 1).to_int() - 1, 0, 3)
	var pad := not Input.get_connected_joypads().is_empty()
	var names: String = gs.pad_names(slot, button) if pad else gs.key_names(slot, button)
	var key := names.get_slice(" / ", 0)
	for word in KEYPAD_SHORT:
		key = key.replace(word, KEYPAD_SHORT[word])  # "NumSubtract" is a mouthful: "Num-".
	_reversal_label.text = "%s!" % key
	_reversal_label.position = Vector3(0, tag.position.y + 0.45, 0)


func _update_escape_bar() -> void:
	var r := wrestler.escape_meter()
	var show := r >= 0.0 and not wrestler.is_being_thrown()
	_bar_back.visible = show
	_bar_fill.visible = show and r > 0.01
	if not show:
		return
	var y := tag.position.y + 0.22 if not wrestler.is_lying() else 0.6
	_bar_back.position = Vector3(0, y, 0)
	_bar_fill.position = Vector3(0, y, 0)
	var quad := _bar_fill.mesh as QuadMesh
	quad.size = Vector2(BAR_SIZE.x * r, BAR_SIZE.y)
	quad.center_offset = Vector3(-BAR_SIZE.x * (1.0 - r) / 2.0, 0, 0)
	(quad.material as StandardMaterial3D).albedo_color = Color(1.0, 0.85, 0.25).lerp(Color(0.35, 1.0, 0.45), r)


func _fx() -> ImpactFx:
	var arena := get_parent() as Arena
	return arena.fx if arena and arena.fx.is_inside_tree() else null


## Puff of dust off the canvas, plus a shockwave and a flash for real slams.
## Bigger slams kick up more.
func _on_slammed(strength: float) -> void:
	dust.amount = clampi(int(strength / 12.0), 6, 40)
	var mat := Vector3(position.x, shadow.global_position.y if shadow.visible else position.y, position.z)
	dust.global_position = mat
	dust.restart()
	# Flattened against the canvas for a moment.
	var k := clampf(strength / 700.0, 0.15, 1.0)
	sprite.scale = Vector3(1.0 + 0.3 * k, 1.0 - 0.35 * k, 1.0)
	if _fx():
		_fx().slam(mat, strength)


## A strike connected: flash at the contact point, snap our head back.
func _on_struck(contact: Vector2, power: float, dir: int, blocked: bool) -> void:
	if _fx():
		_fx().hit(Arena.to_3d(contact, wrestler.depth), power, dir, blocked)
	if blocked:
		return
	var k := clampf(power / 14.0, 0.25, 1.2)
	_recoil = -dir * 0.45 * k * float(_style().get("sell", 1.0))          # Top of the sprite snaps the way the hit went.
	_hurt_time = 0.0
	_hurt_gut = not _hurt_gut
	_shake = 0.03 + 0.05 * k
	sprite.scale = Vector3(1.0 - 0.18 * k, 1.0 + 0.12 * k, 1.0)

func _process(delta: float) -> void:
	visible = wrestler.is_in_play() or wrestler.state == Wrestler.State.APRON
	shadow.visible = visible
	if not visible:
		return
	position = Arena.to_3d(wrestler.smooth_position(), wrestler.smooth_depth())
	var turn := wrestler.carry_rotation
	var gripped := _gripped_pose()
	if not gripped.is_empty():
		position = Arena.to_3d(gripped[0], gripped[1])  # In their arms, wherever the hands are.
		turn = gripped[2]
	elif wrestler.state == Wrestler.State.PINNING:
		position.z += COVER_NEARER  # Drawn over the one we're pinning, not under them.

	# 2D's y axis points down and 3D's points up, so rotations flip sign.
	_update_motion(delta)
	pivot.rotation.z = -turn + _body_lean(delta)
	if _flip_left > 0.0:
		pivot.rotation.z -= wrestler.facing * TAU * (1.0 - _flip_left / FLIP_TIME)
	sprite.flip_h = wrestler.facing < 0
	var sheet := wrestler.belt_sheet if wrestler.wearing_belt and wrestler.belt_sheet else wrestler.sprite_sheet
	if sprite.texture != sheet:
		var at := sprite.frame
		use_sheet(sprite, sheet, _old_px)  # A champion with the belt on, or off.
		sprite.frame = at
	sprite.frame = _pick_frame(delta)
	# Squash and stretch ease back to normal, scaled from the feet.
	sprite.scale = sprite.scale.lerp(Vector3.ONE, 1.0 - exp(-16.0 * delta))
	sprite.position.y = _sprite_y * sprite.scale.y - pivot.position.y + _hop - _limp_dip

	var color := Color.WHITE
	if wrestler.is_flashing():
		color = Color(4, 4, 4)  # Over 1 = brighter than the texture: a hit flash.
	elif wrestler.state == Wrestler.State.DIZZY and wrestler.corner_held_by == null:
		color = Color(1.3, 1.3, 0.6)
	elif wrestler.is_fired_up():
		color = Color(1.35, 1.15, 0.85)  # Fired up: a warm glow.
	if wrestler.is_blinking():
		color.a = 0.3
	sprite.modulate = color * wrestler.tint
	_update_blood(color)

	# Shake in place during hitlag, and lunge into strikes.
	var shaking := wrestler.is_hitlagged() and wrestler.state == Wrestler.State.HITSTUN
	_lunge = lerpf(_lunge, 0.0, 1.0 - exp(-14.0 * delta))
	sprite.position.x = (randf_range(-_shake, _shake) if shaking else 0.0) + _lunge * wrestler.facing
	_update_ghosts(delta)

	shield.visible = wrestler.state == Wrestler.State.SHIELD
	shield.scale = Vector3.ONE * (0.5 + 0.5 * wrestler.shield_ratio())
	if wrestler.is_parrying():
		shield.scale *= 1.25  # The parry window: a quick flare of the shield.
	stars.visible = wrestler.state == Wrestler.State.DIZZY and wrestler.corner_held_by == null  # (Held in a corner: not dizzy, just stuck.)
	stars.rotation.y += delta * 6.0
	_update_escape_bar()
	_update_reversal_prompt()

	_update_shadow()
	_update_hitbox_debug()


## Busted open (scripts/blood.gd): the blood on the face, frame for frame.
func _update_blood(color: Color) -> void:
	var level := Blood.level_of(wrestler.blood)
	blood_sprite.visible = level > 0
	if level == 0:
		return
	var tex := Blood.overlay(level)
	if blood_sprite.texture != tex:
		use_sheet(blood_sprite, tex, _old_px)
	blood_sprite.frame = sprite.frame
	blood_sprite.flip_h = sprite.flip_h
	blood_sprite.offset = sprite.offset
	blood_sprite.modulate = Color(1, 1, 1, color.a) if color.r > 2.0 else color  # (Not lit up by a hit flash.)


## Being thrown: [2D spot, depth, turn] that puts us in the thrower's arms
## for the pose they're in (see THROW_GRIPS), or empty to just follow the
## gameplay body (turning round to aim it, or a throw with no grips).
func _gripped_pose() -> Array:
	if not wrestler.is_being_thrown():
		return []
	var h := wrestler._holder
	if h.is_turning_throw() or h._throw_released:
		return []
	var pose := grip_pose(h.current_throw, h.throw_progress(), h.facing, wrestler.facing, h.sprite_scale, wrestler.sprite_scale)
	if pose.is_empty():
		return []
	var spot := h._aimed_spot(pose[0])
	return [spot[0], spot[1], pose[1]]


## Flying off the ropes (see Wrestler._launch_springboard()): tucked for the
## flips, laid out flat for the splashes and the crossbody, an arm round
## their head for the cutter. Then back up off the mat.
func _springboard_frame(move: String, data: Dictionary, t: float, startup: float) -> int:
	var active_end := startup + float(data["active"])
	if t >= active_end:
		var r := (t - active_end) / maxf(float(data["recovery"]), 0.001)
		if move == "springboard_cutter" and wrestler._move_connected:
			return Frame.DDT_FALL if r < 0.45 else (Frame.SIT_UP if r < 0.75 else Frame.GETUP)
		return Frame.CROUCH if r < 0.5 else Frame.GETUP_RISE
	if t < startup:
		return Frame.RISE
	match move:
		"springboard_cutter":
			return Frame.DDT_FALL if wrestler._move_connected else Frame.HEADLOCK
		"springboard_moonsault", "springboard_450":
			var k := t / maxf(wrestler._spring_flight * 0.85, 0.2)
			return Frame.TUCK if k < 0.8 else Frame.SPLASH
	return Frame.SPLASH


## The archetypes' leaps (Archetypes.ARCHETYPES): wind up, fly in this pose
## until landing, then pick ourselves up (off the mat, after the flat ones).
const DIVES := {"flying_crossbody": Frame.CROSSBODY, "running_dive": Frame.DIVE, "shooting_star": Frame.SPLASH,
		"flying_forearm": Frame.FOREARM_LEAP, "flip_kick": Frame.KICK}
func _dive_frame(move: String, data: Dictionary, t: float, startup: float) -> int:
	var active_end := startup + float(data["active"])
	if t >= active_end:
		var r := (t - active_end) / maxf(float(data["recovery"]), 0.001)
		if data.get("flatten", false):
			return Frame.LIE_DOWN if r < 0.35 else (Frame.ALL_FOURS if r < 0.7 else Frame.GETUP_RISE)
		return Frame.CROUCH if r < 0.5 else Frame.GETUP_RISE
	if t < startup:
		return WINDUP_FRAMES.get(move, Frame.CROUCH)
	if move == "shooting_star":
		# Tucked through the backflip, opening out flat just before landing.
		var k := (t - startup) / maxf(float(data.get("flight", 0.5)) * 0.85, 0.2)
		return Frame.TUCK if k < 0.75 else Frame.SPLASH
	return DIVES[move]


func _style() -> Dictionary:
	return STYLES.get(wrestler.move_style, NO_STYLE)


func _pick_frame(delta: float) -> int:
	_hurt_time += delta
	_hop = 0.0
	if wrestler.pose_override != "":
		return Frame.get(wrestler.pose_override.to_upper(), Frame.IDLE)  # A finisher's choreography.
	if wrestler.state == Wrestler.State.NORMAL and wrestler.is_firing():
		return Frame.JAB  # Arm out, pistol pointed.
	if wrestler.state == Wrestler.State.NORMAL and wrestler.loading_gun:
		return Frame.BLOCK  # Fumbling a bullet in.
	if wrestler.is_spring_loading():
		return Frame.CROUCH  # Sinking back into the ropes.
	match wrestler.state:
		Wrestler.State.ATTACK:
			if wrestler.current_move == "chair_shot":
				# Wind up, swing, follow through (matches the chair's arc).
				var t := wrestler.move_time()
				return Frame.CHAIR_WINDUP if t < 0.12 else (Frame.CHAIR_SWING if t < 0.24 else Frame.CHAIR_FOLLOW)
			var move: String = wrestler.current_move
			var data: Dictionary = Wrestler.move_data(move)
			var t := wrestler.move_time()
			var startup := float(data["startup"])
			if move.begins_with("springboard_"):
				return _springboard_frame(move, data, t, startup)
			if DIVES.has(move):
				return _dive_frame(move, data, t, startup)
			var kit: Dictionary = STRIKE_KITS.get(_style().get("strikes", NO_STYLE).get(move, ""), NO_STYLE)
			if not kit.is_empty():
				return _kit_frame(kit, t, startup, data)
			if t < startup:
				if t >= startup * PASS_FROM and PASS_FRAMES.has(move):
					return PASS_FRAMES[move]
				return WINDUP_FRAMES.get(move, MOVE_FRAMES.get(move, Frame.JAB))
			var after := t - startup - float(data["active"])
			if after > 0.0 and FOLLOW_FRAMES.has(move):
				var r := after / maxf(float(data["recovery"]), 0.001)
				for step in FOLLOW_FRAMES[move]:
					if r < step[1]:
						return step[0]
				return FOLLOW_FRAMES[move][-1][0]
			return MOVE_FRAMES.get(move, Frame.JAB)
		Wrestler.State.SHIELD:
			return Frame.BLOCK
		Wrestler.State.PARRY_WHIFF:
			return Frame.STAGGER  # Parried thin air: off balance.
		Wrestler.State.DODGE:
			return Frame.TUCK if wrestler.dodge_dir() != 0 else Frame.CROUCH  # Roll in a ball, or duck it.
		Wrestler.State.TAUNT:
			return Frame.get(wrestler.taunt_pose().to_upper(), Frame.TAUNT)
		Wrestler.State.GRABBED:
			if wrestler.is_being_thrown() and not wrestler._holder.is_turning_throw():
				return Frame.CARRIED
			return Frame.HURT
		Wrestler.State.HITSTUN:
			if wrestler.is_tumbling() or not wrestler.is_on_floor():
				return Frame.HURT
			if _hurt_time < HURT_SNAP_TIME:
				return Frame.HURT_GUT if _hurt_gut else Frame.HURT
			return Frame.STAGGER
		Wrestler.State.DIZZY:
			return Frame.DIZZY
		Wrestler.State.HOLDING:
			return Frame.CLINCH
		Wrestler.State.THROWING:
			if wrestler.is_turning_throw():
				return Frame.CLINCH  # Turning round with them first, to aim it.
			var t := wrestler.throw_progress()
			for step in THROW_POSES.get(wrestler.current_throw, [[Frame.GRAB, 99.0]]):
				if t < step[1]:
					if t > 1.0 and THROW_GETUP.has(step[0]):
						return _throw_getup(step[0], t)
					return step[0]
			return Frame.GRAB
		Wrestler.State.RUNNING:
			if not wrestler.is_on_floor():
				return Frame.RISE if wrestler.velocity.y < 0.0 else Frame.FALL
			var run: Array = RUNS.get(_style().get("run", ""), RUN_CYCLE)
			_cycle = fposmod(_cycle + delta / RUN_CYCLE_TIME, 1.0)
			return run[int(_cycle * run.size()) % run.size()]
		Wrestler.State.KNOCKDOWN:
			if wrestler.is_bouncing():
				return Frame.BOUNCE
			if wrestler._down_left < SIT_UP_TIME:
				return Frame.SIT_UP if wrestler.down_face_up else Frame.PUSH_UP
			return Frame.LIE_UP if wrestler.down_face_up else Frame.LIE_DOWN
		Wrestler.State.GETUP:
			# Sat up (or pushed up) already: one knee, hands on knees, up.
			var g := 1.0 - wrestler._getup_left / Wrestler.GETUP_TIME
			if wrestler.down_face_up and (_style().get("kip_up", false) or wrestler.has_trait("kip_up")):
				# Rock back onto the shoulders and spring straight up to the feet.
				if g < 0.4:
					return Frame.KIP_TUCK
				if g < 0.8:
					_hop = KIP_HOP * sin((g - 0.4) / 0.4 * PI)
					return Frame.KIP_SPRING
				return Frame.CROUCH
			if not wrestler.down_face_up and g < 0.35:
				return Frame.ALL_FOURS
			return Frame.GETUP if g < 0.65 else Frame.GETUP_RISE
		Wrestler.State.CLIMBING:
			return Frame.PRESS_UP if wrestler.is_reaching() else Frame.CLIMB
		Wrestler.State.APRON:
			return Frame.IDLE
	if not wrestler.is_on_floor():
		if _flip_left > 0.0:
			return Frame.TUCK
		var vy := wrestler.velocity.y
		if vy < -APEX_SPEED:
			return Frame.RISE
		return Frame.APEX if vy < APEX_SPEED else Frame.FALL
	if _land_left > 0.0:
		return Frame.CROUCH
	var style := _style()
	var walk: Array = WALKS.get(style.get("walk", ""), WALK_CYCLE)
	var cycle_time := WALK_CYCLE_TIME * float(style.get("walk_time", 1.0))
	var speed := absf(wrestler.velocity.x)
	if speed > 20.0:
		# Step faster the faster we move, so the feet don't skate.
		_cycle = fposmod(_cycle + delta / cycle_time * clampf(speed / wrestler.run_speed, 0.4, 1.3), 1.0)
		_idle_time = 0.0
		return walk[int(_cycle * walk.size()) % walk.size()]
	# Stopping: finish the current step (to a planted-feet frame) before standing still.
	var step := int(_cycle * walk.size()) % (walk.size() / 2)
	if step != 0:
		_cycle = fposmod(_cycle + delta / cycle_time, 1.0)
		return walk[int(_cycle * walk.size()) % walk.size()]
	_idle_time += delta
	var stance: Array = STANCES.get(style.get("stance", ""), [Frame.IDLE, Frame.BREATHE])
	return stance[1] if fmod(_idle_time, BREATHE_TIME * 2.0) > BREATHE_TIME else stance[0]


## A strike drawn from one of STRIKE_KITS.
func _kit_frame(kit: Dictionary, t: float, startup: float, data: Dictionary) -> int:
	if t < startup:
		return kit["wind"]
	var after := t - startup - float(data["active"])
	if after <= 0.0:
		return kit["hit"]
	var r := after / maxf(float(data["recovery"]), 0.001)
	for step in kit["after"]:
		if r < step[1]:
			return step[0]
	return kit["after"][-1][0]


## Climbing back up off the mat in the last half of a slam's recovery.
func _throw_getup(pose: int, t: float) -> int:
	var recovery := float(wrestler._throw.get("recovery", 0.0)) / maxf(float(wrestler._throw["duration"]), 0.001)
	var r := (t - 1.0) / maxf(recovery, 0.001)
	if r < 0.5:
		return pose
	for step in THROW_GETUP[pose]:
		if r < step[1]:
			return step[0]
	return THROW_GETUP[pose][-1][0]


## Takeoffs, landings, double-jump flips and turning around. These only
## change how the sprite looks; the gameplay never waits on them.
func _update_motion(delta: float) -> void:
	_land_left = maxf(_land_left - delta, 0.0)
	_flip_left = maxf(_flip_left - delta, 0.0)
	var on_floor := wrestler.is_on_floor()
	var free := wrestler.state == Wrestler.State.NORMAL or wrestler.state == Wrestler.State.RUNNING
	var vy := wrestler.velocity.y
	if free and on_floor and not _was_on_floor:
		_land_left = LAND_TIME
		_flip_left = 0.0
		var impact := clampf(_last_vy / wrestler.max_fall_speed, 0.3, 1.0)
		sprite.scale = Vector3(1.0 + 0.22 * impact, 1.0 - 0.22 * impact, 1.0)
	elif free and not on_floor and vy < -400.0 and vy < _last_vy - 120.0:
		# Just jumped: stretch up. A jump that starts in the air is a flip.
		sprite.scale = Vector3(0.85, 1.18, 1.0)
		if not _was_on_floor:
			_flip_left = FLIP_TIME
	if wrestler.state != Wrestler.State.NORMAL:
		_flip_left = 0.0
	if wrestler.facing != _last_facing and free and on_floor:
		sprite.scale.x = 0.6  # Pivot on the spot instead of snapping round.
	# The hitbox just came out: throw the whole body into it.
	var active := wrestler.state == Wrestler.State.ATTACK and wrestler.is_hitbox_active()
	if active and not _was_active and wrestler.current_move != "grab":
		var big := float(wrestler._move.get("damage", 5.0)) >= 9.0
		sprite.scale = Vector3(1.22 if big else 1.12, 0.9 if big else 0.95, 1.0)
		_lunge = 0.16 if big else 0.08
	_was_active = active
	if wrestler.state != _last_state:
		match wrestler.state:
			Wrestler.State.GETUP:
				sprite.scale = Vector3(0.88, 1.14, 1.0)  # Spring up off the mat.
			Wrestler.State.THROWING:
				sprite.scale = Vector3(1.1, 0.9, 1.0)    # Brace for the lift.
	_last_state = wrestler.state
	_last_facing = wrestler.facing
	_was_on_floor = on_floor
	_last_vy = vy


## Tilt the whole body: snapped back by hits, spinning when launched,
## leaning into a run, swaying when dizzy.
func _body_lean(delta: float) -> float:
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-9.0 * delta))
	if wrestler.is_tumbling() and wrestler.pose_override == "":
		# Spin with the launch, faster the harder we're flying.
		var speed := wrestler.velocity.length()
		_spin -= signf(wrestler.velocity.x) * clampf(speed / 90.0, 4.0, 16.0) * delta
	else:
		# Come out of the spin by the shortest way round.
		_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-12.0 * delta))
	var lean := _recoil + _spin
	match wrestler.state:
		Wrestler.State.RUNNING:
			if wrestler.is_on_floor():
				lean -= wrestler.facing * 0.12
		Wrestler.State.DIZZY:
			lean += sin(Time.get_ticks_msec() / 160.0) * 0.12
	# Worn-down legs (BodyParts): a limp, dipping onto the bad leg every other step.
	_limp_dip = 0.0
	var limp := BodyParts.worn(wrestler.hurt["legs"])
	var walking := wrestler.state == Wrestler.State.NORMAL and wrestler.is_on_floor() \
			and Vector2(wrestler.velocity.x, wrestler.depth_velocity).length() > 30.0
	if limp > 0.3 and walking and not wrestler.is_fired_up():
		_limp_phase += Vector2(wrestler.velocity.x, wrestler.depth_velocity).length() * delta / LIMP_STRIDE * PI
		var dip := maxf(sin(_limp_phase), 0.0)
		lean += wrestler.facing * dip * LIMP_LEAN * limp
		_limp_dip = dip * LIMP_DIP * limp
	return lean


## Afterimages behind anything fast and big: spears, dives, people flying
## off a lariat, finishers.
func _update_ghosts(delta: float) -> void:
	var pos := position
	var speed := (pos - _last_pos).length() / maxf(delta, 0.0001)
	_last_pos = pos
	_ghost_left -= delta
	if speed < GHOST_SPEED or speed > 60.0 or _ghost_left > 0.0:
		return  # (A huge jump is a respawn or a teleport, not a move.)
	var fast := false
	match wrestler.state:
		Wrestler.State.ATTACK:
			fast = BLUR_MOVES.has(wrestler.current_move)
		Wrestler.State.HITSTUN:
			fast = wrestler.is_tumbling()
		Wrestler.State.DODGE:
			fast = wrestler.dodge_dir() != 0
		Wrestler.State.FINISHER, Wrestler.State.FINISHED, Wrestler.State.GRABBED, Wrestler.State.THROWING:
			fast = true
	if not fast:
		return
	_ghost_left = GHOST_EVERY
	var ghost := Sprite3D.new()
	ghost.texture = sprite.texture
	ghost.vframes = sprite.vframes
	ghost.hframes = sprite.hframes
	ghost.frame = sprite.frame
	ghost.flip_h = sprite.flip_h
	ghost.pixel_size = sprite.pixel_size
	ghost.texture_filter = sprite.texture_filter
	ghost.shaded = false
	ghost.modulate = Color(wrestler.body_color.lightened(0.4), 0.55)
	get_parent().add_child(ghost)
	ghost.global_transform = sprite.global_transform
	ghost.position.z -= 0.02  # Just behind us.
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "modulate:a", 0.0, GHOST_LIFE)
	tween.tween_callback(ghost.queue_free)


## A soft dark blob on whatever is under the wrestler (ring, floor or a table).
func _update_shadow() -> void:
	var ground_y := NAN
	for node in wrestler.get_tree().get_nodes_in_group("stage_blocks"):  # The ring, the floor, the props.
		var block := node as StageBlock
		if block.covers(wrestler.global_position.x, wrestler.depth) \
				and wrestler.global_position.y <= block.global_position.y + 2.0 \
				and (is_nan(ground_y) or block.global_position.y < ground_y):
			ground_y = block.global_position.y
	if is_nan(ground_y):
		shadow.visible = false
		return
	var ground := Arena.to_3d(Vector2(wrestler.global_position.x, ground_y))
	var height := position.y - ground.y
	shadow.global_position = Vector3(position.x, ground.y + 0.01, position.z)
	shadow.scale = Vector3.ONE * clampf(1.0 - height * 0.25, 0.4, 1.0)


func _update_hitbox_debug() -> void:
	hitbox_debug.visible = wrestler.show_hitboxes and wrestler.is_hitbox_active()
	if not hitbox_debug.visible:
		return
	var r := wrestler.hitbox_rect()  # In 2D pixels, relative to the feet.
	var c := r.get_center()
	hitbox_debug.position = Vector3(c.x, -c.y, 0) / Arena.PIXELS_PER_METER
	hitbox_debug.scale = Vector3(r.size.x / Arena.PIXELS_PER_METER, r.size.y / Arena.PIXELS_PER_METER, 0.3)
	var grab := wrestler.current_move == "grab"
	(hitbox_debug.material_override as StandardMaterial3D).albedo_color = \
			Color(0.8, 0.3, 1.0, 0.35) if grab else Color(1.0, 0.2, 0.2, 0.35)
