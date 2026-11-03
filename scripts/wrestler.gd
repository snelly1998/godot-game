class_name Wrestler
extends CharacterBody2D
## One wrestler. Both players use this same scene; `player_prefix` picks
## which controls it reads ("p1_" or "p2_", see Project Settings > Input Map).
##
## How a Smash-style fighter works:
##  - Getting hit raises your damage PERCENT instead of lowering a health bar.
##  - The higher your percent, the further every hit launches you.
##  - The arena is fenced in by barricades (and has a roof), so nobody gets
##    thrown out. Big launches smash you into the barricade instead, which hurts.
##  - The only way to lose a STOCK is to get pinned or to tap out. Lose all
##    your stocks and you lose.
##
## On top of strikes, wrestlers can GRAB. Grabs go straight through a shield,
## and once you're holding someone you throw them with a direction:
## forward = Irish Whip (into the ropes), back = German Suplex,
## up = Gorilla Press, down = DDT, or a button for a Hip Toss.
##
## The ROPES keep you in the ring: run into them to bounce off at full
## speed, or get knocked or whipped into them and come flying back.
## Jump over them, or keep walking into them to roll under, to get out to
## the ringside floor.
##
## DEPTH: the physics is 2D (left/right and up/down), but wrestlers also walk
## toward and away from the camera, around the whole ring. That's `depth`
## (in pixels, + toward the camera, 0 = the middle of the ring), moved by
## hand alongside the 2D body. Hits only land on someone lined up with you in
## depth, and the ring only holds you up while you're within its depth.

# Signals let main.gd update the HUD without the wrestler knowing about it.
signal percent_changed(percent: float)
signal stocks_changed(stocks: int)
signal stock_lost
signal eliminated  ## Emitted when the last stock is gone.
signal got_hit(damage: float)  ## The 3D camera shakes on this.
signal locked_up  ## Grabbed each other at the same moment: a lock-up.
signal lockup_won  ## Won the lock-up: we've got hold of them.
signal rolled_up  ## Caught them with a roll-up (a quick pin out of nowhere).
signal woke_up(how: String)  ## Got up with a wake-up choice: "kick", "roll" or "stayed".
signal lift_failed  ## Tried to lift a Giant (Archetypes "too_big"): they didn't budge.
signal slammed(strength: float)  ## Hit the canvas: dust, rope rattle, camera shake.
## A strike connected with us at `contact` (2D, global): the hit flash goes
## there. `power` is about the damage; `dir` is which way it was going.
signal struck(contact: Vector2, power: float, dir: int, blocked: bool)
signal move_landed(move_name: String, damage: float)  ## We hit someone with this (the match rating counts them).
signal high_flying(bonus: float)  ## Landed a dive from way up high (main.gd cheers).
signal table_broken  ## Went through a table.
signal laid_on_table  ## Whipped into a table: lying on top of it, waiting for the leg drop.
signal table_set_up   ## Opened up a table we were carrying and stood it up.
signal missed_dive    ## Dove off the top, missed, and went through a table ourselves.
signal prop_broken(block: StageBlock)  ## Went through an announce table (or a crate backstage).
signal wall_crash(hard: bool)  ## Knocked into the barricade (or a wall, or the cage). `hard`: a really big one.
signal escaped_cage          ## Steel Cage: over the top (or out the door) and down on the floor. Match over.
signal cage_climb_started    ## Steel Cage: started climbing the wall.
signal dragged_off_cage      ## Steel Cage: someone grabbed our leg and pulled us down.
signal sprayed               ## Let off a fire extinguisher (the 3D view puffs a cloud).
signal shed_climb_started    ## Satan's Shed: started climbing the outside wall.
signal reached_shed_roof     ## Satan's Shed: up and over, standing on the roof.
signal through_shed_door     ## Satan's Shed: in or out of the door.
signal fell_from_shed(thrown: bool, through_roof: bool)  ## Satan's Shed: came down from the roof, the hard way (or not).
signal stapled               ## Got a staple gun to the head: frozen in pain for a moment.
signal weapon_hit(target: Wrestler)  ## We hit them with a weapon (swung, thrown or sprayed): a DQ under standard rules (CountOut).
signal barbed_wire           ## Barbed Wire match: thrown (or whipped, or ran) into the wired ropes.
signal tacks_spilled(where: Vector2, depth: float)  ## Poured a bag of thumbtacks out here (main.gd spawns the spill).
signal tacked               ## Landed on a spill of thumbtacks: shot straight back up off them.
# For the HUD, the crowd and sound effects:
signal meter_changed(meter: float)          ## 0 to METER_MAX.
signal taunted                               ## Started playing to the crowd.
signal signature_landed(move_name: String)  ## We've earned a finisher (it stays until we use it).
signal signature_started(move_name: String)  ## Our signature connected: its show starts (signatures.gd).
signal finisher_missed                       ## Threw the finisher and didn't connect.
signal finisher_ready_changed(ready: bool)
signal finisher_started(move_name: String)
signal finisher_impact(move_name: String)   ## The moment it lands.
signal finisher_beat(power: float)           ## A smaller hit along the way (finishers.gd "beats").
signal mat_tapped(power: float)              ## A stomp or slap on the canvas, tuning up for a finisher ("mat" beats).
signal finisher_call(text: String)           ## Something to shout on screen ("UNO!").
## A top-rope finisher out on the floor: get a ladder over to `spot` (x, feet
## y, depth) to dive off. main.gd answers with ladder_coming().
signal ladder_needed(spot: Vector3)
# Pins and submissions. The attacker emits these:
signal pin_started
signal pin_count(count: int)                ## The referee's 1, 2 (and 3).
signal pin_won                              ## Three! They lose a stock (see last_victim).
signal pin_refused                          ## Went for a cover out on the floor, where pins don't count (pins_in_ring).
signal submission_started
signal ground_hold_started                 ## Grabbed someone who's down: holding them on the mat.
signal pulled_up                            ## Dragged a downed opponent up into a standing hold.
signal ground_strike                        ## Punched someone we're holding on the mat.
signal corner_splash                        ## Ran into someone slumped in the corner.
signal submission_won                       ## They tapped: they lose a stock.
signal hold_broken_up(by: Wrestler)        ## Someone else hit us off our pin or hold (break_ups).
# ...and whoever is pinned or in the hold emits these:
signal springboarded                        ## Jumped off the ropes.
signal springboard_hit(move: String)        ## A springboard move landed on someone (they're down).
signal rebounded                            ## Ran into the ropes and got slung back off them.
signal kicked_out
signal escaped_submission                  ## Fought out of a submission (and turned it around).
signal rope_break                           ## Got a foot (or a hand) on the ropes: the pin or hold is broken.
signal corner_crash                         ## Whipped into the turnbuckle: slumped in the corner.
signal comeback                             ## Fired up after kicking out (or reversing) late in the match.
signal no_sold                              ## Shrugged off a strike (or sat straight up after a knockdown).
signal parried                              ## Tapped shield right as a strike landed: they reel.
signal tapped_out
signal reversal                             ## Turned a grab, a throw or a submission around.
signal reversal_chance                      ## We've been grabbed (or a throw's starting on us): reverse it now (controllers rumble).
signal being_counted(count: int)            ## Pinned: the referee's 1, 2 (and 3), on our side.
signal held_in_submission                   ## Someone's put us in a submission.
# Match types (main.gd turns these on). For the HUD, the crowd and sound:
signal tagged_out(partner: Wrestler)        ## Tag team: we tagged our partner in.
signal tag_called                            ## Tag team: on the apron, calling for the tag.
signal corner_grip_started(foe: Wrestler)    ## Tag team: holding a foe in our corner.
signal corner_grip_ended
signal brawl_joined                          ## Tag team: came off the apron to brawl outside.
signal stormed_in                            ## Tag team: climbed into the ring when we're not the legal man.
signal went_over_top                        ## Thrown over the top rope and hit the floor (Rumble elimination).
signal reaching_for_briefcase               ## Cash Grab: started pulling the briefcase down.
signal grabbed_briefcase                    ## ...and got it. Match over.
signal gun_loading                          ## Hardcore Gun Match: started loading the pistol...
signal gun_loaded                           ## ...it's loaded...
signal gun_fired                            ## ...and we pulled the trigger (story mode works out who's hit).
signal air_dodged                           ## Shield while knocked up in the air: slipped out of the juggle.
signal dodged                               ## Shield + a direction on the ground: a roll or a spot dodge.

## Everything a wrestler can be doing. Only one at a time, which keeps the
## logic easy to follow: each state has its own _state_*() function below.
enum State {
	NORMAL,      ## Walking, jumping, falling. Can start moves.
	ATTACK,      ## Doing a strike or a grab attempt.
	SHIELD,      ## Holding shield on the ground. Blocks strikes, not grabs.
	RUNNING,     ## Running off the ropes, or helplessly after an Irish whip.
	HITSTUN,     ## Just got hit and is flying. Can't act until it wears off.
	DIZZY,       ## Shield broke (or got up groggy at high %). Wide open.
	KNOCKDOWN,   ## Bounced off the canvas and lying there. Mash to get up sooner.
	GETUP,       ## Climbing back to their feet. Briefly can't be hit.
	HOLDING,     ## Holding the opponent after a successful grab.
	THROWING,    ## Doing a throw (suplex and friends).
	GRABBED,     ## Being held or thrown by the opponent.
	RESPAWNING,  ## Lost a stock, waiting to come back.
	OUT,         ## No stocks left.
	CLIMBING,    ## On a ladder. Up/down to climb, jump to dive off.
	FINISHER,    ## Doing our finisher (a little cut-scene, see finishers.gd).
	FINISHED,    ## On the wrong end of one.
	PINNING,     ## Covering a downed opponent for the 3-count.
	PINNED,      ## Being pinned. Mash to kick out.
	SUBMITTING,  ## Cranking a submission hold on a downed opponent.
	SUBMITTED,   ## Stuck in one. Mash to escape (and reverse it), or tap out.
	APRON,       ## Tag team: waiting outside the ropes in our corner for a tag.
	GROUND_HOLD, ## Kneeling over a downed opponent, holding them on the mat.
	GROUND_HELD, ## Held down on the mat. Mash to wriggle free.
	TAUNT,       ## Playing to the crowd (their own poses). Wide open, then a little meter.
	PARRY_WHIFF, ## Tapped shield for a parry and nothing came: off balance, wide open.
	DODGE,       ## Shield + a direction: rolling away (side) or a spot dodge (down). Untouchable at first.
	LOCKUP,      ## Both grabbed at once: collar and elbow, shoving for position. Mash to win it.
}

# @export variables show up in the Inspector, so you can tweak each wrestler
# in the editor (main.tscn) without touching code.
@export var player_prefix: String = "p1_"
@export var tag: String = "P1"                  ## Shown above the head.
@export var body_color: Color = Color(0.3, 0.6, 1.0)
@export var start_facing: int = 1               ## 1 = right, -1 = left.
@export var sprite_sheet: Texture2D             ## Pixel art shown in the 3D arena (see art/).
var belt: String = ""                 ## The title they hold (Titles.BELTS), or "".
var belt_sheet: Texture2D = null      ## sprite_sheet with the belt round their waist...
var wearing_belt: bool = false        ## ...shown instead while this is on (walking to the ring).
@export var infinite_stocks: bool = false       ## Training bag: KOs never run out.
@export var sprite_scale: float = 1.0           ## How big the sprite looks (hitboxes stay the same).
@export var body_scale: float = 1.0             ## How tall the standing hurtbox is (giants and tiny wrestlers).

@export_group("Movement")
@export var run_speed: float = 340.0            ## Pixels per second.
@export var ground_accel: float = 3000.0
@export var air_accel: float = 1400.0           ## Lower = more momentum in the air.
@export var jump_velocity: float = -720.0       ## Negative is up in Godot.
@export var double_jump_velocity: float = -640.0
@export var gravity: float = 1900.0
@export var max_fall_speed: float = 950.0
@export var fast_fall_speed: float = 1500.0     ## Shield in the air.

@export_group("Combat")
@export var stocks: int = 3
@export var weight: float = 1.0                 ## Heavier wrestlers fly less far.
@export var max_shield: float = 50.0
@export var power: float = 1.0                  ## Damage multiplier for everything we do.
@export var max_jumps: int = 2                  ## Ground jump + double jump (El Rayo gets 3).
## Moves this wrestler is best at: move name -> extra damage multiplier.
## "throws" covers every throw. Set from scripts/roster.gd.
@export var favorites: Dictionary = {}
@export var show_hitboxes: bool = true          ## Debug outlines (also shown in 3D).

## Every strike and the grab, as plain data. Tweak numbers here to change
## how the game feels. Times are in seconds.
##  startup  - wind-up before the move can hit
##  active   - how long the hitbox is out
##  recovery - cool-down after, where you're open to punishment
##  damage   - percent added to the target
##  base_knockback   - launch speed at 0%
##  knockback_growth - extra launch speed per 1% the target has
##  angle    - launch direction in degrees: 0 = straight forward, 90 = up,
##             negative = down (a "spike"), over 90 = backwards
##  hitbox_offset / hitbox_size - where the hit lands, relative to the feet,
##             written as if facing right (it's flipped automatically)
const MOVES := {
	# --- On the ground ---
	"jab": {  # Attack: quick forearm. Weak but fast.
		"type": "strike", "startup": 0.06, "active": 0.06, "recovery": 0.12,
		"damage": 3.0, "base_knockback": 160.0, "knockback_growth": 1.5, "angle": 30.0,
		"hitbox_offset": Vector2(42, -64), "hitbox_size": Vector2(40, 22),
	},
	# The jab combo (see COMBO_*): strike again during a jab for the hook,
	# then once more for the finisher of the string. The lunges keep the next
	# hit in reach as the last one pushes them back.
	"hook": {  # Strike during a jab: a looping right hand.
		"type": "strike", "startup": 0.07, "active": 0.06, "recovery": 0.16,
		"damage": 3.5, "base_knockback": 150.0, "knockback_growth": 1.2, "angle": 25.0,
		"hitbox_offset": Vector2(44, -66), "hitbox_size": Vector2(46, 24), "lunge": 150.0,
	},
	"combo_kick": {  # Strike during the hook: a kick that sends them off. Slow to recover.
		"type": "strike", "startup": 0.10, "active": 0.08, "recovery": 0.42,
		"damage": 6.0, "base_knockback": 300.0, "knockback_growth": 5.0, "angle": 32.0,
		"hitbox_offset": Vector2(46, -60), "hitbox_size": Vector2(56, 30), "lunge": 170.0,
	},
	"combo_uppercut": {  # The boxers' finisher of the string: pops them up.
		"type": "strike", "startup": 0.10, "active": 0.08, "recovery": 0.42,
		"damage": 6.0, "base_knockback": 290.0, "knockback_growth": 5.0, "angle": 80.0,
		"hitbox_offset": Vector2(30, -96), "hitbox_size": Vector2(44, 52), "lunge": 130.0,
	},
	"combo_hammer": {  # The big men's: a clubbing blow, slower but harder, sends them low.
		"type": "strike", "startup": 0.13, "active": 0.08, "recovery": 0.46,
		"damage": 7.5, "base_knockback": 270.0, "knockback_growth": 4.5, "angle": 15.0,
		"hitbox_offset": Vector2(44, -70), "hitbox_size": Vector2(52, 40), "lunge": 110.0,
	},
	"lariat": {  # Heavy: charge forward with a clothesline. A finisher.
		"type": "strike", "startup": 0.22, "active": 0.14, "recovery": 0.35,
		"damage": 12.0, "base_knockback": 360.0, "knockback_growth": 8.0, "angle": 35.0,
		"hitbox_offset": Vector2(46, -66), "hitbox_size": Vector2(62, 26),
		"lunge": 460.0,
	},
	"uppercut": {  # Up + Heavy: launches straight up.
		"type": "strike", "startup": 0.17, "active": 0.12, "recovery": 0.35,
		"damage": 10.0, "base_knockback": 330.0, "knockback_growth": 7.0, "angle": 85.0,
		"hitbox_offset": Vector2(26, -104), "hitbox_size": Vector2(40, 54),
	},
	"running_lariat": {  # Heavy while running off the ropes. Hits like a truck.
		"type": "strike", "startup": 0.12, "active": 0.16, "recovery": 0.40,
		"damage": 15.0, "base_knockback": 420.0, "knockback_growth": 9.0, "angle": 38.0,
		"hitbox_offset": Vector2(46, -66), "hitbox_size": Vector2(66, 28),
	},
	"big_boot": {  # Side + Strike: a boot to the face. Longer reach than the jab.
		"type": "strike", "startup": 0.11, "active": 0.08, "recovery": 0.22,
		"damage": 7.0, "base_knockback": 250.0, "knockback_growth": 4.5, "angle": 30.0,
		"hitbox_offset": Vector2(44, -62), "hitbox_size": Vector2(50, 30),
	},
	"headbutt": {  # Up + Strike: pops them up. Good for starting combos and anti-air.
		"type": "strike", "startup": 0.08, "active": 0.08, "recovery": 0.18,
		"damage": 5.0, "base_knockback": 200.0, "knockback_growth": 2.5, "angle": 80.0,
		"hitbox_offset": Vector2(22, -104), "hitbox_size": Vector2(38, 32),
	},
	"leg_sweep": {  # Down + Strike: kicks their legs out, so they land on their back.
		"type": "strike", "startup": 0.08, "active": 0.10, "recovery": 0.25,
		"damage": 5.0, "base_knockback": 120.0, "knockback_growth": 1.0, "angle": 10.0,
		"hitbox_offset": Vector2(40, -12), "hitbox_size": Vector2(58, 24),
		"trip": true,
	},
	"spear": {  # Side + Heavy: a charging tackle across the ring.
		"type": "strike", "startup": 0.15, "active": 0.20, "recovery": 0.40,
		"damage": 11.0, "base_knockback": 330.0, "knockback_growth": 6.5, "angle": 25.0,
		"hitbox_offset": Vector2(38, -40), "hitbox_size": Vector2(54, 44),
		"lunge": 560.0,
	},
	"stomp": {  # Down + Heavy: stomp on whoever is at your feet. Hits downed wrestlers.
		"type": "strike", "startup": 0.14, "active": 0.08, "recovery": 0.30,
		"damage": 8.0, "base_knockback": 150.0, "knockback_growth": 1.5, "angle": 10.0,
		"hitbox_offset": Vector2(34, -8), "hitbox_size": Vector2(42, 18),
	},
	"running_spear": {  # Strike while running: low tackle that keeps them grounded-ish.
		"type": "strike", "startup": 0.06, "active": 0.18, "recovery": 0.35,
		"damage": 9.0, "base_knockback": 300.0, "knockback_growth": 5.0, "angle": 20.0,
		"hitbox_offset": Vector2(36, -36), "hitbox_size": Vector2(50, 40),
		"lunge": 150.0,
	},
	"chair_shot": {  # Strike while carrying a steel chair. Ouch. Wind up behind
		# the head, then whip it over and down: the hitbox rides on the chair
		# (see chair_hold()), so it hits wherever the chair actually is.
		"type": "strike", "startup": 0.17, "active": 0.07, "recovery": 0.30,
		"damage": 13.0, "base_knockback": 330.0, "knockback_growth": 7.0, "angle": 35.0,
		"hitbox_offset": Vector2(40, -90), "hitbox_size": Vector2(50, 50),
	},
	"grab": {  # Grab: beats shields. Stays out a while, so walking into them works.
		"type": "grab", "startup": 0.08, "active": 0.16, "recovery": 0.35,
		"hitbox_offset": Vector2(44, -56), "hitbox_size": Vector2(56, 48),
	},
	# --- In the air ---
	"flying_elbow": {  # Attack in the air.
		"type": "strike", "startup": 0.08, "active": 0.15, "recovery": 0.15,
		"damage": 6.0, "base_knockback": 220.0, "knockback_growth": 3.5, "angle": 40.0,
		"hitbox_offset": Vector2(30, -52), "hitbox_size": Vector2(44, 40),
	},
	"elbow_drop": {  # Down + Attack in the air: dive down, spikes people below you.
		"type": "strike", "startup": 0.12, "active": 0.22, "recovery": 0.25,
		"damage": 9.0, "base_knockback": 260.0, "knockback_growth": 5.0, "angle": -70.0,
		"hitbox_offset": Vector2(10, -8), "hitbox_size": Vector2(54, 30),
		"vertical_boost": 550.0,
	},
	"dropkick": {  # Heavy in the air: both feet forward.
		"type": "strike", "startup": 0.16, "active": 0.18, "recovery": 0.30,
		"damage": 11.0, "base_knockback": 330.0, "knockback_growth": 7.5, "angle": 30.0,
		"hitbox_offset": Vector2(40, -40), "hitbox_size": Vector2(56, 36),
		"lunge": 260.0,
	},
	"rising_knee": {  # Up + Heavy in the air: big upward boost. Your recovery move
		# for getting back to the stage, usable once per trip into the air.
		"type": "strike", "startup": 0.05, "active": 0.20, "recovery": 0.30,
		"damage": 8.0, "base_knockback": 280.0, "knockback_growth": 5.0, "angle": 80.0,
		"hitbox_offset": Vector2(18, -92), "hitbox_size": Vector2(40, 50),
		"vertical_boost": -800.0,
	},
	"leg_drop": {  # Down + Heavy in the air: a slower, harder elbow drop.
		"type": "strike", "startup": 0.16, "active": 0.25, "recovery": 0.35,
		"damage": 12.0, "base_knockback": 280.0, "knockback_growth": 5.5, "angle": -70.0,
		"hitbox_offset": Vector2(16, -10), "hitbox_size": Vector2(66, 30),
		"vertical_boost": 650.0,
	},
	# --- Off the ropes (see _start_springboard()) ---
	# Pushing into the ropes (or running at them, away from your foe) and
	# pressing a button flings you off them into one of these. They stay out
	# until you land ("until_landing"), and a "flatten" move takes them
	# down with you.
	"springboard_crossbody": {  # Attack: fly in flat and land across them.
		"type": "strike", "startup": 0.12, "active": 1.2, "recovery": 0.35,
		"damage": 10.0, "base_knockback": 200.0, "knockback_growth": 3.0, "angle": 15.0,
		"hitbox_offset": Vector2(30, -50), "hitbox_size": Vector2(74, 60),
		"until_landing": true, "flatten": true,
	},
	"springboard_moonsault": {  # Heavy: a backflip off the ropes, landing on them.
		"type": "strike", "startup": 0.22, "active": 1.2, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 220.0, "knockback_growth": 3.5, "angle": -50.0,
		"hitbox_offset": Vector2(12, -24), "hitbox_size": Vector2(84, 56),
		"until_landing": true, "flatten": true, "spin": -1.0,
	},
	"springboard_450": {  # Heavy at someone lying down: a front flip and a half onto them.
		"type": "strike", "startup": 0.26, "active": 1.2, "recovery": 0.45,
		"damage": 15.0, "base_knockback": 230.0, "knockback_growth": 3.5, "angle": -70.0,
		"hitbox_offset": Vector2(10, -16), "hitbox_size": Vector2(88, 48),
		"until_landing": true, "flatten": true, "spin": 1.0,
	},
	"springboard_cutter": {  # Grab: catch their head in mid-air and drive it into the mat.
		"type": "strike", "startup": 0.1, "active": 1.2, "recovery": 0.5,
		"damage": 12.0, "base_knockback": 100.0, "knockback_growth": 1.5, "angle": -20.0,
		"hitbox_offset": Vector2(34, -72), "hitbox_size": Vector2(64, 54),
		"until_landing": true, "cutter": true,
	},
	"springboard_plancha": {  # Any move with them down on the floor outside: over the top rope onto them.
		"type": "strike", "startup": 0.16, "active": 1.4, "recovery": 0.45,
		"damage": 13.0, "base_knockback": 200.0, "knockback_growth": 3.0, "angle": 15.0,
		"hitbox_offset": Vector2(28, -40), "hitbox_size": Vector2(84, 70),
		"until_landing": true, "flatten": true,
	},
	# --- Archetypes' own moves (Archetypes.ARCHETYPES "moves"): each one
	# replaces the move named in its "like" on the same button. ---
	# Cruiserweight
	"spin_kick": {  # Side + Strike: a spinning heel kick, the back heel whipped round.
		"like": "big_boot", "type": "strike", "startup": 0.10, "active": 0.08, "recovery": 0.24,
		"damage": 7.5, "base_knockback": 270.0, "knockback_growth": 4.8, "angle": 28.0,
		"hitbox_offset": Vector2(48, -70), "hitbox_size": Vector2(54, 30), "lunge": 60.0,
	},
	"flip_kick": {  # Up + Heavy: a backflip kick that catches them under the chin.
		"like": "uppercut", "type": "strike", "startup": 0.08, "active": 1.0, "recovery": 0.3,
		"damage": 9.5, "base_knockback": 320.0, "knockback_growth": 6.8, "angle": 85.0,
		"hitbox_offset": Vector2(22, -96), "hitbox_size": Vector2(48, 70),
		"vertical_boost": -460.0, "until_landing": true, "spin": -1.0, "flight": 0.6,
	},
	"running_knee": {  # Strike while running: a flying knee to the jaw.
		"like": "running_spear", "type": "strike", "startup": 0.05, "active": 0.14, "recovery": 0.30,
		"damage": 10.0, "base_knockback": 330.0, "knockback_growth": 5.5, "angle": 35.0,
		"hitbox_offset": Vector2(40, -62), "hitbox_size": Vector2(46, 36), "lunge": 200.0,
	},
	# High Flyer
	"flying_crossbody": {  # Strike in the air: fly in flat and land across them.
		"like": "flying_elbow", "type": "strike", "startup": 0.10, "active": 1.2, "recovery": 0.25,
		"damage": 8.0, "base_knockback": 220.0, "knockback_growth": 3.2, "angle": 20.0,
		"hitbox_offset": Vector2(30, -50), "hitbox_size": Vector2(70, 52), "lunge": 140.0,
		"until_landing": true, "flatten": true,
	},
	"shooting_star": {  # Down + Heavy in the air: a backflip, landing chest first on them.
		"like": "leg_drop", "type": "strike", "startup": 0.12, "active": 1.4, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 280.0, "knockback_growth": 5.5, "angle": -70.0,
		"hitbox_offset": Vector2(16, -14), "hitbox_size": Vector2(80, 40),
		"vertical_boost": -250.0, "until_landing": true, "flatten": true, "spin": -1.0, "flight": 0.55,
	},
	"running_dive": {  # Heavy while running: a headfirst dive, flat out, into them.
		"like": "running_lariat", "type": "strike", "startup": 0.10, "active": 1.2, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 300.0, "knockback_growth": 6.0, "angle": 25.0,
		"hitbox_offset": Vector2(40, -44), "hitbox_size": Vector2(70, 44), "lunge": 120.0,
		"vertical_boost": -380.0, "until_landing": true, "flatten": true,
	},
	"flying_forearm": {  # Side + Heavy: leap across the ring forearm first.
		"like": "spear", "type": "strike", "startup": 0.14, "active": 1.0, "recovery": 0.35,
		"damage": 10.0, "base_knockback": 320.0, "knockback_growth": 6.0, "angle": 30.0,
		"hitbox_offset": Vector2(40, -70), "hitbox_size": Vector2(50, 36), "lunge": 420.0,
		"vertical_boost": -300.0, "until_landing": true,
	},
	# Technician
	"euro_uppercut": {  # Side + Strike: a forearm driven up under the chin. Starts combos.
		"like": "big_boot", "type": "strike", "startup": 0.08, "active": 0.07, "recovery": 0.2,
		"damage": 6.5, "base_knockback": 230.0, "knockback_growth": 4.0, "angle": 70.0,
		"hitbox_offset": Vector2(34, -84), "hitbox_size": Vector2(40, 40),
	},
	"getup_kick": {  # Heavy as you get up off the mat: a sweeping kick from the canvas to clear them off you.
		"type": "strike", "startup": 0.05, "active": 0.12, "recovery": 0.45,
		"damage": 4.0, "base_knockback": 260.0, "knockback_growth": 2.0, "angle": 30.0,
		"hitbox_offset": Vector2(38, -16), "hitbox_size": Vector2(72, 32),
	},
	"drop_toe_hold": {  # Down + Strike: drop and hook their ankles, so they fall flat.
		"like": "leg_sweep", "type": "strike", "startup": 0.07, "active": 0.12, "recovery": 0.3,
		"damage": 4.5, "base_knockback": 100.0, "knockback_growth": 1.0, "angle": 10.0,
		"hitbox_offset": Vector2(44, -14), "hitbox_size": Vector2(64, 26), "lunge": 120.0,
		"trip": true,
	},
	# Bruiser
	"big_right": {  # Side + Strike: a big right hand, thrown from the hip.
		"like": "big_boot", "type": "strike", "startup": 0.16, "active": 0.08, "recovery": 0.26,
		"damage": 9.0, "base_knockback": 280.0, "knockback_growth": 5.0, "angle": 25.0,
		"hitbox_offset": Vector2(46, -68), "hitbox_size": Vector2(50, 26), "lunge": 80.0,
	},
	"discus_lariat": {  # Heavy: spin all the way round and hit the lariat with all of it.
		"like": "lariat", "type": "strike", "startup": 0.28, "active": 0.14, "recovery": 0.38,
		"damage": 14.0, "base_knockback": 380.0, "knockback_growth": 8.5, "angle": 35.0,
		"hitbox_offset": Vector2(46, -66), "hitbox_size": Vector2(66, 28), "lunge": 300.0,
	},
	"head_smash": {  # Up + Strike: grab them by the ears and headbutt them square.
		"like": "headbutt", "type": "strike", "startup": 0.12, "active": 0.08, "recovery": 0.22,
		"damage": 7.0, "base_knockback": 220.0, "knockback_growth": 3.0, "angle": 60.0,
		"hitbox_offset": Vector2(30, -86), "hitbox_size": Vector2(40, 34),
	},
	# Powerhouse
	"forearm_smash": {  # Side + Strike: a clubbing forearm across the jaw.
		"like": "big_boot", "type": "strike", "startup": 0.12, "active": 0.08, "recovery": 0.24,
		"damage": 8.0, "base_knockback": 270.0, "knockback_growth": 4.8, "angle": 30.0,
		"hitbox_offset": Vector2(44, -70), "hitbox_size": Vector2(48, 30), "lunge": 60.0,
	},
	"shoulder_tackle": {  # Side + Heavy: shoulder down, straight through them.
		"like": "spear", "type": "strike", "startup": 0.16, "active": 0.20, "recovery": 0.40,
		"damage": 12.0, "base_knockback": 360.0, "knockback_growth": 7.0, "angle": 30.0,
		"hitbox_offset": Vector2(40, -56), "hitbox_size": Vector2(54, 48), "lunge": 520.0,
	},
	# Giant
	"giant_chop": {  # Side + Strike: an overhand chop down onto the chest.
		"like": "big_boot", "type": "strike", "startup": 0.16, "active": 0.09, "recovery": 0.28,
		"damage": 9.0, "base_knockback": 240.0, "knockback_growth": 4.0, "angle": 10.0,
		"hitbox_offset": Vector2(46, -90), "hitbox_size": Vector2(56, 50),
	},
	"giant_boot": {  # Side + Heavy: a few long strides and a boot the size of their head.
		"like": "spear", "type": "strike", "startup": 0.18, "active": 0.16, "recovery": 0.42,
		"damage": 12.0, "base_knockback": 360.0, "knockback_growth": 7.0, "angle": 30.0,
		"hitbox_offset": Vector2(50, -66), "hitbox_size": Vector2(64, 34), "lunge": 360.0,
	},
	"skull_crush": {  # Up + Heavy: both fists clubbed down on top of the head. Spikes them.
		"like": "uppercut", "type": "strike", "startup": 0.22, "active": 0.10, "recovery": 0.40,
		"damage": 12.0, "base_knockback": 200.0, "knockback_growth": 3.0, "angle": -40.0,
		"hitbox_offset": Vector2(40, -86), "hitbox_size": Vector2(52, 50),
	},
}

## Throws work like strikes (damage, knockback, angle), plus:
##  duration - how long the slam takes before the opponent is launched
##  arc      - how the opponent is carried during it (see _carry_offset)
##  recovery - how long the thrower needs afterwards (the DDT puts you on the mat too)
const THROWS := {
	"irish_whip": {  # Forward: fling them into the ropes. They bounce back
		# toward you, helpless, so meet them with a lariat or a grab.
		"duration": 0.15, "arc": "whip", "whip": true, "recovery": 0.2,
		"damage": 2.0,
	},
	# Slams have "knockdown": the opponent bounces off the canvas and stays
	# down (face up or face down) instead of flying away. Only the hip toss
	# launches, so it's the throw that can win a ring-out at high %.
	"hip_toss": {  # Any attack button
		"duration": 0.40, "arc": "toss", "recovery": 0.2,
		"damage": 7.0, "base_knockback": 300.0, "knockback_growth": 5.5, "angle": 40.0,
	},
	"german_suplex": {  # Back: over your head, they land on their back behind you.
		"duration": 0.55, "arc": "over", "knockdown": "face_up", "recovery": 0.35,
		"damage": 11.0,
	},
	"gorilla_press": {  # Up: lift overhead, then drop them face first.
		"duration": 0.75, "arc": "press", "knockdown": "face_down", "recovery": 0.2,
		"damage": 10.0,
	},
	# Catch someone coming back off the ropes after an Irish whip (grab them):
	"back_body_drop": {  # Duck down and flip them up over your back.
		"duration": 0.45, "arc": "over", "knockdown": "face_up", "recovery": 0.3,
		"damage": 10.0,
	},
	"spinebuster": {  # Down + grab: catch them, spin round, slam them flat.
		"duration": 0.45, "arc": "slam", "knockdown": "face_up", "recovery": 0.35,
		"damage": 12.0, "extra_down_time": 0.2,
	},
	# Grab someone slumped in the corner, then strike: climb up with them and
	# suplex them off the top. The second biggest slam in the game.
	"superplex": {
		"duration": 0.9, "arc": "superplex", "knockdown": "face_up", "recovery": 0.5,
		"damage": 18.0, "extra_down_time": 0.5,
	},
	"ddt": {  # Down: spike them head first. Big damage, longest time down.
		"duration": 0.50, "arc": "slam", "knockdown": "face_down", "recovery": 0.45,
		"damage": 13.0, "extra_down_time": 0.4,
	},
	# --- In the air: jump while holding someone, then pick one of these ---
	"falling_powerbomb": {  # Down (or just land): hoist them up and drive them
		# into the canvas when you land. The biggest slam in the game.
		"duration": 0.35, "arc": "powerbomb", "until_landing": true, "knockdown": "face_up",
		"recovery": 0.4, "damage": 14.0, "extra_down_time": 0.3,
	},
	"sky_toss": {  # Up: throw them straight up. Chase them with a rising knee.
		"duration": 0.20, "arc": "up", "recovery": 0.15,
		"damage": 6.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 90.0,
	},
	"air_toss": {  # Forward (or any attack button): hurl them across the ring. Great for ring-outs.
		"duration": 0.25, "arc": "toss", "recovery": 0.15,
		"damage": 8.0, "base_knockback": 360.0, "knockback_growth": 6.5, "angle": 25.0,
	},
	"air_suplex": {  # Back: flip them over your head and spike them into the mat behind you.
		"duration": 0.35, "arc": "over", "recovery": 0.25,
		"damage": 9.0, "base_knockback": 560.0, "knockback_growth": 4.0, "angle": -135.0,
	},
	# --- Archetypes' own throws (Archetypes.ARCHETYPES "moves"): each one
	# replaces the throw named in its "like" on the same button. ---
	"tornado_ddt": {  # Cruiserweight's DDT: swing round them first, then spike them.
		"like": "ddt", "duration": 1.6, "arc": "tornado", "knockdown": "face_down", "recovery": 0.4,
		"damage": 13.5, "extra_down_time": 0.4,
	},
	"dragon_suplex": {  # Technician's German: full nelson, bridged all the way over.
		"like": "german_suplex", "duration": 0.85, "arc": "nelson", "knockdown": "face_up", "recovery": 0.4,
		"damage": 12.5, "extra_down_time": 0.2,
	},
	"brainbuster": {  # Technician's DDT: up upside down, dropped on the head.
		"like": "ddt", "duration": 1.1, "arc": "brainbuster", "knockdown": "face_up", "recovery": 0.45,
		"damage": 14.0, "extra_down_time": 0.4,
	},
	"piledriver": {  # Bruiser's DDT: upside down between the knees, sit out on it.
		"like": "ddt", "duration": 1.0, "arc": "piledriver", "knockdown": "face_up", "recovery": 0.5,
		"damage": 15.0, "extra_down_time": 0.5,
	},
	"military_press": {  # Powerhouse's press: held up there arms locked, then dropped.
		"like": "gorilla_press", "duration": 1.3, "arc": "military", "knockdown": "face_down", "recovery": 0.25,
		"damage": 12.0,
	},
	"powerbomb": {  # Powerhouse's DDT: up onto the shoulders and down on the back.
		"like": "ddt", "duration": 1.0, "arc": "bomb", "knockdown": "face_up", "recovery": 0.45,
		"damage": 14.5, "extra_down_time": 0.4,
	},
	"chokeslam": {  # Giant's press: by the throat, up high, and down.
		"like": "gorilla_press", "duration": 1.0, "arc": "choke", "knockdown": "face_up", "recovery": 0.35,
		"damage": 13.0, "extra_down_time": 0.3,
	},
}

const BODY_SIZE := Vector2(44, 100)   ## Feet are at the origin (0, 0).
const HITLAG := 0.06                  ## Tiny freeze on hit. Makes hits feel heavy.
## Air dodge: knocked up in the air, press Shield to slip out of the juggle.
## Once per trip into the air, and not the instant the hit lands.
const AIR_DODGE_AFTER := 0.12         ## This long into the hitstun before you can dodge.
const AIR_DODGE_INVINCIBLE := 0.4     ## Nothing touches you for this long.
const AIR_DODGE_DRIFT := 240.0        ## Hold a direction to dodge that way.

## Ground dodges, like Smash: shielding, push a side to roll that way, or
## down to spot dodge on the spot.
const ROLL_TIME := 0.45               ## A roll, start to finish.
const ROLL_SPEED := 480.0             ## How fast a roll travels.
const SPOT_DODGE_TIME := 0.32         ## A spot dodge, start to finish.
const DODGE_INVINCIBLE := 0.26        ## Untouchable for this much of either; the rest is open.
const HITLAG_PER_DAMAGE := 0.006      ## ...plus this much per 1% it does: a lariat freezes ~0.15s.
const SHIELD_DRAIN := 12.0            ## Shield points lost per second held.
const SHIELD_REGEN := 8.0             ## Shield points regained per second.
const PARRY_WINDOW := 0.1             ## A strike landing this soon after pressing shield is parried.
const PARRY_TAP := 0.2                ## Let go of shield sooner than this and it was a tap (a parry try)...
const PARRY_RECOVERY := 0.35          ## ...and if nothing was parried, we're off balance this long.
const PARRY_STAGGER := 0.75           ## A parried striker reels this long: time for a free hit.
const PARRY_METER := 6.0              ## Meter for a parry.
const REVERSAL_WINDOW := 0.25         ## Press a throw's button this soon after it starts and you counter it...
const REVERSAL_WINDOW_SHARE := 0.8    ## ...but never past this far into a quick one (the whip).
const GRAB_REVERSAL_WINDOW := 0.2     ## Press grab this soon after being grabbed and you turn it around.
const REVERSAL_MASH_GAP := 0.25       ## A press this soon after the last one is mashing: it can't reverse.
const REVERSAL_METER := 8.0           ## Meter for a reversal.
const REVERSAL_BUTTONS := ["attack", "heavy", "grab", "shield", "finisher"]
## Throws that can be reversed: [the button that picked it (press the same one
## to reverse it), the throw we do to them instead]. Air throws, finishers
## and counters themselves can't be reversed.
const REVERSALS := {
	"german_suplex": ["attack", "german_suplex"],
	"superplex": ["attack", "german_suplex"],
	"ddt": ["heavy", "ddt"],
	"irish_whip": ["grab", "irish_whip"],
	"hip_toss": ["shield", "hip_toss"],
	"gorilla_press": ["finisher", "german_suplex"],
	"back_body_drop": ["grab", "ddt"],
	"spinebuster": ["grab", "ddt"],
}
const HOLD_DISTANCE := 46.0           ## How far in front a held opponent is.
const MASH_POWER := 0.12              ## Seconds each button press shaves off a hold.
const HOLD_TIME := 1.3                ## Seconds we can hold someone at 0% before they break free...
const HOLD_TIME_PER_PERCENT := 0.015  ## ...plus this many per % (by toll())...
const HOLD_DIZZY_BONUS := 1.2         ## ...plus this if they were dizzy (or slumped in the corner)...
const HOLD_PULLED_UP_BONUS := 0.8     ## ...or this if we pulled them up off the mat.
const DRAG_SPEED := 0.45              ## Dragging someone: this fraction of our walk speed.
const COVER_TIME := 0.22              ## The dive onto a pin.
const COVER_BACK := 7.5               ## The cover kneels this far back from them (toward their legs)...
const CRADLE_BACK := 5.0              ## ...the cradle this far.
## Lock-ups: both grab at once and you tie up collar-and-elbow. Each press
## (mash anything) shoves; shove them all the way back, or be ahead when
## time's up, and you've got hold of them for a throw.
const LOCKUP_TIME := 2.2              ## Longest a lock-up lasts.
const LOCKUP_PUSH := 0.085            ## How far each press moves it (0 = even, 1 = won).
const LOCKUP_GAP := 40.0              ## Chest to chest this far apart.
const LOCKUP_SLIDE := 70.0            ## The pair shuffles the way it's going this fast.
const SMOOTH_SNAP := 90.0             ## Moved further than this in a tick: drawn there straight away (see smooth_position()).
const ROLL_UP_RANGE := 80.0           ## Down + Grab this close to someone left open (stunned, whiffed, back turned): roll them up...
const ROLL_UP_ESCAPE := 0.6           ## ...a pin that takes this much of a normal one's presses to kick out of.
const CRADLE_CHANCE := 0.4            ## Coming in from their feet: this often it's a cradle, not a cover.
const KICK_OUT_POSE_TIME := 0.35      ## Shoulder up off the mat after kicking out.
const THROW_RECOVERY := 0.15
const THROW_TURN_TIME := 0.24         ## Aiming a throw the other way: a full turn around takes this long.
const THROW_TURN_MIN := 0.1           ## ...and a small pivot (a quarter turn) at least this long.
## Throws that land behind us (they go over our head). Aim one and we turn
## our back that way first, so it still lands where the stick points.
const BEHIND_ARCS := ["over", "superplex", "nelson", "brainbuster"]
## Throws the stick doesn't aim: the whip has its own 8 ways, the superplex
## comes off the corner, and the catches off the ropes use the stick to pick.
const UNAIMED_THROWS := ["irish_whip", "superplex", "back_body_drop", "spinebuster"]
const INPUT_BUFFER := 0.15            ## A button pressed this early (say, while landing) still counts.
const BUFFERED := ["jump", "attack", "heavy", "grab", "finisher"]
## The jab combo, like Smash: strike, strike, strike = jab, hook, then the
## string's finisher (a kick, or the wrestler's own, see combo_chain()).
## Press strike again any time during a hit and the next one comes out as
## soon as this one has landed (or partway through the recovery on a whiff).
## A parry, getting hit or a pause longer than COMBO_LINK ends the string.
const COMBO_ENDERS := {"boxer": "combo_uppercut", "giant": "combo_hammer"}  ## By stance (WrestlerView.STYLES).
const COMBO_LINK := 0.2               ## Strike within this long after a jab or hook ends and the string goes on.
const COMBO_WHIFF_CANCEL := 0.5       ## Missed? The next hit waits this much of the recovery.
const RESPAWN_DELAY := 1.0
const RESPAWN_INVINCIBILITY := 1.5
const PUSH_WIDTH := 40.0              ## Wrestlers can't stand closer than this.
const DEPTH_SPEED := 0.8              ## Walking toward or away from the camera is a bit slower than sideways.
const BODY_DEPTH := 40.0              ## How thick a wrestler is, front to back (bump into anyone you could hit).
const HIT_DEPTH := 40.0               ## Hits (and grabs) only reach someone this close in depth.
const ALIGN_RANGE := 90.0             ## A move slides toward a foe this close in depth while it winds up...
const ALIGN_SPEED := 400.0            ## ...this fast...
const ALIGN_CLOSE := 18.0             ## ...until they're this close.
const AIM_LEAN := 0.45                ## Hold up or down as a hit lands: it launches them that way (radians).
const ROLL_UNDER_TIME := 0.35         ## Walk into the ropes this long and you roll out under them.
const RIGHT_STICK_TIME := 0.12        ## A right-stick flick holds its direction this long (so the strike reads it).
const DOUBLE_TAP := 0.25              ## Tap left or right twice this fast to run (at the ropes, and off them).
const BARRICADE_DEPTH := -540.0       ## The crowd barricade behind the ring (and in front, at +540).
const BARRICADE_X := 600.0            ## The side barricades, this far left and right of the ring's middle.
const WALL_CRASH_SPEED := 380.0       ## Knocked into a barricade or wall faster than this: it hurts...
const WALL_CRASH_DAMAGE := 4.0
const WALL_HARD_SPEED := 900.0        ## ...and faster than this hurts twice as much.
const WALL_BOUNCE := 0.35             ## How much speed you keep, bouncing off it.
const WHIP_WALL_DAMAGE := 10.0        ## Irish whipped into a wall (backstage) or the barricade.
const DEPTH_BLAST := 950.0            ## Somehow further than this in depth (past the walls)? Back you come.
const TABLE_REACH := 70.0             ## Slammed (or whipped) this close to an announce table: through it.
const PROP_DAMAGE := 12.0             ## Extra damage for going through an announce table or crate...
const TABLE_LAID_TIME := 1.5          ## Extra time lying on a table after being whipped onto it.
const CORNER_TABLE_REACH := 90.0      ## Whipped into a corner this close to a table stood up there: through it.
const MISSED_DIVE_DROP := 130.0       ## Dove from at least this high, hit nobody, and landed on a table: through it.
const MISSED_DIVE_DAMAGE := 5.0       ## (Plus the table's own.)
const FLYING_TABLE_SPEED := 220.0     ## Knocked into a table at least this fast: through it.
const LAY_ON_REACH := 70.0            ## Up + Grab in a ground hold this close to a table: lay them on it.
const LADDER_WHIP_DAMAGE := 10.0      ## Irish whipped into a ladder leaning in the corner or on the ropes.
const ROPE_LADDER_REACH := 60.0       ## How close along the ropes to a ladder leaning on them.
const PROP_DOWN_TIME := 0.8           ## ...and extra time lying in the wreckage.
# Steel Cage
const CAGE_CLIMB_SPEED := 110.0       ## Slower than a ladder.
const CAGE_HEIGHT := 300.0            ## Top of the cage, above the mat.
const CAGE_OVER_TIME := 0.9           ## Seconds perched on top, swinging a leg over.
const CAGE_PULL_RANGE := 55.0         ## Grab a climber this close (sideways and in depth) to drag them down...
const CAGE_PULL_HEIGHT := 140.0       ## ...while their feet are still this low (any higher: climb after them, or jump).
const DOOR_TIME := 2.6                ## Seconds of holding grab at the door to crawl out.
const DOOR_WIDTH := 70.0              ## The door, in the middle of the right-hand wall.
# Satan's Shed: a roofed steel shed over the ring and ringside (see main.gd).
const SHED_CLIMB_SPEED := 210.0       ## Up the outside of the shed.
const SHED_OVER_TIME := 0.6           ## Seconds at the top, hauling yourself onto the roof.
const SHED_DOOR_TIME := 0.25          ## Seconds of walking into the door to go through it.
const SHED_DOOR_WIDTH := 90.0
const SHED_FALL_HEIGHT := 300.0       ## Fall further than this (off the roof, or through it) and it hurts:
const SHED_FALL_DAMAGE := 22.0        ## ...thrown off or through...
const SHED_DROP_DAMAGE := 6.0         ## ...or a lot less if you jumped like an idiot on purpose.
const ROOF_BREAK_PERCENT := 70.0      ## Slammed on the roof at this toll() or more (105% on screen): straight through it.
const APRON_DEPTH := -260.0           ## Tag partners wait by the back post.
const TUMBLE_KNOCKBACK := 600.0       ## Launched harder than this? You land in a knockdown.
const SLAM_BOUNCE := 380.0            ## How high a slam pops you off the canvas...
const SLAM_BOUNCE_PER_PERCENT := 1.5  ## ...plus this much per 1%.
const DOWN_TIME := 0.5                ## Time on the mat at 0%...
const DOWN_TIME_PER_PERCENT := 0.012  ## ...plus this much per 1%...
const DOWN_TIME_MAX := 2.5            ## ...but never longer than this.
const DOWN_MASH_POWER := 0.12         ## Seconds each button press takes off your time down.
## Ten Count (long_count): past this toll() you stay down much longer...
const LONG_COUNT_FROM := 50.0
const LONG_COUNT_PER_PERCENT := 0.12  ## ...this many extra seconds per 1%...
const LONG_COUNT_MAX := 14.0          ## ...up to this long...
const LONG_COUNT_MASH := 0.4          ## ...and mashing does less to get you up.
const GETUP_TIME := 0.35
## Wake-up choices, getting up off the mat: Heavy kicks out from the canvas
## as you rise (getup_kick), Shield + a side rolls away that way, and
## holding Shield while down keeps you lying there (to time your getup).
const STAY_DOWN_MAX := 2.0            ## Lie still this much longer at most.
const DIZZY_PERCENT := 100.0          ## Get up at this toll() or more (150% on screen) and you're groggy.
const DIZZY_AFTER_GETUP := 0.9
const MASH_ACTIONS := ["attack", "heavy", "grab", "jump", "shield", "left", "right", "up", "down"]
const STAND_HURTBOX := Rect2(-22, -100, 44, 100)
const LYING_HURTBOX := Rect2(-45, -28, 90, 28)   ## Only low hits (elbow drop!) reach you.
const ROPE_RUN_SPEED := 640.0         ## Speed coming off the ropes.
const REBOUND_SPEED := 820.0          ## Ran into the ropes yourself: they sling you back this fast...
const REBOUND_BONUS := 1.3            ## ...and a running lariat or spear off that hits this much harder.
const ROPE_BOUNCE := 0.8              ## How much speed a knocked-back wrestler keeps.
const ROPE_BREAK_SPEED := 750.0       ## Launched faster than this? You fly over the ropes.
## Barbed Wire match (StageBlock.barbed): the ropes don't bounce you back,
## they cut you. Knocked into them, you're caught there a moment...
const BARBED_ROPE_DAMAGE := 6.0
const BARBED_STUN := 0.5
const BARBED_RUN_DAMAGE := 9.0        ## ...whipped (or running) into them, you crumple to the mat.
const BARBED_COOLDOWN := 0.7          ## (Once at a time: you don't get cut every frame you're up against them.)
const RUN_TIME := 2.0                 ## Running gives out after this long.
## A player running on their own (Run button, or a double-tap) sprints: it
## builds up to this speed, steers in depth, and stops when they let go. Only
## a rope rebound (or an Irish whip) locks them into a run.
const SPRINT_SPEED := 560.0
const SPRINT_ACCEL := 2600.0
const SPRINT_DEPTH := 0.55            ## Steering toward / away from the camera, as a share of the sprint speed.
const WHIP_RECOVER_TIME := 0.7        ## Whipped wrestlers regain control this long after the rebound.
const PICKUP_RANGE := 48.0            ## How close you need to be to pick up a chair.
const TURNBUCKLE_RANGE := 35.0        ## How close to a corner to climb the turnbuckle.
const SPRINGBOARD_RANGE := 40.0       ## How close to the ropes to go through the cage door (and CPUs climb out).
const SPRINGBOARD_REACH := 70.0       ## Pushing into the ropes this close: jump (or a move) springboards off them.
const SPRING_LOAD_TIME := 0.14        ## Sinking back into the ropes before they fling you off.
const SPRING_SAG := 40.0              ## How far the ropes stretch under you as you load up.
const SPRING_SHORT := 0.95            ## Tap jump for a lower springboard: this much of the jump speed (held: 1.3).
const SPRING_LIFT := {                ## How high each springboard move goes (times the jump speed).
	"": 1.3, "springboard_crossbody": 1.05, "springboard_moonsault": 1.35, "springboard_450": 1.45,
	"springboard_cutter": 1.0, "springboard_plancha": 1.15,
}
const SPRING_MIN_REACH := 90.0        ## Springboard moves sail at least this far...
const SPRING_MAX_REACH := 460.0       ## ...and at most this far, to land on whoever they're aimed at.
const LADDER_RANGE := 80.0            ## How close to a ladder's middle you need to be to climb it.
const CLIMB_PUSH_TIME := 0.3          ## Walk into a turnbuckle (or the cell wall, from outside) this long to climb it.
const CLIMB_SPEED := 170.0
const CHAIR_ARM := 27.0               ## Shoulder to hands, when swinging a chair.
const CHAIR_LENGTH := 55.0            ## A folded chair, end to end.
const CHAIR_REST_ANGLE := 0.35        ## Carried chair: up over the shoulder.
## Dives from high up hit harder. Falling further than HIGH_DROP_START before
## your air attack lands adds damage, up to HIGH_DROP_MAX_BONUS times more.
## (A normal double jump never gets that high, so this is for ladder dives.)
const HIGH_DROP_START := 150.0
const HIGH_DROP_FULL := 150.0         ## Fall this much more for the full height bonus.
const LADDER_DIVE_BONUS := 0.5        ## Extra for diving off a ladder at all.
const HIGH_DROP_MAX_BONUS := 1.5
## Tap jump for a short hop, hold it for the full jump (like Smash). Let go
## of jump this soon after leaving the ground and the jump is cut short...
const SHORT_HOP_WINDOW := 0.12
const SHORT_HOP_SCALE := 0.65         ## ...to this much of the jump speed (about 40% as high).
const TAG_RANGE := 70.0               ## How close to your corner's ropes to tag your partner.
const APRON_RECOVERY := 2.0           ## % healed per second, resting on the apron.
const TAG_CALL_TIME := 3.0            ## Calling for the tag: arm out over the ropes this long.
const CORNER_GRIP_REACH := 55.0       ## A foe this close to our corner post (in the ring) can be held there...
const CORNER_GRIP_PARTNER := 450.0    ## ...while our partner's at most this far away (a whip from mid-ring) to come and hit them.
const CORNER_GRIP_MAX := 5.5          ## Let go after this long if the ref never got there.
const CORNER_GRIP_COOLDOWN := 6.0     ## Seconds before we can hold someone again.
const CORNER_GRIP_MASH := 0.25        ## Each mash by the one held takes this off the hold.
const STORM_SAVE_CHANCE := 0.45     ## CPU on the apron: our partner's being pinned (or tapping), come in and save them.
const STORM_HELP_CHANCE := 0.0015   ## ...or, each frame our partner's getting beaten up, just come in anyway.
const BRAWL_BACK_TIME := 6.0          ## Heading back to the apron after a brawl: climb up after this long anyway.
const BRIEFCASE_REACH := 60.0         ## Ladder top this close (sideways) to the briefcase to reach it.
const BRIEFCASE_PULL_TIME := 2.4      ## Seconds of holding grab to pull it down.
## Punching someone who's on the same ladder knocks them off it.
const LADDER_PUNCH := {
	"type": "strike", "damage": 7.0, "base_knockback": 330.0, "knockback_growth": 3.0, "angle": 50.0,
}

var state: State = State.NORMAL
var percent: float = 0.0
## Wrestlers take more punishment than the % shows: everything that grows
## with damage (knockback, time down, getting dizzy, kicking out) goes by
## toll(), which is percent / TOUGHNESS. So 150% now hits like 100% used to.
const TOUGHNESS := 1.5
## Hits, slams, whips and finishers do this much of their listed damage
## (lower = longer matches).
const DAMAGE_SCALE := 0.7
var facing: int = 1
var can_act: bool = false             ## main.gd turns this on after "GO!".
## Who we're fighting right now: the nearest wrestler on another team.
## Kept up to date every frame (the CPU and the finisher use it).
var opponent: Wrestler
var team: int = 0                       ## Teammates can't hit each other. Set by main.gd.
var partner: Wrestler = null            ## Tag team: the one on the apron (or in the ring).
var corner: int = -1                    ## Tag team: our corner, -1 left, 1 right.
var brawling: bool = false              ## Tag team: came down off the apron to brawl outside (see TagBrawl).
var corner_held_by: Wrestler = null     ## Held in a foe's corner by their partner on the apron.
var _corner_grip: Wrestler = null       ## On the apron: the foe we're holding in our corner.
var _grip_left: float = 0.0
var _grip_cooldown: float = 0.0
var _calling_left: float = 0.0          ## On the apron: calling for the tag.
var storm_ins: bool = false             ## Tag team: CPUs on the apron sometimes climb in when they shouldn't (main.gd).
var stormed: bool = false               ## Tag team: climbed into the ring off the apron (storm_in()), not legal.
var _storm_seen: Wrestler = null        ## CPU on the apron: the pin (or hold) on our partner we've rolled for.
var _back_to_apron: bool = false        ## Brawl's over: walking back to our corner.
var _back_left: float = 0.0
var _pins_before_brawl: bool = true
var pins_allowed: bool = true           ## Off in the Rumble and Cash Grab (no pins or submissions there, unless submissions_only).
var pins_in_ring: bool = false          ## A pin only counts on someone lying in the ring (all but the hardcore matches, see CountOut.PINS_ANYWHERE).
var count_out: int = 0                  ## How far the referee's counted us while we're outside the ring (scripts/count_out.gd), 0 when he isn't.
var run_in: bool = false                ## Ran in from the back (scripts/interference.gd): not in the match, so pinning them doesn't count.
var submissions_only: bool = false      ## A submission match: grab on someone who's down always goes for the hold.
var long_count: bool = false            ## Ten Count: big damage keeps you down for a long time (see LONG_COUNT_*).
var _crawl_time: float = 0.0           ## Crawling for the ropes in a submission: how long (drives the crawl frames).
var pin_speed: float = 1.0              ## Our pins count this much faster (a cheat with his feet on the ropes).
var rope_break_speed: float = ROPE_BREAK_SPEED  ## Lower in the Rumble, so people fly out more.
var briefcase: Node2D = null            ## Cash Grab: the briefcase hanging over the ring.
var briefcase_pull: float = 0.0         ## Seconds spent pulling it down (BRIEFCASE_PULL_TIME wins).
var tint: Color = Color.WHITE           ## A third wrestler with the same look gets tinted.
var blood: float = 0.0                  ## How badly we're bleeding, 0 to 1 (scripts/blood.gd: just looks).
var depth: float = 0.0                  ## Toward the camera (+) or away (-) from the middle of the ring, in pixels.
var depth_velocity: float = 0.0
var ringside: StageBlock                ## The ringside floor. Set by main.gd.
## The barricades (or backstage, the walls): x from left to right, y is depth
## from back to front. Nobody gets out of this. Set by main.gd.
var walls := Rect2(40.0, -540.0, 1200.0, 1080.0)
var wall_name: String = "BARRICADE"     ## For "INTO THE BARRICADE!" (main.gd).
var cage: bool = false                  ## Steel Cage: the ring is walled in. Set by main.gd.
var cage_wall := Vector2.ZERO           ## Climbing the cage: which wall, as the way out ((1, 0) = right).
var cage_over: float = 0.0              ## Seconds spent swinging over the top.
var door_time: float = 0.0              ## Seconds spent crawling out the door.
var _climb_push: float = 0.0           ## Seconds spent walking into a turnbuckle or the cell wall.
## Satan's Shed: its walls (x left to right, y depth back to front; empty when
## there's no shed), the roof's y and where the door is in the front wall.
## Set by main.gd.
var shed := Rect2()
var shed_top: float = 0.0
var shed_door_x: float = 0.0
var shed_wall := Vector2.ZERO           ## Climbing the shed: which way the wall is from us ((1, 0) = to our right).
var shed_over: float = 0.0              ## Seconds spent hauling ourselves onto the roof.
var _shed_inside: bool = true           ## In the shed (or on its roof), not outside it.
var _through_roof: bool = false         ## Falling through a hole we just made in the roof.
var _slammed_down: bool = false         ## In the middle of being slammed (only slams break the roof).
var _laid_on: Node2D = null             ## Whipped onto a table (an announce table, or a table item): lying on it, waiting for the leg drop.
var _no_table_break: bool = false       ## Going down on a table without breaking it (see _lay_on_table()).
var _escaping: bool = false             ## Over the cage (or out the door), dropping to the floor.
var _rope_push_time: float = 0.0        ## How long we've been walking into the ropes (long enough = roll under).
var _rope_pushed: bool = false          ## Pushed into the ropes this frame.
var _barbed_left: float = 0.0           ## Barbed Wire: just cut on the ropes, so not again for this long.
var _tap_dir: int = 0                   ## Last left (-1) or right (1) tap, for double-tap running...
var _tap_left: float = 0.0              ## ...and how long a second tap still counts.
## A human's controller stick, read once a frame (see _read_sticks()):
var _stick := Vector2.ZERO              ## The left stick, dead zone taken out.
var _stick8 := Vector2i.ZERO            ## ...snapped to 8 ways (or a right-stick flick, see below)...
var _stick8_was := Vector2i.ZERO        ## ...and last frame's, for "just pushed".
var _flick := Vector2i.ZERO             ## The right stick was flicked this way: a strike that way.
var _flick_left: float = 0.0            ## ...for this long.
var _rstick_was := Vector2i.ZERO
var _reaching: bool = false
var _last_x: float = 0.0
var _last_depth: float = 0.0
var _over_top: bool = false             ## Left the ring over the top rope (not under it).
## The roof is the top of this; past the other edges (which the walls should
## never let happen) you're put back in the middle. Set by main.gd.
var blast_zone := Rect2(-250, -450, 1780, 1400)
var respawn_position := Vector2(640, 100)        ## Set by main.gd.
var ring: StageBlock                    ## The ring with the ropes. Set by main.gd.
## When set, this wrestler is played by the computer instead of the keyboard
## or gamepad (see cpu_brain.gd). Set by main.gd from the menu choices.
var brain: CpuBrain = null
var last_hit_was_combo: bool = false    ## Were we already reeling when hit? (training combo counter)
var item: Item = null                   ## The chair we're carrying, if any.
var loading_gun: bool = false           ## Holding grab to load the pistol right now.
var _fire_left: float = 0.0             ## Arm out after a gunshot (the 3D view shows it).
var character: String = ""              ## Roster id ("hank", ...), empty for the default look.
var move_style: String = ""             ## Whose stance, walk and strikes we use (WrestlerView.STYLES). Set by Roster.apply().
var archetype: String = ""              ## Cruiserweight, Giant... (Archetypes.ARCHETYPES): their own moves. Set by Roster.apply().
var ladder: Item = null                 ## The ladder we're on (CLIMBING).
var _ladder_side: int = -1              ## Which of its legs: -1 left, 1 right.
var _air_peak_y: float = 0.0          ## Highest point of this trip into the air (smallest y).
var _hit_ladder: bool = false         ## This move already hit a ladder.
var _ladder_dive: bool = false        ## Jumped off a ladder and haven't landed yet.
var _spring_load: float = 0.0         ## Loading up a springboard: time left before the ropes fling us.
var _spring_side := Vector2.ZERO      ## The ropes we're springing off (see _rope_behind_push()).
var _spring_move: String = ""         ## The move to throw off them ("" for a plain springboard jump).
var _spring_out: bool = false         ## Over the top rope to the floor outside, instead of back in.
var _spring_from_y: float = 0.0       ## Where our feet were when we started loading (outside dives step up onto the top rope).
var _spring_flight: float = 0.6       ## How long this springboard should be in the air (spins are timed to it).
var springboard_move: String = ""     ## The springboard move we're in the air doing (empty otherwise). For tests and the view.

var _jumps_left: int = 2
var _hop_check: float = 0.0           ## Ground jump: time left to let go of jump for a short hop.
var _fast_falling: bool = false
var _rising_knee_used: bool = false
var _taunt_time: float = 0.0           ## How long we've been taunting.
var _taunt_poses: Array = []           ## [pose, until this many seconds in], from the entrance poses.
var _taunt_cooldown: float = 0.0       ## Taunting again before this runs out earns no meter.
var _run_left: float = 0.0
var _whipped: bool = false            ## Running because we got Irish whipped.
var rebounding: bool = false          ## Running back off the ropes after running into them: faster, and hits harder.
var _sprinting: bool = false          ## A player's own run: steerable, and it lasts as long as they hold it.
var _sprint_button: bool = false      ## ...started with the Run button (let go of it and they slow down).
var _rebound_move: bool = false       ## This running move came out of a rebound.

var _move: Dictionary = {}            ## The move being done in ATTACK.
var _move_time: float = 0.0
var _move_connected: bool = false     ## Each move only hits once.

var _stun_left: float = 0.0
## How worn down each body part is (damage taken there this fall): see BodyParts.
var hurt: Dictionary = {"head": 0.0, "body": 0.0, "legs": 0.0}
var _prev_pos := Vector2.ZERO         ## Where we were at the start of this physics tick...
var _prev_depth: float = 0.0          ## ...and how deep.
var _lock_with: Wrestler = null       ## Locked up with them (State.LOCKUP)...
var _lock_lead: bool = false          ## ...and we keep score (the one whose grab connected)...
var _lock_tug: float = 0.0            ## ...-1 they're winning, 1 we are...
var _lock_time: float = 0.0
var _lock_presses: int = 0            ## Presses since the leader last counted them.
var _stayed_down: float = 0.0         ## Seconds spent playing possum this knockdown (STAY_DOWN_MAX).
var _finished_part: String = "body" ## Where the last finisher on us landed (for the kick-out).
var _hold_bonus: float = 1.0           ## Our submission's on a worn part: it taps them this much faster.
var _hitlag_left: float = 0.0
var _invincible_left: float = 0.0
var _stun_time: float = 0.0           ## How long this hitstun has gone on.
var _air_dodged: bool = false         ## Used the air dodge since we last stood on the floor.
var _dodge_dir: int = 0                ## Rolling -1 / 1, or 0 for a spot dodge (State.DODGE).
var _dodge_time: float = 0.0           ## How far into the dodge we are.
var _rs_pin_left: float = 0.0          ## Right stick down by someone lying there: pin them (buffered like a button).
var _flash_left: float = 0.0
var _shield_hp: float
var _parry_left: float = 0.0          ## Parry window still open (see PARRY_WINDOW).
var _shield_time: float = 0.0         ## How long this shield has been up.
var _parry_tapped: bool = false       ## Let go before PARRY_TAP: a tap, not a block.
var _shield_was_held: bool = false    ## Shield was down last frame (so this press isn't fresh).
var _shield_down: bool = false
var _rev_press: String = ""           ## The reversal button pressed fresh this frame ("" if none).
var _rev_gap: float = 99.0            ## Seconds from the press before it to that one (short = mashing).
var _since_rev_press: float = 99.0
var _rev_was_down: Dictionary = {}
var _rev_spent: bool = false          ## Already guessed in this reversal window: one try each.
var _fresh_grab: bool = false         ## Holding: we grabbed them standing, so they can still turn it around.
var _held_for: float = 0.0            ## Holding: how long we've had them.
var _pick_after: float = 0.0          ## Holding: no picking a throw until we've had them this long.
var throw_reversible: bool = true     ## Throwing: they can still reverse this one (counters can't be).

var _held: Wrestler = null            ## Who we're holding (HOLDING/THROWING).
var _holder: Wrestler = null          ## Who is holding us (GRABBED).
var _hold_left: float = 0.0
var _throw: Dictionary = {}
var _throw_time: float = 0.0
var _throw_released: bool = false
var _hold_jumped: bool = false        ## Jumped while holding someone: air throws.
var _buffer := {}                      ## Buffered button -> seconds it's still good for.
var carry_rotation: float = 0.0       ## Spins us while being suplexed.
var meter: float = 0.0                 ## Fills as you deal and take damage.
var signature: String = "signature_boot":        ## Set by Roster.apply().
	set(v):
		signature = SIGNATURE_RENAMED.get(v, v)  # (Saved wrestlers can still have the old names.)
var signature_name: String = "SIGNATURE BOOT"
var finisher: String = "boulder_slam"            ## A key of Finishers.TIMELINES.
var pose_override: String = ""        ## Set during a finisher: the frame to show (WrestlerView).
var _finisher_whiff_told: bool = false
var has_finisher: bool = false        ## Landed our signature: the finisher button throws the finisher.
var _cinematic: Dictionary = {}       ## The finisher (or signature) we're doing (or getting).
var _cinematic_signature: bool = false  ## It's our signature's show, not the finisher.
var _move_floor_y: float = 0.0        ## Where the floor was when we started the move (a signature can connect in the air).
var _cinematic_time: float = 0.0
var _cinematic_anchor := Vector2.ZERO
var _cinematic_facing: int = 1
var _cinematic_partner: Wrestler = null
var _cinematic_hit: bool = false
var _cinematic_from: Array = [Vector2.ZERO, Vector2.ZERO]  ## Where we both were when it started.
var _cinematic_from_depth: Array = [0.0, 0.0]
var _cinematic_depth: float = 0.0     ## The line the finisher plays out on.
var _cinematic_floor_y: float = 0.0   ## The floor (or mat) it's played from.
## Real tag teams (scripts/tag_teams.gd): main.gd sets these when both
## partners are on our side of a Tag Team or Tornado Tag match.
var team_partner: Wrestler = null      ## Our tag team partner.
var team_finisher: String = ""         ## Our double-team finisher (Finishers.TIMELINES, with a "partner" track), or "".
var team_swap: bool = false            ## We play the "partner" part of it (we're the team's second member).
var _cinematic_helper: Wrestler = null ## Our partner, in on the team finisher we're doing.
var _helper_from_apron: bool = false   ## ...who came in off the apron, so goes back out there after.
var _helper_from := Vector2.ZERO       ## ...from here.
var _assisting: Wrestler = null        ## We're helping with their team finisher (moved by them).
## Setting up a finisher hit outside the ring (see _state_prelude): "drag"
## them over, "throw_in" to the ring, "wait" for the ref's ladder, "fetch"
## it ourselves, then "return" to them. "" once the show's on.
var _prelude := ""
var _prelude_time: float = 0.0
var _prelude_len: float = 0.0
var _prelude_from: Array = []         ## [us, them] as (x, feet y, depth), where this bit started...
var _prelude_to: Array = []           ## ...and where it ends...
var _prelude_in: Array = []           ## ...and for a throw-in, where we both end up inside the ring.
var _ladder_run: LadderRun = null     ## The ladder on its way.
var _fetch_ladder: bool = false       ## No ref, so we're getting it ourselves.
var _finisher_ladder: Item = null     ## The ladder this finisher's done off.
var _ladder_show: Array = []          ## [anchor, facing, depth] for the show on the floor.
var _hold_target: Wrestler = null      ## Who we're pinning or submitting.
var last_victim: Wrestler = null       ## Who we just pinned (or made tap), for main.gd.
var _hold_timer: float = 0.0
var _ground_hold_left: float = 0.0     ## How long this ground hold can last.
var _punch_left: float = 0.0           ## Ground strikes: time until the next punch.
var ground_grip: String = "head"       ## Ground hold: "head" or "legs", by which end we grabbed.
var _ground_gap: float = 34.0
var _whip_x: int = 0                   ## Whip direction picked on the stick (0 = straight ahead).
var _whip_depth_dir: float = 0.0       ## Whipped straight up or down the ring (toward the back or front ropes).
var current_hold: String = ""          ## Which submission we're cranking (see SUBMISSIONS).
var signature_hold: String = "camel_clutch"  ## Our own hold: neutral + heavy, and it's stronger. Set by Roster.apply().
var rope_breaks: bool = false          ## Ropes break pins and submissions (standard and tag matches).
var break_ups: bool = false            ## Triple Threat / Four Corners / Tornado Tag: anyone else can hit us off a pin or hold.
var _in_corner: bool = false           ## Slumped in the turnbuckle after a whip there.
var _corner_hold: bool = false         ## Grabbed them out of the corner: strike does a superplex.
var _whip_corner: float = 0.0          ## Whipping toward a corner: -1 back, +1 front, 0 straight.
var throw_aim := Vector2.ZERO          ## Where (x, depth) the stick aimed this throw. Zero: not aimed.
var _throw_front := Vector2(1, 0)      ## The way we face for this throw, along the mat (x, depth).
var _turn_left: float = 0.0            ## Turning round with them before an aimed throw.
var _turn_time: float = 0.0
var _turn_from: float = 0.0            ## Angle (on the mat) we turn from...
var _turn_by: float = 0.0              ## ...and how far.
var _corner_depth: float = 0.0         ## Being whipped: the depth of the corner we're headed for.
var _corner_bound: bool = false
var _fired_up_left: float = 0.0        ## Comeback: faster and harder-hitting while this runs.
var no_sell_chance: float = 0.0        ## Giants: the chance to shrug off a strike while still fresh. Set by Roster.apply().
var sits_up: bool = false              ## The Night Warden: now and then sits straight up after a knockdown. Set by Roster.apply().
var _no_sell_cooldown: float = 0.0     ## No no-selling again until this runs out.
var _no_selling: bool = false          ## In GETUP because we no-sold, not because we were down.
var _hold_total: float = 1.0           ## How long this hold could last when we took it.
var held_by: Wrestler = null           ## Who last pinned us or held us down (see escape_meter()).
var _bumped_by: Wrestler = null        ## Who last hit (or threw) us, for a little while: the tacks are on them (a DQ).
var _bumped_left: float = 0.0
var _tacks_cooldown: float = 0.0       ## Just landed on tacks: the bounce back down doesn't count again.
var referee: Referee = null            ## The ref (main.gd adds one when pins count).
var _cover_left: float = 0.0           ## Diving onto a cover: time left.
var _cover_from := Vector2.ZERO
var _cradle := false                  ## This pin's a cradle (rolled up), not a cover across the chest.
var dragging: bool = false             ## Walking with someone held (for the view).
var _hold_count: int = 0
var _escape: float = 0.0               ## Presses so far, escaping a pin or a hold.
var _escape_needed: float = 1.0
var _finished_left: float = 0.0        ## Just ate a finisher: pins on us are much harder to kick out of.
var current_move: String = ""         ## Name of the move in ATTACK, for picking a sprite.
var _combo_step: int = -1             ## Where we are in combo_chain() (-1 = not in a string).
var _combo_queued: bool = false       ## Strike pressed during this hit: throw the next one.
var _combo_link: float = 0.0          ## Time left to carry on the string from a standstill.
var current_throw: String = ""        ## Name of the throw in THROWING, same reason.
var down_face_up: bool = true         ## Which way up we're lying in KNOCKDOWN.

var _down_left: float = 0.0
var _down_on_mat: bool = false        ## False while still bouncing.
var _bounce_time: float = 0.0
var _getup_left: float = 0.0
var _tumbling: bool = false           ## Launched hard: land without acting = knockdown.
var _was_on_floor: bool = true
var _lying: bool = false

@onready var hitbox: Area2D = $Hitbox
@onready var hitbox_shape: CollisionShape2D = $Hitbox/CollisionShape2D
@onready var hurtbox_shape: CollisionShape2D = $Hurtbox/CollisionShape2D


func _ready() -> void:
	facing = start_facing
	_shield_hp = max_shield
	# Both wrestlers come from the same scene, so they'd share one hitbox
	# shape resource. Make our own copy so resizing ours doesn't resize theirs.
	hitbox_shape.shape = hitbox_shape.shape.duplicate()
	hurtbox_shape.shape = hurtbox_shape.shape.duplicate()  # Same story: it shrinks when lying down.
	_set_lying(false)  # Sized for this wrestler (body_scale).
	add_to_group("wrestlers")  # Thrown chairs look for us here.
	slammed.connect(func(_strength: float): _check_tacks())
	_air_peak_y = global_position.y
	_last_x = global_position.x
	_prev_pos = global_position
	_prev_depth = depth
	# Before anyone moves this tick (holders move whoever they hold), note
	# where we are, to draw us in between (smooth_position()).
	get_tree().physics_frame.connect(_note_tick_start)


func _physics_process(delta: float) -> void:
	if state == State.OUT or state == State.RESPAWNING:
		return
	if state == State.APRON:
		_state_apron(delta)
		return
	_update_timers(delta)
	_update_target()

	# Hitlag: freeze for a moment when a hit lands, then carry on.
	if _hitlag_left > 0.0:
		_hitlag_left -= delta
		if state == State.ATTACK and brain == null:
			_buffer_presses()  # Mashing through a hit still counts (the jab combo).
		queue_redraw()
		return

	if brain and not _back_to_apron:
		brain.think(self, delta)  # The CPU decides which "buttons" to hold this frame.
	_read_buttons(delta)

	if state == State.FINISHER or state == State.FINISHED:
		if state == State.FINISHER and _assisting:
			_check_assist()  # Our partner moves us.
		elif state == State.FINISHER:
			_state_finisher(delta)  # Moves both of us (and our partner, in a team finisher).
		queue_redraw()
		return
	if state == State.LOCKUP:
		_state_lockup(delta)
		queue_redraw()
		return
	if state in [State.PINNING, State.PINNED, State.SUBMITTING, State.SUBMITTED, State.GROUND_HOLD, State.GROUND_HELD]:
		match state:
			State.PINNING: _state_pinning(delta)
			State.SUBMITTING: _state_submitting(delta)
			State.GROUND_HOLD: _state_ground_hold(delta)
			_: _mash_out()
		queue_redraw()
		return

	if state != State.GRABBED and state != State.CLIMBING:
		_apply_gravity(delta)
	_check_short_hop(delta)

	var previous_x := global_position.x
	var previous_depth := depth
	_rope_pushed = false
	if state != State.NORMAL:
		_spring_load = 0.0  # Knocked (or grabbed) out of a springboard.
	if springboard_move != "" and (state != State.ATTACK or current_move != springboard_move):
		if not state in [State.GRABBED, State.THROWING, State.FINISHER, State.FINISHED, State.KNOCKDOWN]:
			carry_rotation = 0.0  # Hit out of a flip.
		springboard_move = ""
	match state:
		State.NORMAL:
			if _back_to_apron:
				_state_back_to_apron(delta)
			else:
				_state_normal(delta)
		State.ATTACK: _state_attack(delta)
		State.SHIELD: _state_shield(delta)
		State.TAUNT: _state_taunt(delta)
		State.PARRY_WHIFF: _state_stunned(delta)
		State.DODGE: _state_dodge(delta)
		State.RUNNING: _state_running(delta)
		State.HITSTUN, State.DIZZY: _state_stunned(delta)
		State.KNOCKDOWN: _state_knockdown(delta)
		State.GETUP: _state_getup(delta)
		State.HOLDING: _state_holding(delta)
		State.THROWING: _state_throwing(delta)
		State.GRABBED: _state_grabbed()
		State.CLIMBING: _state_climbing()

	if _laid_on and state != State.KNOCKDOWN:
		_laid_on = null  # Got up (or got grabbed) off the table.

	# The holder moves us around while we're grabbed, so skip physics then.
	if state != State.GRABBED:
		_update_stage_collision()
		var before_slide := velocity
		move_and_slide()
		_check_side_walls(before_slide)
		var fall_from := _air_peak_y
		# Remember where each fall starts (kept through an air attack's landing).
		if (is_on_floor() and state != State.ATTACK) or state == State.CLIMBING:
			_air_peak_y = global_position.y
		else:
			_air_peak_y = minf(_air_peak_y, global_position.y)
		if is_on_floor():
			_jumps_left = max_jumps
			_fast_falling = false
			_rising_knee_used = false
			if state != State.ATTACK:
				_ladder_dive = false
		# Launched hard and didn't do anything before landing? Splat.
		var landed := is_on_floor() and not _was_on_floor
		if is_on_floor():
			_air_dodged = false
		_was_on_floor = is_on_floor()
		if landed and state == State.ATTACK and not _move_connected and global_position.y - fall_from >= MISSED_DIVE_DROP \
				and _table_under_feet():
			_missed_dive_through_table()
		if (state == State.HITSTUN or is_bouncing()) and _laid_on == null:
			_check_flying_into_table()
		if landed and in_shed() and fall_from <= shed_top + 10.0 and global_position.y - fall_from > SHED_FALL_HEIGHT:
			_fell_from_shed()
		if landed and _tumbling and (state == State.HITSTUN or state == State.NORMAL):
			_land_hard()
		if _escaping and is_on_floor() and global_position.y > ring.global_position.y + 20.0:
			_escaping = false
			escaped_cage.emit()  # Both feet on the floor, outside the cage.

	_push_away_from_others()
	_check_ropes(previous_x)
	if state != State.GRABBED and state != State.CLIMBING:
		_move_in_depth(delta)
	if in_shed() and state != State.GRABBED:
		_update_shed_side(previous_x, previous_depth)
	if not _rope_pushed:
		_rope_push_time = 0.0
	_track_ring_exit()
	_check_blast_zone()
	if corner_held_by:
		_stay_held_in_corner()
	queue_redraw()


# ---------------------------------------------------------------- states

func _state_normal(delta: float) -> void:
	if _spring_load > 0.0:
		_load_springboard(delta)
		return
	var dir := _input_dir() if can_act else 0.0
	var ddir := _depth_dir() if can_act else 0.0

	# Walk on the ground, drift in the air: sideways and in depth.
	var accel := ground_accel if is_on_floor() else air_accel
	var walk := Vector2(dir, ddir * DEPTH_SPEED)
	if walk.length() > 1.0:
		walk = walk.normalized()  # Diagonals aren't faster.
	var speed := run_speed * wear_speed()
	velocity.x = move_toward(velocity.x, walk.x * speed, accel * delta)
	depth_velocity = move_toward(depth_velocity, walk.y * speed, accel * delta)
	if is_on_floor():
		if dir != 0.0:
			facing = 1 if dir > 0.0 else -1
		else:
			_face_opponent()  # Not walking sideways: keep squared up to them.

	if not can_act:
		return

	# Hold Run (LT on a controller) and push left or right: run.
	if is_on_floor() and item == null and _pressed("run") and _digital_x() != 0:
		_start_sprint(_digital_x(), true)
		return

	# Double-tap left or right: run. Run into the ropes to bounce off them.
	for d in [-1, 1]:
		if is_on_floor() and _raw_just_pressed("right" if d == 1 else "left"):
			if _tap_dir == d and _tap_left > 0.0 and item == null:
				_tap_left = 0.0
				_start_sprint(d, false)
				return
			_tap_dir = d
			_tap_left = DOUBLE_TAP

	# Next to a ladder, or in a corner: jump climbs it.
	var climbable: Item = null
	if is_on_floor() and item == null:
		climbable = _nearest_turnbuckle()
		if climbable == null:
			climbable = _nearest_item(Item.Kind.LADDER, LADDER_RANGE)
	var rope := _rope_behind_push()
	# Players can also just walk into a turnbuckle, or the cell wall from
	# outside, and keep pushing: up they go. (CPUs still jump to climb.)
	var shed_wall_ahead := _shed_wall_ahead() if in_shed() and is_on_floor() and not _at_shed_door() else Vector2.ZERO
	var corner := climbable if climbable and climbable.kind == Item.Kind.TURNBUCKLE and _pushing_into_corner(climbable) else null
	if brain == null and (corner or shed_wall_ahead != Vector2.ZERO):
		_climb_push += delta
	else:
		_climb_push = 0.0
	if _climb_push >= CLIMB_PUSH_TIME:
		_climb_push = 0.0
		if corner:
			_start_climbing(corner)
		else:
			_start_shed_climb(shed_wall_ahead)
		return
	if climbable and _just_pressed("jump"):  # (Reading jump uses it up, so check the rest first.)
		_start_climbing(climbable)
		return
	elif shed_wall_ahead != Vector2.ZERO and _just_pressed("jump"):
		_start_shed_climb(shed_wall_ahead)  # Satan's Shed: jump at the outside wall to climb it.
		return
	elif cage and is_on_floor() and rope != Vector2.ZERO and _just_pressed("jump"):
		_start_cage_climb(rope)  # Steel Cage: jump at the wall to climb it.
		return
	elif is_on_floor() and rope != Vector2.ZERO and _just_pressed("jump"):
		# Jump while pushing into the ropes: springboard off them, back into
		# the ring, high enough for a dive (or out over them onto someone outside).
		_start_springboard(rope, "")
		return
	elif _just_pressed("jump") and _jumps_left > 0:
		_tumbling = false
		if is_on_floor():
			_start_ground_jump()
		else:
			velocity.y = double_jump_velocity
		_jumps_left -= 1
		_fast_falling = false

	# Shield in the air: fast fall. (Down walks toward the camera.)
	if _raw_just_pressed("shield") and not is_on_floor() and velocity.y > -100.0:
		_fast_falling = true

	if is_on_floor() and _pressed("shield"):
		_start_shield()
		return

	# Satan's Shed: keep walking into the door to go through it.
	var at_shed_door := in_shed() and _at_shed_door()
	if at_shed_door:
		door_time += delta
		if door_time >= SHED_DOOR_TIME:
			_go_through_shed_door()
	# Steel Cage: hold grab at the door to crawl out of it.
	if cage and _at_door() and _pressed("grab") and item == null:
		door_time += delta
		if door_time >= DOOR_TIME:
			_go_through_door()
		return
	if not at_shed_door:
		door_time = maxf(door_time - delta * 2.0, 0.0)

	# Carrying a chair: strike swings it, heavy throws it, grab drops it.
	# (A fire extinguisher sprays instead of being thrown.)
	loading_gun = false
	if item and item.kind == Item.Kind.GUN:
		_handle_gun(delta)
		return
	if item:
		if _just_pressed("attack"):
			_start_move("chair_shot")
		elif item.kind == Item.Kind.EXTINGUISHER and _just_pressed("heavy"):
			_spray()
		elif item.kind == Item.Kind.THUMBTACKS and _just_pressed("heavy"):
			_spill_tacks()
		elif _just_pressed("heavy"):
			item.throw_from(self)
			item = null
		elif _just_pressed("grab") and (item.kind == Item.Kind.TABLE or item.kind == Item.Kind.LADDER):
			var table := item
			item = null
			table.set_up(self)  # Open it up and stand it in front of us (or in the corner, or on the ropes).
			table_set_up.emit()
		elif _just_pressed("grab"):
			lose_item()
		return

	# A move while pushing into the ropes: springboard off them into it.
	# (Not with them right there against the ropes: then it's a move at them.)
	if rope != Vector2.ZERO and is_on_floor() and not _foe_in_way(rope):
		var spring := _springboard_pick(rope, true)
		if spring != "":
			_start_springboard(rope, spring)
			return

	# Pick a move from the button and the direction being held, like Smash:
	# neutral, side, up or down each give a different move.
	var aim := _aim()
	if _rs_pin_left > 0.0 and is_on_floor():
		_rs_pin_left = 0.0
		var downed := _pin_target()
		if downed and _may_pin(downed):
			_start_pin(downed)
			return
	if _just_pressed("attack"):
		if is_on_floor():
			if aim == "neutral":
				# Jab, or the next hit of the string if we've only just thrown one.
				_start_combo(_combo_step + 1 if _combo_link > 0.0 and _combo_step in [0, 1] else 0)
			else:
				_start_move({"side": "big_boot", "up": "headbutt", "down": "leg_sweep"}[aim])
		elif aim == "down":
			_start_move("elbow_drop")
		else:
			_start_move("flying_elbow")
	elif _just_pressed("finisher") and is_on_floor() and finisher_ready():
		_try_finisher()
	elif _just_pressed("taunt") and is_on_floor():
		_start_taunt()
	elif _just_pressed("heavy"):
		if is_on_floor() and meter >= METER_MAX:
			set_meter(0.0)
			_start_move(signature)
		elif is_on_floor():
			_start_move({"neutral": "lariat", "side": "spear", "up": "uppercut", "down": "stomp"}[aim])
		elif aim == "up" and not _rising_knee_used:
			_rising_knee_used = true
			_start_move("rising_knee")
		elif aim == "down":
			_start_move("leg_drop")
		else:
			_start_move("dropkick")
	elif _just_pressed("grab") and is_on_floor():
		var chair := nearest_weapon(PICKUP_RANGE) if brain == null or not brain.no_weapons else null
		# (CPUs only pick up a table or a ladder when they mean to: see CpuBrain._set_up_table().)
		var table := carryable_near() if brain == null or brain.carrying else null
		var downed := _pin_target()
		var climber := _cage_climber_in_reach()
		var mark := roll_up_target() if _pressed("down") else null
		if climber:
			climber.drag_off_cage(self)  # Grab their leg and yank them down.
		elif mark and not downed:
			_start_roll_up(mark)  # Caught them open: roll them up!
		elif downed:
			# Grab someone who's down: hold them on the mat (then pick what
			# to do with them). Hold down too to go straight for the pin.
			if _pressed("down") and _may_pin(downed):
				_start_pin(downed)
			else:
				_start_ground_hold(downed)
		elif can_tag() and not _foe_within(PICKUP_RANGE + 20.0):
			tag_partner()  # Reach out and slap our partner's hand.
		elif chair and chair.pick_up(self):
			item = chair  # Grab next to a chair picks it up.
		elif table and not _foe_within(PICKUP_RANGE + 40.0) and table.pick_up(self):
			item = table  # Grab next to a table or ladder (nobody in reach): fold it up and carry it.
		else:
			_start_move("grab")


## The pistol: hold grab, standing still, to load it; strike fires it once
## it's loaded (a pistol-whip before that); heavy throws it. Grab doesn't
## drop it, so you can pick it up and keep holding to load.
func _handle_gun(delta: float) -> void:
	var gun := item
	if _just_pressed("attack"):
		if gun.loaded:
			gun.loaded = false
			gun.load_time = 0.0
			_fire_left = 0.45
			_face_opponent_now()
			gun_fired.emit()
		else:
			_start_move("chair_shot")
		return
	if _just_pressed("heavy"):
		gun.throw_from(self)
		item = null
		return
	if gun.loaded or not is_on_floor() or not _pressed("grab"):
		return
	velocity.x = 0.0
	depth_velocity = 0.0
	if gun.load_time == 0.0:
		gun_loading.emit()
	loading_gun = true
	gun.load_time += delta
	if gun.load_time >= Item.GUN_LOAD_TIME:
		gun.loaded = true
		loading_gun = false
		gun_loaded.emit()


## Turn to whoever we're up against (the gun's aimed at them, if they're
## on our side of the screen at all).
func _face_opponent_now() -> void:
	var foe := opponent
	if foe and absf(foe.global_position.x - global_position.x) > 5.0:
		facing = 1 if foe.global_position.x > global_position.x else -1


## Just fired the pistol (arm out).
func is_firing() -> bool:
	return _fire_left > 0.0


## The closest standing item of a kind within `reach` of our feet, or null.
func _nearest_item(kind: Item.Kind, reach: float) -> Item:
	var best: Item = null
	var best_d := reach
	for node in get_tree().get_nodes_in_group("items"):
		var it := node as Item
		if it.kind != kind or not it.is_standing():
			continue
		if absf(it.global_position.y - global_position.y) > 30.0 or absf(it.depth - depth) > HIT_DEPTH:
			continue
		var d := absf(it.global_position.x - global_position.x)
		if d <= best_d:
			best = it
			best_d = d
	return best


## The closest weapon lying within `reach` (a chair, a pipe...), or null.
func nearest_weapon(reach: float) -> Item:
	var best: Item = null
	for kind in Item.WEAPONS:
		var it := _nearest_item(kind, reach)
		if it and (best == null or absf(it.global_position.x - global_position.x) < absf(best.global_position.x - global_position.x)):
			best = it
	return best


## Fire extinguisher: a white cloud in front of us. Anyone caught in it is
## left dazed (a free hit). Three sprays, then it's empty and we drop it.
func _spray() -> void:
	sprayed.emit()
	for w in foes():
		var dx := (w.global_position.x - global_position.x) * facing
		if dx > -10.0 and dx < Item.SPRAY_RANGE and absf(w.depth - depth) < HIT_DEPTH * 1.5 \
				and absf(w.global_position.y - global_position.y) < 90.0:
			if w.blind(Item.SPRAY_DAZE, facing * 60.0):
				weapon_hit.emit(w)
	item.sprays_left -= 1
	if item.sprays_left <= 0:
		var empty := item
		lose_item()
		empty.smash()


## A bag of thumbtacks: pour the lot out onto the mat in front of us (in
## the ring, they stay inside the ropes). The empty bag goes.
func _spill_tacks() -> void:
	if not is_on_floor():
		return
	var at := Vector2(global_position.x + facing * Item.TACK_SPILL_OUT, global_position.y - 2.0)
	var z := depth
	if ring and ring.inside_ropes(global_position.x, depth) and absf(global_position.y - ring.global_position.y) < 10.0:
		at.x = clampf(at.x, ring.rope_left() + Item.TACK_REACH.x * 0.6, ring.rope_right() - Item.TACK_REACH.x * 0.6)
		z = clampf(z, ring.rope_back() + Item.TACK_REACH.y, ring.rope_front() - Item.TACK_REACH.y)
	var bag := item
	lose_item()
	bag.smash()
	tacks_spilled.emit(at, z)


## Just hit the mat: on a spill of thumbtacks? They're in our back, and we
## shoot straight back up off them. Whoever put us there gets the blame (a
## weapon shot, so a DQ under standard rules).
func _check_tacks() -> void:
	if _tacks_cooldown > 0.0 or not (is_lying() or state in [State.KNOCKDOWN, State.FINISHED]):
		return
	for node in get_tree().get_nodes_in_group("tacks"):
		var tacks := node as Item
		if not tacks.tacks_under(self):
			continue
		_tacks_cooldown = 1.0
		tacks.tacks_bumped()
		percent += Item.TACK_DAMAGE
		percent_changed.emit(percent)
		got_hit.emit(Item.TACK_DAMAGE)
		_flash_left = 0.15
		_hitlag_left = HITLAG * 2.0
		if state == State.KNOCKDOWN and _laid_on == null:
			# Up off them like the mat's on fire, then back down.
			velocity.y = -Item.TACK_JOLT
			_down_on_mat = false
			_bounce_time = 0.0
			_down_left += Item.TACK_DOWN_TIME
		tacked.emit()
		if _bumped_by and is_instance_valid(_bumped_by) and _bumped_by != self:
			_bumped_by.weapon_hit.emit(self)
		return


## Can a spray (or anything else that dazes) catch us right now?
func can_be_dazed() -> bool:
	return state in [State.NORMAL, State.ATTACK, State.SHIELD, State.RUNNING, State.GETUP, State.PARRY_WHIFF] \
			and _invincible_left <= 0.0


## Let go of the chair we're carrying (it drops where we are).
func lose_item() -> void:
	if item:
		var it := item
		item = null
		it.drop()


## The corner we're standing in, if any.
func _nearest_turnbuckle() -> Item:
	return _nearest_turnbuckle_within(TURNBUCKLE_RANGE)


## The corner within `reach` of us (left/right and in depth), if any.
func _nearest_turnbuckle_within(reach: float) -> Item:
	for node in get_tree().get_nodes_in_group("turnbuckles"):
		var t := node as Item
		if absf(t.global_position.x - global_position.x) < reach \
				and absf(t.depth - depth) < reach \
				and absf(t.global_position.y - global_position.y) < 10.0:
			return t
	return null


## A table (or ladder) close enough to fold up and carry off (see Item.can_carry()).
func carryable_near() -> Item:
	var best: Item = null
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if not t.can_carry() or absf(t.global_position.y - global_position.y) > 30.0 \
				or absf(t.depth - depth) > HIT_DEPTH:
			continue
		var reach := (40.0 if t.folded and t.kind == Item.Kind.TABLE else t.size().x / 2.0) + PICKUP_RANGE / 2.0
		if absf(t.global_position.x - global_position.x) <= reach and (best == null
				or absf(t.global_position.x - global_position.x) < absf(best.global_position.x - global_position.x)):
			best = t
	return best


## Walking out toward the corner post (left/right or up/down, either will do).
func _pushing_into_corner(t: Item) -> bool:
	var side_x := signf(t.global_position.x - ring.global_position.x) if ring else 0.0
	var side_z := signf(t.depth)
	return _input_dir() * side_x > 0.5 or _depth_dir() * side_z > 0.5


## Which ropes we're right by and pushing into: (1, 0) for the right-hand
## ropes, (-1, 0) the left, (0, 1) the front, (0, -1) the back, or zero.
func _rope_behind_push() -> Vector2:
	if ring == null or absf(global_position.y - ring.global_position.y) > 5.0 \
			or not ring.inside_ropes(global_position.x, depth):
		return Vector2.ZERO
	var dir := _input_dir()
	var ddir := _depth_dir()
	if dir > 0.0 and ring.rope_right() - global_position.x < SPRINGBOARD_REACH:
		return Vector2(1, 0)
	if dir < 0.0 and global_position.x - ring.rope_left() < SPRINGBOARD_REACH:
		return Vector2(-1, 0)
	if ddir > 0.0 and ring.rope_front() - depth < SPRINGBOARD_REACH:
		return Vector2(0, 1)
	if ddir < 0.0 and depth - ring.rope_back() < SPRINGBOARD_REACH:
		return Vector2(0, -1)
	return Vector2.ZERO


# ------------------------------------------------------------ springboards

## The springboard move for strike, heavy or grab pressed just now at the
## `rope` ropes, or "" if none of them was. Leaves the press be unless `take`.
func _springboard_pick(rope: Vector2, take: bool = false) -> String:
	var pick := ""
	var button := ""
	for b in ["attack", "heavy", "grab"]:
		if _buffer.has(b):
			button = b
			break
	match button:
		"attack":
			pick = "springboard_crossbody"
		"heavy":
			var target := _spring_target(-rope)
			pick = "springboard_450" if target and target.is_lying() else "springboard_moonsault"
		"grab":
			pick = "springboard_cutter"
	if cage or (button == "grab" and can_tag()):
		return ""  # (Steel walls don't bounce. And grab at our corner tags.)
	if take and button != "":
		_buffer.erase(button)
	return pick


## Someone on their feet right in front of us, between us and the `rope` ropes?
func _foe_in_way(rope: Vector2) -> bool:
	for w in foes():
		if w.is_lying() or absf(w.global_position.y - global_position.y) > 60.0:
			continue
		var ahead := (w.global_position.x - global_position.x) * rope.x + (w.depth - depth) * rope.y
		var aside := absf(w.depth - depth) if rope.x != 0.0 else absf(w.global_position.x - global_position.x)
		if ahead > -10.0 and ahead < 110.0 and aside < HIT_DEPTH * 1.5:
			return true
	return false


## Running off our own steam (not whipped), nearly into the ropes ahead, with
## nobody in the way?
func _running_at_ropes() -> bool:
	if ring == null or _whipped or not ring.inside_ropes(global_position.x, depth) \
			or absf(global_position.y - ring.global_position.y) > 5.0:
		return false
	var gap := (ring.rope_right() - global_position.x) if facing == 1 else (global_position.x - ring.rope_left())
	return gap < SPRINGBOARD_REACH + 30.0 and not _foe_in_way(Vector2(facing, 0))


## Who a springboard flinging us `dir` (see _rope_behind_push()) is aimed at:
## the nearest foe that way, or null.
func _spring_target(dir: Vector2) -> Wrestler:
	var best: Wrestler = null
	var best_d := SPRING_MAX_REACH + 120.0
	for w in foes():
		if not w.is_in_play():
			continue
		var to := Vector2(w.global_position.x - global_position.x, w.depth - depth)
		var ahead := to.dot(dir)
		if ahead > 20.0 and to.length() < best_d:
			best = w
			best_d = to.length()
	return best


## A foe down on the floor just outside the `rope` ropes (springboard out
## over them onto them), or null. Not in a cage: those ropes are a wall.
func _outside_target(rope: Vector2) -> Wrestler:
	if ring == null or cage or in_shed():
		return null
	for w in foes():
		if not w.is_in_play() or ring.inside_ropes(w.global_position.x, w.depth) \
				or w.global_position.y < ring.global_position.y + 20.0:
			continue
		var past := (w.global_position.x - (ring.rope_right() if rope.x > 0.0 else ring.rope_left())) * rope.x if rope.x != 0.0 \
				else (w.depth - (ring.rope_front() if rope.y > 0.0 else ring.rope_back())) * rope.y
		var aside := absf(w.depth - depth) if rope.x != 0.0 else absf(w.global_position.x - global_position.x)
		if past > 0.0 and past < 320.0 and aside < 200.0:
			return w
	return null


## Push into the `rope` ropes and spring off them: sink back into them for a
## moment (they stretch), then they fling us into `move` ("" just jumps).
## Someone down outside past them? Out over the top rope onto them instead.
func _start_springboard(rope: Vector2, move: String) -> void:
	state = State.NORMAL
	_spring_side = rope
	_spring_move = move
	_spring_out = _outside_target(rope) != null
	if _spring_out and move != "":
		_spring_move = "springboard_plancha"
	_spring_load = SPRING_LOAD_TIME
	_spring_from_y = global_position.y
	_whipped = false
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	_hop_check = 0.0
	if rope.x != 0.0:
		facing = int(rope.x)  # Back to the ring, leaning into the ropes.


func _load_springboard(delta: float) -> void:
	_spring_load -= delta
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	var k := clampf(1.0 - _spring_load / SPRING_LOAD_TIME, 0.0, 1.0)
	if ring:
		ring.press_ropes(_spring_side, global_position.x, depth, SPRING_SAG * minf(k * 1.4, 1.0))
		if _spring_out:
			# Step up onto the top rope to go over it.
			global_position.y = lerpf(_spring_from_y, ring.global_position.y - StageBlock.ROPE_HEIGHT - 4.0, minf(k * 1.3, 1.0))
	if _spring_load <= 0.0:
		_launch_springboard()


## Loading up off the ropes right now (the view crouches us into them).
func is_spring_loading() -> bool:
	return _spring_load > 0.0 and state == State.NORMAL


## The ropes let go: fly off them at whoever we're after, so we come down on them.
func _launch_springboard() -> void:
	_spring_load = 0.0
	var dir := _spring_side if _spring_out else -_spring_side
	var target := _outside_target(_spring_side) if _spring_out else _spring_target(dir)
	var lift: float = SPRING_LIFT.get(_spring_move, 1.3)
	if _spring_move == "" and not _pressed("jump"):
		lift = SPRING_SHORT  # Tapped jump: a lower, quicker springboard (like a short hop).
	var vy := jump_velocity * lift
	# Up and back down to their level (the floor outside is lower than the ring).
	var drop := clampf(target.global_position.y - global_position.y, -60.0, 300.0) if target else 0.0
	var flight := (-vy + sqrt(vy * vy + 2.0 * gravity * drop)) / gravity
	var along := 360.0 * flight
	var aside := 0.0
	if target:
		var to := Vector2(target.global_position.x - global_position.x, target.depth - depth)
		along = clampf(to.dot(dir), SPRING_MIN_REACH, SPRING_MAX_REACH)
		aside = to.y if dir.x != 0.0 else to.x
	# Mid-move, nothing steers us in depth and the air slows it a little
	# (see _move_in_depth()): aim a touch further to make up for it.
	var depth_drag := 125.0 * flight if _spring_move != "" else 0.0
	if dir.x != 0.0:
		velocity.x = dir.x * along / flight
		depth_velocity = clampf(aside / flight, -260.0, 260.0)
		depth_velocity += signf(depth_velocity) * minf(depth_drag, absf(depth_velocity))
		facing = int(dir.x)
	else:
		velocity.x = clampf(aside / flight, -260.0, 260.0)
		depth_velocity = dir.y * (along / flight + depth_drag)
		if target and absf(aside) > 10.0:
			facing = 1 if aside > 0.0 else -1
	if _spring_move == "springboard_moonsault":
		facing = -facing  # Still facing the ropes: flip backward off them.
	velocity.y = vy
	_jumps_left = 1
	_ladder_dive = _spring_move == ""  # (A plain springboard dives like off a ladder; the moves have their own damage.)
	_air_peak_y = global_position.y
	_spring_flight = flight
	springboarded.emit()
	if ring:
		ring.snap_ropes(_spring_side)
	if _spring_move != "":
		var f := facing
		_start_move(_spring_move)
		facing = f  # (_start_move turns us to the stick, still pushed into the ropes.)
		hitbox_shape.position.x = float((_move["hitbox_offset"] as Vector2).x) * facing
		springboard_move = _spring_move
		if _spring_move == "springboard_moonsault":
			hitbox_shape.position.x = -12.0 * facing  # Coming down back first, on whoever's behind us.


## A springboard move connected with `target`: down they go, with us on them.
func _land_springboard_on(target: Wrestler) -> void:
	if _move.get("cutter", false):
		# Their head in the crook of our arm, both of us dropping: face first into the mat.
		target.facing = facing
		target._knock_down(false, Vector2(facing * 40.0, -60.0))
		velocity = Vector2(facing * 60.0, maxf(velocity.y, 500.0))
	else:
		target._knock_down(true, Vector2(facing * 50.0, -90.0))
		velocity.x *= 0.3  # Land on them, not sail past.
	springboard_hit.emit(current_move)


## Turn to face whoever we're fighting (unless they're right on top of us).
func _face_opponent() -> void:
	if opponent and opponent.is_in_play() and absf(opponent.global_position.x - global_position.x) > 8.0:
		facing = 1 if opponent.global_position.x > global_position.x else -1


func _start_climbing(l: Item) -> void:
	ladder = l
	state = State.CLIMBING
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	depth = l.depth
	# Climb the leg on our side, facing the ladder.
	_ladder_side = 1 if global_position.x > l.global_position.x else -1
	facing = -_ladder_side
	if l.kind == Item.Kind.TURNBUCKLE:
		global_position.y = l.top_y()  # Straight up onto the top rope.
		facing = _ladder_side
	global_position.x = l.climb_x(_ladder_side, global_position.y)


## On a ladder: climb with up/down, jump (or attack) to leap off the top.
func _state_climbing() -> void:
	velocity = Vector2.ZERO
	if cage_wall != Vector2.ZERO:
		_state_cage_climb()
		return
	if shed_wall != Vector2.ZERO:
		_state_shed_climb()
		return
	if ladder == null or not is_instance_valid(ladder) or not ladder.is_standing():
		_leave_ladder(0.0)
		return
	if not can_act:
		return
	var dir := _input_dir()
	if dir != 0.0:
		facing = 1 if dir > 0.0 else -1
	var climb := (1.0 if _pressed("down") else 0.0) - (1.0 if _pressed("up") else 0.0)
	var y := global_position.y + climb * CLIMB_SPEED * get_physics_process_delta_time()
	y = clampf(y, ladder.top_y(), ladder.global_position.y)
	global_position = Vector2(ladder.climb_x(_ladder_side, y), y)
	if ladder.kind == Item.Kind.TURNBUCKLE and y <= ladder.top_y() + 1.0 and dir == 0.0:
		facing = _ladder_side  # On top of the corner: turn to face the ring.
	# Cash Grab: at the top, under the briefcase, hold grab to pull it down.
	var was_reaching := _reaching
	_reaching = can_reach_briefcase() and _pressed("grab")
	if _reaching:
		if not was_reaching and briefcase_pull == 0.0:
			reaching_for_briefcase.emit()
		briefcase_pull += get_physics_process_delta_time()
		if briefcase_pull >= BRIEFCASE_PULL_TIME:
			_reaching = false
			grabbed_briefcase.emit()
		return
	var rival := _rival_on_ladder()
	if rival and (_just_pressed("attack") or _just_pressed("heavy")):
		# Someone's climbing the other side: punch them off it.
		facing = 1 if rival.global_position.x >= global_position.x else -1
		if rival.receive_hit(_scaled(LADDER_PUNCH, 1.0), self):
			_hitlag_left = HITLAG
		return
	if _just_pressed("jump") or _just_pressed("attack") or _just_pressed("heavy"):
		_leave_ladder(jump_velocity)  # Dive! Then pick an air attack.
	elif climb > 0.0 and global_position.y >= ladder.global_position.y - 1.0:
		_leave_ladder(0.0)  # Climbed back down.


func _leave_ladder(jump: float) -> void:
	if jump != 0.0 and ladder and is_instance_valid(ladder) and ladder.kind == Item.Kind.TURNBUCKLE:
		depth_velocity = -signf(ladder.depth) * 160.0  # Off the corner and into the ring.
	var off_cage := cage_wall
	cage_wall = Vector2.ZERO
	cage_over = 0.0
	var off_shed := shed_wall
	shed_wall = Vector2.ZERO
	shed_over = 0.0
	ladder = null
	_reaching = false
	briefcase_pull = 0.0
	state = State.NORMAL
	velocity = Vector2(facing * 140.0 if jump != 0.0 else 0.0, jump)
	if off_cage != Vector2.ZERO:
		# Off the cage wall, back into the ring.
		velocity.x = -off_cage.x * (220.0 if jump != 0.0 else 40.0)
		depth_velocity = -off_cage.y * (220.0 if jump != 0.0 else 40.0)
		if off_cage.x != 0.0:
			facing = -int(off_cage.x)
	if off_shed != Vector2.ZERO:
		# Off the shed wall, away from it.
		velocity.x = -off_shed.x * (220.0 if jump != 0.0 else 40.0)
		depth_velocity = -off_shed.y * (220.0 if jump != 0.0 else 40.0)
		if off_shed.x != 0.0:
			facing = -int(off_shed.x)
	_jumps_left = 1  # Still have the double jump.
	_air_peak_y = global_position.y
	_ladder_dive = jump != 0.0


# ------------------------------------------------------------ steel cage
# The ring is walled in (see _held_in_by_ropes()). Jump at a wall to climb
# it, push into it (or up) to climb, and at the top keep pushing to swing a
# leg over and drop to the floor: that's an escape, and it wins. Or crawl
# out of the door in the right-hand wall. A hit knocks you off; standing
# under a climber, grab drags them down.

## `wall` is the way out: (1, 0) the right-hand wall, (0, -1) the back...
func _start_cage_climb(wall: Vector2) -> void:
	state = State.CLIMBING
	cage_wall = wall
	cage_over = 0.0
	ladder = null
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	if wall.x != 0.0:
		global_position.x = (ring.rope_right() - BODY_SIZE.x / 2.0) if wall.x > 0.0 else (ring.rope_left() + BODY_SIZE.x / 2.0)
		facing = int(wall.x)
	else:
		depth = (ring.rope_front() - BODY_DEPTH / 2.0) if wall.y > 0.0 else (ring.rope_back() + BODY_DEPTH / 2.0)
	global_position.y -= 2.0  # Off the mat (so the ring doesn't count as the floor).
	cage_climb_started.emit()


func _state_cage_climb() -> void:
	if not can_act:
		return
	var dt := get_physics_process_delta_time()
	var push := _input_dir() * cage_wall.x + _depth_dir() * cage_wall.y  # Into the wall is +.
	var side_wall := cage_wall.y == 0.0
	var up := push > 0.0 or (side_wall and _pressed("up"))
	var down := push < 0.0 or (side_wall and _pressed("down"))
	var rival := _rival_on_cage()
	if rival and (_just_pressed("attack") or _just_pressed("heavy")):
		# Someone's climbing right next to us: punch them off.
		if rival.receive_hit(_scaled(LADDER_PUNCH, 1.0), self):
			_hitlag_left = HITLAG
		return
	if _just_pressed("jump") or _just_pressed("attack") or _just_pressed("heavy"):
		_leave_ladder(jump_velocity)  # Dive back into the ring (from the top: a big one).
		return
	var top := cage_top()
	var y := global_position.y + ((1.0 if down else 0.0) - (1.0 if up else 0.0)) * CAGE_CLIMB_SPEED * dt
	global_position.y = clampf(y, top, ring.global_position.y - 2.0)
	if up and global_position.y <= top + 1.0:
		cage_over += dt  # At the top: swing a leg over.
		if cage_over >= CAGE_OVER_TIME:
			_go_over_cage()
	elif down and global_position.y >= ring.global_position.y - 2.5:
		_leave_ladder(0.0)  # Climbed back down.


## The top of the cage walls (a y position).
func cage_top() -> float:
	return ring.global_position.y - CAGE_HEIGHT


## How far through climbing over the top we are (0 to 1), for the HUD.
func cage_escape_progress() -> float:
	if cage_wall != Vector2.ZERO:
		return cage_over / CAGE_OVER_TIME
	return door_time / DOOR_TIME


## Over the top and drop down outside. Landing on the floor wins.
func _go_over_cage() -> void:
	var wall := cage_wall
	cage_wall = Vector2.ZERO
	cage_over = 0.0
	state = State.NORMAL
	_escaping = true
	_invincible_left = 1.0
	if wall.x != 0.0:
		global_position.x = ring.global_position.x + wall.x * (ring.width / 2.0 + 30.0)
	else:
		depth = wall.y * (ring.depth / 2.0 + 30.0)
	global_position.y = cage_top() - 10.0
	velocity = Vector2(wall.x * 80.0, -150.0)
	depth_velocity = wall.y * 80.0
	_air_peak_y = global_position.y


## Standing at the door in the middle of the right-hand wall, pushing into it?
func _at_door() -> bool:
	return is_on_floor() and absf(global_position.y - ring.global_position.y) < 5.0 \
			and ring.rope_right() - global_position.x < SPRINGBOARD_RANGE and absf(depth) < DOOR_WIDTH / 2.0 \
			and _input_dir() > 0.0


func _go_through_door() -> void:
	door_time = 0.0
	_escaping = true
	_invincible_left = 1.0
	global_position.x = ring.global_position.x + ring.width / 2.0 + 30.0
	velocity = Vector2(120.0, -200.0)


## A foe on the cage wall right above us, close enough to grab by the leg.
func _cage_climber_in_reach() -> Wrestler:
	if not cage and not in_shed():
		return null
	for w in foes():
		if w.state == State.CLIMBING and (w.cage_wall != Vector2.ZERO or w.shed_wall != Vector2.ZERO) \
				and absf(w.global_position.x - global_position.x) < CAGE_PULL_RANGE \
				and absf(w.depth - depth) < CAGE_PULL_RANGE and w.global_position.y < global_position.y - 10.0 \
				and w.global_position.y > global_position.y - CAGE_PULL_HEIGHT:
			return w
	return null


## Somebody grabbed our leg: down off the cage and onto the mat, hard.
func drag_off_cage(by: Wrestler) -> void:
	if shed_wall != Vector2.ZERO:
		_drag_off_shed(by)
		return
	var wall := cage_wall
	var height := clampf((ring.global_position.y - global_position.y) / CAGE_HEIGHT, 0.0, 1.0)
	cage_wall = Vector2.ZERO
	cage_over = 0.0
	global_position.y = ring.global_position.y - 4.0
	percent += 4.0 + 8.0 * height
	percent_changed.emit(percent)
	got_hit.emit(4.0 + 8.0 * height)
	facing = int(wall.x) if wall.x != 0.0 else -by.facing
	_knock_down(false, Vector2(-wall.x * 90.0, -220.0))
	depth_velocity = -wall.y * 90.0
	dragged_off_cage.emit()


## Another climber on the same wall, close enough to punch.
func _rival_on_cage() -> Wrestler:
	for w in foes():
		if w.state == State.CLIMBING and w.cage_wall == cage_wall \
				and absf(w.global_position.y - global_position.y) < 80.0 \
				and absf(w.global_position.x - global_position.x) + absf(w.depth - depth) < 90.0:
			return w
	return null


## Climbing over (or crawling out) right now: the HUD shows how close they are.
func is_escaping_cage() -> bool:
	return (cage_wall != Vector2.ZERO and cage_over > 0.0) or door_time > 0.0


# ------------------------------------------------------------ Satan's Shed
# A steel shed with a roof over the ring and ringside. Inside, its walls are
# the walls. Go out the door (front wall, hold grab), climb the outside
# (jump at it, push into it), and fight on the roof: get thrown off it, or
# slammed through it once you're beaten up enough. Pins count anywhere.

func in_shed() -> bool:
	return shed.has_area()


## On top of the shed roof (or in the air above it).
func on_shed_roof() -> bool:
	return in_shed() and global_position.y <= shed_top + 2.0 and _shed_inside


## Inside the shed, under the roof.
func inside_shed() -> bool:
	return in_shed() and _shed_inside and not on_shed_roof()


## Outside the shed (between its walls and the barricades), on the floor or climbing.
func outside_shed() -> bool:
	return in_shed() and not _shed_inside


## What keeps us in: the shed's walls when we're inside it, otherwise the barricades.
func _bounds() -> Rect2:
	if inside_shed():
		return shed
	return walls


## Which side of the shed walls we're on. Up on the roof you can walk off any
## edge; below it the walls keep you on your side (bang into them hard enough
## and it hurts, like the barricade).
func _update_shed_side(previous_x: float, previous_depth: float) -> void:
	if global_position.y <= shed_top + 2.0:
		_shed_inside = shed.has_point(Vector2(global_position.x, depth))
		return
	if _shed_inside:
		return  # _bounds() keeps us in.
	var half := Vector2(BODY_SIZE.x / 2.0, BODY_DEPTH / 2.0)
	var block := shed.grow_individual(half.x, half.y, half.x, half.y)
	var p := Vector2(global_position.x, depth)
	if not block.has_point(p):
		return
	var speed := Vector3(velocity.x, velocity.y, depth_velocity).length()
	var crash := _crash_into_wall(speed)
	if previous_x <= block.position.x or previous_x >= block.end.x:
		global_position.x = block.position.x if previous_x <= block.position.x else block.end.x
		velocity.x = -velocity.x * WALL_BOUNCE if crash else 0.0
	else:
		depth = block.position.y if previous_depth <= block.position.y else block.end.y
		depth_velocity = -depth_velocity * WALL_BOUNCE if crash else 0.0


## Outside, right up against a shed wall and pushing into it: which way it is.
func _shed_wall_ahead() -> Vector2:
	if not outside_shed():
		return Vector2.ZERO
	var reach := 14.0
	var x := global_position.x
	var in_depth := depth > shed.position.y and depth < shed.end.y
	var in_x := x > shed.position.x and x < shed.end.x
	if in_depth and _input_dir() > 0.0 and absf(shed.position.x - BODY_SIZE.x / 2.0 - x) < reach:
		return Vector2(1, 0)
	if in_depth and _input_dir() < 0.0 and absf(x - shed.end.x - BODY_SIZE.x / 2.0) < reach:
		return Vector2(-1, 0)
	if in_x and _depth_dir() > 0.0 and absf(shed.position.y - BODY_DEPTH / 2.0 - depth) < reach:
		return Vector2(0, 1)
	if in_x and _depth_dir() < 0.0 and absf(depth - shed.end.y - BODY_DEPTH / 2.0) < reach:
		return Vector2(0, -1)
	return Vector2.ZERO


func _start_shed_climb(wall: Vector2) -> void:
	state = State.CLIMBING
	shed_wall = wall
	shed_over = 0.0
	ladder = null
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	if wall.x != 0.0:
		facing = int(wall.x)
	global_position.y -= 2.0  # Off the floor.
	shed_climb_started.emit()


## Push into the wall (or up) to climb, the other way to climb down, jump to
## let go. At the top, keep pushing to haul yourself onto the roof.
func _state_shed_climb() -> void:
	if not can_act:
		return
	var dt := get_physics_process_delta_time()
	var push := _input_dir() * shed_wall.x + _depth_dir() * shed_wall.y  # Into the wall is +.
	var side_wall := shed_wall.y == 0.0
	var up := push > 0.0 or (side_wall and _pressed("up"))
	var down := push < 0.0 or (side_wall and _pressed("down"))
	var rival := _rival_on_shed()
	if rival and (_just_pressed("attack") or _just_pressed("heavy")):
		if rival.receive_hit(_scaled(LADDER_PUNCH, 1.0), self):
			_hitlag_left = HITLAG
		return
	if _just_pressed("jump") or _just_pressed("attack") or _just_pressed("heavy"):
		_leave_ladder(jump_velocity * 0.6)
		return
	var floor_y := ringside.global_position.y if ringside else global_position.y
	var y := global_position.y + ((1.0 if down else 0.0) - (1.0 if up else 0.0)) * SHED_CLIMB_SPEED * dt
	global_position.y = clampf(y, shed_top, floor_y - 2.0)
	if up and global_position.y <= shed_top + 1.0:
		shed_over += dt
		if shed_over >= SHED_OVER_TIME:
			_onto_shed_roof()
	elif down and global_position.y >= floor_y - 2.5:
		_leave_ladder(0.0)


## How far through hauling ourselves onto the roof (0 to 1), or through the door.
func shed_progress() -> float:
	if shed_wall != Vector2.ZERO:
		return shed_over / SHED_OVER_TIME
	return door_time / SHED_DOOR_TIME


func _onto_shed_roof() -> void:
	var wall := shed_wall
	shed_wall = Vector2.ZERO
	shed_over = 0.0
	state = State.NORMAL
	global_position.x += wall.x * (BODY_SIZE.x + 60.0)
	depth += wall.y * (BODY_DEPTH + 60.0)
	global_position.y = shed_top - 4.0
	_shed_inside = true
	velocity = Vector2(wall.x * 60.0, -120.0)
	depth_velocity = wall.y * 60.0
	_air_peak_y = global_position.y
	reached_shed_roof.emit()


## Pulled off the outside of the shed by the leg: down onto the floor.
func _drag_off_shed(by: Wrestler) -> void:
	var wall := shed_wall
	shed_wall = Vector2.ZERO
	shed_over = 0.0
	global_position.y = by.global_position.y - 4.0
	percent += 6.0
	percent_changed.emit(percent)
	got_hit.emit(6.0)
	facing = int(wall.x) if wall.x != 0.0 else -by.facing
	_knock_down(false, Vector2(-wall.x * 90.0, -220.0))
	depth_velocity = -wall.y * 90.0
	dragged_off_cage.emit()


## Another climber on the shed close enough to punch.
func _rival_on_shed() -> Wrestler:
	for w in foes():
		if w.state == State.CLIMBING and w.shed_wall == shed_wall \
				and absf(w.global_position.y - global_position.y) < 80.0 \
				and absf(w.global_position.x - global_position.x) + absf(w.depth - depth) < 90.0:
			return w
	return null


## At the door in the front wall (from either side), pushing into it?
func _at_shed_door() -> bool:
	if not is_on_floor() or on_shed_roof() or absf(global_position.x - shed_door_x) > SHED_DOOR_WIDTH / 2.0:
		return false
	var gap := BODY_DEPTH / 2.0 + 12.0
	if inside_shed():
		return shed.end.y - depth < gap and _depth_dir() > 0.0
	return depth - shed.end.y < gap and _depth_dir() < 0.0


func _go_through_shed_door() -> void:
	door_time = 0.0
	_shed_inside = not _shed_inside
	var out := 1.0 if not _shed_inside else -1.0
	depth = shed.end.y + out * (BODY_DEPTH / 2.0 + 8.0)
	depth_velocity = out * 80.0
	_invincible_left = 0.3
	through_shed_door.emit()


## Came down a long way. Thrown off the roof (or through it) hurts a lot;
## jumping off on purpose hurts a bit (and makes you look like an idiot).
func _fell_from_shed() -> void:
	var thrown := _tumbling or _through_roof or state in [State.HITSTUN, State.KNOCKDOWN]
	var damage := SHED_FALL_DAMAGE if thrown else SHED_DROP_DAMAGE
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	fell_from_shed.emit(thrown, _through_roof)
	_through_roof = false
	_air_peak_y = global_position.y
	if thrown and state != State.KNOCKDOWN:
		_tumbling = true  # So we land in a heap (see _land_hard()).


## Which way the stick is pushed, for picking moves. Up and down win over
## sideways, so a diagonal counts as up or down.
func _aim() -> String:
	if _pressed("up"):
		return "up"
	if _pressed("down"):
		return "down"
	return "side" if _digital_x() != 0 else "neutral"


func _state_running(delta: float) -> void:
	_run_left -= delta
	if not is_on_floor() or _run_left <= 0.0:
		_whipped = false
		state = State.NORMAL
		return
	if _sprinting and not rebounding:
		_sprint(delta)
		if state != State.RUNNING:
			return
	else:
		velocity.x = facing * (REBOUND_SPEED if rebounding else ROPE_RUN_SPEED)
		depth_velocity = 0.0
	if _whipped and _whip_depth_dir != 0.0:
		_run_in_depth(delta)
	if _whipped and _corner_bound:
		depth = move_toward(depth, _corner_depth, ROPE_RUN_SPEED * 0.75 * delta)  # Off on a diagonal.

	# Whipped wrestlers just run. Everyone else can act out of a run.
	if _whipped or not can_act:
		return
	var back := "left" if facing == 1 else "right"
	if _just_pressed(back):
		state = State.NORMAL  # Hit the brakes.
	elif _running_at_ropes() and _springboard_pick(Vector2(facing, 0)) != "":
		# Running away from them, nearly at the ropes: a move bounces us off
		# them into it, straight back at them.
		_start_springboard(Vector2(facing, 0), _springboard_pick(Vector2(facing, 0), true))
	elif _just_pressed("jump"):
		_start_ground_jump()  # Keeps the running speed: a flying leap (or a hop).
		_jumps_left -= 1
		state = State.NORMAL
	elif _just_pressed("heavy"):
		_rebound_move = rebounding
		_start_move("running_lariat")
	elif _just_pressed("attack"):
		_rebound_move = rebounding
		_start_move("running_spear")
	elif _just_pressed("grab"):
		_start_move("grab")


## A player runs on their own (CPUs run the old way, locked in till the ropes).
func _start_sprint(dir: int, with_button: bool) -> void:
	var from := absf(velocity.x)
	_start_running(dir, false)
	if brain != null:
		return
	_sprinting = true
	_sprint_button = with_button
	velocity.x = dir * maxf(from, run_speed)  # Builds up from a walk.


## A player's sprint: keep holding the way you're going (and Run, if that's
## how it started) and it builds up speed and steers; let go and you slow
## down to a walk.
func _sprint(delta: float) -> void:
	var held := _digital_x() == facing and (not _sprint_button or _pressed("run"))
	if not held:
		_sprinting = false
		state = State.NORMAL  # (_state_normal eases the speed back down.)
		return
	_run_left = RUN_TIME  # It lasts as long as you hold it.
	var speed := SPRINT_SPEED * wear_speed()
	velocity.x = move_toward(velocity.x, facing * speed, SPRINT_ACCEL * delta)
	depth_velocity = move_toward(depth_velocity, _depth_dir() * speed * SPRINT_DEPTH, SPRINT_ACCEL * delta)


## Start running toward `dir` (1 = right, -1 = left).
## Whipped toward the back or front ropes: run up (or down) the ring, bounce
## off them and come back.
func _run_in_depth(delta: float) -> void:
	velocity.x = 0.0
	depth += _whip_depth_dir * ROPE_RUN_SPEED * DEPTH_SPEED * delta
	if ring == null or global_position.x <= ring.rope_left() or global_position.x >= ring.rope_right():
		return  # Out on the floor: no ropes to bounce off.
	var half := BODY_DEPTH / 2.0
	if _whip_depth_dir > 0.0 and depth + half > ring.rope_front():
		depth = ring.rope_front() - half
	elif _whip_depth_dir < 0.0 and depth - half < ring.rope_back():
		depth = ring.rope_back() + half
	else:
		return
	_whip_depth_dir = -_whip_depth_dir
	ring.shake_ropes(Vector2(0, -_whip_depth_dir), global_position.x, depth)
	if ring.barbed and _into_barbed_wire(Vector2(0, -_whip_depth_dir)):
		return
	if _into_rope_ladder(Vector2(0, -_whip_depth_dir)):
		return
	_run_left = WHIP_RECOVER_TIME * 1.4  # (Running in depth is slower: give them time to come back.)


func _start_running(dir: int, whipped: bool) -> void:
	state = State.RUNNING
	rebounding = false
	_in_corner = false
	_whip_depth_dir = 0.0
	if not whipped:
		_corner_bound = false
	facing = dir
	velocity.x = dir * ROPE_RUN_SPEED
	_whipped = whipped
	_run_left = RUN_TIME
	_sprinting = false
	_sprint_button = false


func _start_move(move_name: String) -> void:
	move_name = Archetypes.version(archetype, move_name)  # A Cruiserweight's big boot is a spinning heel kick...
	_move = move_data(move_name)
	if _move.has("flight"):
		_spring_flight = float(_move["flight"])  # (Its flip is timed to this.)
	if move_name == "chair_shot" and item and Item.WEAPONS.has(item.kind):
		_move = _move.merged(Item.WEAPONS[item.kind]["swing"], true)  # A pipe hits harder than a chair...
	elif move_name == "chair_shot" and item and item.kind == Item.Kind.TABLE:
		_move = _move.merged(Item.TABLE_SWING, true)  # ...and a folded-up table harder still.
	elif move_name == "chair_shot" and item and item.kind == Item.Kind.LADDER:
		_move = _move.merged(Item.LADDER_SWING, true)
	current_move = move_name
	_combo_step = -1
	_combo_queued = false
	_combo_link = 0.0
	_tumbling = false
	_move_time = 0.0
	_move_connected = false
	_hit_ladder = false
	_finisher_whiff_told = false

	# Let the player turn around as they start a move (not mid-run).
	var dir := _input_dir()
	if dir != 0.0 and state != State.RUNNING:
		facing = 1 if dir > 0.0 else -1
	elif state == State.NORMAL and is_on_floor():
		_face_opponent()
	state = State.ATTACK

	# Move the hitbox to where this attack lands (flipped to our facing).
	var offset: Vector2 = _move["hitbox_offset"]
	hitbox_shape.position = Vector2(offset.x * facing, offset.y)
	(hitbox_shape.shape as RectangleShape2D).size = _move["hitbox_size"]

	velocity.x += facing * float(_move.get("lunge", 0.0))
	_move_floor_y = global_position.y
	if _move.has("vertical_boost"):
		velocity.y = _move["vertical_boost"]
		_fast_falling = false


func _state_attack(delta: float) -> void:
	_move_time += delta
	if is_on_floor():
		# Slide to a stop (this is what makes the lariat's charge fade out).
		velocity.x = move_toward(velocity.x, 0.0, ground_accel * 0.5 * delta)

	var startup: float = _move["startup"]
	var active_end: float = startup + float(_move["active"])
	if _move.get("until_landing", false):
		if is_on_floor() and _move_time > 0.1 and _move_time < active_end:
			_move_time = active_end  # Landed: that's the dive done, get up.
		if _move.has("spin"):
			# Flip through the air, timed to come round just before landing.
			var k := smoothstep(0.0, 1.0, clampf(_move_time / maxf(_spring_flight * 0.85, 0.2), 0.0, 1.0))
			carry_rotation = float(_move["spin"]) * TAU * k * facing if _move_time < active_end else 0.0
	if _move_time < active_end and not _move_connected:
		_line_up_with_target(delta)
	if current_move == "chair_shot":
		hitbox_shape.position = chair_center()  # The chair is the hitbox.
	if is_hitbox_active() and not _move_connected:
		_check_hitbox()
	if _move_time >= active_end and current_move == "finisher_strike" and not _finisher_whiff_told:
		_finisher_whiff_told = true
		if not (_move_connected and state == State.FINISHER):
			finisher_missed.emit()  # Whiffed: it's gone.
	if state == State.ATTACK and _combo_step in [0, 1]:
		# Mid-string: strike again and the next hit follows this one.
		if _just_pressed("attack") and _aim() == "neutral":
			_combo_queued = true
		var cancel := 0.0 if _move_connected else float(_move["recovery"]) * COMBO_WHIFF_CANCEL
		if _combo_queued and _move_time >= active_end + cancel:
			_start_combo(_combo_step + 1)
			return
	if state == State.ATTACK and _move_time >= active_end + float(_move["recovery"]):
		state = State.NORMAL
		if _move.has("spin"):
			carry_rotation = 0.0
		if _combo_step in [0, 1]:
			_combo_link = COMBO_LINK


## The three hits of the jab combo for this wrestler's fighting style.
func combo_chain() -> Array:
	return ["jab", "hook", combo_ender(move_style)]


## The last hit of the string for fighting style `style`: its own "combo" in
## WrestlerView.STYLES, or by stance, or a kick.
static func combo_ender(style: String) -> String:
	var s: Dictionary = WrestlerView.STYLES.get(style, {})
	return s.get("combo", COMBO_ENDERS.get(s.get("stance", ""), "combo_kick"))


## Throw hit `step` (0-2) of the jab combo.
func _start_combo(step: int) -> void:
	_start_move(combo_chain()[step])
	_combo_step = step


## Which hit of the jab combo we're throwing (0-2), or -1.
func combo_step() -> int:
	return _combo_step if state == State.ATTACK else -1


## Winding up at someone a little off our line? Slide toward them in depth,
## so attacks don't whiff by a hair.
func _line_up_with_target(delta: float) -> void:
	var best: Wrestler = null
	var best_d := ALIGN_RANGE
	for o in foes():
		var dx := (o.global_position.x - global_position.x) * facing
		var dz := absf(o.depth - depth)
		if dx > -10.0 and dx < 220.0 and dz < best_d:
			best = o
			best_d = dz
	if best and best_d > ALIGN_CLOSE:
		# Close enough to hit, not dead center: an off-center hit still
		# sends them off at a slight angle.
		var target := best.depth - signf(best.depth - depth) * ALIGN_CLOSE
		depth = move_toward(depth, target, ALIGN_SPEED * delta)


## How far into the current move we are, in seconds.
func move_time() -> float:
	return _move_time


func is_hitbox_active() -> bool:
	if state != State.ATTACK:
		return false
	var startup: float = _move["startup"]
	return _move_time >= startup and _move_time < startup + float(_move["active"])


## Where a carried chair is: [grip, angle]. The grip (the chair's legs end)
## is relative to our feet; the angle is 0 pointing straight up and grows
## toward where we're facing. A chair shot swings it around the shoulder.
func chair_hold() -> Array:
	if item and item.kind == Item.Kind.GUN and (state != State.ATTACK or current_move != "chair_shot"):
		return [Vector2(20.0 * facing, -50.0), 0.0]  # In the fist, pointing ahead.
	if state != State.ATTACK or current_move != "chair_shot":
		return [Vector2(17.0 * facing, -62.0), CHAIR_REST_ANGLE]
	return chair_swing_hold(_move_time, facing)


## chair_hold() at `t` seconds into a chair shot (also used by the move list).
static func chair_swing_hold(t: float, facing: int) -> Array:
	var a := _chair_swing_angle(t)
	var shoulder := Vector2(5.0 * facing, -65.0)
	return [shoulder + Vector2(sin(a) * facing, -cos(a)) * CHAIR_ARM, a]


## The middle of a carried chair, relative to our feet.
func chair_center() -> Vector2:
	return chair_middle(chair_hold(), facing)


## The middle of a chair held at `hold` ([grip, angle]).
static func chair_middle(hold: Array, facing: int) -> Vector2:
	var a: float = hold[1]
	return hold[0] + Vector2(sin(a) * facing, -cos(a)) * CHAIR_LENGTH / 2.0


## Wind up behind the head, whip it over and down through them, hold the
## follow-through, then bring it back up. Lines up with chair_shot's timing.
static func _chair_swing_angle(t: float) -> float:
	if t < 0.12:
		return lerpf(CHAIR_REST_ANGLE, -1.1, ease(t / 0.12, 0.5))
	if t < 0.24:
		return lerpf(-1.1, 1.9, (t - 0.12) / 0.12)
	if t < 0.38:
		return 1.9
	return lerpf(1.9, CHAIR_REST_ANGLE, clampf((t - 0.38) / 0.16, 0.0, 1.0))


## Look for an opponent's Hurtbox inside our Hitbox.
func _check_hitbox() -> void:
	if _move["type"] != "grab" and not _hit_ladder:
		_check_ladder_hit()
	for area in hitbox.get_overlapping_areas():
		# Each Hurtbox is a child of a wrestler.
		var target := area.get_parent() as Wrestler
		if target == null or not is_foe(target):
			continue  # No hitting your own tag partner.
		if absf(target.depth - depth) > HIT_DEPTH:
			continue  # Lined up sideways, but they're in front of or behind us.
		if target.state in [State.PINNED, State.SUBMITTED, State.GROUND_HELD]:
			continue  # Held down (nothing hurts them): the swing's for whoever's holding them.
		if current_move == "finisher_strike":
			# The finisher only happens if this connects. A shield (or a parry)
			# doesn't stop it: the only way out is not being there.
			if target.can_be_finished():
				_move_connected = true
				_start_finisher(target)
			return
		if SIGNATURES.has(current_move) and Signatures.TIMELINES.has(current_move) and target.state != State.SHIELD \
				and not target.is_parrying() and target.can_be_finished() and target.state != State.KNOCKDOWN:
			# The signature connects: into its show, which leaves them set up for the finisher.
			_move_connected = true
			_start_signature(target)
			return
		if _move["type"] == "grab" and target.state == State.ATTACK and target.current_move == "grab" \
				and not target._move_connected and target.facing == -facing and target.is_on_floor() and is_on_floor():
			_move_connected = true
			_start_lockup(target)  # They went for us at the same time: tie up.
			return
		if _move["type"] == "grab":
			if target.can_be_grabbed():
				var coming_back := target.state == State.RUNNING and target._whipped
				_start_holding(target)
				_fresh_grab = not coming_back
				if _fresh_grab:
					target.reversal_chance.emit()
				_move_connected = true
				if coming_back:
					# Caught them coming off the ropes: straight into a slam.
					_start_throw("spinebuster" if _pressed("down") else "back_body_drop")
		else:
			var bonus := _high_drop_bonus()
			var running := base_move(current_move) in ["running_lariat", "running_spear"]
			var splash := target.in_corner() and running
			var rebound := _rebound_move and running
			var move := _scaled(_move, favorite(current_move) * (1.0 + bonus)
					* (CORNER_SPLASH_BONUS if splash else 1.0) * (REBOUND_BONUS if rebound else 1.0))
			if bonus > 0.0:
				# Dove from way up high: hit much harder.
				move = move.duplicate()  # (_scaled hands back the table entry itself when nothing changes.)
				move["base_knockback"] = float(_move["base_knockback"]) * (1.0 + bonus * 0.3)
			if target.receive_hit(move, self):
				_hitlag_left = HITLAG + float(move["damage"]) * HITLAG_PER_DAMAGE
				_move_connected = true
				if splash:
					# Squashed against the buckle: they crumple out of the corner face first.
					target._knock_down(false, Vector2(-facing * 70.0, -140.0))
					ring.shake_ropes()
					corner_splash.emit()
				elif target.state != State.SHIELD and (_move.get("flatten", false) or _move.get("cutter", false)):
					_land_springboard_on(target)
				if SIGNATURES.has(current_move) and target.state != State.SHIELD:
					has_finisher = true
					signature_landed.emit(signature_name)
					finisher_ready_changed.emit(true)
				if current_move == "chair_shot" and item:
					if item.is_weapon() and target.state != State.SHIELD:
						weapon_hit.emit(target)
					if item.kind == Item.Kind.STAPLE_GUN and target.state == State.HITSTUN:
						# Frozen in pain: hardly moved, and a sitting duck.
						target._stun(Item.STAPLE_STUN, Vector2(facing * 30.0, 0.0))
						target.stapled.emit()
					item.chair_shot_landed()
				if bonus > 0.0:
					high_flying.emit(bonus)
					if bonus >= 0.6 and target.state == State.HITSTUN:
						# A big splash flattens them.
						target._knock_down(true, Vector2(facing * 80.0, -300.0))
		return


## Strikes knock ladders about (and over). See Item.take_hit().
func _check_ladder_hit() -> void:
	var r := hitbox_rect()
	r.position += global_position
	for node in get_tree().get_nodes_in_group("items"):
		var l := node as Item
		if l.kind != Item.Kind.LADDER or not l.is_standing() or l == ladder or absf(l.depth - depth) > HIT_DEPTH:
			continue
		var box := Rect2(l.global_position - Vector2(l.size().x / 2.0, l.size().y), l.size())
		if r.intersects(box):
			_hit_ladder = true
			l.take_hit(float(_move["damage"]), self)
			return


## Full meter + heavy on the ground = our signature (each wrestler has one,
## see roster.gd). Landing it readies the finisher.
## Signatures that were swapped for the real wrestler's move: old name, new one.
const SIGNATURE_RENAMED := {
	"signature_elbow": "signature_axe_handle", "signature_rocket": "signature_headscissors",
	"signature_spear": "signature_peoples_elbow", "signature_running_knee": "signature_double_arm_ddt",
	"signature_backhand": "signature_fallaway", "signature_shoulder": "signature_five_moves",
	"signature_superkick": "signature_flying_forearm", "signature_punt": "signature_rope_ddt",
}
const SIGNATURES := {
	"signature_boot": {  # A running big boot that takes their head off.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.35,
		"damage": 15.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(48, -64), "hitbox_size": Vector2(64, 36), "lunge": 420.0,
	},
	"signature_axe_handle": {  # Up top, then both fists clubbed down on them from way up there.
		"type": "strike", "startup": 0.18, "active": 0.20, "recovery": 0.35,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(36, -50), "hitbox_size": Vector2(58, 50), "lunge": 380.0,
		"vertical_boost": -520.0,
	},
	"signature_headscissors": {  # Leaps on them, swings round and flips them over with his legs.
		"type": "strike", "startup": 0.14, "active": 0.22, "recovery": 0.35,
		"damage": 13.0, "base_knockback": 440.0, "knockback_growth": 6.5, "angle": 30.0,
		"hitbox_offset": Vector2(40, -40), "hitbox_size": Vector2(62, 40), "lunge": 560.0,
		"vertical_boost": -380.0,
	},
	"signature_peoples_elbow": {  # Spinebuster, then off both ropes and the elbow, for the people.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 15.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 80.0,
		"hitbox_offset": Vector2(32, -40), "hitbox_size": Vector2(52, 56), "lunge": 440.0,
	},
	"signature_knockout": {  # The giant's right hand: a long windup, then lights out.
		"type": "strike", "startup": 0.30, "active": 0.12, "recovery": 0.45,
		"damage": 18.0, "base_knockback": 470.0, "knockback_growth": 6.5, "angle": 30.0,
		"hitbox_offset": Vector2(50, -70), "hitbox_size": Vector2(62, 38), "lunge": 220.0,
	},
	"signature_shin": {  # A quick kick to the shin that pops them up.
		"type": "strike", "startup": 0.10, "active": 0.14, "recovery": 0.30,
		"damage": 11.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 70.0,
		"hitbox_offset": Vector2(34, -24), "hitbox_size": Vector2(52, 34), "lunge": 320.0,
	},
	"signature_clothesline": {  # Yanked back in by the wrist and turned inside out.
		"type": "strike", "startup": 0.14, "active": 0.14, "recovery": 0.35,
		"damage": 14.0, "base_knockback": 390.0, "knockback_growth": 6.0, "angle": 60.0,
		"hitbox_offset": Vector2(44, -66), "hitbox_size": Vector2(58, 34), "lunge": 260.0,
	},
	"signature_press": {  # A flying tackle that takes them down, fists first.
		"type": "strike", "startup": 0.14, "active": 0.22, "recovery": 0.40,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 25.0,
		"hitbox_offset": Vector2(40, -50), "hitbox_size": Vector2(60, 46), "lunge": 560.0,
		"vertical_boost": -300.0,
	},
	"signature_old_school": {  # Walk the top rope, leap, and bring both fists down.
		"type": "strike", "startup": 0.20, "active": 0.20, "recovery": 0.40,
		"damage": 15.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 45.0,
		"hitbox_offset": Vector2(40, -30), "hitbox_size": Vector2(60, 64), "lunge": 300.0,
		"vertical_boost": -300.0,  # (It used to jump clean over them.)
	},
	"signature_chop": {  # A knife-edge chop you hear in the back row.
		"type": "strike", "startup": 0.14, "active": 0.12, "recovery": 0.32,
		"damage": 14.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(44, -62), "hitbox_size": Vector2(56, 36), "lunge": 240.0,
	},
	"signature_giant_headbutt": {  # A giant leans down and headbutts the life out of you.
		"type": "strike", "startup": 0.26, "active": 0.14, "recovery": 0.45,
		"damage": 18.0, "base_knockback": 460.0, "knockback_growth": 6.5, "angle": 40.0,
		"hitbox_offset": Vector2(44, -72), "hitbox_size": Vector2(56, 42), "lunge": 160.0,
	},
	"signature_double_arm_ddt": {  # Both arms hooked, and dropped on their head.
		"type": "strike", "startup": 0.14, "active": 0.16, "recovery": 0.38,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 45.0,
		"hitbox_offset": Vector2(38, -46), "hitbox_size": Vector2(56, 46), "lunge": 300.0,
	},
	"signature_fallaway": {  # A backhand, then scooped up and thrown back over him: fallaway slam.
		"type": "strike", "startup": 0.14, "active": 0.14, "recovery": 0.34,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(46, -66), "hitbox_size": Vector2(60, 34), "lunge": 300.0,
	},
	"signature_five_moves": {  # Two shoulder blocks, a slam, "can't see me", and the fist drop.
		"type": "strike", "startup": 0.14, "active": 0.22, "recovery": 0.38,
		"damage": 14.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 30.0,
		"hitbox_offset": Vector2(38, -54), "hitbox_size": Vector2(56, 50), "lunge": 620.0,
	},
	"signature_superman": {  # A leap off one foot into a punch.
		"type": "strike", "startup": 0.18, "active": 0.16, "recovery": 0.38,
		"damage": 15.0, "base_knockback": 430.0, "knockback_growth": 6.2, "angle": 35.0,
		"hitbox_offset": Vector2(46, -64), "hitbox_size": Vector2(60, 40), "lunge": 480.0,
		"vertical_boost": -340.0,
	},
	"signature_flying_forearm": {  # A chop, off the ropes, the flying forearm, and a kip-up.
		"type": "strike", "startup": 0.12, "active": 0.12, "recovery": 0.34,
		"damage": 14.0, "base_knockback": 420.0, "knockback_growth": 6.2, "angle": 35.0,
		"hitbox_offset": Vector2(44, -62), "hitbox_size": Vector2(56, 36), "lunge": 400.0,
	},
	"signature_slap": {  # The boss slaps you across the face. You're fired.
		"type": "strike", "startup": 0.12, "active": 0.12, "recovery": 0.3,
		"damage": 12.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(42, -70), "hitbox_size": Vector2(54, 32), "lunge": 200.0,
	},
	"signature_shuffle": {  # Hopping, shuffling punches.
		"type": "strike", "startup": 0.12, "active": 0.2, "recovery": 0.32,
		"damage": 12.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(42, -64), "hitbox_size": Vector2(60, 40), "lunge": 360.0,
		"vertical_boost": -200.0,
	},
	"signature_legsweep": {  # Side by side, then down you go: a Russian legsweep.
		"type": "strike", "startup": 0.14, "active": 0.16, "recovery": 0.36,
		"damage": 13.0, "base_knockback": 390.0, "knockback_growth": 6.0, "angle": 60.0,
		"hitbox_offset": Vector2(36, -30), "hitbox_size": Vector2(62, 44), "lunge": 260.0,
	},
	"signature_hip_attack": {  # A shimmy, then the hips, right into them.
		"type": "strike", "startup": 0.14, "active": 0.18, "recovery": 0.36,
		"damage": 13.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(36, -46), "hitbox_size": Vector2(54, 44), "lunge": 420.0,
	},
	"signature_roundhouse": {  # A roundhouse kick, right to the side of the head.
		"type": "strike", "startup": 0.13, "active": 0.12, "recovery": 0.34,
		"damage": 13.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(38, -58), "hitbox_size": Vector2(58, 40), "lunge": 180.0,
	},
	"signature_belly_to_belly": {  # Grab them round the waist and heave them over his head.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 430.0, "knockback_growth": 6.0, "angle": 75.0,
		"hitbox_offset": Vector2(30, -40), "hitbox_size": Vector2(52, 56), "lunge": 240.0,
	},
	"signature_club": {  # Both fists clubbed down on the back of the neck.
		"type": "strike", "startup": 0.2, "active": 0.12, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 20.0,
		"hitbox_offset": Vector2(34, -52), "hitbox_size": Vector2(56, 44), "lunge": 160.0,
	},
	"signature_sarge_cannon": {  # A running lariat that turns them inside out.
		"type": "strike", "startup": 0.16, "active": 0.18, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 410.0, "knockback_growth": 6.0, "angle": 50.0,
		"hitbox_offset": Vector2(38, -54), "hitbox_size": Vector2(62, 40), "lunge": 420.0,
	},
	"signature_rope_ddt": {  # Hung up in the ropes and dropped with a DDT, then he pounds the mat.
		"type": "strike", "startup": 0.14, "active": 0.14, "recovery": 0.38,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(40, -56), "hitbox_size": Vector2(58, 44), "lunge": 400.0,
	},
	"signature_wild_clothesline": {  # Flat out off the ropes, arm first.
		"type": "strike", "startup": 0.12, "active": 0.2, "recovery": 0.38,
		"damage": 13.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 45.0,
		"hitbox_offset": Vector2(38, -54), "hitbox_size": Vector2(62, 40), "lunge": 480.0,
	},
	"signature_spinebuster": {  # Caught round the waist and slammed straight down.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 80.0,
		"hitbox_offset": Vector2(32, -40), "hitbox_size": Vector2(52, 56), "lunge": 260.0,
	},
	"signature_bulldog": {  # A running bulldog: head under the arm, face into the mat.
		"type": "strike", "startup": 0.14, "active": 0.18, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 360.0, "knockback_growth": 6.0, "angle": 70.0,
		"hitbox_offset": Vector2(36, -50), "hitbox_size": Vector2(58, 44), "lunge": 380.0,
	},
	"signature_flying_clothesline": {  # An uppercut, then up top and a flying clothesline off it.
		"type": "strike", "startup": 0.18, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 80.0,
		"hitbox_offset": Vector2(30, -50), "hitbox_size": Vector2(50, 50), "lunge": 200.0,
	},
	"signature_rolling_germans": {  # Round the waist from behind: German, German, German.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 75.0,
		"hitbox_offset": Vector2(30, -40), "hitbox_size": Vector2(52, 56), "lunge": 260.0,
	},
	"signature_whisper": {  # Up the corner, and a spinning crossbody off the middle rope.
		"type": "strike", "startup": 0.14, "active": 0.16, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 45.0,
		"hitbox_offset": Vector2(34, -36), "hitbox_size": Vector2(56, 50), "lunge": 300.0,
	},
	"signature_side_effect": {  # An arm over the shoulder, a spin, and a side slam.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 390.0, "knockback_growth": 6.0, "angle": 70.0,
		"hitbox_offset": Vector2(32, -44), "hitbox_size": Vector2(54, 52), "lunge": 260.0,
	},
	"signature_brick_spear": {  # Crouched in the corner, then folded in half.
		"type": "strike", "startup": 0.14, "active": 0.2, "recovery": 0.42,
		"damage": 15.0, "base_knockback": 440.0, "knockback_growth": 6.0, "angle": 30.0,
		"hitbox_offset": Vector2(36, -30), "hitbox_size": Vector2(60, 48), "lunge": 480.0,
	},
	"signature_stinger_splash": {  # Into the corner, and a running splash right into them.
		"type": "strike", "startup": 0.14, "active": 0.18, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(36, -46), "hitbox_size": Vector2(58, 50), "lunge": 420.0,
	},
	"signature_good_vibrations": {  # Sat down in the corner, and a boot to the face, shaking.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 400.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(34, -36), "hitbox_size": Vector2(56, 48), "lunge": 280.0,
	},
	"signature_bionic_elbow": {  # A shimmy, then the elbow, right on top of the head.
		"type": "strike", "startup": 0.18, "active": 0.12, "recovery": 0.4,
		"damage": 13.0, "base_knockback": 360.0, "knockback_growth": 6.0, "angle": 20.0,
		"hitbox_offset": Vector2(32, -52), "hitbox_size": Vector2(54, 44), "lunge": 160.0,
	},
	"signature_dragon_chops": {  # Chop, chop, chop, then an arm drag.
		"type": "strike", "startup": 0.12, "active": 0.12, "recovery": 0.36,
		"damage": 12.0, "base_knockback": 360.0, "knockback_growth": 6.0, "angle": 35.0,
		"hitbox_offset": Vector2(32, -48), "hitbox_size": Vector2(52, 44), "lunge": 200.0,
	},
	"signature_fist_drop": {  # A right hand puts them down, then a fist drop.
		"type": "strike", "startup": 0.14, "active": 0.12, "recovery": 0.38,
		"damage": 12.0, "base_knockback": 360.0, "knockback_growth": 6.0, "angle": 40.0,
		"hitbox_offset": Vector2(32, -48), "hitbox_size": Vector2(52, 44), "lunge": 200.0,
	},
	"signature_neck_snap": {  # The head over his shoulder, and he drops to the mat with it.
		"type": "strike", "startup": 0.14, "active": 0.14, "recovery": 0.38,
		"damage": 13.0, "base_knockback": 380.0, "knockback_growth": 6.0, "angle": 70.0,
		"hitbox_offset": Vector2(32, -46), "hitbox_size": Vector2(52, 48), "lunge": 240.0,
	},
	"signature_samoan_drop": {  # Up across the shoulders, and he falls back with all that weight.
		"type": "strike", "startup": 0.2, "active": 0.14, "recovery": 0.42,
		"damage": 15.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 75.0,
		"hitbox_offset": Vector2(30, -40), "hitbox_size": Vector2(56, 56), "lunge": 200.0,
	},
	"signature_gutwrench": {  # Bent over, round the waist, and up and over: a gutwrench suplex.
		"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.4,
		"damage": 14.0, "base_knockback": 420.0, "knockback_growth": 6.0, "angle": 75.0,
		"hitbox_offset": Vector2(30, -40), "hitbox_size": Vector2(52, 56), "lunge": 240.0,
	},
}
const METER_MAX := 100.0
const METER_PER_DAMAGE_DEALT := 1.0
const METER_PER_DAMAGE_TAKEN := 0.6
const FINISHER_RANGE := 90.0          ## The finisher strike's reach (it has to connect).
## A finisher hit outside the ring that needs the ropes (or a turnbuckle to
## dive off) gets set up first, see _start_finisher():
const PRELUDE_DRAG_SPEED := 300.0     ## Hauling them over by the head...
const THROW_IN_TIME := 1.65           ## ...rolling them in and climbing in after them...
const LADDER_WAIT := 9.0              ## ...or waiting for the ladder (after this long it's just there).
## Finisher button with a finisher banked: a quick, telegraphed strike. Only
## if it connects does the finisher play (blocking won't save them); whiff it and it's gone.
const FINISHER_STRIKE := {
	"type": "strike", "startup": 0.16, "active": 0.14, "recovery": 0.45,
	"damage": 3.0, "base_knockback": 120.0, "knockback_growth": 0.5, "angle": 30.0,
	"hitbox_offset": Vector2(46, -62), "hitbox_size": Vector2(64, 56), "lunge": 260.0,
}
const PIN_RANGE := 90.0               ## How close to a downed opponent to pin or submit them.
const PIN_COUNT_TIME := 1.0           ## Seconds per count: the 3-count always takes 3 seconds.
const PIN_ESCAPE := 4.7               ## Presses to kick out at 0%...
const PIN_ESCAPE_PER_PERCENT := 0.07  ## ...plus this many per % of damage (by toll()).
## Players mash much faster than a CPU does, so a human being pinned needs more:
const HUMAN_PIN_ESCAPE_PER_PERCENT := 0.18  ## ...this many per % instead...
const FINISHER_PIN_ESCAPE := 1.8      ## ...and all of it times this, pinned soon after eating a finisher...
const FINISHER_PIN_WINDOW := 8.0      ## ...(seconds from getting dropped by it).
## An Easy CPU's pins stay as kickable as before (early story chapters), see pin_escape_needed().
const SUB_ESCAPE := 7.0               ## Presses to escape a submission at 0%...
const SUB_ESCAPE_PER_PERCENT := 0.075 ## ...plus this many per % (by toll()).
const GROUND_HOLD_TIME := 2.0         ## Seconds we can keep someone held on the mat at 0%...
const GROUND_HOLD_PER_PERCENT := 0.01 ## ...plus this many per %.
const GROUND_ESCAPE := 5.0            ## Presses to wriggle out of a ground hold at 0%...
const GROUND_ESCAPE_PER_PERCENT := 0.06  ## ...plus this many per %.
const GROUND_HOLD_LOCK := 0.15        ## Seconds after taking the hold before we can pick what's next.
const GROUND_HEAD_GAP := 30.0         ## Kneeling at their head...
const GROUND_LEGS_GAP := 52.0         ## ...or standing at their feet, holding the ankles.
const GROUND_DRAG_SPEED := 0.35       ## Dragging someone across the mat: this fraction of walk speed.
const GROUND_PUNCH_DAMAGE := 2.5      ## Strike in a ground hold: a punch to the head...
const GROUND_PUNCH_TIME := 0.3        ## ...this often...
const GROUND_PUNCH_SETBACK := 1.0     ## ...and each one knocks this many presses off their escape.
const ROPE_REACH := 50.0              ## Within this of a rope: a foot on it breaks a pin or a hold.
const SUB_CRAWL_SPEED := 22.0         ## Stuck in a submission: hold a direction to drag yourself toward the ropes (slowly).
const CRAWL_STEP_TIME := 0.3          ## Each frame of the crawl: reach out, then drag yourself up to it...
const CRAWL_REACH_SPEED := 0.4        ## ...barely moving while reaching...
const CRAWL_PULL_SPEED := 1.6         ## ...and most of the way on the pull.
## The crawl's frames for each way of being held: face down, face up, on your knees.
const CRAWL_CYCLES := {
	"lie_down": ["crawl_reach", "crawl_pull", "crawl_reach_b", "crawl_pull"],
	"lie_up": ["crawl_back_reach", "crawl_back_pull"],
	"kneel_both": ["kneel_reach", "kneel_both"],
}
const CORNER_REACH := 90.0            ## Whipped into the side rope this close to a corner: you hit the turnbuckle.
const CORNER_STUN := 1.4              ## Seconds slumped in the corner at 0%...
const CORNER_STUN_PER_PERCENT := 0.006  ## ...plus this many per %.
const CORNER_DAMAGE := 3.0
const CORNER_SPLASH_BONUS := 1.4      ## Running attacks on someone in the corner hit this much harder.
const WEAR_PERCENT := 100.0           ## At this toll() (150% damage) you've slowed down all the way...
const WEAR_SLOWEST := 0.8             ## ...to this fraction of your speed.
const COMEBACK_PERCENT := 80.0        ## Kick out (or reverse a hold) with toll() above this (120% damage) to fire up.
const COMEBACK_TIME := 6.0            ## Seconds fired up.
const COMEBACK_BOOST := 1.15          ## Speed and damage while fired up.
const COMEBACK_METER := 35.0
## No-sells: shrug off a strike, stand tall, and the striker staggers for a free hit.
const NO_SELL_FIRED_UP := 0.35        ## Chance per strike while fired up (once per comeback).
const NO_SELL_FRESH_PERCENT := 60.0   ## Giants only no-sell below this toll() (90% on screen).
const NO_SELL_COOLDOWN := 15.0        ## Seconds before anyone can no-sell again.
const NO_SELL_DAMAGE := 0.3           ## A no-sold strike still does this much of its damage.
const NO_SELL_TIME := 0.55            ## Standing tall, chest out.
const NO_SELL_STAGGER := 1.15         ## The striker reels this long (so there's time for a free hit).
const SIT_UP_CHANCE := 0.2            ## The Night Warden sits up after this many knockdowns (face up)...
const SIT_UP_NO_SELL_TIME := 0.7      ## ...staying sat up this long, then he gets up.

## Submissions: heavy in a ground hold, picked by the direction held.
## Neutral does your own hold (see Roster "hold"), which is also stronger.
##  pose/victim - poses for the two of us; at - where we sit, from their feet
##  time - seconds before they tap; damage - % a second; escape - how hard it is to get out
const SUBMISSIONS := {
	"camel_clutch": {"name": "Camel Clutch", "pose": "headlock", "victim": "lie_down", "at": Vector2(-12, -14),
		"time": 4.0, "damage": 2.0, "escape": 1.0},
	"figure_four": {"name": "Figure Four", "pose": "leg_lock", "victim": "lie_up", "at": Vector2(-34, 0),
		"time": 4.5, "damage": 2.5, "escape": 1.15},
	"crossface": {"name": "Crossface", "pose": "kneel_over", "victim": "lie_down", "at": Vector2(-22, -4),
		"time": 3.5, "damage": 1.6, "escape": 0.9},
	"sharpshooter": {"name": "Sharpshooter", "pose": "sharpshoot", "victim": "lie_down", "at": Vector2(-26, 0),
		"time": 4.0, "damage": 2.2, "escape": 1.1},
	"anaconda_vise": {"name": "Arm-Trap Choke", "pose": "kneel_over", "victim": "lie_down", "at": Vector2(-16, -4),
		"time": 3.8, "damage": 2.0, "escape": 1.05},
	"cobra_clutch": {"name": "Drill Clutch", "pose": "headlock", "victim": "kneel_both", "at": Vector2(-18, 0),
		"time": 4.0, "damage": 2.1, "escape": 1.1},
	"ankle_lock": {"name": "Ankle Lock", "pose": "sharpshoot", "victim": "lie_down", "at": Vector2(-28, 0),
		"time": 3.8, "damage": 2.2, "escape": 1.1},
	"scorpion_deathlock": {"name": "Nightlock", "pose": "sharpshoot", "victim": "lie_down", "at": Vector2(-24, 0),
		"time": 4.0, "damage": 2.2, "escape": 1.1},
	"billion_dream": {"name": "Big Spender Sleeper", "pose": "headlock", "victim": "kneel_both", "at": Vector2(-16, 0),
		"time": 4.0, "damage": 2.1, "escape": 1.1},
}
const SIGNATURE_HOLD_BONUS := 1.3     ## Your own hold: more damage and they tap sooner.


# ------------------------------------------------------ meter and finisher

## A move's numbers, from MOVES or SIGNATURES.
## The standard move (or throw) an archetype's own version replaces, or the move itself.
static func base_move(move_name: String) -> String:
	if MOVES.has(move_name):
		return str(MOVES[move_name].get("like", move_name))
	if THROWS.has(move_name):
		return str(THROWS[move_name].get("like", move_name))
	return move_name


## Our extra damage for `move`: its own favorite, or the move it's our version of.
func favorite(move: String) -> float:
	return float(favorites.get(move, favorites.get(base_move(move), 1.0)))


## One of our archetype's perks (Archetypes.ARCHETYPES "traits").
func has_trait(perk: String) -> bool:
	return bool(Archetypes.info(archetype).get("traits", {}).get(perk, false))


## Mid heavy strike on the ground with armor (Giants): light hits don't stop it.
const ARMORED_MOVES := ["lariat", "spear", "uppercut", "stomp", "running_lariat"]
func _armored() -> bool:
	return state == State.ATTACK and has_trait("armor") and is_on_floor() \
			and base_move(current_move) in ARMORED_MOVES and _move_time < float(_move.get("startup", 0.0)) + float(_move.get("active", 0.0))


static func move_data(move_name: String) -> Dictionary:
	if move_name == "finisher_strike":
		return FINISHER_STRIKE
	return SIGNATURES[move_name] if SIGNATURES.has(move_name) else MOVES[move_name]


func set_meter(value: float) -> void:
	var v := clampf(value, 0.0, METER_MAX)
	if v != meter:
		meter = v
		meter_changed.emit(meter)


## Landed our signature: the finisher button throws the finisher strike.
func finisher_ready() -> bool:
	return has_finisher


## Finisher button with a finisher banked: throw the strike. It's spent
## either way; it plays only if the strike connects (see _check_hitbox).
func _try_finisher() -> void:
	has_finisher = false
	finisher_ready_changed.emit(false)
	_start_move("finisher_strike")


## Can our finisher strike start the show on them? Not someone who's already
## in one, pinned, held by someone else or just respawned.
func can_be_finished() -> bool:
	return _invincible_left <= 0.0 and not state in [State.RESPAWNING, State.OUT, State.APRON, State.GRABBED,
			State.FINISHER, State.FINISHED, State.PINNING, State.PINNED, State.SUBMITTING, State.SUBMITTED]


func _start_finisher(target: Wrestler) -> void:
	if has_finisher:
		has_finisher = false
		finisher_ready_changed.emit(false)
	_cinematic_signature = false
	_cinematic_helper = _team_helper(target)
	var show: Dictionary = Finishers.team_show(team_finisher, team_swap) if _cinematic_helper else Finishers.TIMELINES[finisher]
	_start_cinematic(target, show, global_position.y)


## Our signature connected: play it out (signatures.gd). The meter's already spent.
func _start_signature(target: Wrestler) -> void:
	_cinematic_signature = true
	_cinematic_helper = null
	_start_cinematic(target, Signatures.TIMELINES[current_move], _move_floor_y)


## Lock both of us into a timeline (finishers.gd), played from `floor_y`.
func _start_cinematic(target: Wrestler, timeline: Dictionary, floor_y: float) -> void:
	if _held:
		_held = null
	_cinematic = timeline
	_cinematic_time = 0.0
	_cinematic_hit = false
	_cinematic_partner = target
	_cinematic_floor_y = floor_y
	_finisher_ladder = null
	_prelude = ""
	for w in [self, target]:
		w.velocity = Vector2.ZERO
		w.depth_velocity = 0.0
		w.lose_item()
		w.ladder = null
		w._set_lying(false)
		w._clear_buttons()
	target.state = State.FINISHED
	target._holder = null
	state = State.FINISHER
	if _cinematic_helper:
		_bring_in_helper(_cinematic_helper)
	# A finisher out on the floor: one that works the ropes throws them in
	# first, and a dive off the top gets a ladder brought over.
	if not _cinematic_signature and not (_in_ring(self) and _in_ring(target)):
		match Finishers.outside_need(_cinematic):
			"ring":
				if _has_ring():
					_begin_throw_in(target)
					return
			"ladder":
				if _begin_ladder(target):
					return
	_begin_show()


## Lights, camera: the timeline starts playing.
func _begin_show() -> void:
	var target := _cinematic_partner
	var floor_y := _cinematic_floor_y if _prelude == "" else global_position.y  # (After a throw-in we're on the mat.)
	_prelude = ""
	_cinematic_time = 0.0
	if _finisher_ladder and not (is_instance_valid(_finisher_ladder) and _finisher_ladder.is_standing()):
		_finisher_ladder = null  # Knocked over (or gone): do it the usual way.
	facing = 1 if target.global_position.x >= global_position.x else -1
	if _finisher_ladder:
		_cinematic = Finishers.on_ladder(Finishers.TIMELINES[finisher], _finisher_ladder.size().y)
		facing = _ladder_show[1]
	var in_ring := ring != null and absf(floor_y - ring.global_position.y) < 5.0 \
			and ring.inside_ropes(global_position.x, depth)
	var rope_at := float(_cinematic.get("rope", 0.0))
	if in_ring and rope_at != 0.0:
		# This one uses the ropes: work toward whichever side is nearer, so a
		# rope ends up `rope_at` in front of us (or behind, if it's negative).
		var nearer := -1 if global_position.x - ring.rope_left() < ring.rope_right() - global_position.x else 1
		facing = nearer if rope_at > 0.0 else -nearer
	_cinematic_facing = facing
	_cinematic_from = [global_position, target.global_position]
	# Keep the whole show inside the ring: leave room in front (and behind,
	# for run-ups off the ropes).
	_cinematic_anchor = Vector2(global_position.x, floor_y)
	if _finisher_ladder:
		_cinematic_anchor = _ladder_show[0]  # Picked so it all fits on the floor (see _ladder_show_spot()).
		depth = _ladder_show[2]
	elif in_ring and rope_at != 0.0:
		var rope_x := ring.rope_right() if facing * signf(rope_at) > 0.0 else ring.rope_left()
		_cinematic_anchor.x = rope_x - rope_at * facing
	elif ring and absf(floor_y - ring.global_position.y) < 5.0:
		var front := 0.0
		var back := 0.0
		for track in [_cinematic["attacker"], _cinematic["victim"], _cinematic.get("partner", [])]:
			for key in track:
				front = maxf(front, key[1].x + 35.0)
				back = maxf(back, -key[1].x + 35.0)
		var lo := ring.rope_left() + (back if facing == 1 else front)
		var hi := ring.rope_right() - (front if facing == 1 else back)
		_cinematic_anchor.x = clampf(_cinematic_anchor.x, lo, hi)
	if ring and ring.inside_ropes(global_position.x, depth):
		depth = clampf(depth, ring.rope_back() + 40.0, ring.rope_front() - 40.0)
		if _cinematic.get("corner", false):
			depth = ring.rope_back() + 30.0  # Up by the back turnbuckle, where everyone can see.
	_cinematic_from_depth = [depth, target.depth]
	_cinematic_depth = depth
	target.depth = depth  # The whole show happens on our line.
	if _cinematic_helper:
		_cinematic_from.append(_cinematic_helper.global_position)
		_cinematic_from_depth.append(_cinematic_helper.depth)
	_place_cinematic()
	if _cinematic_signature:
		signature_started.emit(signature_name)
	else:
		finisher_started.emit(CustomNames.finisher_text(_cinematic["name"]))


## Standing on the mat, inside the ropes (or in the air above it)?
func _in_ring(w: Wrestler) -> bool:
	return _has_ring() and w.global_position.y <= ring.global_position.y + 5.0 \
			and ring.inside_ropes(w.global_position.x, w.depth)


## Backstage (and out in the street) there's no ring.
func _has_ring() -> bool:
	return ring != null and ring.width > 0.0


func _floor_y() -> float:
	return ringside.global_position.y if ringside else global_position.y


static func _at(w: Wrestler) -> Vector3:
	return Vector3(w.global_position.x, w.global_position.y, w.depth)


static func _put(w: Wrestler, p: Vector3) -> void:
	w.global_position = Vector2(p.x, p.y)
	w.depth = p.z


## Haul them over to the nearest side of the ring, roll them in under the
## ropes and climb in after them. Then the finisher.
func _begin_throw_in(target: Wrestler) -> void:
	var floor_y := _floor_y()
	var half := Vector2(ring.width / 2.0, ring.depth / 2.0)
	var mid := Vector2(ring.global_position.x, ring.depth_center)
	var rel := Vector2(target.global_position.x, target.depth) - mid
	var out: Vector2  # Out of the ring, through the side we use.
	var edge: Vector2
	if absf(rel.x) - half.x > absf(rel.y) - half.y:
		out = Vector2(signf(rel.x) if rel.x != 0.0 else 1.0, 0.0)
		edge = mid + Vector2(out.x * half.x, clampf(rel.y, -half.y + 110.0, half.y - 110.0))
	else:
		out = Vector2(0.0, signf(rel.y) if rel.y != 0.0 else 1.0)
		edge = mid + Vector2(clampf(rel.x, -half.x + 120.0, half.x - 120.0), out.y * half.y)
	var them_out := edge + out * 45.0
	var us_out := them_out + out * 55.0
	var them_in := edge - out * 150.0
	var us_in := them_in + (out * 60.0 if out.x != 0.0 else Vector2(60.0 * (1.0 if them_in.x > mid.x else -1.0), 0.0))
	var mat := ring.global_position.y
	_prelude_from = [_at(self), _at(target)]
	_prelude_to = [Vector3(us_out.x, floor_y, us_out.y), Vector3(them_out.x, floor_y, them_out.y)]
	_prelude_in = [Vector3(us_in.x, mat, us_in.y), Vector3(them_in.x, mat, them_in.y),
			Vector3(edge.x + out.x * 15.0, mat, edge.y + out.y * 15.0)]  # (Where we step up onto the apron.)
	_start_prelude("drag")


## A dive off the top, out on the floor: find room for it, haul them over
## there and get a ladder brought over (main.gd sends the ref). False if
## there's nowhere it fits (or nobody to bring one): do it the usual way.
func _begin_ladder(target: Wrestler) -> bool:
	var show := Finishers.on_ladder(Finishers.TIMELINES[finisher], Item.SIZES[Item.Kind.LADDER].y)
	var perch_x := 0.0
	for key in show["attacker"]:
		if key[2] == "perch":
			perch_x = key[1].x
	var pick := _ladder_show_spot(show, perch_x)
	if pick.is_empty():
		return false
	var floor_y := _floor_y()
	var f: int = pick[1]
	_ladder_show = [Vector2(pick[0], floor_y), f, pick[2]]
	var us: Vector2 = show["attacker"][0][1]
	var them: Vector2 = show["victim"][0][1]
	_prelude_from = [_at(self), _at(target)]
	_prelude_to = [Vector3(pick[0] + us.x * f, floor_y, pick[2]), Vector3(pick[0] + them.x * f, floor_y, pick[2])]
	_prelude_in = []
	_ladder_run = null
	ladder_needed.emit(Vector3(pick[0] + perch_x * f, floor_y, pick[2]))
	if _ladder_run == null:
		return false
	_finisher_ladder = _ladder_run.item
	finisher_call.emit("GET A LADDER!")
	_start_prelude("drag")
	return true


## main.gd: the ladder's on its way (`fetch_it`: no ref, we go and get it).
func ladder_coming(run: LadderRun, fetch_it: bool) -> void:
	_ladder_run = run
	_fetch_ladder = fetch_it


## Where on the floor a ladder finisher fits: [anchor x, facing, depth], the
## nearest spot with room for the whole thing (the ladder too) clear of the
## ring, the barricades and anything standing about. [] if nowhere does.
func _ladder_show_spot(show: Dictionary, perch_x: float) -> Array:
	var w := walls.abs()
	var behind := -perch_x + Item.LADDER_FOOT + 10.0  # (For facing right.)
	var ahead := perch_x + Item.LADDER_FOOT + 10.0
	for track in [show["attacker"], show["victim"]]:
		for key in track:
			behind = maxf(behind, -key[1].x + 35.0)
			ahead = maxf(ahead, key[1].x + 35.0)
	var lines := [clampf(depth, w.position.y + 40.0, w.end.y - 40.0)]
	if _has_ring():
		# Or the strip of floor in front of the ring (or behind it).
		lines.append((ring.depth_center + ring.depth / 2.0 + w.end.y) / 2.0)
		lines.append((ring.depth_center - ring.depth / 2.0 + w.position.y) / 2.0)
	var blocks: Array = []
	for b in _props():
		if b.kind != "roof" and b.global_position.y > _floor_y() - 250.0:
			blocks.append(b)
	if _has_ring():
		blocks.append(ring)
	var best := []
	var best_cost := INF
	for f in [facing, -facing]:
		for z in lines:
			for k in range(-60, 61):
				var x := global_position.x + k * 20.0
				var cost := absf(x - global_position.x) + absf(z - depth) * 1.5 + (0.0 if f == facing else 40.0)
				if cost >= best_cost:
					continue
				var lo := x - (behind if f == 1 else ahead)
				var hi := x + (ahead if f == 1 else behind)
				if _floor_clear(lo, hi, z, w, blocks):
					best = [x, f, z]
					best_cost = cost
	return best


func _floor_clear(lo: float, hi: float, z: float, w: Rect2, blocks: Array) -> bool:
	if lo < w.position.x + 20.0 or hi > w.end.x - 20.0:
		return false
	var x := lo
	while x <= hi + 0.1:
		for b: StageBlock in blocks:
			if b.covers(x, z) or b.covers(x, z - 35.0) or b.covers(x, z + 35.0):
				return false
		x += 15.0
	return true


func _start_prelude(kind: String) -> void:
	_prelude = kind
	_prelude_time = 0.0
	var far := 0.0
	for i in mini(_prelude_from.size(), _prelude_to.size()):
		far = maxf(far, (_prelude_from[i] as Vector3).distance_to(_prelude_to[i]))
	_prelude_len = clampf(far / PRELUDE_DRAG_SPEED, 0.25, 3.0)


## Before the show, for a finisher hit outside (see _start_finisher()).
func _state_prelude(target: Wrestler, delta: float) -> void:
	_prelude_time += delta
	var t := _prelude_time
	match _prelude:
		"drag":
			# By the head, over to where it'll happen.
			var u := clampf(t / _prelude_len, 0.0, 1.0)
			_put(self, _prelude_from[0].lerp(_prelude_to[0], u))
			_put(target, _prelude_from[1].lerp(_prelude_to[1], u))
			pose_override = "headlock"
			target.pose_override = "doubled"
			_face(target)
			if u >= 1.0:
				_prelude = "throw_in" if not _prelude_in.is_empty() else ("fetch" if _fetch_ladder else "wait")
				_prelude_time = 0.0
				if _prelude == "fetch":
					target.pose_override = "lie_up"  # Stay down there.
		"throw_in":
			_throw_in(target, t)
		"wait":
			# Hold on to them while the ref gets it.
			pose_override = "headlock" if fmod(t, 1.6) < 1.1 else "point"
			if t > LADDER_WAIT:
				_ladder_run.finish()
			if _ladder_run.done():
				_begin_show()
		"fetch":
			var before := _at(self)
			_put(self, _ladder_run.step(before, delta))
			facing = _ladder_run.facing
			pose_override = _ladder_run.pose
			if t > LADDER_WAIT:
				_ladder_run.finish()
			if _ladder_run.done():
				_prelude_from = [_at(self), _at(target)]
				_prelude_to[1] = _at(target)
				_start_prelude("return")
		"return":
			# Back over to them; up they get.
			var u := clampf(t / _prelude_len, 0.0, 1.0)
			_put(self, _prelude_from[0].lerp(_prelude_to[0], u))
			pose_override = "run" if u < 1.0 else "idle"
			target.pose_override = "lie_up" if t < _prelude_len - 0.4 else "getup"
			if u >= 1.0 and t >= 0.45:
				_face(target)
				_begin_show()


## Up onto the apron, under the ropes and in; we climb in after them; they get up.
func _throw_in(target: Wrestler, t: float) -> void:
	var mat := ring.global_position.y
	var lift := clampf(t / 0.3, 0.0, 1.0)
	var roll := clampf((t - 0.3) / 0.3, 0.0, 1.0)
	var them: Vector3 = _prelude_to[1]
	if roll <= 0.0:
		them.y = lerpf(them.y, mat - 25.0, sin(lift * PI / 2.0))
		target.pose_override = "carried"
	else:
		them = Vector3(them.x, mat, them.z).lerp(_prelude_in[1], roll)
		them.y = mat - 25.0 * (1.0 - roll)
		target.pose_override = "lie_down" if roll < 1.0 else ("lie_up" if t < 1.25 else ("getup" if t < 1.55 else "hurt"))
	_put(target, them)
	var up := clampf((t - 0.6) / 0.25, 0.0, 1.0)
	var over := clampf((t - 0.85) / 0.35, 0.0, 1.0)
	var us: Vector3 = _prelude_to[0]
	if t < 0.6:
		pose_override = "press_up" if t < 0.3 else "toss"
	elif over <= 0.0:
		us = us.lerp(_prelude_in[2], up)  # Onto the apron...
		us.y = lerpf(_prelude_to[0].y, mat, up)
		pose_override = "climb"
	else:
		us = _prelude_in[2].lerp(_prelude_in[0], over)  # ...and over the top rope.
		us.y -= sin(over * PI) * 105.0
		pose_override = ("rise" if over < 0.5 else "fall") if over < 1.0 else "idle"
	_put(self, us)
	if t >= 0.6:
		_face(target)
	else:
		target.facing = -facing
	if t >= THROW_IN_TIME:
		pose_override = ""
		_begin_show()


func _face(target: Wrestler) -> void:
	if absf(target.global_position.x - global_position.x) > 2.0:
		facing = 1 if target.global_position.x > global_position.x else -1
	target.facing = -facing


func _state_finisher(delta: float) -> void:
	var target := _cinematic_partner
	if target == null or not is_instance_valid(target):
		_end_finisher()
		return
	if _prelude != "":
		_state_prelude(target, delta)
		return
	var before := _cinematic_time
	_cinematic_time += delta
	_place_cinematic()
	for beat in _cinematic.get("beats", []):
		if before < float(beat[0]) and _cinematic_time >= float(beat[0]):
			_finisher_beat(target, float(beat[1]), beat[2] if beat.size() > 2 else "victim")
	for call in _cinematic.get("calls", []):
		if before < float(call[0]) and _cinematic_time >= float(call[0]):
			finisher_call.emit(call[1])
	if not _cinematic_hit and _cinematic_time >= float(_cinematic["impact"]) and _cinematic_signature:
		_cinematic_hit = true
		_signature_impact(target)
	elif not _cinematic_hit and _cinematic_time >= float(_cinematic["impact"]):
		_cinematic_hit = true
		var part := BodyParts.finisher_part("" if _cinematic_helper else finisher)
		var damage := target._hurt(part, float(_cinematic["damage"]) * power * DAMAGE_SCALE)
		target._finished_part = part
		target.percent += damage
		target.percent_changed.emit(target.percent)
		target.got_hit.emit(damage)
		target._bumped_by = self
		target._bumped_left = 3.0
		target.slammed.emit(900.0)
		target._flash_left = 0.15
		set_meter(meter + damage * 0.3)
		finisher_impact.emit(CustomNames.finisher_text(_cinematic["name"]))
		if ring:
			ring.shake_ropes()
	if _cinematic_time >= float(_cinematic["duration"]):
		_end_finisher()


## Our signature lands: its damage, and the finisher's ready.
func _signature_impact(target: Wrestler) -> void:
	var damage := target._hurt(BodyParts.part_of(current_move), float(SIGNATURES[current_move]["damage"]) * _power_now() \
			* float(favorites.get(current_move, 1.0)) * DAMAGE_SCALE)
	target.percent += damage
	target.percent_changed.emit(target.percent)
	target.got_hit.emit(damage)
	target.struck.emit(target._contact_point(self), damage, _cinematic_facing, false)
	target._bumped_by = self
	target._bumped_left = 3.0
	target.slammed.emit(500.0)
	target._flash_left = 0.12
	set_meter(meter + damage * METER_PER_DAMAGE_DEALT)
	target.set_meter(target.meter + damage * METER_PER_DAMAGE_TAKEN)
	has_finisher = true
	signature_landed.emit(signature_name)
	finisher_ready_changed.emit(true)
	if ring:
		ring.shake_ropes()


## Something happens along the way (finishers.gd "beats"): all show, no damage.
func _finisher_beat(target: Wrestler, power: float, kind: String) -> void:
	match kind:
		"victim", "attacker", "partner":
			# A strike: a flash on whoever got hit, at head height on the hitter's side.
			var hit := target if kind == "victim" else self
			if kind == "partner":
				hit = _cinematic_helper if _cinematic_helper else self
			var dir := _cinematic_facing if kind == "victim" else -_cinematic_facing
			hit._flash_left = 0.1
			hit.struck.emit(hit._contact_point(hit) + Vector2(-dir * 14.0, -18.0), power, dir, false)
		"slam":
			target.slammed.emit(power * 40.0)  # Hit the canvas.
		"ropes":
			if _finisher_ladder and is_instance_valid(_finisher_ladder):
				_finisher_ladder.shake = 0.3  # Up on the ladder, not the ropes: it wobbles.
			elif ring:
				ring.shake_ropes()
		"mat", "mat_partner":
			# Tuning up: a stomp or a slap on the canvas. Just the sound, no jolt.
			var who := _cinematic_helper if kind == "mat_partner" and _cinematic_helper else self
			who.mat_tapped.emit(power)
			return
	finisher_beat.emit(power if kind != "ropes" else power * 0.3)


## The timeline we're playing (finishers.gd or signatures.gd), or {} when not in one.
func cinematic() -> Dictionary:
	return _cinematic if state == State.FINISHER else {}


## Doing our signature's show (not the finisher)?
func in_signature() -> bool:
	return state == State.FINISHER and _cinematic_signature


## How far into our finisher we are (seconds), or -1 when not doing one.
func finisher_time() -> float:
	return _cinematic_time if state == State.FINISHER and _prelude == "" else -1.0


## Who's on the receiving end of our finisher.
func finisher_target() -> Wrestler:
	return _cinematic_partner if state == State.FINISHER else null


## Put both of us where the timeline says. For the first moment we slide
## over from wherever we really were, so nobody pops into place.
func _place_cinematic() -> void:
	var t := _cinematic_time
	var blend := smoothstep(0.0, float(_cinematic.get("blend", 0.3)), t)
	var pairs: Array = [[self, "attacker"], [_cinematic_partner, "victim"]]
	if _cinematic_helper and _cinematic_from.size() > 2:
		pairs.append([_cinematic_helper, "partner"])
	for i in pairs.size():
		var pair: Array = pairs[i]
		var w: Wrestler = pair[0]
		var k := Finishers.sample(_cinematic[pair[1]], t)
		var offset: Vector2 = k[0] + Finishers.tremble(_cinematic, pair[1], t)
		var spot := _cinematic_anchor + Vector2(offset.x * _cinematic_facing, offset.y)
		if i == 2:
			# Our partner takes longer to get here: in off the apron (a hop
			# over the top rope), or from across the ring.
			var come := smoothstep(0.0, float(_cinematic.get("partner_blend", 0.6)), t)
			w.global_position = _cinematic_from[i].lerp(spot, come)
			if _helper_from_apron and come < 1.0:
				w.global_position.y -= sin(come * PI) * 70.0
			w.depth = lerpf(_cinematic_from_depth[i], _cinematic_depth + float(k[4]), come)
		else:
			w.global_position = _cinematic_from[i].lerp(spot, blend)
		if i < 2:
			w.depth = lerpf(_cinematic_from_depth[i], _cinematic_depth + float(k[4]), blend)
		w.pose_override = k[1]
		w.carry_rotation = float(k[2]) * TAU * _cinematic_facing
		var faces := -_cinematic_facing if pair[1] == "victim" else _cinematic_facing
		w.facing = -faces if k[3] else faces


func _end_finisher() -> void:
	var target := _cinematic_partner
	_cinematic_partner = null
	_prelude = ""
	if _cinematic_helper:
		_send_back_helper(_cinematic_helper)
		_cinematic_helper = null
	for w in [self, target]:
		if w == null or not is_instance_valid(w):
			continue
		w.pose_override = ""
		w.carry_rotation = 0.0
	state = State.NORMAL
	facing = _cinematic_facing
	if target and is_instance_valid(target) and target.state == State.FINISHED and _cinematic_signature:
		# Back on their feet, out on them, right in front of us: finish them.
		_cinematic_signature = false
		facing = 1 if target.global_position.x >= global_position.x else -1
		target.facing = -facing
		target.velocity = Vector2.ZERO
		target.state = State.DIZZY
		target._stun_left = Signatures.DAZE_TIME
	elif target and is_instance_valid(target) and target.state == State.FINISHED:
		# Left flat on the mat for a long count.
		target.state = State.NORMAL
		target._knock_down(true, Vector2(_cinematic_facing * 60.0, -120.0))
		target._down_left += 1.0
		target._finished_left = FINISHER_PIN_WINDOW


# ------------------------------------------------------ team finishers

## Our tag team partner, if they can come and help with the team finisher on
## `target` right now: both of us in the ring, and them waiting on the apron
## (a Tag Team match) or free and in the ring too (Tornado Tag). Else null.
func _team_helper(target: Wrestler) -> Wrestler:
	var p := team_partner
	if team_finisher == "" or not Finishers.TIMELINES.has(team_finisher) or p == null or not is_instance_valid(p):
		return null
	if not (_in_ring(self) and _in_ring(target)):
		return null
	if p.state == State.APRON and p.partner == self:
		return p
	if p.state in [State.NORMAL, State.RUNNING, State.SHIELD] and p.is_on_floor() and _in_ring(p) and not p.run_in:
		return p
	return null


## Lock our partner into the show with us (we move them, like the victim).
func _bring_in_helper(p: Wrestler) -> void:
	_helper_from_apron = p.state == State.APRON
	p._release_corner_grip()  # (Holding someone in our corner from the apron: let go.)
	p.velocity = Vector2.ZERO
	p.depth_velocity = 0.0
	p.lose_item()
	p.ladder = null
	p._set_lying(false)
	p._clear_buttons()
	p._held = null
	p._cinematic = {}
	p._cinematic_partner = null
	p._cinematic_helper = null
	p._assisting = self
	p.state = State.FINISHER


## The show's over: our partner's their own again. Back out to the apron if
## that's where they came from (it's still our match), else on their feet.
func _send_back_helper(p: Wrestler) -> void:
	if not is_instance_valid(p) or p._assisting != self:
		return
	p._assisting = null
	p.pose_override = ""
	p.carry_rotation = 0.0
	if _helper_from_apron and p.partner == self:
		p.go_to_apron()
	else:
		p.state = State.NORMAL
		p.velocity = Vector2.ZERO
		p.facing = _cinematic_facing


## Helping with a team finisher: if whoever's doing it has stopped (or
## gone), we're free again.
func _check_assist() -> void:
	var leader := _assisting
	if leader == null or not is_instance_valid(leader) or leader.state != State.FINISHER or leader._cinematic_helper != self:
		_assisting = null
		pose_override = ""
		carry_rotation = 0.0
		if partner and is_instance_valid(partner) and partner.state != State.APRON and ring:
			go_to_apron()  # A Tag Team match: we're not the legal man.
		else:
			state = State.NORMAL


## Helping with someone's team finisher right now?
func is_assisting() -> bool:
	return state == State.FINISHER and _assisting != null


## Doing our team's double-team finisher right now?
func in_team_finisher() -> bool:
	return state == State.FINISHER and _cinematic_helper != null


# ------------------------------------------------------ lock-ups

func _start_lockup(target: Wrestler) -> void:
	for w in [self, target]:
		w.state = State.LOCKUP
		w.velocity = Vector2.ZERO
		w.depth_velocity = 0.0
		w._lock_tug = 0.0
		w._lock_time = 0.0
		w._lock_presses = 0
		w._move_connected = true
		w.pose_override = "clinch"
		w._clear_buttons()
	_lock_with = target
	target._lock_with = self
	_lock_lead = true
	target._lock_with = self
	target._lock_lead = false
	target.depth = depth
	target.facing = -facing
	target.global_position = Vector2(global_position.x + facing * LOCKUP_GAP, global_position.y)
	locked_up.emit()


## How hard each of our shoves counts: power, and a little weight behind it.
func lockup_strength() -> float:
	return _power_now() * sqrt(clampf(weight, 0.5, 2.5))


## -1 to 1: who's winning the lock-up, from our side.
func lockup_tug() -> float:
	if state != State.LOCKUP:
		return 0.0
	return _lock_tug if _lock_lead else -_lock_with._lock_tug if _lock_with and is_instance_valid(_lock_with) else 0.0


func _state_lockup(delta: float) -> void:
	var o := _lock_with
	if o == null or not is_instance_valid(o) or o.state != State.LOCKUP or o._lock_with != self:
		# They got knocked out of it (or the match moved on): let go.
		_lock_with = null
		pose_override = ""
		state = State.NORMAL
		return
	if can_act:
		for action in MASH_ACTIONS:
			if _raw_just_pressed(action):
				_lock_presses += 1
				if brain == null:
					break  # One press a frame, however many buttons.
	if not _lock_lead:
		return  # The leader keeps score and moves the both of us.
	_lock_time += delta
	_lock_tug += (_lock_presses * lockup_strength() - o._lock_presses * o.lockup_strength()) * LOCKUP_PUSH
	_lock_presses = 0
	o._lock_presses = 0
	_lock_tug = clampf(_lock_tug, -1.0, 1.0)
	# Shuffle the way the shoving's going (staying inside the ropes).
	var slide := facing * _lock_tug * LOCKUP_SLIDE * delta
	if ring and ring.inside_ropes(global_position.x, depth):
		var lo := ring.rope_left() + 30.0
		var hi := ring.rope_right() - 30.0
		var x0 := global_position.x + slide
		var x1 := x0 + facing * LOCKUP_GAP
		if minf(x0, x1) < lo or maxf(x0, x1) > hi:
			slide = 0.0
	global_position.x += slide
	o.global_position = Vector2(global_position.x + facing * LOCKUP_GAP, global_position.y)
	o.depth = depth
	o.facing = -facing
	if absf(_lock_tug) >= 1.0 or _lock_time >= LOCKUP_TIME:
		var we_win := _lock_tug > 0.0 or (_lock_tug == 0.0 and randf() < 0.5)
		var winner: Wrestler = self if we_win else o
		var loser: Wrestler = o if we_win else self
		for w in [self, o]:
			w._lock_with = null
			w.pose_override = ""
			w.state = State.NORMAL
		winner._start_holding(loser, 0.3)
		winner._fresh_grab = false  # Won fair and square: no reversing it.
		winner._pick_after = INPUT_BUFFER  # (Not the last mash press as a throw.)
		winner._clear_buttons()
		winner.lockup_won.emit()


# ------------------------------------------------------ pins and submissions

## Standing next to an opponent who's flat on the mat?
## The downed opponent next to us we could pin, or null.
func _pin_target() -> Wrestler:
	if not pins_allowed and not submissions_only:
		return null
	for o in foes():
		if o.state == State.KNOCKDOWN and o._down_on_mat and not o.run_in and not o.brawling \
				and absf(o.global_position.x - global_position.x) < PIN_RANGE \
				and absf(o.depth - depth) < HIT_DEPTH * 1.5 \
				and absf(o.global_position.y - global_position.y) < 20.0:
			return o
	return null


## Can we cover `target`? Not in a submission match, and not out on the
## floor when pins only count in the ring (we tell the player so).
func _may_pin(target: Wrestler) -> bool:
	if submissions_only:
		return false
	if pins_in_ring and _has_ring() and not _in_ring(target):
		if brain == null:
			pin_refused.emit()  # (Tell the player why nothing happened.)
		return false
	return true


## Where we kneel for the pin: the cover's chest across theirs, the
## cradle on their folded legs (the poses are drawn to fit from here).
func cover_spot(target: Wrestler) -> Vector2:
	return target.global_position - Vector2(target.facing * (CRADLE_BACK if _cradle else COVER_BACK), 0.0)


func _start_pin(target: Wrestler) -> void:
	_cover_from = global_position
	var lying := target.facing  # Their head points this way; the pin doesn't turn them round.
	_begin_hold(target, State.PINNING, State.PINNED, pin_escape_needed(target))
	target.facing = lying
	# The cover kneels by their head, facing their legs and hooking one. Coming
	# in from their feet, it's sometimes a cradle: rolled up, legs and all.
	_cradle = facing == lying and randf() < CRADLE_CHANCE
	# Dive across them for the cover (see _state_pinning).
	_cover_left = COVER_TIME
	pose_override = "splash"
	target.pose_override = "lie_up"
	pin_started.emit()


## Could we pin `o` right now, as a roll-up? (Pins count here, and both of
## us are in the ring if they only count in the ring.)
func can_roll_up(o: Wrestler) -> bool:
	if not pins_allowed or submissions_only or o.run_in or o.brawling or run_in or brawling:
		return false
	return not (pins_in_ring and _has_ring() and not (_in_ring(o) and _in_ring(self)))


## Someone standing right by us and left open for a roll-up: stunned or
## dizzy, off balance from a whiffed parry or move, taunting, or with their
## back to us. Null if nobody is.
func roll_up_target() -> Wrestler:
	if not is_on_floor() or item:
		return null
	for o in foes():
		if not o.is_on_floor() or o.is_lying() or o.is_tumbling() or o._invincible_left > 0.0 \
				or absf(o.global_position.x - global_position.x) > ROLL_UP_RANGE \
				or absf(o.depth - depth) > HIT_DEPTH or not can_roll_up(o):
			continue
		var whiffed := o.state == State.ATTACK and not o._move_connected and not o._move.is_empty() \
				and o._move_time > float(o._move["startup"]) + float(o._move["active"])
		var side := 1 if global_position.x > o.global_position.x else -1
		var back_turned := o.state in [State.NORMAL, State.RUNNING] and o.facing == -side and not o._whipped
		if o.state in [State.DIZZY, State.PARRY_WHIFF, State.TAUNT, State.HITSTUN] or whiffed or back_turned:
			return o
	return null


## A roll-up (small package): catch them off guard and roll them back onto
## their shoulders, straight into a pin. Easy to kick out of unless they're hurt.
func _start_roll_up(target: Wrestler) -> void:
	var away := 1 if target.global_position.x >= global_position.x else -1
	if target._held:
		target._held = null
	target._holder = null
	target.lose_item()
	target.carry_rotation = 0.0
	target._tumbling = false
	target._whipped = false
	target._stun_left = 0.0
	target.global_position.y = global_position.y
	target._set_lying(true)
	target._down_on_mat = true
	target.down_face_up = true
	_cover_from = global_position
	_begin_hold(target, State.PINNING, State.PINNED, pin_escape_needed(target) * ROLL_UP_ESCAPE)
	target.facing = away  # Rolled back with their head away from us.
	_cradle = true
	_cover_left = COVER_TIME
	pose_override = "splash"
	target.pose_override = "cradled"
	pin_started.emit()
	rolled_up.emit()


## Presses `target` needs to kick out of our pin. CPUs keep the old rate; a
## player needs a lot more as the damage piles up, and far more again right
## after a finisher. An Easy CPU's pins stay as before (early story chapters).
func pin_escape_needed(target: Wrestler) -> float:
	if target.brain or (brain and brain.difficulty == "easy"):
		return PIN_ESCAPE + target.toll() * PIN_ESCAPE_PER_PERCENT
	var needed := PIN_ESCAPE + target.toll() * HUMAN_PIN_ESCAPE_PER_PERCENT
	if target._finished_left > 0.0:
		needed *= FINISHER_PIN_ESCAPE * (1.0 + BodyParts.FINISH_KICK_OUT * BodyParts.worn(target.hurt[target._finished_part]))
	return needed


## Let go of a pin or a hold: they stay down a moment, we get up.
func _let_go(t: Wrestler) -> void:
	_release_hold()
	t.state = State.KNOCKDOWN
	t._down_on_mat = true
	t._down_left = 0.4


## The ref has pulled us apart (rope break).
func ref_broke_hold() -> void:
	if _hold_target and state in [State.PINNING, State.SUBMITTING]:
		_rope_break(_hold_target)


## Take off a pose after a moment (if nothing's changed it since).
func _clear_pose_later(pose: String, seconds: float) -> void:
	get_tree().create_timer(seconds, false).timeout.connect(func():
		if pose_override == pose:
			pose_override = "")


## 0 to 1: how close we are to getting free of whoever's got hold of us
## (grabbed, held down, pinned or in a submission), or -1 if nobody has.
func escape_meter() -> float:
	match state:
		State.GRABBED:
			if _holder and _holder.state == State.HOLDING:
				return 1.0 - _holder.hold_left_ratio()
		State.GROUND_HELD:
			var by := held_by
			var timed := by.hold_progress() if by and by.state == State.GROUND_HOLD else 0.0
			return maxf(escape_ratio(), timed)
		State.PINNED, State.SUBMITTED:
			return escape_ratio()
		State.LOCKUP:
			return (lockup_tug() + 1.0) / 2.0  # Who's winning the shove.
	return -1.0


func _start_submission(target: Wrestler, hold: String = "camel_clutch") -> void:
	current_hold = hold if SUBMISSIONS.has(hold) else "camel_clutch"
	var h: Dictionary = SUBMISSIONS[current_hold]
	# On a part we've worn down: harder to get out of, and quicker to tap.
	var worn := BodyParts.worn(target.hurt[BodyParts.part_of(current_hold)])
	_hold_bonus = 1.0 + BodyParts.HOLD_TAP * worn
	_begin_hold(target, State.SUBMITTING, State.SUBMITTED,
			(SUB_ESCAPE + target.toll() * SUB_ESCAPE_PER_PERCENT) * float(h["escape"]) * (1.0 + BodyParts.HOLD_ESCAPE * worn))
	var at: Vector2 = h["at"]
	global_position = target.global_position + Vector2(at.x * facing, at.y)
	pose_override = h["pose"]
	target.pose_override = h["victim"]
	target._crawl_time = 0.0
	submission_started.emit()
	target.held_in_submission.emit()


## Seconds this submission takes to make them tap.
func sub_time() -> float:
	var t := float(SUBMISSIONS.get(current_hold, SUBMISSIONS["camel_clutch"])["time"]) / _hold_bonus
	return t / SIGNATURE_HOLD_BONUS if current_hold == signature_hold else t


## Display name of the hold we're in (or doing).
func hold_name() -> String:
	return SUBMISSIONS.get(current_hold, SUBMISSIONS["camel_clutch"])["name"]


## Grab someone who's down: kneel over them and keep them on the mat.
## From here, grab again pulls them up into a normal hold (for a throw),
## down + grab covers them, and heavy cranks a submission.
func _start_ground_hold(target: Wrestler) -> void:
	# Whichever end of them we're standing at: their head (they lie with it
	# toward their `facing`) or their legs.
	var side := signf(global_position.x - target.global_position.x)
	if side == 0.0:
		side = -facing
	ground_grip = "head" if side * target.facing > 0.0 else "legs"
	var lying_facing := target.facing
	_begin_hold(target, State.GROUND_HOLD, State.GROUND_HELD,
			GROUND_ESCAPE + target.toll() * GROUND_ESCAPE_PER_PERCENT)
	target.facing = lying_facing  # They stay lying the way they were.
	_ground_hold_left = GROUND_HOLD_TIME + target.toll() * GROUND_HOLD_PER_PERCENT
	_ground_gap = GROUND_HEAD_GAP if ground_grip == "head" else GROUND_LEGS_GAP
	global_position = target.global_position + Vector2(-_ground_gap * facing, 0)
	pose_override = "kneel_over" if ground_grip == "head" else "grab"
	target.pose_override = "lie_up" if target.down_face_up else "lie_down"
	ground_hold_started.emit()


## Walk in a ground hold: drag them across the mat by the head or the legs.
func _drag_on_mat(t: Wrestler, delta: float) -> void:
	var walk := Vector2(_input_dir(), _depth_dir() * DEPTH_SPEED)
	if walk.length() < 0.1:
		return
	var step := walk.normalized() * run_speed * GROUND_DRAG_SPEED * wear_speed() / maxf(t.weight, 0.5) * delta
	var x := global_position.x + step.x
	var z := depth + step.y
	if ring and ring.inside_ropes(global_position.x, depth):
		# Keep the both of us inside the ropes.
		var lo := ring.rope_left() + 22.0 + maxf(0.0, -_ground_gap * facing)
		var hi := ring.rope_right() - 22.0 - maxf(0.0, _ground_gap * facing)
		x = clampf(x, minf(lo, global_position.x), maxf(hi, global_position.x))
		z = clampf(z, ring.rope_back() + 22.0, ring.rope_front() - 22.0)
	t.global_position.x += x - global_position.x
	t.depth = z
	global_position.x = x
	depth = z
	if ground_grip == "legs":
		pose_override = "walk_%d" % (int(_hold_timer * 8.0) % 8) if step.x * facing < 0.0 else "grab"


func _state_ground_hold(delta: float) -> void:
	var t := _hold_target
	if t == null or t.state != State.GROUND_HELD:
		_release_hold()
		return
	_hold_timer += delta
	if t._escape >= t._escape_needed or _hold_timer >= _ground_hold_left:
		# They wriggle free (or we held on too long): they're getting up.
		_release_hold()
		t._set_lying(false)
		t.state = State.GETUP
		t._getup_left = GETUP_TIME
		t._invincible_left = GETUP_TIME
		_stun(0.2, Vector2(-facing * 120.0, 0.0))
		return
	_punch_left -= delta
	if can_act:
		_drag_on_mat(t, delta)
	if _hold_timer < GROUND_HOLD_LOCK or not can_act:
		return
	if _just_pressed("attack") and _punch_left <= 0.0:
		_ground_punch(t)
	elif _just_pressed("grab"):
		var table := t._table_to_lay_on() if _pressed("up") else null
		_release_hold()
		if table:
			t._lay_on_table(table, 0.0)  # Up onto the table: now leg drop them through it.
		elif _pressed("down") and _may_pin(t):
			_start_pin(t)
		else:
			_pull_up(t)
	elif _just_pressed("heavy"):
		var hold: String = {"neutral": signature_hold, "side": "figure_four", "up": "crossface", "down": signature_hold}[_aim()]
		_release_hold()
		_start_submission(t, hold)


## Strike in a ground hold: punch them while they're down. Each one knocks
## them back a bit in their struggle to get free.
func _ground_punch(t: Wrestler) -> void:
	_punch_left = GROUND_PUNCH_TIME
	var damage := t._hurt("legs" if ground_grip == "legs" else "head",
			GROUND_PUNCH_DAMAGE * _power_now() * float(favorites.get("ground_strike", 1.0)))
	t.percent += damage
	t.percent_changed.emit(t.percent)
	t.got_hit.emit(damage)
	t._flash_left = 0.08
	t._escape = maxf(t._escape - GROUND_PUNCH_SETBACK, 0.0)
	t.struck.emit(t.global_position + Vector2(-facing * 10.0, -14.0), damage, facing, false)
	set_meter(meter + damage * METER_PER_DAMAGE_DEALT)
	_hitlag_left = HITLAG
	pose_override = "slam_kneel"
	get_tree().create_timer(0.12, false).timeout.connect(func():
		if state == State.GROUND_HOLD:
			pose_override = "kneel_over")
	ground_strike.emit()


## Our damage multiplier right now (fired up hits harder).
func _power_now() -> float:
	return power * (COMEBACK_BOOST if is_fired_up() else 1.0)


## Is our foot (or hand) on the ropes? Within reach of any of the four, inside the ring.
func near_ropes() -> bool:
	if ring == null or cage or not ring.has_ropes or not ring.inside_ropes(global_position.x, depth):
		return false
	var x := global_position.x
	return x - ring.rope_left() < ROPE_REACH or ring.rope_right() - x < ROPE_REACH \
			or depth - ring.rope_back() < ROPE_REACH or ring.rope_front() - depth < ROPE_REACH


## The ref makes them break it: everyone up (the one on the bottom stays down a moment).
func _rope_break(t: Wrestler) -> void:
	_release_hold()
	t.state = State.KNOCKDOWN
	t._down_on_mat = true
	t._down_left = 0.5
	t.rope_break.emit()
	_stun(0.15, Vector2.ZERO)


## Drag them up off the mat into a normal standing hold.
func _pull_up(target: Wrestler) -> void:
	target._set_lying(false)
	target._down_on_mat = false
	target.global_position = global_position + Vector2(HOLD_DISTANCE * facing, 0)
	_start_holding(target, HOLD_PULLED_UP_BONUS)  # Still groggy from the mat.
	pulled_up.emit()


func _begin_hold(target: Wrestler, my_state: State, their_state: State, needed: float) -> void:
	_hold_target = target
	target.held_by = self
	_hold_timer = 0.0
	_hold_count = 0
	facing = 1 if target.global_position.x >= global_position.x else -1
	velocity = Vector2.ZERO
	target.velocity = Vector2.ZERO
	depth_velocity = 0.0
	target.depth_velocity = 0.0
	depth = target.depth
	target.state = their_state
	target._escape = 0.0
	target._escape_needed = needed
	target._clear_buttons()
	target.facing = facing
	state = my_state


## Being pinned or held: every button press counts toward getting out.
func _mash_out() -> void:
	if not can_act:
		return
	for action in MASH_ACTIONS:
		if _raw_just_pressed(action):
			_escape += 1.0
			if brain == null:
				break  # A player only gets one press a frame, however many buttons they hit.


## 0 to 1: how close they are to kicking out or escaping.
func escape_ratio() -> float:
	return clampf(_escape / _escape_needed, 0.0, 1.0)


## 0 to 1: how far along the pin count or the submission is.
func hold_progress() -> float:
	if state == State.PINNING:
		return clampf(_hold_timer / (PIN_COUNT_TIME * 3.0), 0.0, 1.0)
	if state == State.SUBMITTING:
		return clampf(_hold_timer / sub_time(), 0.0, 1.0)
	if state == State.GROUND_HOLD:
		return clampf(_hold_timer / _ground_hold_left, 0.0, 1.0)
	return 0.0


func _state_pinning(delta: float) -> void:
	var t := _hold_target
	if t == null or t.state != State.PINNED:
		_release_hold()
		return
	if _cover_left > 0.0:
		# Diving onto the cover: across their chest, hooking the leg.
		_cover_left -= delta
		var k := _ease(1.0 - clampf(_cover_left / COVER_TIME, 0.0, 1.0))
		global_position = _cover_from.lerp(cover_spot(t), k) + Vector2(0, -sin(k * PI) * 18.0)
		if k >= 0.75:
			# Down on them: hook the leg (or roll them up).
			facing = t.facing if _cradle else -t.facing
			pose_override = "pin_cradle" if _cradle else "pin_cover"
			t.pose_override = "cradled" if _cradle else "pinned"
		return
	if t._escape >= t._escape_needed:
		# Kick out! Shoulder up, and they throw us off.
		t._check_comeback(self)
		t._finished_left = 0.0
		_release_hold()
		t._set_lying(false)
		t.state = State.GETUP
		t._getup_left = GETUP_TIME
		t._invincible_left = GETUP_TIME
		t.pose_override = "sit_up"
		t._clear_pose_later("sit_up", KICK_OUT_POSE_TIME)
		t.kicked_out.emit()
		_stun(0.35, Vector2(-facing * 160.0, -220.0))
		return
	if can_act and _just_pressed("grab"):
		_let_go(t)  # Changed our mind: get up off them.
		return
	if rope_breaks and t.near_ropes():
		# Foot on the ropes! The ref comes over and breaks it up.
		if referee:
			referee.call_rope_break(self)
		else:
			_rope_break(t)
		return
	if referee and not referee.ready_for(self):
		return  # No count until the ref's down there.
	_hold_timer += delta * pin_speed
	var count := int(_hold_timer / PIN_COUNT_TIME)
	if count > _hold_count:
		_hold_count = count
		pin_count.emit(count)
		t.being_counted.emit(count)
		if count >= 3:
			_release_hold()
			t.state = State.KNOCKDOWN
			t._down_left = 3.0
			last_victim = t
			pin_won.emit()


func _state_submitting(delta: float) -> void:
	var t := _hold_target
	if t == null or t.state != State.SUBMITTED:
		_release_hold()
		return
	if can_act and _just_pressed("grab"):
		_let_go(t)  # Let go of the hold.
		return
	if referee and referee.breaking(self):
		return  # The ref's breaking it up: nothing more happens.
	_hold_timer += delta
	# Drag yourself toward the ropes (we get dragged along).
	if rope_breaks and t.can_act and ring:
		var crawl := Vector2(t._input_dir(), t._depth_dir())
		var h_pose: String = SUBMISSIONS.get(current_hold, SUBMISSIONS["camel_clutch"])["victim"]
		var cycle: Array = CRAWL_CYCLES.get(h_pose, CRAWL_CYCLES["lie_down"])
		if crawl.length() > 0.1:
			# Hand over hand toward the ropes: reach, then drag yourself (and them) after it.
			t._crawl_time += delta
			var frame: String = cycle[int(t._crawl_time / CRAWL_STEP_TIME) % cycle.size()]
			t.pose_override = frame
			var pull := CRAWL_PULL_SPEED if frame.ends_with("pull") or frame == "kneel_both" else CRAWL_REACH_SPEED
			var step := crawl.normalized() * SUB_CRAWL_SPEED * pull * delta
			var x := clampf(t.global_position.x + step.x, ring.rope_left() + 5.0, ring.rope_right() - 5.0)
			var z := clampf(t.depth + step.y, ring.rope_back() + 5.0, ring.rope_front() - 5.0)
			global_position.x += x - t.global_position.x
			depth += z - t.depth
			t.global_position.x = x
			t.depth = z
		elif t._crawl_time > 0.0:
			t._crawl_time = 0.0
			t.pose_override = h_pose  # Stopped crawling: back to lying in the hold.
		if t.near_ropes():
			if referee:
				referee.call_rope_break(self)
			else:
				_rope_break(t)
			return
	# It hurts the whole time.
	var h: Dictionary = SUBMISSIONS.get(current_hold, SUBMISSIONS["camel_clutch"])
	var ache := float(h["damage"]) * (SIGNATURE_HOLD_BONUS if current_hold == signature_hold else 1.0) * _power_now()
	var before := int(t.percent)
	t.percent += t._hurt(BodyParts.part_of(current_hold), ache * delta)
	if int(t.percent) != before:
		t.percent_changed.emit(t.percent)
	if t._escape >= t._escape_needed:
		# They fight out of it and turn it around: we're the one on the mat.
		t._check_comeback(self)
		_release_hold()
		t._set_lying(false)
		t.state = State.NORMAL
		t._invincible_left = 0.4
		t.facing = -facing
		t.reversal.emit()
		t.escaped_submission.emit()
		percent += 6.0
		percent_changed.emit(percent)
		got_hit.emit(6.0)
		_knock_down(true, Vector2(-facing * 180.0, -260.0))
		return
	if _hold_timer >= sub_time() and not (referee and referee.distracted()):  # (Tapping, but the ref's not looking.)
		_release_hold()
		t.state = State.KNOCKDOWN
		t._down_left = 3.0
		t.tapped_out.emit()
		last_victim = t
		submission_won.emit()


## Kicked out or fought out of a hold late in the match: fire up.
func _check_comeback(_from: Wrestler) -> void:
	if toll() < COMEBACK_PERCENT or is_fired_up():
		return
	_fired_up_left = COMEBACK_TIME
	set_meter(meter + COMEBACK_METER)
	comeback.emit()


func is_fired_up() -> bool:
	return _fired_up_left > 0.0


## Someone at ringside (a manager, scripts/manager.gd) gets the crowd behind
## us: fired up now, however hurt we are. False if we already are.
func fire_up() -> bool:
	if is_fired_up() or not is_in_play():
		return false
	_fired_up_left = COMEBACK_TIME
	set_meter(meter + COMEBACK_METER)
	comeback.emit()
	return true


## Hit by someone who isn't in the match (a manager's cheap shot from the
## apron or the floor): the damage, and a stagger away from `from_x`, or
## knocked flat with `down`. False if it can't land right now.
func cheap_shot(damage: float, from_x: float, down := false) -> bool:
	if not (can_be_dazed() or state == State.DIZZY):
		return false
	var dir := 1.0 if global_position.x >= from_x else -1.0
	percent += damage * DAMAGE_SCALE
	percent_changed.emit(percent)
	got_hit.emit(damage)
	struck.emit(global_position + Vector2(-dir * 12.0, -60.0), damage, int(dir), false)
	lose_item()
	if down:
		_knock_down(true, Vector2(dir * 60.0, -120.0))
	else:
		_stun(0.55, Vector2(dir * 160.0, 0.0))
	return true


## Something in the eyes (an extinguisher's spray, a manager's salt): dazed,
## a free shot for whoever's there.
func blind(seconds: float, push := 0.0) -> bool:
	if not can_be_dazed():
		return false
	state = State.DIZZY
	_stun_left = seconds
	velocity.x = push
	lose_item()
	got_hit.emit(0.0)
	return true


## Shrug off `attacker`'s strike? Rare: fired up (once per comeback), or a
## fresh giant. Signatures, weapons and dives always land.
func _try_no_sell(attacker: Wrestler) -> bool:
	if attacker == self or attacker.state != State.ATTACK or _no_sell_cooldown > 0.0:
		return false
	if state != State.NORMAL or not is_on_floor() or is_lying() or _in_corner or _holder or item or attacker.item:
		return false
	if SIGNATURES.has(attacker.current_move) or not attacker.is_on_floor() or attacker._move.get("trip", false):
		return false
	var chance := 0.0
	if is_fired_up():
		chance = NO_SELL_FIRED_UP
	elif toll() < NO_SELL_FRESH_PERCENT:
		chance = no_sell_chance
	if randf() >= chance:
		return false
	_no_sell_cooldown = maxf(NO_SELL_COOLDOWN, _fired_up_left)
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	facing = 1 if attacker.global_position.x > global_position.x else -1
	_start_no_sell(NO_SELL_TIME, "hulk")
	attacker._stun(NO_SELL_STAGGER, Vector2(attacker.facing * -120.0, 0.0))
	return true


## Untouchable for `seconds`, in `pose` for the first `pose_time` of them
## (all of them if it's 0), then carry on.
func _start_no_sell(seconds: float, pose: String, pose_time: float = 0.0) -> void:
	state = State.GETUP
	_getup_left = seconds
	_no_selling = true
	_set_lying(false)
	_invincible_left = maxf(_invincible_left, seconds)
	pose_override = pose
	_clear_pose_later(pose, pose_time if pose_time > 0.0 else seconds)
	no_sold.emit()


## Hurt wrestlers slow down (not while fired up).
func wear_speed() -> float:
	if is_fired_up():
		return COMEBACK_BOOST
	return lerpf(1.0, WEAR_SLOWEST, clampf(toll() / WEAR_PERCENT, 0.0, 1.0)) * BodyParts.limp_speed(hurt["legs"])


func _release_hold() -> void:
	var t := _hold_target
	_hold_target = null
	pose_override = ""
	state = State.NORMAL
	if t and is_instance_valid(t):
		t.pose_override = ""


## Knocked back a little and briefly helpless (thrown off a pin).
func _stun(seconds: float, push: Vector2) -> void:
	state = State.HITSTUN
	_stun_left = seconds
	velocity = push


## A copy of a move or throw with its damage multiplied by our power and `extra`.
func _scaled(move: Dictionary, extra: float) -> Dictionary:
	var mult := _power_now() * extra
	if is_equal_approx(mult, 1.0) or not move.has("damage"):
		return move
	var m := move.duplicate()
	m["damage"] = float(move["damage"]) * mult
	return m


## 0 for an ordinary hit, more the further we've fallen since the top of our
## jump (off a ladder, say) before an air attack lands.
func _high_drop_bonus() -> float:
	if is_on_floor() and not base_move(current_move) in ["elbow_drop", "leg_drop"]:
		return 0.0
	var drop := global_position.y - _air_peak_y
	var bonus := clampf((drop - HIGH_DROP_START) / HIGH_DROP_FULL, 0.0, 1.0) * HIGH_DROP_MAX_BONUS
	if _ladder_dive:
		bonus += LADDER_DIVE_BONUS
	return minf(bonus, HIGH_DROP_MAX_BONUS)


## Shield up. A fresh press (a tap) opens a short parry window first; keep
## holding and it's just a block.
func _start_shield() -> void:
	state = State.SHIELD
	_shield_time = 0.0
	_parry_tapped = false
	_parry_left = 0.0
	# CPUs only parry when their brain means to (see CpuBrain "parry"), not by
	# accident every time they put a block up.
	if not _shield_was_held and (brain == null or brain.parry_tap):
		_parry_left = PARRY_WINDOW
	if brain:
		brain.parry_tap = false


func _state_shield(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_accel * delta)
	_shield_hp -= SHIELD_DRAIN * delta
	_shield_time += delta
	var was_parrying := _parry_left > 0.0
	_parry_left = maxf(_parry_left - delta, 0.0)
	var held := _pressed("shield")
	if not held and was_parrying and _shield_time < PARRY_TAP:
		_parry_tapped = true
	if _shield_hp <= 0.0:
		_break_shield()
	elif not can_act or not is_on_floor():
		state = State.NORMAL
	elif held and (_raw_just_pressed("left") or _raw_just_pressed("right")):
		_start_dodge(1 if _pressed("right") and not _pressed("left") else -1)
	elif held and _raw_just_pressed("down"):
		_start_dodge(0)
	elif not held and _parry_left <= 0.0:
		if _parry_tapped:
			# Tapped for a parry and nothing came: caught off balance.
			state = State.PARRY_WHIFF
			_stun_left = PARRY_RECOVERY
		else:
			state = State.NORMAL


## Shield + a side: roll that way (`dir` -1 or 1). Shield + down: spot
## dodge (`dir` 0). Untouchable for DODGE_INVINCIBLE, then open until it ends.
func _start_dodge(dir: int) -> void:
	state = State.DODGE
	_dodge_dir = dir
	_dodge_time = 0.0
	_parry_left = 0.0
	_parry_tapped = false
	_invincible_left = maxf(_invincible_left, DODGE_INVINCIBLE)
	velocity.x = dir * ROLL_SPEED
	depth_velocity = 0.0
	_flash_left = 0.1
	dodged.emit()


func _state_dodge(delta: float) -> void:
	_dodge_time += delta
	var length := ROLL_TIME if _dodge_dir != 0 else SPOT_DODGE_TIME
	if _dodge_dir != 0:
		# Full speed, then slide to a stop for the open end of the roll.
		velocity.x = _dodge_dir * ROLL_SPEED * clampf(1.0 - (_dodge_time - DODGE_INVINCIBLE) / (length - DODGE_INVINCIBLE), 0.0, 1.0)
	else:
		velocity.x = 0.0
	if _dodge_time >= length or not is_on_floor():
		state = State.NORMAL


## A roll (or spot dodge) in progress? -1 / 1 rolling that way, 0 spot dodging.
func dodge_dir() -> int:
	return _dodge_dir


## Is a parry window open right now? (A tap of shield, see _start_shield().)
func is_parrying() -> bool:
	return state == State.SHIELD and _parry_left > 0.0


## Parried `attacker`'s strike: no damage, they reel, we're free to punish.
func _parry(attacker: Wrestler) -> void:
	_parry_left = 0.0
	_parry_tapped = false
	state = State.NORMAL
	velocity = Vector2.ZERO
	facing = 1 if attacker.global_position.x > global_position.x else -1
	_hitlag_left = HITLAG * 2.0
	_flash_left = 0.1
	set_meter(meter + PARRY_METER)
	attacker._stun(PARRY_STAGGER, Vector2(attacker.facing * -160.0, 0.0))
	attacker._hitlag_left = HITLAG * 2.0
	attacker._clear_buttons()
	struck.emit(_contact_point(attacker), 4.0, attacker.facing, true)
	parried.emit()


# ------------------------------------------------------------------ taunts
# The taunt button: play to the crowd with our own poses (the end of our
# entrance). Wide open the whole time; finish it and the crowd fills a bit
# of meter, unless we only just taunted.

const TAUNT_TIME := 1.4               ## Seconds a taunt takes.
const TAUNT_METER := 12.0             ## Meter for finishing one...
const TAUNT_COOLDOWN := 6.0           ## ...if we haven't taunted in this long.


func _start_taunt() -> void:
	state = State.TAUNT
	_taunt_time = 0.0
	_taunt_poses = []
	var poses: Array = Entrance.entrance_of(character)["poses"]
	var total := 0.0
	for p in poses:
		total += float(p[1])
	var t := 0.0
	for p in poses:  # Their entrance poses, sped up to fit.
		t += float(p[1]) / maxf(total, 0.001) * TAUNT_TIME
		_taunt_poses.append([str(p[0]), t])
	taunted.emit()


func _state_taunt(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_accel * delta)
	depth_velocity = move_toward(depth_velocity, 0.0, ground_accel * delta)
	_taunt_time += delta
	if not is_on_floor():
		state = State.NORMAL
	elif _taunt_time >= TAUNT_TIME:
		if _taunt_cooldown <= 0.0:
			set_meter(meter + TAUNT_METER)
		_taunt_cooldown = TAUNT_COOLDOWN
		state = State.NORMAL


## The pose to show while taunting (a WrestlerView frame name).
func taunt_pose() -> String:
	for p in _taunt_poses:
		if _taunt_time < p[1]:
			return p[0]
	return _taunt_poses[-1][0] if not _taunt_poses.is_empty() else "taunt"


func _state_stunned(delta: float) -> void:
	# Friction on the ground, a little air drag while flying.
	var drag := ground_accel if is_on_floor() else 250.0
	velocity.x = move_toward(velocity.x, 0.0, drag * delta)
	_stun_left -= delta
	_stun_time += delta
	if state == State.HITSTUN and not is_on_floor() and not _air_dodged and _stun_time >= AIR_DODGE_AFTER \
			and _hitlag_left <= 0.0 and _raw_just_pressed("shield"):
		_air_dodge()
		return
	if _stun_left <= 0.0:
		if is_on_floor():
			_tumbling = false  # Never left the ground, so no hard landing.
		_in_corner = false
		state = State.NORMAL


## Knocked up in the air and pressed Shield: twist out of it, untouchable for
## a moment, and come down on your feet (no hard landing). Hold a direction
## to drift that way.
func _air_dodge() -> void:
	_air_dodged = true
	state = State.NORMAL
	_stun_left = 0.0
	_tumbling = false
	_fast_falling = false
	_jumps_left = 0  # (No double jump out of it.)
	_invincible_left = maxf(_invincible_left, AIR_DODGE_INVINCIBLE)
	velocity.x = _input_dir() * AIR_DODGE_DRIFT
	velocity.y = minf(velocity.y, 0.0) * 0.3  # Kill the launch: it was the juggle carrying us up.
	_flash_left = 0.1
	air_dodged.emit()


func _state_holding(delta: float) -> void:
	_held_for += delta
	var airborne := not is_on_floor()
	if not airborne:
		velocity.x = 0.0
	if _held == null or _held.state != State.GRABBED:
		_held = null
		state = State.NORMAL
		return
	# Jumped with them and landed without picking a throw: powerbomb.
	if _hold_jumped and not airborne:
		_start_throw("falling_powerbomb")
		return
	dragging = false
	if not airborne and not _hold_jumped and can_act:
		_drag(delta)
	_held.global_position = global_position + Vector2(HOLD_DISTANCE * facing, -8.0 if airborne else 0.0)
	_held.depth = depth

	# Hold too long (or get mashed out of) and they break free.
	_hold_left -= delta
	if _hold_left <= 0.0:
		_break_hold()
		return
	if not can_act or _held_for < _pick_after:
		return

	# Pick a throw with a button. In the air (after jumping with them):
	if _hold_jumped:
		if _just_pressed("attack"):
			_start_throw("air_suplex")
		elif _just_pressed("heavy"):
			_start_throw("falling_powerbomb")
		elif _just_pressed("grab"):
			_start_throw("air_toss")
		elif _just_pressed("finisher"):
			_start_throw("sky_toss")
		return
	if not airborne and _just_pressed("jump"):
		if not can_lift(_held):
			_lift_failed()  # Try to leap up with a Giant? They don't leave the ground.
			return
		# Leap into the air with them. Pick an air throw on the way up.
		_hold_jumped = true
		velocity = Vector2(facing * 120.0, jump_velocity * 0.9)
		_hold_left += 0.3
		return
	if _just_pressed("attack"):
		_start_throw("superplex" if _corner_hold else "german_suplex")
	elif _just_pressed("heavy"):
		_start_throw("ddt")
	elif _just_pressed("grab"):
		_start_throw("irish_whip")
	elif _just_pressed("finisher"):
		if finisher_ready():
			_start_finisher(_held)
		else:
			_start_throw("gorilla_press")
	elif _just_pressed("shield"):
		_start_throw("hip_toss")


func _start_holding(target: Wrestler, extra := 0.0) -> void:
	_held = target
	state = State.HOLDING
	_hold_jumped = false
	_fresh_grab = false
	_held_for = 0.0
	_pick_after = 0.0
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	_corner_hold = target.in_corner()
	# The more hurt they are, the longer we can hang on (and drag them about).
	# Dazed or dizzy, even longer.
	_hold_left = HOLD_TIME + target.toll() * HOLD_TIME_PER_PERCENT + extra
	if has_trait("strong_grip"):
		_hold_left *= Archetypes.GRIP
	if target.state == State.DIZZY:
		_hold_left += HOLD_DIZZY_BONUS
	_hold_total = _hold_left
	target.become_grabbed(self)


## Walk while holding someone: drag them along, slowly (slower still if
## they're heavy). Inside the ring they can't be dragged through the ropes.
func _drag(delta: float) -> void:
	var speed := run_speed * DRAG_SPEED * wear_speed() / maxf(_held.weight, 0.5)
	var dir := _input_dir()
	velocity.x = dir * speed
	var dz := _depth_dir() * speed * DEPTH_SPEED * delta
	if ring and ring.inside_ropes(global_position.x, depth):
		var held_x := global_position.x + HOLD_DISTANCE * facing + velocity.x * delta
		if held_x > ring.rope_right() - 22.0 or held_x < ring.rope_left() + 22.0:
			velocity.x = 0.0
		depth = clampf(depth + dz, ring.rope_back() + 22.0, ring.rope_front() - 22.0) if absf(dz) > 0.0 else depth
	else:
		depth += dz
	depth_velocity = 0.0
	dragging = dir != 0.0 or dz != 0.0


## 0 to 1: how much longer we can keep hold of them.
func hold_left_ratio() -> float:
	return clampf(_hold_left / maxf(_hold_total, 0.01), 0.0, 1.0) if state == State.HOLDING else 0.0


## Can we pick `who` up off the mat? Not a Giant, unless we're one (or a Powerhouse).
func can_lift(who: Wrestler) -> bool:
	return who == null or not who.has_trait("too_big") or has_trait("lifts_anyone")


## Tried to lift a Giant: they don't budge, and shove us off.
func _lift_failed() -> void:
	_break_hold()
	_stun_left = Archetypes.LIFT_FAIL_STAGGER
	lift_failed.emit()


func _break_hold() -> void:
	# Both wrestlers stumble apart.
	if _held:
		_held.get_knocked_loose(facing)
	_held = null
	state = State.HITSTUN
	_stun_left = 0.25
	velocity.x = -facing * 250.0


func _start_throw(throw_name: String) -> void:
	throw_name = Archetypes.version(archetype, throw_name)  # A Bruiser's DDT is a piledriver...
	if not can_lift(_held) and throw_name in Archetypes.LIFTS:
		_lift_failed()
		return
	_throw = THROWS[throw_name]
	current_throw = throw_name
	_throw_time = 0.0
	_throw_released = false
	_hold_jumped = false
	state = State.THROWING
	throw_reversible = true
	if _held:
		_held._rev_spent = false  # A new throw: a new guess.
	_whip_corner = float(_digital_y()) if throw_name == "irish_whip" else 0.0
	_whip_x = _digital_x() if throw_name == "irish_whip" else 0
	_aim_throw(throw_name)
	if throw_name == "superplex":
		velocity.y = jump_velocity * 0.7  # Up onto the turnbuckle with them...
	if _throw.has("until_landing"):
		velocity.y = maxf(velocity.y, 150.0)  # Drive them down.
	if _held and REVERSALS.has(base_move(throw_name)):
		_held.reversal_chance.emit()


## 8 ways: the stick held as a throw starts picks where it lands. We turn
## (or pivot) with them first if we have to: round to face that way for
## the throws that land in front, our back to it for the suplexes.
func _aim_throw(throw_name: String) -> void:
	throw_aim = Vector2.ZERO
	_turn_left = 0.0
	_throw_front = Vector2(facing, 0)
	if throw_name in UNAIMED_THROWS:
		return
	var stick := Vector2(_digital_x(), _digital_y())
	if stick == Vector2.ZERO:
		return
	throw_aim = stick.normalized()
	var front := throw_aim * (-1.0 if _throw["arc"] in BEHIND_ARCS else 1.0)
	var from := Vector2(facing, 0).angle()
	var by := wrapf(front.angle() - from, -PI, PI)
	if absf(absf(by) - PI) < 0.01:
		# Right round: swing them past the front of us (toward the camera), so you see it.
		by = PI if sin(from + PI / 2.0) > 0.0 else -PI
	_throw_front = front
	if front.x != 0.0 and (not is_on_floor() or _throw.has("until_landing")):
		facing = int(signf(front.x))  # In the air there's no time: just twist.
	elif absf(by) > 0.2 and _held:
		_turn_from = from
		_turn_by = by
		_turn_time = maxf(THROW_TURN_TIME * absf(by) / PI, THROW_TURN_MIN)
		_turn_left = _turn_time
	elif front.x != 0.0:
		facing = int(signf(front.x))


## Where the held opponent goes for a carry offset (which is written as if
## we threw straight ahead along `facing`): turned to the way this throw faces.
func _aimed_spot(offset: Vector2) -> Array:
	if throw_aim == Vector2.ZERO:
		return [global_position + offset, depth]
	var ahead := offset.x * facing
	return _inside_ropes(Vector2(global_position.x + ahead * _throw_front.x, global_position.y + offset.y),
			depth + ahead * _throw_front.y)


## In the ring, an aimed throw keeps them inside the ropes (not on the apron).
func _inside_ropes(at: Vector2, z: float) -> Array:
	if ring and ring.inside_ropes(global_position.x, depth):
		at.x = clampf(at.x, ring.rope_left() + 22.0, ring.rope_right() - 22.0)
		z = clampf(z, ring.rope_back() + 22.0, ring.rope_front() - 22.0)
	return [at, z]


## Turning round with them before an aimed throw: they swing round us.
func _turn_with_held(delta: float) -> void:
	_turn_left -= delta
	var a := _turn_from + _turn_by * _ease(clampf(1.0 - _turn_left / _turn_time, 0.0, 1.0))
	var side := Vector2.from_angle(a)
	if absf(side.x) > 0.15:
		facing = int(signf(side.x))
	if _turn_left <= 0.0:
		facing = int(signf(_throw_front.x)) if _throw_front.x != 0.0 else facing
	if _held:
		var spot := _inside_ropes(global_position + Vector2(side.x * HOLD_DISTANCE, 0.0), depth + side.y * HOLD_DISTANCE)
		_held.global_position = spot[0]
		_held.depth = spot[1]
		_held.facing = -facing


## Is this throw turning round before it happens?
func is_turning_throw() -> bool:
	return state == State.THROWING and _turn_left > 0.0


func _state_throwing(delta: float) -> void:
	velocity.x = 0.0
	if _turn_left > 0.0:
		_turn_with_held(delta)
		return
	_throw_time += delta
	var duration: float = _throw["duration"]

	if not _throw_released:
		var until_landing: bool = _throw.get("until_landing", false)
		if _held:
			var t := clampf(_throw_time / duration, 0.0, 1.0)
			var spot := _aimed_spot(_carry_offset(t))
			_held.global_position = spot[0]
			_held.depth = spot[1] + carry_depth(_throw["arc"], t)
		var done := _throw_time >= duration
		if until_landing:
			# Air slams land when we do (or after a while, if we never land).
			done = (is_on_floor() and _throw_time >= 0.15) or _throw_time >= 1.5
		if done:
			# Slam done: launch them using the same rules as a strike.
			_throw_released = true
			if until_landing:
				_throw_time = duration  # So the recovery and poses line up.
				if _held:
					var spot := _aimed_spot(Vector2(HOLD_DISTANCE * facing, 0))
					_held.global_position = spot[0]
					_held.depth = spot[1]
			if _held:
				var target := _held
				_held = null
				var thrown := _scaled(_throw, float(favorites.get(current_throw,
						favorites.get(base_move(current_throw), favorites.get("throws", 1.0)))))
				if _throw.has("whip"):
					# 8 ways: the stick picks it. Diagonals go into that corner, straight
					# up or down into the back or front ropes, and nothing is straight ahead.
					if _whip_x == 0 and _whip_corner != 0.0:
						target.get_whipped(thrown, facing, 0.0, _whip_corner)
					else:
						target.get_whipped(thrown, _whip_x if _whip_x != 0 else facing, _whip_corner)
				elif _throw.has("knockdown"):
					target.get_slammed(thrown, self)
					_hitlag_left = HITLAG * 2.0
				else:
					if target.receive_hit(thrown, self, true) and throw_aim != Vector2.ZERO:
						_aim_launch(target, float(thrown.get("angle", 0.0)))
					_hitlag_left = HITLAG * 2.0
	elif _throw_time >= duration + float(_throw.get("recovery", THROW_RECOVERY)):
		state = State.NORMAL


## An aimed toss: send them flying the way the stick pointed (just as hard).
func _aim_launch(target: Wrestler, angle_deg: float) -> void:
	var ahead := signf(cos(deg_to_rad(angle_deg)))
	if absf(cos(deg_to_rad(angle_deg))) < 0.2:
		return  # Straight up (the sky toss): nowhere to aim.
	var speed := Vector2(target.velocity.x, target.depth_velocity).length()
	var way := _throw_front * ahead
	target.velocity.x = way.x * speed
	target.depth_velocity = way.y * speed


## Where the held opponent is during a throw. t goes from 0 to 1.
## This is the "animation" for throws; swap it for real animations later.
func _carry_offset(t: float) -> Vector2:
	var pose := carry_pose(_throw["arc"], t, facing)
	_held.carry_rotation = pose[1]
	if _throw["arc"] == "tornado":
		# Swung round and round us: they turn as they go.
		var spin := TORNADO_TURNS * TAU * _ease(clampf((t - 0.12) / 0.6, 0.0, 1.0))
		_held.facing = -facing if cos(spin) >= 0.0 else facing
	return pose[0]


## How far in front of (+) or behind (-) us in depth the held opponent is,
## for the throws that swing them round (the tornado DDT).
static func carry_depth(arc: String, t: float) -> float:
	if arc != "tornado":
		return 0.0
	var spin := TORNADO_TURNS * TAU * _ease(clampf((t - 0.12) / 0.6, 0.0, 1.0))
	return sin(spin) * HOLD_DISTANCE * 0.8 if t < 0.72 else 0.0


const TORNADO_TURNS := 2.0  ## Times the tornado DDT swings them round before the spike.


## The held opponent's [offset, rotation] at `t` through a throw with this
## arc. Static so the pause menu's move list can play throws on its own.
static func carry_pose(arc: String, t: float, facing: int) -> Array:
	var rot := 0.0
	match arc:
		"over":  # Suplex: waist lock, hoist them up over our head, bridge back.
			var a := PI * _ease(clampf((t - 0.2) / 0.8, 0.0, 1.0))
			rot = -a * facing
			return [Vector2(cos(a) * HOLD_DISTANCE * facing, -sin(a) * 85.0), rot]
		"press":  # Gorilla press: grab, hoist overhead, hold it, drop them in front.
			if t < 0.2:
				return [Vector2(HOLD_DISTANCE * facing, 0), rot]
			if t < 0.75:
				var u := _ease(clampf((t - 0.2) / 0.45, 0.0, 1.0))
				rot = u * PI * 0.5 * facing
				return [Vector2(lerpf(HOLD_DISTANCE, 0.0, u) * facing, -85.0 * u), rot]
			var v := (t - 0.75) / 0.25
			rot = PI * 0.5 * facing
			return [Vector2(lerpf(0.0, HOLD_DISTANCE * 1.4, v) * facing, lerpf(-85.0, 0.0, v * v)), rot]
		"slam":  # DDT: bend them into a headlock, then fall back and spike them.
			if t < 0.4:
				rot = _ease(t / 0.4) * PI * 0.35 * facing
				return [Vector2(40.0 * facing, 0), rot]
			var w := _ease((t - 0.4) / 0.6)
			rot = lerpf(0.35, 1.0, w) * PI * facing
			return [Vector2(lerpf(40.0, HOLD_DISTANCE, w) * facing, -sin(w * PI) * 45.0), rot]
		"powerbomb":  # Lift them onto our shoulders, upside down, for the drop.
			var p := _ease(t)
			rot = lerpf(0.0, 0.8, p) * PI * facing
			return [Vector2(lerpf(HOLD_DISTANCE, 12.0, p) * facing, lerpf(-8.0, -80.0, p)), rot]
		"up":  # Sky toss: raise them overhead and shove them skyward.
			var q := _ease(t)
			return [Vector2(lerpf(HOLD_DISTANCE, 10.0, q) * facing, lerpf(-8.0, -95.0, q)), rot]
		"superplex":  # Up on the top rope with them, then over our head and down.
			var a := PI * _ease(clampf((t - 0.35) / 0.65, 0.0, 1.0))
			rot = -a * facing
			var lift := _ease(clampf(t / 0.35, 0.0, 1.0)) * 40.0
			return [Vector2(cos(a) * HOLD_DISTANCE * facing, -lift - sin(a) * 110.0), rot]
		# The archetypes' own throws (Archetypes.ARCHETYPES).
		"tornado":  # Tornado DDT: headlock, swing them round us twice, then spike them.
			if t < 0.12:
				return [Vector2(40.0 * facing, 0), _ease(t / 0.12) * PI * 0.15 * facing]
			if t < 0.72:
				var spin := TORNADO_TURNS * TAU * _ease((t - 0.12) / 0.6)
				var lift := sin((t - 0.12) / 0.6 * PI) * 35.0  # Off their feet as they fly round.
				# Feet swinging out as they go round, leaning into the turn.
				return [Vector2(cos(spin) * 44.0 * facing, -lift), (0.15 + 0.25 * absf(sin(spin))) * PI * signf(cos(spin)) * facing]
			var w := _ease((t - 0.72) / 0.28)
			return [Vector2(lerpf(40.0, HOLD_DISTANCE, w) * facing, -sin(w * PI) * 50.0), lerpf(0.15, 1.0, w) * PI * facing]
		"nelson":  # Dragon suplex: full nelson, straight up off the mat, then a tight bridge over.
			if t < 0.35:
				var r := _ease(t / 0.35)
				return [Vector2(lerpf(HOLD_DISTANCE, 26.0, r) * facing, -40.0 * r), -0.15 * PI * r * facing]
			var a := lerpf(0.15, 1.15, _ease((t - 0.35) / 0.65)) * PI
			return [Vector2(cos(a) * 34.0 * facing, -40.0 - sin(a) * 60.0 + maxf(0.0, a - PI) * 90.0), -a * facing]
		"brainbuster":  # Up upside down, held straight up a moment, then dropped back on the head.
			if t < 0.35:
				var r := _ease(t / 0.35)
				return [Vector2(lerpf(HOLD_DISTANCE, 6.0, r) * facing, -105.0 * r), -PI * r * facing]
			if t < 0.65:
				var hang := sin((t - 0.35) / 0.3 * TAU) * 4.0  # Hold it... they wobble.
				return [Vector2(6.0 * facing, -105.0 + hang), -PI * facing]
			var d := _ease((t - 0.65) / 0.35)
			return [Vector2(lerpf(6.0, -38.0, d) * facing, lerpf(-105.0, -20.0, d)), -lerpf(1.0, 1.05, d) * PI * facing]
		"piledriver":  # Flipped upside down in front, head between our knees, then we sit out.
			if t < 0.45:
				var r := _ease(t / 0.45)
				return [Vector2(lerpf(HOLD_DISTANCE, 24.0, r) * facing, -sin(r * PI) * 40.0 - 30.0 * r), PI * r * facing]
			if t < 0.7:
				return [Vector2(24.0 * facing, -30.0), PI * facing]
			var d := _ease((t - 0.7) / 0.3)
			return [Vector2(24.0 * facing, lerpf(-30.0, 0.0, d)), PI * facing]  # Head first into the mat.
		"military":  # Military press: up at arm's length, pressed up and down twice, dropped.
			if t < 0.25:
				var r := _ease(t / 0.25)
				return [Vector2(lerpf(HOLD_DISTANCE, 0.0, r) * facing, -100.0 * r), r * PI * 0.5 * facing]
			if t < 0.8:
				var pump := (1.0 - cos((t - 0.25) / 0.55 * TAU * 2.0)) * 0.5  # Two reps.
				return [Vector2(0, -100.0 + pump * 30.0), PI * 0.5 * facing]
			var v := (t - 0.8) / 0.2
			return [Vector2(lerpf(0.0, HOLD_DISTANCE * 1.4, v) * facing, lerpf(-100.0, 0.0, v * v)), PI * 0.5 * facing]
		"bomb":  # Powerbomb: up onto our shoulders, sat there a beat, then down flat on their back.
			if t < 0.45:
				var r := _ease(t / 0.45)
				return [Vector2(lerpf(HOLD_DISTANCE, 10.0, r) * facing, -85.0 * r), lerpf(0.0, 0.85, r) * PI * facing]
			if t < 0.65:
				return [Vector2(10.0 * facing, -85.0), 0.85 * PI * facing]
			var d := _ease((t - 0.65) / 0.35)
			return [Vector2(lerpf(10.0, 52.0, d) * facing, lerpf(-85.0, 0.0, d * d)), lerpf(0.85, 0.5, d) * PI * facing]
		"choke":  # Chokeslam: by the throat, lifted way up in front, legs dangling, then down.
			if t < 0.4:
				var r := _ease(t / 0.4)
				return [Vector2(HOLD_DISTANCE * facing, -100.0 * r), 0.0]
			if t < 0.6:
				return [Vector2(HOLD_DISTANCE * facing, -100.0 + sin((t - 0.4) / 0.2 * PI) * -8.0), 0.0]
			var d := (t - 0.6) / 0.4
			return [Vector2(lerpf(HOLD_DISTANCE, 56.0, d) * facing, lerpf(-100.0, 0.0, d * d)), d * PI * 0.5 * -facing]
		"whip":  # Irish whip: a quick spin to line them up with the ropes.
			rot = 0.0
			return [Vector2(HOLD_DISTANCE * facing * (1.0 + t * 0.4), 0), rot]
		_:  # "toss": load them onto our hip, then swing them over in front.
			if t < 0.35:
				return [Vector2(HOLD_DISTANCE * facing, -10.0 * t / 0.35), rot]
			var k := _ease((t - 0.35) / 0.65)
			rot = k * PI * 0.5 * facing
			return [Vector2(lerpf(HOLD_DISTANCE, 75.0, k) * facing, -10.0 - sin(k * PI) * 60.0), rot]


## Smooth start and stop (0 to 1), so throws don't move at a constant speed.
static func _ease(x: float) -> float:
	return x * x * (3.0 - 2.0 * x)


## How far through the current throw we are: 0 to 1 during the throw,
## over 1 during the recovery. The 3D view uses this to pick poses.
func throw_progress() -> float:
	if state != State.THROWING:
		return 0.0
	var t := _throw_time / float(_throw["duration"])
	return minf(t, 0.99) if not _throw_released else t


func is_being_thrown() -> bool:
	return state == State.GRABBED and _holder != null and _holder.state == State.THROWING


func _state_grabbed() -> void:
	velocity = Vector2.ZERO
	if _holder == null or not (_holder.state == State.HOLDING or _holder.state == State.THROWING):
		_holder = null
		carry_rotation = 0.0
		state = State.NORMAL
		return
	# Press the same button they did, right as they do it: reversed.
	var want := reversal_button()
	if want != "" and _rev_press != "":
		_rev_spent = true  # Right or wrong, that was the guess.
		if _rev_press == want and (brain != null or _rev_gap >= REVERSAL_MASH_GAP):
			_reverse(_holder)
			return
	# Mash any button to escape before the throw starts.
	if _holder.state == State.HOLDING:
		for action in MASH_ACTIONS:
			if _just_pressed(action):
				_holder._hold_left -= MASH_POWER


## The button that would reverse what our holder is doing right now: "grab"
## just after they grab us, or the button that picked their throw just as it
## starts. "" when there's nothing to reverse (or we've had our guess).
func reversal_button() -> String:
	if state != State.GRABBED or _holder == null or _rev_spent:
		return ""
	var h := _holder
	var wide := Archetypes.COUNTER_WINDOW if has_trait("counters") else 1.0  # Technicians see it coming.
	if h.state == State.HOLDING and h._fresh_grab and h._held_for <= GRAB_REVERSAL_WINDOW * wide:
		return "grab"
	var base := base_move(h.current_throw)
	if h.state == State.THROWING and h.throw_reversible and not h._throw_released and REVERSALS.has(base):
		if h._throw_time <= minf(REVERSAL_WINDOW * wide, float(h._throw["duration"]) * REVERSAL_WINDOW_SHARE):
			return REVERSALS[base][0]
	return ""


## Turn it around: we're holding them now, and if they'd started a throw,
## we do one to them instead.
func _reverse(h: Wrestler) -> void:
	var counter := ""
	if h.state == State.THROWING:
		counter = REVERSALS[base_move(h.current_throw)][1]
	h._held = null
	h._fresh_grab = false
	h.current_throw = ""
	h.velocity = Vector2.ZERO
	h.state = State.NORMAL
	_holder = null
	carry_rotation = 0.0
	velocity = Vector2.ZERO
	facing = -h.facing
	global_position = h.global_position + Vector2(HOLD_DISTANCE * h.facing, 0.0)
	depth = h.depth
	_clear_buttons()  # Or the press that reversed it would pick a throw too.
	_check_comeback(h)
	set_meter(meter + REVERSAL_METER)
	h._rev_spent = true
	if _pressed("down") and can_roll_up(h):
		# Holding Down as we turn it around: roll them up out of it.
		reversal.emit()
		_start_roll_up(h)
		return
	_start_holding(h)
	_pick_after = INPUT_BUFFER + 0.05  # The grab that reversed it isn't a whip as well.
	h._rev_spent = true  # No reversing the reversal.
	if counter != "":
		_start_throw(counter)
		throw_reversible = false
	reversal.emit()


# ------------------------------------------- called by the other wrestler

## Apply a strike or throw from `attacker`. Returns true if it connected.
func receive_hit(move: Dictionary, attacker: Wrestler, is_throw: bool = false) -> bool:
	if state == State.RESPAWNING or state == State.OUT or state == State.APRON or _invincible_left > 0.0:
		return false
	if state == State.GRABBED and not is_throw:
		return false
	if state == State.LOCKUP:
		pose_override = ""  # Hit out of the lock-up (they'll let go: see _state_lockup).
	if (break_ups or attacker.brawling) and state in [State.PINNING, State.SUBMITTING, State.GROUND_HOLD] and _hold_target \
			and attacker != _hold_target:
		# A third wrestler breaks it up: we're off them, and we take the hit.
		var t := _hold_target
		_let_go(t)
		t._down_left = 1.0
		hold_broken_up.emit(attacker)
	if state in [State.FINISHER, State.FINISHED, State.PINNING, State.PINNED, State.SUBMITTING, State.SUBMITTED,
			State.GROUND_HOLD, State.GROUND_HELD]:
		return false  # Nothing interrupts a finisher (or a pin, or a hold).

	var damage: float = float(move["damage"]) * DAMAGE_SCALE
	last_hit_was_combo = state == State.HITSTUN or state == State.KNOCKDOWN or state == State.DIZZY
	if is_parrying() and not is_throw and attacker != self and attacker.state == State.ATTACK \
			and attacker.current_move != "finisher_strike":
		# Parried (finishers can't be: they go straight through a shield).
		_parry(attacker)
		return false
	if state == State.SHIELD and not is_throw:
		# Blocked: no percent, the shield takes the damage instead.
		_shield_hp -= damage * 1.5
		velocity.x = signf(global_position.x - attacker.global_position.x) * 220.0
		_hitlag_left = HITLAG
		struck.emit(_contact_point(attacker), damage, attacker.facing, true)
		if _shield_hp <= 0.0:
			_break_shield()
		return true

	if not is_throw and attacker != self and _armored() and damage <= Archetypes.ARMOR_DAMAGE:
		# A Giant mid-lariat: the jab bounces off and the lariat keeps coming.
		damage *= Archetypes.ARMOR_TAKEN
		percent += damage
		percent_changed.emit(percent)
		got_hit.emit(damage)
		struck.emit(_contact_point(attacker), damage, attacker.facing, false)
		attacker.move_landed.emit(attacker.current_move, damage)
		_flash_left = 0.12
		return true

	if not is_throw and _try_no_sell(attacker):
		damage *= NO_SELL_DAMAGE
		percent += damage
		percent_changed.emit(percent)
		got_hit.emit(damage)
		struck.emit(_contact_point(attacker), damage, attacker.facing, false)
		attacker.move_landed.emit(attacker.current_move, damage)
		return true

	if attacker != self:
		damage = _hurt(BodyParts.part_of(attacker.current_throw if is_throw else attacker.current_move), damage)
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	struck.emit(_contact_point(attacker), damage, attacker.facing if attacker != self else facing, false)
	if attacker != self:
		attacker.move_landed.emit(attacker.current_throw if is_throw else attacker.current_move, damage)
	set_meter(meter + damage * METER_PER_DAMAGE_TAKEN)
	if attacker != self:
		attacker.set_meter(attacker.meter + damage * METER_PER_DAMAGE_DEALT)
	lose_item()  # Getting hit makes you drop your chair.
	if attacker != self:
		_bumped_by = attacker
		_bumped_left = 3.0
	ladder = null
	cage_wall = Vector2.ZERO  # Knocked off the cage (or the shed)...
	cage_over = 0.0
	shed_wall = Vector2.ZERO
	shed_over = 0.0
	door_time = 0.0           # ...or away from the door.
	_reaching = false
	briefcase_pull = 0.0  # Knocked off: start pulling again from scratch.
	_clear_buttons()  # Don't fire something you pressed before you got hit.

	# Laid out on a table: a leg drop, an elbow drop or a dive puts us through it.
	if _laid_on and is_lying() and attacker != self and not (_laid_on is StageBlock and (_laid_on as StageBlock).kind == "casket") \
			and (base_move(attacker.current_move) in ["elbow_drop", "leg_drop"] or not attacker.is_on_floor()):
		_through_laid_table()
		return true

	# The core Smash formula: more percent = more knockback.
	var knockback: float = (float(move["base_knockback"])
			+ toll() * float(move["knockback_growth"])) / weight
	var angle := deg_to_rad(float(move["angle"]))
	velocity = Vector2(cos(angle) * attacker.facing, -sin(angle)) * knockback
	# Hit from a little in front or behind? The launch leans that way too,
	# so you can send someone over the front or back ropes.
	var lean := atan2(depth - attacker.depth, maxf(absf(global_position.x - attacker.global_position.x), 60.0))
	if attacker != self and not is_throw:
		lean = clampf(lean + attacker._depth_dir() * AIM_LEAN, -0.8, 0.8)
	depth_velocity = absf(velocity.x) * sin(lean)
	velocity.x *= cos(lean)
	if is_on_floor() and velocity.y > 0.0:
		velocity.y *= -0.6  # Spiked into the floor: bounce off it.

	if move.get("trip", false) and not is_lying():
		# Swept off your feet: straight onto your back.
		facing = -attacker.facing
		_holder = null
		_whipped = false
		_flash_left = 0.12
		_hitlag_left = HITLAG
		_knock_down(true, Vector2(attacker.facing * 60.0, -180.0))
		return true

	state = State.HITSTUN
	_set_lying(false)
	_tumbling = knockback >= TUMBLE_KNOCKBACK
	_stun_left = 0.1 + knockback * 0.0005  # Bigger hits stun longer.
	_stun_time = 0.0
	if has_trait("shake_off"):
		_stun_left *= Archetypes.SHAKE_OFF  # Bruisers shake it off.
	_stun_left *= 1.0 + BodyParts.HEAD_STUN * BodyParts.worn(hurt["head"])  # Rung bell: slower to shake it off.
	_hitlag_left = HITLAG + damage * HITLAG_PER_DAMAGE
	_flash_left = 0.12
	_fast_falling = false
	_whipped = false
	_holder = null
	carry_rotation = 0.0
	return true


## Where `attacker`'s hitbox meets our body: the middle of the overlap (or
## the closest point on us, for throws and anything without a live hitbox).
func _contact_point(attacker: Wrestler) -> Vector2:
	var body := Rect2(hurtbox_shape.position - (hurtbox_shape.shape as RectangleShape2D).size / 2.0,
			(hurtbox_shape.shape as RectangleShape2D).size)
	body.position += global_position
	if attacker != self and attacker.state == State.ATTACK and not attacker._move.is_empty():
		var hit := attacker.hitbox_rect()
		hit.position += attacker.global_position
		var overlap := body.intersection(hit)
		if overlap.has_area():
			return overlap.get_center()
		return Vector2(clampf(hit.get_center().x, body.position.x, body.end.x),
				clampf(hit.get_center().y, body.position.y, body.end.y))
	return body.get_center()


## A slam (suplex, DDT, press): bounce off the canvas and stay down.
func get_slammed(throw: Dictionary, attacker: Wrestler) -> void:
	var damage: float = _hurt(BodyParts.part_of(attacker.current_throw), float(throw["damage"]) * DAMAGE_SCALE)
	last_hit_was_combo = false
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	attacker.move_landed.emit(attacker.current_throw, damage)
	_holder = null
	_flash_left = 0.12
	_hitlag_left = HITLAG * 2.0
	# Lie with our head toward the wrestler who slammed us.
	var away := signf(global_position.x - attacker.global_position.x)
	if away == 0.0:
		away = -attacker.facing
	facing = -int(away)
	var pop := SLAM_BOUNCE + toll() * SLAM_BOUNCE_PER_PERCENT
	# Slammed on the floor right next to an announce table (or a crate):
	# onto it, and through it.
	var table := _table_beside()
	if table:
		_onto_table(table)
	_slammed_down = true
	_knock_down(throw["knockdown"] == "face_up", Vector2(away * 60.0, -pop))
	_slammed_down = false
	_down_left += float(throw.get("extra_down_time", 0.0))


## An unbroken announce table (or crate, or the casket) we're standing right next to, down
## on the floor beside it. See main._add_prop().
func _table_beside() -> StageBlock:
	for block in _props():
		if not (block.breakable or block.kind == "casket") or block.broken or block.kind == "roof":
			continue
		if global_position.y < block.global_position.y + 20.0:
			continue  # Up on top already (that's handled when we land), or above it.
		if absf(global_position.x - block.global_position.x) <= block.width / 2.0 + TABLE_REACH \
				and absf(depth - block.depth_center) <= block.depth / 2.0 + TABLE_REACH:
			return block
	return null


## A standing table (the item) we've just run into, whipped.
func _table_item_ahead() -> Item:
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.kind == Item.Kind.TABLE and t.is_standing() \
				and absf(global_position.x - t.global_position.x) < t.size().x / 2.0 \
				and absf(depth - t.depth) < 50.0 and absf(global_position.y - t.global_position.y) < 40.0:
			return t
	return null


## Lying next to a table (one standing on the floor, or the announce table):
## the one to put us on top of (Up + Grab in a ground hold), or null.
func _table_to_lay_on() -> Node2D:
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.kind == Item.Kind.TABLE and t.is_standing() and absf(t.global_position.y - global_position.y) < 30.0 \
				and absf(t.global_position.x - global_position.x) < t.size().x / 2.0 + LAY_ON_REACH \
				and absf(t.depth - depth) < LAY_ON_REACH:
			return t
	var block := _table_beside()
	if block and block.breakable:
		return block
	return null


## Whipped into a table (an announce table, or a table item): up onto it
## and laid out on top, face up, for someone to leg drop through it.
## (`damage`: put up there by hand, it doesn't hurt.)
func _lay_on_table(table: Node2D, damage: float = WHIP_WALL_DAMAGE) -> void:
	var into := facing
	_whipped = false
	if table is StageBlock:
		_onto_table(table)
	else:
		global_position = Vector2(table.global_position.x, (table as Item).top_y())
		depth = (table as Item).depth
		velocity = Vector2.ZERO
	if damage > 0.0:
		percent += damage
		percent_changed.emit(percent)
		got_hit.emit(damage)
		wall_crash.emit(false)
	facing = -into
	_no_table_break = true
	_knock_down(true, Vector2.ZERO)
	_no_table_break = false
	_down_left += TABLE_LAID_TIME
	_laid_on = table
	laid_on_table.emit()


## A table (or ladder) stood up in the corner we've just reached (see Item.set_up()).
func _corner_prop() -> Item:
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.propped and t.mode == Item.Mode.RESTING \
				and absf(t.propped.global_position.x - global_position.x) < CORNER_TABLE_REACH \
				and absf(t.propped.depth - depth) < CORNER_TABLE_REACH:
			return t
	return null


## Whipped into a corner with a table stood up in it: through the table and
## into the buckle, then out face first into the wreckage. A ladder there
## doesn't break: it's steel, it hurts more, and it falls flat after.
func _into_corner_prop(table: Item, side: int) -> void:
	_whipped = false
	_corner_bound = false
	var ladder := table.kind == Item.Kind.LADDER
	if ladder:
		table.fall_flat(-side)
	else:
		table.smash()
	var damage := CORNER_DAMAGE + (LADDER_WHIP_DAMAGE if ladder else Item.TABLE_DAMAGE)
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	_flash_left = 0.12
	_hitlag_left = HITLAG * 2.0
	if ring:
		ring.shake_ropes()
	facing = -side
	_knock_down(false, Vector2(-side * 90.0, -220.0))
	_down_left += Item.TABLE_DOWN_TIME
	if ladder:
		wall_crash.emit(true)
	else:
		table_broken.emit()


## Irish whipped into the ropes where a ladder's leaning on them: smack into
## the steel instead of bouncing off. `rope` is which ropes (see
## Item.rope_lean). Returns true if there was a ladder there.
func _into_rope_ladder(rope: Vector2) -> bool:
	if not (state == State.RUNNING and _whipped):
		return false
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.kind != Item.Kind.LADDER or t.rope_lean != rope or t.mode != Item.Mode.RESTING:
			continue
		var along := absf(t.depth - depth) if rope.x != 0.0 else absf(t.global_position.x - global_position.x)
		if along > ROPE_LADDER_REACH:
			continue
		_whipped = false
		_corner_bound = false
		t.fall_flat(-int(rope.x) if rope.x != 0.0 else -facing)
		percent += LADDER_WHIP_DAMAGE
		percent_changed.emit(percent)
		got_hit.emit(LADDER_WHIP_DAMAGE)
		_flash_left = 0.12
		_hitlag_left = HITLAG * 2.0
		if rope.x != 0.0:
			facing = -int(rope.x)
		_knock_down(false, Vector2(-rope.x * 100.0, -220.0))
		wall_crash.emit(true)
		return true
	return false


## Standing over a table (the item, or on top of an announce table) that
## would give way under us.
func _table_under_feet() -> bool:
	for node in get_tree().get_nodes_in_group("items"):
		if (node as Item).is_under(self):
			return true
	for block in _props():
		if block.breakable and block.kind != "roof" and block.covers(global_position.x, depth) \
				and absf(global_position.y - block.global_position.y) < 30.0:
			return true
	return false


## Knocked flying (a big strike, thrown off a ladder or the top rope) into a
## table: through it. A standing table we fly into (or drop onto), or the
## side of an announce table we slam into.
func _check_flying_into_table() -> void:
	var fast := absf(velocity.x) > FLYING_TABLE_SPEED or velocity.y > FLYING_TABLE_SPEED
	if not fast:
		return
	for node in get_tree().get_nodes_in_group("items"):
		var t := node as Item
		if t.kind == Item.Kind.TABLE and t.is_standing() \
				and absf(global_position.x - t.global_position.x) < t.size().x / 2.0 - 5.0 \
				and absf(depth - t.depth) < 45.0 \
				and global_position.y >= t.top_y() - 10.0 and global_position.y <= t.global_position.y + 5.0:
			t.smash()
			percent += Item.TABLE_DAMAGE
			percent_changed.emit(percent)
			got_hit.emit(Item.TABLE_DAMAGE)
			_hitlag_left = HITLAG * 2.0
			facing = -1 if velocity.x > 0.0 else 1
			_no_table_break = true  # (Already through it.)
			_knock_down(true, Vector2(velocity.x * 0.25, -120.0))
			_no_table_break = false
			_down_left += Item.TABLE_DOWN_TIME
			table_broken.emit()
			return
	if is_on_wall() and state == State.HITSTUN:
		var block := _table_beside()
		if block and block.breakable and block.kind != "casket":
			_onto_table(block)
			facing = -1 if velocity.x > 0.0 else 1
			_knock_down(true, Vector2.ZERO)  # Up onto the top and down through it.


## Dove off the top (a ladder, the top rope) and nobody was there: we go
## through the table ourselves.
func _missed_dive_through_table() -> void:
	percent += MISSED_DIVE_DAMAGE
	percent_changed.emit(percent)
	got_hit.emit(MISSED_DIVE_DAMAGE)
	_hitlag_left = HITLAG * 2.0
	missed_dive.emit()
	_knock_down(true, Vector2(velocity.x * 0.2, -150.0))  # (Knocking us down puts us through it.)


## Laid out on a table and dropped on: through it, into the wreckage.
func _through_laid_table() -> void:
	var table := _laid_on
	_laid_on = null
	var extra := PROP_DAMAGE
	if table is StageBlock:
		(table as StageBlock).break_apart()
	else:
		(table as Item).smash()
		extra = Item.TABLE_DAMAGE
	percent += extra
	percent_changed.emit(percent)
	got_hit.emit(extra)
	_flash_left = 0.12
	_hitlag_left = HITLAG * 2.0
	_knock_down(true, Vector2.ZERO)
	_down_left += PROP_DOWN_TIME
	velocity.y = 0.0  # Down through it to the floor.
	if table is StageBlock:
		prop_broken.emit(table)
	else:
		table_broken.emit()


## Up onto the top of `block`, so landing on it puts us through it.
func _onto_table(block: StageBlock) -> void:
	var inset := 20.0
	global_position.x = clampf(global_position.x, block.global_position.x - block.width / 2.0 + inset,
			block.global_position.x + block.width / 2.0 - inset)
	depth = clampf(depth, block.depth_center - block.depth / 2.0 + inset, block.depth_center + block.depth / 2.0 - inset)
	global_position.y = block.global_position.y
	velocity = Vector2.ZERO
	depth_velocity = 0.0


## Landed after a big launch without recovering: smack into the mat.
func _land_hard() -> void:
	facing = -1 if velocity.x > 0.0 else 1  # Head points back where we came from.
	_knock_down(true, Vector2(velocity.x * 0.4, -260.0))


func _knock_down(face_up: bool, bounce: Vector2) -> void:
	state = State.KNOCKDOWN
	_no_selling = false
	_in_corner = false
	_corner_bound = false
	down_face_up = face_up
	velocity = bounce
	carry_rotation = 0.0
	_tumbling = false
	_whipped = false
	_down_on_mat = false
	_bounce_time = 0.0
	_stayed_down = 0.0
	# The core rule: the more damage you've taken, the longer you stay down.
	_down_left = minf(DOWN_TIME + toll() * DOWN_TIME_PER_PERCENT, DOWN_TIME_MAX)
	if long_count:
		_down_left = minf(_down_left + maxf(toll() - LONG_COUNT_FROM, 0.0) * LONG_COUNT_PER_PERCENT, LONG_COUNT_MAX)
	_down_left += BodyParts.BODY_DOWN_TIME * BodyParts.worn(hurt["body"])  # Bad back: slow to get up.
	_set_lying(true)
	lose_item()
	ladder = null
	cage_wall = Vector2.ZERO
	shed_wall = Vector2.ZERO
	# Landed on a table? Straight through it.
	for node in get_tree().get_nodes_in_group("items") if not _no_table_break else []:
		var table := node as Item
		if table.is_under(self):
			table.smash()
			percent += Item.TABLE_DAMAGE
			percent_changed.emit(percent)
			got_hit.emit(Item.TABLE_DAMAGE)
			_down_left += Item.TABLE_DOWN_TIME
			velocity.y = minf(velocity.y, -150.0)  # Less bounce: you're in the wreckage.
			table_broken.emit()
			break
	# Or an announce table (a crate, backstage): it gives way and we drop
	# through the wreckage to the floor.
	for block in _props() if not _no_table_break else []:
		if block.breakable and block.covers(global_position.x, depth) \
				and absf(global_position.y - block.global_position.y) < 30.0:
			if block.kind == "roof" and (toll() < ROOF_BREAK_PERCENT or not _slammed_down):
				continue  # The shed roof holds... for now.
			if block.kind == "roof":
				_through_roof = true
			block.break_apart()
			percent += PROP_DAMAGE
			percent_changed.emit(percent)
			got_hit.emit(PROP_DAMAGE)
			_down_left += PROP_DOWN_TIME
			velocity.y = 0.0
			prop_broken.emit(block)
			break
	slammed.emit(absf(bounce.y))
	if ring:
		ring.shake_ropes()


func _state_knockdown(delta: float) -> void:
	var table := _laid_on as Item
	if table:
		if is_instance_valid(table) and table.is_standing():
			# Lying across a table: it holds us up (it isn't solid like the ring).
			global_position = Vector2(table.global_position.x, table.top_y())
			depth = table.depth
			velocity = Vector2.ZERO
			depth_velocity = 0.0
			_down_on_mat = true
		else:
			_laid_on = null
	var drag := ground_accel if is_on_floor() else 200.0
	velocity.x = move_toward(velocity.x, 0.0, drag * delta)
	_bounce_time += delta
	if not _down_on_mat:
		# Still in the air from the bounce. Wait to come back down.
		if _bounce_time > 0.1 and is_on_floor():
			_down_on_mat = true
			slammed.emit(80.0)  # Smaller second thud.
			# The Night Warden: just when you think he's done, he sits straight up.
			if sits_up and down_face_up and _laid_on == null and _no_sell_cooldown <= 0.0 \
					and randf() < SIT_UP_CHANCE:
				_no_sell_cooldown = NO_SELL_COOLDOWN
				_start_no_sell(SIT_UP_NO_SELL_TIME + GETUP_TIME, "sit_up", SIT_UP_NO_SELL_TIME)
		return
	if can_act and _pressed("shield") and _stayed_down < STAY_DOWN_MAX and not long_count:
		# Playing possum: lie still and pick our moment to get up.
		if _stayed_down == 0.0:
			woke_up.emit("stayed")
		_stayed_down += delta
		return
	_down_left -= delta
	if can_act:
		for action in MASH_ACTIONS:
			if _just_pressed(action):
				_down_left -= DOWN_MASH_POWER * (LONG_COUNT_MASH if long_count else 1.0)
	if _down_left <= 0.0:
		state = State.GETUP
		_getup_left = GETUP_TIME
		_set_lying(false)
		_invincible_left = maxf(_invincible_left, GETUP_TIME)  # No cheap shots while rising.


func _state_getup(delta: float) -> void:
	velocity.x = move_toward(velocity.x, 0.0, ground_accel * delta)
	_getup_left -= delta
	if _getup_left > 0.0:
		return
	if _wake_up_choice():
		return
	if _no_selling:
		_no_selling = false
		state = State.NORMAL
	elif toll() >= DIZZY_PERCENT - BodyParts.HEAD_DIZZY_DROP * BodyParts.worn(hurt["head"]):
		state = State.DIZZY  # Groggy: a free hit for whoever is waiting.
		_stun_left = DIZZY_AFTER_GETUP
	else:
		state = State.NORMAL


## On our feet: Heavy (pressed while rising) kicks out from the mat, and
## Shield + a side rolls away. Either way, no groggy getup. True if we did one.
func _wake_up_choice() -> bool:
	if not can_act or not is_on_floor() or _laid_on or corner_held_by:
		return false
	if _just_pressed("heavy"):
		_no_selling = false
		state = State.NORMAL
		_face_opponent_now()
		_start_move("getup_kick")
		woke_up.emit("kick")
		return true
	var side := _digital_x()
	if _pressed("shield") and side != 0:
		_no_selling = false
		state = State.NORMAL
		_start_dodge(side)
		woke_up.emit("roll")
		return true
	return false


## Lying down shrinks the hurtbox, so only low attacks connect.
func _set_lying(lying: bool) -> void:
	_lying = lying
	var r := LYING_HURTBOX if lying else stand_hurtbox()
	(hurtbox_shape.shape as RectangleShape2D).size = r.size
	hurtbox_shape.position = r.get_center()


## Standing hurtbox, taller for giants and shorter for tiny wrestlers.
func stand_hurtbox() -> Rect2:
	var h := STAND_HURTBOX.size.y * body_scale
	var w := STAND_HURTBOX.size.x * (1.0 + (body_scale - 1.0) * 0.5)
	return Rect2(-w / 2.0, -h, w, h)


func is_lying() -> bool:
	return _lying


## Launched hard and flying (lands in a knockdown unless we act first).
func is_tumbling() -> bool:
	return _tumbling and state == State.HITSTUN


func is_bouncing() -> bool:
	return state == State.KNOCKDOWN and not _down_on_mat


## Irish whip: we run off toward the ropes, unable to stop.
## `corner`: held up (-1) or down (+1) on the whip sends us diagonally into
## that corner's turnbuckle instead of the ropes.
## `along_depth` (-1 or +1): straight into the back or front ropes instead.
func get_whipped(throw: Dictionary, dir: int, corner: float = 0.0, along_depth: float = 0.0) -> void:
	percent += float(throw["damage"]) * DAMAGE_SCALE
	percent_changed.emit(percent)
	_holder = null
	carry_rotation = 0.0
	_start_running(dir, true)
	_whip_depth_dir = along_depth
	_corner_bound = corner != 0.0 and ring != null and ring.inside_ropes(global_position.x, depth)
	if _corner_bound:
		_corner_depth = (ring.rope_front() - 25.0) if corner > 0.0 else (ring.rope_back() + 25.0)


## Slumped in the turnbuckle (a free running splash, or grab them for a superplex).
func in_corner() -> bool:
	return _in_corner and state == State.DIZZY


## Whipped into the corner: crash into the turnbuckle and slump there.
## A table stood up in that corner: straight through it instead.
func _hit_corner(side: int) -> void:
	var table := _corner_prop()
	if table:
		_into_corner_prop(table, side)
		return
	_whipped = false
	_corner_bound = false
	state = State.DIZZY
	_in_corner = true
	_stun_left = CORNER_STUN + toll() * CORNER_STUN_PER_PERCENT
	velocity = Vector2.ZERO
	facing = -side  # Back against the buckle, looking out at the ring.
	percent += CORNER_DAMAGE
	percent_changed.emit(percent)
	got_hit.emit(CORNER_DAMAGE)
	_flash_left = 0.1
	ring.shake_ropes()
	corner_crash.emit()


func can_be_grabbed() -> bool:
	# RUNNING counts, so you can catch someone coming off the ropes.
	var grabbable_state := state == State.NORMAL or state == State.ATTACK or state == State.TAUNT \
			or state == State.SHIELD or state == State.DIZZY or state == State.RUNNING or state == State.PARRY_WHIFF
	return grabbable_state and is_on_floor() and _invincible_left <= 0.0


func become_grabbed(holder: Wrestler) -> void:
	_in_corner = false
	_corner_bound = false
	state = State.GRABBED
	_holder = holder
	velocity = Vector2.ZERO


func get_knocked_loose(holder_facing: int) -> void:
	_holder = null
	carry_rotation = 0.0
	state = State.HITSTUN
	_stun_left = 0.25
	velocity.x = holder_facing * 250.0


# ------------------------------------------------------------ helpers

## A jump off the ground: full height, unless jump is let go of straight
## away (see _check_short_hop()).
func _start_ground_jump() -> void:
	velocity.y = jump_velocity * (1.0 if is_fired_up() else BodyParts.limp_jump(hurt["legs"]))
	_hop_check = SHORT_HOP_WINDOW


## Just jumped and already let go of jump: a short hop. Air attacks out of
## it still count (it's the jump that's cut, whatever we do next).
func _check_short_hop(delta: float) -> void:
	if _hop_check <= 0.0:
		return
	_hop_check -= delta
	if state != State.NORMAL and not (state == State.ATTACK and current_move != "rising_knee"):
		_hop_check = 0.0  # Got hit, grabbed, kneed upward... it isn't the jump moving us now.
	elif not _pressed("jump"):
		_hop_check = 0.0
		velocity.y = maxf(velocity.y, jump_velocity * SHORT_HOP_SCALE)


func _apply_gravity(delta: float) -> void:
	if is_on_floor():
		return
	if _fast_falling:
		velocity.y = fast_fall_speed
	else:
		velocity.y = minf(velocity.y + gravity * delta, max_fall_speed)


func _break_shield() -> void:
	state = State.DIZZY
	_stun_left = 2.0
	_shield_hp = max_shield
	velocity.y = -400.0


func _update_timers(delta: float) -> void:
	if state == State.NORMAL:
		_combo_link = maxf(_combo_link - delta, 0.0)
	elif state != State.ATTACK:
		_combo_link = 0.0  # Hit, parried, grabbed...: the string is over.
	_tap_left = maxf(_tap_left - delta, 0.0)
	_fire_left = maxf(_fire_left - delta, 0.0)
	if state != State.PINNED:
		_finished_left = maxf(_finished_left - delta, 0.0)
	_invincible_left = maxf(_invincible_left - delta, 0.0)
	_taunt_cooldown = maxf(_taunt_cooldown - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_fired_up_left = maxf(_fired_up_left - delta, 0.0)
	_no_sell_cooldown = maxf(_no_sell_cooldown - delta, 0.0)
	_barbed_left = maxf(_barbed_left - delta, 0.0)
	_tacks_cooldown = maxf(_tacks_cooldown - delta, 0.0)
	_bumped_left = maxf(_bumped_left - delta, 0.0)
	if _bumped_left <= 0.0:
		_bumped_by = null
	if state != State.SHIELD:
		_shield_hp = minf(_shield_hp + SHIELD_REGEN * delta, max_shield)


## Wrestlers pass through each other, so gently push them apart instead.
func _push_away_from_others() -> void:
	if _is_busy():
		return
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var other := node as Wrestler
		if other == self or not other.is_in_play() or other._is_busy() or other.state == State.CLIMBING:
			continue
		var dx := global_position.x - other.global_position.x
		var dy := absf(global_position.y - other.global_position.y)
		if absf(dx) < PUSH_WIDTH and dy < BODY_SIZE.y and absf(depth - other.depth) < BODY_DEPTH:
			var side := signf(dx) if dx != 0.0 else float(-facing)
			# move_and_collide so we can't get pushed through a wall or floor.
			move_and_collide(Vector2(side * (PUSH_WIDTH - absf(dx)) * 0.5, 0))


## The ropes are an invisible springy wall along each side of the ring.
## They only stop you while your feet are below the top rope and you're
## heading OUT of the ring, so you can always climb back in.
func _check_ropes(previous_x: float) -> void:
	if ring == null or state == State.GRABBED or _escaping:
		return
	if not _held_in_by_ropes():
		return  # Jumped over the ropes (or down on the floor outside).
	if depth <= ring.rope_back() or depth >= ring.rope_front():
		return  # Outside the front or back ropes: these ones don't reach.

	var half := BODY_SIZE.x / 2.0
	var side := 0  # Which rope we just hit: -1 left, 1 right.
	if previous_x + half <= ring.rope_right() and global_position.x + half > ring.rope_right():
		side = 1
	elif previous_x - half >= ring.rope_left() and global_position.x - half < ring.rope_left():
		side = -1
	if side == 0:
		return

	var speed := Vector3(velocity.x, velocity.y, depth_velocity).length()
	if not cage:
		_lean_on_ropes(Vector2(side, 0), _input_dir() * side > 0.0)
		# Keep walking into the ropes to roll under them.
		if _rolling_under(_input_dir() * side > 0.0):
			return
		# A big enough hit sends you sailing over the top rope.
		if state == State.HITSTUN and speed > rope_break_speed:
			return

	global_position.x = (ring.rope_right() - half) if side == 1 else (ring.rope_left() + half)
	ring.shake_ropes(Vector2(side, 0), global_position.x, depth, speed / ROPE_RUN_SPEED)
	if ring.barbed and _into_barbed_wire(Vector2(side, 0)):
		return
	if _into_rope_ladder(Vector2(side, 0)):
		return
	if cage:
		_crash_into_wall(speed)  # Into the steel!
	match state:
		State.HITSTUN, State.DIZZY:
			# Knocked into the ropes: spring back the other way.
			velocity.x = -velocity.x * ROPE_BOUNCE
		State.RUNNING:
			if _whipped and (depth > ring.rope_front() - CORNER_REACH or depth < ring.rope_back() + CORNER_REACH):
				_hit_corner(side)  # Into the turnbuckle!
				return
			var whipped := _whipped
			_start_running(-side, _whipped)
			if whipped:
				_run_left = WHIP_RECOVER_TIME
			else:
				# Ran into them ourselves: they stretch and sling us back faster.
				rebounding = true
				velocity.x = -side * REBOUND_SPEED
				ring.shake_ropes(Vector2(side, 0), global_position.x, depth, 1.6)
				rebounded.emit()
		_:
			velocity.x = 0.0


## Walking into the `side` ropes (`pushing` them): they give under us, more
## the longer we lean (until we roll out under them).
func _lean_on_ropes(side: Vector2, pushing: bool) -> void:
	if pushing and state == State.NORMAL and is_on_floor():
		ring.press_ropes(side, global_position.x, depth, 6.0 + 16.0 * clampf(_rope_push_time / ROLL_UNDER_TIME, 0.0, 1.0))


## Do the ropes (or the cage) keep us in right now? The ropes only reach up
## to the top rope; the cage walls go all the way up (you climb out).
func _held_in_by_ropes() -> bool:
	if cage:
		return global_position.y <= ring.global_position.y + 2.0
	return ring.is_below_top_rope(global_position.y)


## Walking into the ropes: true once we've kept at it long enough to roll under.
func _rolling_under(pushing: bool) -> bool:
	if state != State.NORMAL or not can_act or not pushing or not is_on_floor():
		return false
	_rope_pushed = true
	_rope_push_time += get_physics_process_delta_time()
	return _rope_push_time >= ROLL_UNDER_TIME


## Use the ring's collision only while we're within its depth. Off the front
## or back of it, we drop past it to the ringside floor (and past the end of
## the floor, into the void).
func _update_stage_collision() -> void:
	if ring:
		set_collision_mask_value(2, absf(depth) <= ring.depth / 2.0)
	if ringside:
		set_collision_mask_value(1, absf(depth) <= ringside.depth / 2.0)
	for block in _props():
		var falling_through := _through_roof and block.kind == "roof"  # Don't catch on the panel next to the hole.
		set_collision_mask_value(block.prop_layer, not block.broken and block.covers_depth(depth) and not falling_through)


## The announce tables (backstage: crates and road cases). See main.gd.
func _props() -> Array[StageBlock]:
	var list: Array[StageBlock] = []
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group("stage_blocks"):
			if (node as StageBlock).prop_layer > 0:
				list.append(node)
	return list


## Move toward or away from the camera. The ring's apron is a wall from the
## floor (jump up onto it), the front and back ropes work like the side ones,
## and the crowd barricade stops anyone who isn't flying.
func _move_in_depth(delta: float) -> void:
	if state != State.NORMAL and not (state == State.RUNNING and _sprinting):  # (A sprint steers itself.)
		var drag := ground_accel * (0.5 if state == State.ATTACK else 1.0) if is_on_floor() else 250.0
		depth_velocity = move_toward(depth_velocity, 0.0, drag * delta)
	var before := depth
	depth += depth_velocity * delta
	# The ring's apron, and the props, are walls from below: jump up onto them.
	var blocks: Array[StageBlock] = _props()
	if ring:
		blocks.append(ring)
	for block in blocks:
		if block.broken or global_position.y <= block.global_position.y + 2.0:
			continue
		if global_position.y - BODY_SIZE.y >= block.global_position.y + block.thickness:
			continue  # It's over our head (the shed roof).
		if absf(global_position.x - block.global_position.x) >= block.width / 2.0 + BODY_SIZE.x / 2.0:
			continue
		if not block.covers_depth(before) and block.covers_depth(depth):
			var near_edge := block.depth_center + signf(before - block.depth_center) * (block.depth / 2.0 + 1.0)
			depth = near_edge
			depth_velocity = 0.0
		elif absf(global_position.x - block.global_position.x) < block.width / 2.0 and block.covers_depth(depth) \
				and block.covers_depth(before):
			# Ended up underneath it somehow (nobody can reach you there): out the nearest side.
			depth = block.depth_center + signf(depth - block.depth_center + 0.01) * (block.depth / 2.0 + 1.0)
			depth_velocity = 0.0
	# The barricades (or walls) in front and behind.
	var bounds := _bounds()
	var half := BODY_DEPTH / 2.0
	if depth - half < bounds.position.y or depth + half > bounds.end.y:
		var side := 1.0 if depth + half > bounds.end.y else -1.0
		depth = (bounds.end.y - half) if side > 0.0 else (bounds.position.y + half)
		var speed := Vector3(velocity.x, velocity.y, depth_velocity).length()
		depth_velocity = -depth_velocity * WALL_BOUNCE if _crash_into_wall(speed) and not outside_shed() else 0.0
	if ring:
		_check_depth_ropes(before)


## The barricades (or walls) left and right. Called right after moving.
func _check_side_walls(before_slide: Vector2) -> void:
	if state == State.RUNNING and _whipped:
		var t := _table_item_ahead()
		if t:
			_lay_on_table(t)  # Whipped into a table: laid out on it.
			return
	if state == State.RUNNING and _whipped and is_on_wall():
		_whipped_into_wall()  # Into a crate or a road case.
		return
	var half := BODY_SIZE.x / 2.0
	var x := global_position.x
	var bounds := _bounds()
	if x - half >= bounds.position.x and x + half <= bounds.end.x:
		return
	global_position.x = clampf(x, bounds.position.x + half, bounds.end.x - half)
	if state == State.RUNNING and _whipped:
		_whipped_into_wall()
		return
	var speed := Vector3(before_slide.x, before_slide.y, depth_velocity).length()
	velocity.x = -before_slide.x * WALL_BOUNCE if _crash_into_wall(speed) else 0.0
	if outside_shed():
		velocity.x = 0.0  # Off the shed roof and into the barricade: drop down beside it, not back up top.


## Irish whipped into a wall (or the barricade, or a crate) instead of the ropes: there's
## no give, so we slam into it and crumple to the floor.
func _whipped_into_wall() -> void:
	var into := facing
	_whipped = false
	var table := _table_beside()
	if table:
		_lay_on_table(table)  # Whipped into the announce table: laid out on top of it.
		return
	percent += WHIP_WALL_DAMAGE
	percent_changed.emit(percent)
	got_hit.emit(WHIP_WALL_DAMAGE)
	wall_crash.emit(false)
	facing = -into  # Head toward the wall we bounced off... lying face down.
	_knock_down(false, Vector2(-into * 120.0, -200.0))


## Hit a wall at `speed`. Flying in from a big hit hurts (a really big one,
## twice as much). Returns true if it was a crash (bounce off), not a bump.
func _crash_into_wall(speed: float) -> bool:
	var flying := state == State.HITSTUN or (_tumbling and not is_on_floor()) or (state == State.KNOCKDOWN and not _down_on_mat)
	if not flying or speed < WALL_CRASH_SPEED:
		return false
	var hard := speed >= WALL_HARD_SPEED
	var damage := WALL_CRASH_DAMAGE * (2.0 if hard else 1.0)
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	wall_crash.emit(hard)
	return true


## The front and back ropes: same as the side ones (see _check_ropes()).
func _check_depth_ropes(before: float) -> void:
	if state == State.GRABBED or _escaping or not _held_in_by_ropes():
		return
	if global_position.x <= ring.rope_left() or global_position.x >= ring.rope_right():
		return
	var half := BODY_DEPTH / 2.0
	var side := 0
	if before + half <= ring.rope_front() and depth + half > ring.rope_front():
		side = 1
	elif before - half >= ring.rope_back() and depth - half < ring.rope_back():
		side = -1
	if side == 0:
		return
	var speed := Vector3(velocity.x, velocity.y, depth_velocity).length()
	if not cage:
		_lean_on_ropes(Vector2(0, side), _depth_dir() * side > 0.0)
		if _rolling_under(_depth_dir() * side > 0.0):
			return
		if state == State.HITSTUN and speed > rope_break_speed:
			return
	depth = (ring.rope_front() - half) if side == 1 else (ring.rope_back() + half)
	ring.shake_ropes(Vector2(0, side), global_position.x, depth, speed / ROPE_RUN_SPEED)
	if ring.barbed and _into_barbed_wire(Vector2(0, side)):
		return
	if cage:
		_crash_into_wall(speed)
	if state == State.HITSTUN or state == State.DIZZY:
		depth_velocity = -depth_velocity * ROPE_BOUNCE
	else:
		depth_velocity = 0.0


## Barbed Wire match: into the wired ropes on `side` (x: left/right rope,
## y: back/front). Knocked into them, we're caught there for a moment;
## running (or whipped) into them, we go down. Walking into them is fine.
## Returns true if it cut us (no bounce off them, then).
func _into_barbed_wire(side: Vector2) -> bool:
	if _barbed_left > 0.0 or not state in [State.HITSTUN, State.DIZZY, State.RUNNING]:
		return false
	_barbed_left = BARBED_COOLDOWN
	var running := state == State.RUNNING
	var damage := BARBED_RUN_DAMAGE if running else BARBED_ROPE_DAMAGE
	percent += damage
	percent_changed.emit(percent)
	got_hit.emit(damage)
	_flash_left = 0.12
	if running:
		_whipped = false
		_corner_bound = false
		_whip_depth_dir = 0.0
		if side.x != 0.0:
			facing = int(side.x)  # Face down, toward the wire.
		_knock_down(false, Vector2(-side.x * 100.0, -180.0))
	else:
		_stun(BARBED_STUN, Vector2(-side.x * 60.0, 0.0))
	depth_velocity = -side.y * 60.0
	barbed_wire.emit()
	return true


func _is_busy() -> bool:
	return state in [State.HOLDING, State.THROWING, State.GRABBED, State.RESPAWNING, State.OUT, State.LOCKUP]


## Launched up into the roof: bump off it and fall back down. (Anywhere else
## out of bounds shouldn't happen, but if it does you're put back, no harm done.)
func _check_blast_zone() -> void:
	if state == State.GRABBED:
		return
	if global_position.y < blast_zone.position.y:
		global_position.y = blast_zone.position.y
		velocity.y = absf(velocity.y) * 0.2
	elif not blast_zone.has_point(global_position) or absf(depth) > DEPTH_BLAST:
		_respawn()


func _lose_stock() -> void:
	if has_finisher:
		has_finisher = false  # Lose a stock, lose the finisher you were saving.
		finisher_ready_changed.emit(false)
	if not infinite_stocks:
		stocks -= 1
	stocks_changed.emit(stocks)
	stock_lost.emit()
	velocity = Vector2.ZERO
	lose_item()
	ladder = null
	cage_wall = Vector2.ZERO
	shed_wall = Vector2.ZERO
	_through_roof = false
	_escaping = false
	_reaching = false
	if partner and partner.state == State.APRON:
		partner.enter_from_apron()  # Our partner comes in to take over.
	elif partner and partner.brawling:
		partner.become_legal()  # (Brawling outside: they're the legal man now.)
	if stocks <= 0:
		state = State.OUT
		eliminated.emit()
		return
	state = State.RESPAWNING
	# "await" pauses this function until the timer runs out.
	await get_tree().create_timer(RESPAWN_DELAY).timeout
	_respawn()


func _respawn() -> void:
	if partner and partner.is_in_play() and state == State.RESPAWNING:
		# Tag team: our partner's fighting now, so we come back on the apron.
		percent = 0.0
		_heal_parts()
		percent_changed.emit(percent)
		go_to_apron()
		return
	global_position = respawn_position
	velocity = Vector2.ZERO
	depth = 0.0
	depth_velocity = 0.0
	percent = 0.0
	_heal_parts()
	percent_changed.emit(percent)
	_shield_hp = max_shield
	_jumps_left = max_jumps
	_invincible_left = RESPAWN_INVINCIBILITY
	carry_rotation = 0.0
	_whipped = false
	_tumbling = false
	_set_lying(false)
	state = State.NORMAL


## `damage` landing on our `part` (BodyParts): more on a part that's already
## worn down, and it wears it down further. Returns the damage to take.
func _hurt(part: String, damage: float) -> float:
	if not hurt.has(part):
		part = "body"
	var d := damage * BodyParts.bonus(hurt[part])
	hurt[part] = float(hurt[part]) + d
	return d


## A fresh fall: every part good as new.
func _heal_parts() -> void:
	for part in BodyParts.PARTS:
		hurt[part] = 0.0


## The part of us that's most worn down, or "" if none is worn much.
func worst_part() -> String:
	var best := ""
	for part in BodyParts.PARTS:
		if BodyParts.worn(hurt[part]) >= 0.25 and (best == "" or hurt[part] > hurt[best]):
			best = part
	return best


## How beaten up we really are, for anything that scales with damage (see TOUGHNESS).
func toll() -> float:
	return percent / TOUGHNESS


## Helpers the 3D view reads to pick sprites and effects.
func is_in_play() -> bool:
	return state != State.RESPAWNING and state != State.OUT and state != State.APRON


# ------------------------------------------------------------ match types
# Who's who with more than two wrestlers, tags, the Rumble's over-the-top
# eliminations and the Cash Grab's briefcase.

## Someone on another team (anyone, in a free-for-all).
func is_foe(other: Wrestler) -> bool:
	return other != null and other != self and other.team != team


## Every opponent who's in the ring (or ringside) right now.
func foes() -> Array[Wrestler]:
	var list: Array[Wrestler] = []
	if not is_inside_tree():
		return list
	for node in get_tree().get_nodes_in_group("wrestlers"):
		var w := node as Wrestler
		if is_foe(w) and w.is_in_play():
			list.append(w)
	return list


## Point `opponent` at the closest foe. With nobody in play, keep the old one.
## A CPU goes after its stablemates (scripts/tag_teams.gd) only once there's
## nobody else left.
func _update_target() -> void:
	var best: Wrestler = null
	var best_d := INF
	var list := foes()
	if brain and list.size() > 1:
		var others := list.filter(func(w: Wrestler): return not _is_stablemate(w))
		if not others.is_empty():
			list.assign(others)
	for w in list:
		var d := global_position.distance_squared_to(w.global_position) + pow(w.depth - depth, 2.0)
		if partner and w.brawling != brawling and not (brawling and ring and not ring.covers(w.global_position.x, w.depth)):
			d += 1.0e8  # Tag team: the legal men go after each other, the brawlers after whoever's outside.
		if d < best_d:
			best = w
			best_d = d
	if best:
		opponent = best


var _mates := {}  ## Character -> whether they're in a stable (or tag team) with us.

func _is_stablemate(w: Wrestler) -> bool:
	if character == "" or w.character == "":
		return false
	if not _mates.has(w.character):
		_mates[w.character] = TagTeams.stablemates(character, w.character) or TagTeams.team_of(character, w.character) != ""
	return _mates[w.character]


func _foe_within(reach: float) -> bool:
	for w in foes():
		if absf(w.global_position.x - global_position.x) < reach and absf(w.global_position.y - global_position.y) < 40.0 \
				and absf(w.depth - depth) < reach:
			return true
	return false


## Where a tag partner waits: just outside the ropes in our corner.
func apron_spot() -> Vector2:
	var x := (ring.rope_left() - 6.0) if corner < 0 else (ring.rope_right() + 6.0)
	return Vector2(x, ring.global_position.y)


## In our corner, next to the ropes, with our partner waiting on the apron?
func can_tag() -> bool:
	if partner == null or partner.state != State.APRON or ring == null or not is_on_floor():
		return false
	if absf(global_position.y - ring.global_position.y) > 5.0:
		return false
	return absf(global_position.x - apron_spot().x) < TAG_RANGE and absf(depth - APRON_DEPTH) < TAG_RANGE


## Tag! We step out onto the apron and our partner comes over the top rope.
func tag_partner() -> void:
	var p := partner
	go_to_apron()
	p.enter_from_apron()
	tagged_out.emit(p)


func go_to_apron() -> void:
	_release_corner_grip()
	_calling_left = 0.0
	_back_to_apron = false
	if brawling:
		brawling = false
		pins_allowed = _pins_before_brawl
	stormed = false
	corner_held_by = null
	lose_item()
	ladder = null
	_reaching = false
	_held = null
	_holder = null
	_set_lying(false)
	_clear_buttons()
	pose_override = ""
	carry_rotation = 0.0
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	global_position = apron_spot()
	depth = APRON_DEPTH  # By the back post, holding the tag rope.
	facing = -corner
	state = State.APRON


## Hop over the top rope into the ring, briefly untouchable.
func enter_from_apron() -> void:
	_release_corner_grip()
	_calling_left = 0.0
	pose_override = ""
	depth = APRON_DEPTH
	global_position = apron_spot() + Vector2(0, -100)
	velocity = Vector2(-corner * 260.0, -420.0)
	facing = -corner
	_invincible_left = 0.6
	_jumps_left = 1
	_was_on_floor = false
	_last_x = global_position.x
	_over_top = false
	state = State.NORMAL


## On the apron: rest (heal a little) and wait for a tag. A player presses
## grab (or taunt) to call for it; a foe brought into our corner gets held
## there for our partner to beat on (a CPU grabs them right away, a player
## with grab), until the ref counts five.
func _state_apron(delta: float) -> void:
	global_position = apron_spot()
	velocity = Vector2.ZERO
	facing = -corner
	if percent > 0.0:
		var before := int(percent)
		percent = maxf(percent - APRON_RECOVERY * delta, 0.0)
		if int(percent) != before:
			percent_changed.emit(percent)
	_grip_cooldown -= delta
	_calling_left -= delta
	if _corner_grip:
		_hold_in_corner(delta)
		return
	var grab := false
	var call := false
	if brain == null and can_act:
		grab = _raw_just_pressed("grab")
		call = grab or _raw_just_pressed("taunt")
		if _raw_just_pressed("jump") and partner and partner.is_in_play():
			storm_in()  # Over the ropes, legal man or not. The ref won't like it.
			return
	elif brain and can_act and storm_ins and _wants_to_storm_in():
		storm_in()
		return
	var foe := _foe_in_our_corner()
	if foe and (brain != null or grab):
		_grip_in_corner(foe)
		return
	if brain and can_act and partner and partner.is_in_play() and _calling_left <= -2.0:
		# Our partner's hurting and we're fresh: reach out for the tag now and then.
		call = partner.toll() > 60.0 and partner.toll() > toll() + 30.0 and randf() < 0.01
	if call:
		_calling_left = TAG_CALL_TIME
		tag_called.emit()
	pose_override = "jab" if _calling_left > 0.0 else ""  # Arm out over the top rope.


## CPU on the apron: our partner's being pinned (or is in a hold) and we
## roll to come in and save them, or they're just getting a beating.
func _wants_to_storm_in() -> bool:
	if partner == null or not partner.is_in_play():
		return false
	var on_top: Wrestler = null
	if partner.state in [State.PINNED, State.SUBMITTED]:
		for w in partner.foes():
			if w._hold_target == partner:
				on_top = w
	if on_top == null:
		_storm_seen = null
		return partner.toll() > 70.0 and partner.state in [State.HITSTUN, State.DIZZY, State.KNOCKDOWN] \
				and randf() < STORM_HELP_CHANCE
	if on_top == _storm_seen:
		return false
	_storm_seen = on_top
	return randf() < STORM_SAVE_CHANCE


## On the apron with an arm out: "Tag me in!"
func calling_for_tag() -> bool:
	return state == State.APRON and _calling_left > 0.0


## A foe (in the ring, on their feet) right up against our corner post,
## with our partner in there close enough to come and hit them.
func _foe_in_our_corner() -> Wrestler:
	if _grip_cooldown > 0.0 or partner == null or not partner.is_in_play() or ring == null or brawling:
		return null
	var post := Vector2(apron_spot().x - corner * 20.0, APRON_DEPTH + 10.0)
	if Vector2(partner.global_position.x - post.x, partner.depth - post.y).length() > CORNER_GRIP_PARTNER:
		return null
	for w in partner.foes():
		if w.corner_held_by or w.run_in or not w.is_on_floor() or absf(w.global_position.y - ring.global_position.y) > 5.0:
			continue
		if not w.state in [State.NORMAL, State.DIZZY, State.HITSTUN, State.TAUNT, State.PARRY_WHIFF]:
			continue
		if Vector2(w.global_position.x - post.x, w.depth - post.y).length() < CORNER_GRIP_REACH:
			return w
	return null


## Reach through the ropes and hook their arms from behind.
func _grip_in_corner(foe: Wrestler) -> void:
	_corner_grip = foe
	_grip_left = CORNER_GRIP_MAX
	_calling_left = 0.0
	foe.corner_held_by = self
	foe._whipped = false
	foe._corner_bound = false
	foe.lose_item()
	foe.state = State.DIZZY
	foe._stun_left = 0.3
	foe._in_corner = true
	foe.velocity = Vector2.ZERO
	foe.depth_velocity = 0.0
	pose_override = "grab"
	corner_grip_started.emit(foe)
	if referee:
		referee.call_corner_count(self)


func _hold_in_corner(delta: float) -> void:
	var foe := _corner_grip
	_grip_left -= delta
	if not is_instance_valid(foe) or foe.corner_held_by != self or not foe.state in [State.DIZZY, State.HITSTUN] \
			or partner == null or not partner.is_in_play() or _grip_left <= 0.0:
		_release_corner_grip()
		return
	if referee:
		referee.call_corner_count(self)  # (Does nothing once he's on his way.)
	pose_override = "grab"


## Where the one we're holding stands: back against our corner post.
func corner_grip_spot() -> Vector2:
	return Vector2(apron_spot().x - corner * 30.0, APRON_DEPTH + 16.0)


## The ref's count got to five (or they got loose): let go.
func _release_corner_grip() -> void:
	var foe := _corner_grip
	_corner_grip = null
	if pose_override == "grab":
		pose_override = ""
	if foe == null:
		return
	_grip_cooldown = CORNER_GRIP_COOLDOWN
	if is_instance_valid(foe) and foe.corner_held_by == self:
		foe.corner_held_by = null
		foe._in_corner = false
		if foe.state == State.DIZZY or foe.state == State.HITSTUN:
			foe._stun_left = minf(foe._stun_left, 0.35)
	corner_grip_ended.emit()


func is_gripping_in_corner() -> bool:
	return _corner_grip != null


## Held in their corner: we stay put (hits don't knock us out of it) and mash
## to wriggle loose sooner. Anything bigger than a strike breaks the hold.
func _stay_held_in_corner() -> void:
	var holder := corner_held_by
	if not is_instance_valid(holder) or holder._corner_grip != self or not state in [State.DIZZY, State.HITSTUN]:
		corner_held_by = null
		_in_corner = false
		if is_instance_valid(holder) and holder._corner_grip == self:
			holder._release_corner_grip()
		return
	if can_act:
		for action in MASH_ACTIONS:
			if _raw_just_pressed(action):
				holder._grip_left -= CORNER_GRIP_MASH
				break
	var spot := holder.corner_grip_spot()
	global_position = spot if ring == null else Vector2(spot.x, ring.global_position.y)
	depth = spot.y
	velocity = Vector2.ZERO
	depth_velocity = 0.0
	_tumbling = false
	facing = -holder.corner
	state = State.DIZZY
	_in_corner = true
	_stun_left = maxf(_stun_left, 0.25)


## The fight's spilled outside: hop down off the apron and brawl (no pins
## for us: we're not the legal man).
func join_brawl() -> void:
	if state != State.APRON:
		return
	_release_corner_grip()
	_calling_left = 0.0
	pose_override = ""
	brawling = true
	_pins_before_brawl = pins_allowed
	pins_allowed = false
	_back_to_apron = false
	_invincible_left = 0.4
	velocity = Vector2(corner * 230.0, -360.0)  # Off the apron, away from the ring.
	facing = corner
	_jumps_left = 0
	_was_on_floor = false
	_last_x = global_position.x
	_over_top = false
	state = State.NORMAL
	brawl_joined.emit()


## Tag team: over the top rope into the ring when we're not the legal man.
## We can fight in there (and break up pins), but we still can't pin
## anyone, and the ref comes over to scold us (Referee.scold()) and sends
## us back to our corner, which keeps him busy: no counts meanwhile.
func storm_in() -> void:
	if state != State.APRON:
		return
	brawling = true
	stormed = true
	_pins_before_brawl = pins_allowed
	pins_allowed = false
	_back_to_apron = false
	enter_from_apron()
	stormed_in.emit()


## Someone in the fight who isn't in the match right now: a tag partner off
## the apron, or a run-in from the back. The ref can't have them in there.
func is_outsider() -> bool:
	return (brawling or run_in) and is_in_play()


## An outsider, in the ring (on the mat, between the ropes).
func in_ring_illegally() -> bool:
	return is_outsider() and not _back_to_apron and ring != null and ring.inside_ropes(global_position.x, depth) \
			and global_position.y <= ring.global_position.y + 20.0


## The legal men are back in the ring: walk back to our corner and get up
## on the apron.
func end_brawl() -> void:
	if brawling:
		_back_to_apron = true
		_back_left = BRAWL_BACK_TIME


## Our partner's gone (lost a stock) while we were brawling: we're the one
## fighting now, so no going back to the apron.
func become_legal() -> void:
	brawling = false
	stormed = false
	_back_to_apron = false
	pins_allowed = _pins_before_brawl


## Walking back round the ring to our corner (no buttons), then up on the apron.
func _state_back_to_apron(delta: float) -> void:
	_back_left -= delta
	if ring == null:
		go_to_apron()
		return
	var spot := Vector2(apron_spot().x + corner * 55.0, APRON_DEPTH)
	var on_ring := ring.covers(global_position.x, depth) and global_position.y <= ring.global_position.y + 20.0
	if on_ring and _back_left > 0.0:
		# Sent out of the ring by the ref: over to our corner first, then out.
		spot = Vector2(apron_spot().x - corner * 30.0, APRON_DEPTH)
		if Vector2(spot.x - global_position.x, spot.y - depth).length() > 25.0:
			on_ring = false
	var gap := Vector2(spot.x - global_position.x, spot.y - depth)
	if _back_left <= 0.0 or gap.length() < 20.0 or on_ring or not is_on_floor() and _back_left < BRAWL_BACK_TIME - 3.0:
		go_to_apron()
		return
	if ring.inside_ropes(global_position.x, depth):
		# Still in the ring: straight across to our corner.
		var way := Vector2(spot.x - global_position.x, spot.y - depth).normalized()
		velocity.x = way.x * run_speed * 0.6
		depth_velocity = way.y * run_speed * 0.6
		if absf(way.x) > 0.2:
			facing = 1 if way.x > 0.0 else -1
		return
	# Round the ring, not through it: out past our side first, along the
	# front or back if we're on the far side.
	var half_w := ring.width / 2.0
	var half_d := ring.depth / 2.0
	var our_side := (global_position.x - ring.global_position.x) * corner > half_w + 10.0
	var to := spot
	if not our_side:
		if absf(depth) > half_d + 15.0:
			to = Vector2(spot.x, depth)  # In front of (or behind) the ring: along it to our side.
		else:
			to = Vector2(global_position.x, half_d + 50.0)  # Far side: out to the front first.
	var dir := Vector2(to.x - global_position.x, to.y - depth)
	if dir.length() > 1.0:
		dir = dir.normalized()
	velocity.x = dir.x * run_speed * 0.6
	depth_velocity = dir.y * run_speed * 0.6
	if absf(dir.x) > 0.2:
		facing = 1 if dir.x > 0.0 else -1


## Rumble rule: over the top rope and both feet on the floor = eliminated.
## Rolling out under the bottom rope (or falling off the apron after
## climbing out) doesn't count until you've gone over the top.
func _track_ring_exit() -> void:
	var x := global_position.x
	if ring == null:
		return
	var inside := ring.inside_ropes(x, depth)
	var was_inside := ring.inside_ropes(_last_x, _last_depth)
	_last_x = x
	_last_depth = depth
	var at_ring_level := global_position.y <= ring.global_position.y + 2.0
	if inside and is_on_floor() and at_ring_level:
		_over_top = false  # Back in the ring.
	elif was_inside and not inside and at_ring_level:
		# Went through the ropes. Under them (rolling out) is safe; over the
		# top (or flying through them from a big hit or a throw) isn't.
		var rolled_under := ring.is_below_top_rope(global_position.y) \
				and state != State.HITSTUN and state != State.GRABBED and state != State.DIZZY
		_over_top = not rolled_under
	if _over_top and is_on_floor() and global_position.y > ring.global_position.y + 20.0:
		_over_top = false
		went_over_top.emit()


## At the top of a ladder with the briefcase hanging right above us?
func can_reach_briefcase() -> bool:
	if briefcase == null or state != State.CLIMBING or ladder == null or ladder.kind != Item.Kind.LADDER:
		return false
	if global_position.y > ladder.top_y() + 2.0:
		return false
	return absf(global_position.x - briefcase.global_position.x) < BRIEFCASE_REACH and absf(depth) < BRIEFCASE_REACH \
			and absf(global_position.y - 120.0 - briefcase.global_position.y) < 40.0


## Pulling the briefcase down right now (the 3D view raises our arms).
func is_reaching() -> bool:
	return _reaching


## An opponent on the same ladder, close enough to punch.
func _rival_on_ladder() -> Wrestler:
	for w in foes():
		if w.state == State.CLIMBING and w.ladder == ladder and absf(w.global_position.y - global_position.y) < 70.0:
			return w
	return null


func _note_tick_start() -> void:
	_prev_pos = global_position
	_prev_depth = depth


## Where to draw us this frame: between the last two physics ticks, so we
## move smoothly on screens faster than 60 Hz (and at Game Speed under 100%,
## which runs fewer ticks a second). A jump (a respawn) isn't smoothed.
func smooth_position() -> Vector2:
	if _prev_pos.distance_squared_to(global_position) > SMOOTH_SNAP * SMOOTH_SNAP:
		return global_position
	return _prev_pos.lerp(global_position, Engine.get_physics_interpolation_fraction())


func smooth_depth() -> float:
	if absf(_prev_depth - depth) > SMOOTH_SNAP:
		return depth
	return lerpf(_prev_depth, depth, Engine.get_physics_interpolation_fraction())


func is_flashing() -> bool:
	return _flash_left > 0.0


func is_blinking() -> bool:
	return _invincible_left > 0.0 and int(_invincible_left * 15) % 2 == 0


func shield_ratio() -> float:
	return _shield_hp / max_shield


func is_hitlagged() -> bool:
	return _hitlag_left > 0.0


# All controls go through these, so the CPU can stand in for a player.
# A controller's stick goes 8 ways (GameSettings.dir8): walking keeps how
# far it's pushed, and every move, throw and whip reads the same 8 ways.
func _input_dir() -> float:
	if brain:
		return brain.axis()
	if _stick8 != Vector2i.ZERO:
		return _stick8.x * _stick_push()
	return Input.get_axis(player_prefix + "left", player_prefix + "right")


## Down (toward the camera) is +1, up is -1.
func _depth_dir() -> float:
	if brain:
		return brain.depth_axis()
	if _stick8 != Vector2i.ZERO:
		return _stick8.y * _stick_push()
	return Input.get_axis(player_prefix + "up", player_prefix + "down")


## How far the stick is pushed (0 to 1). A flick of the right stick counts as all the way.
func _stick_push() -> float:
	return 1.0 if _flick_left > 0.0 else minf(_stick.length(), 1.0)


## Left / right as -1, 0 or 1 (and up / down below), for picking moves.
func _digital_x() -> int:
	return (1 if _pressed("right") else 0) - (1 if _pressed("left") else 0)


func _digital_y() -> int:
	return (1 if _pressed("down") else 0) - (1 if _pressed("up") else 0)


const STICK_ACTIONS := {"left": Vector2i(-1, 0), "right": Vector2i(1, 0), "up": Vector2i(0, -1), "down": Vector2i(0, 1)}


func _pressed(action: String) -> bool:
	if brain:
		return brain.is_pressed(action)
	if _stick8 != Vector2i.ZERO and STICK_ACTIONS.has(action):
		return _stick_has(_stick8, action)
	return Input.is_action_pressed(player_prefix + action)


func _stick_has(dir: Vector2i, action: String) -> bool:
	var want: Vector2i = STICK_ACTIONS[action]
	return (want.x != 0 and dir.x == want.x) or (want.y != 0 and dir.y == want.y)


## A new press this frame. Buttons in BUFFERED also count if they were
## pressed a moment ago and nothing has used them yet. Reading a buffered
## press uses it up.
func _just_pressed(action: String) -> bool:
	if action in BUFFERED:
		return _buffer.erase(action)
	return _raw_just_pressed(action)


func _raw_just_pressed(action: String) -> bool:
	if brain:
		return brain.is_just_pressed(action)
	if STICK_ACTIONS.has(action) and _flick_left > 0.0:
		return false  # A right-stick flick is a strike, not a tap (no running off two of them).
	if STICK_ACTIONS.has(action) and (_stick8 != Vector2i.ZERO or _stick8_was != Vector2i.ZERO):
		return _stick_has(_stick8, action) and not _stick_has(_stick8_was, action)
	return Input.is_action_just_pressed(player_prefix + action)


## A human's sticks, once a frame. The left one walks (8 ways). Flicking
## the right one is a strike in that direction (Settings > Controls > Right
## Stick), like pushing the left stick that way and pressing Strike.
func _read_sticks(delta: float) -> void:
	if brain:
		return
	var gs := get_node_or_null("/root/GameSettings")
	if gs == null:
		return
	var slot := clampi(player_prefix.substr(1, 1).to_int() - 1, 0, 3)
	_stick8_was = _stick8 if _flick_left <= 0.0 else _stick8_was
	_stick = gs.stick(slot)
	_stick8 = gs.dir8(_stick, 0.0001)
	_flick_left = maxf(_flick_left - delta, 0.0)
	var right: Vector2i = gs.dir8(gs.stick(slot, true), 0.6) if gs.right_stick_strikes else Vector2i.ZERO
	var downed := _pin_target() if right == Vector2i(0, 1) and _rstick_was == Vector2i.ZERO else null
	if downed and _may_pin(downed):
		_rs_pin_left = INPUT_BUFFER  # Right stick down by someone on the mat: the pin, like the 2K games.
	elif right != Vector2i.ZERO and _rstick_was == Vector2i.ZERO:
		_flick = right
		_flick_left = RIGHT_STICK_TIME
		_buffer["attack"] = INPUT_BUFFER
	_rstick_was = right
	if _flick_left > 0.0:
		_stick8 = _flick


## Once a frame, before anything reads the buttons.
func _read_buttons(delta: float) -> void:
	_read_sticks(delta)
	_shield_was_held = _shield_down
	_shield_down = _pressed("shield")
	# Fresh presses of the reversal buttons, and how soon after the last one.
	_rev_press = ""
	_since_rev_press += delta
	for action in REVERSAL_BUTTONS:
		var down := _pressed(action)
		if down and not _rev_was_down.get(action, false) and _rev_press == "":
			_rev_press = action
		_rev_was_down[action] = down
	if _rev_press != "":
		_rev_gap = _since_rev_press
		_since_rev_press = 0.0
	_rs_pin_left = maxf(_rs_pin_left - delta, 0.0)
	for action in _buffer.keys():
		_buffer[action] -= delta
		if _buffer[action] <= 0.0:
			_buffer.erase(action)
	for action in BUFFERED:
		if _raw_just_pressed(action):
			# Pressed while getting up: kept until we're on our feet.
			_buffer[action] = INPUT_BUFFER + (_getup_left if state == State.GETUP else 0.0)


## Keep presses for later, without reading anything else (frozen in hitlag).
func _buffer_presses() -> void:
	_read_sticks(get_physics_process_delta_time())
	for action in BUFFERED:
		if _raw_just_pressed(action):
			_buffer[action] = INPUT_BUFFER


## Forget buffered presses (after a hit, say, so nothing old fires later).
func _clear_buttons() -> void:
	_buffer.clear()
	_rs_pin_left = 0.0


# -------------------------------------------------------------- drawing
# This is the flat debug view (press F1 in game). What players normally see
# is the 3D arena in arena.tscn, which reads this wrestler's state.

func _draw() -> void:
	if not is_in_play():
		return
	var center := Vector2(0, -BODY_SIZE.y / 2.0)
	var shake := Vector2.ZERO
	if _hitlag_left > 0.0 and state == State.HITSTUN:
		shake = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	# Rotate around the middle of the body (used while being thrown).
	draw_set_transform_matrix(Transform2D(carry_rotation, center + shake) * Transform2D(0.0, -center))

	var color := body_color
	if _flash_left > 0.0:
		color = Color.WHITE
	elif _invincible_left > 0.0 and int(_invincible_left * 15) % 2 == 0:
		color.a = 0.35
	elif state == State.DIZZY:
		color = color.lerp(Color.YELLOW, 0.35)

	if _lying:
		draw_rect(LYING_HURTBOX, color)                                   # Flat on the mat.
		draw_circle(Vector2(38 * facing, -14), 13, color.lightened(0.35))
		draw_set_transform_matrix(Transform2D.IDENTITY)
		_draw_overlays()
		return
	draw_rect(_flip(Rect2(-22, -40, 44, 40)), color.darkened(0.5))   # Trunks and legs.
	draw_rect(_flip(Rect2(-22, -84, 44, 46)), color)                 # Torso.
	draw_circle(Vector2(0, -96), 14, color.lightened(0.35))          # Head.
	draw_rect(_flip(Rect2(2, -101, 12, 5)), Color.BLACK)             # Eye: shows facing.

	# Arm: reaches out over the hitbox while a move is active.
	if is_hitbox_active():
		var r := hitbox_rect()
		draw_rect(r, color.lightened(0.15))
	elif state == State.HOLDING or state == State.THROWING:
		draw_rect(_flip(Rect2(10, -72, 32, 12)), color.lightened(0.15))
	else:
		draw_rect(_flip(Rect2(-6, -80, 12, 34)), color.darkened(0.2))

	if state == State.SHIELD:
		var size := 0.5 + 0.5 * (_shield_hp / max_shield)
		draw_circle(center, 64.0 * size, Color(0.5, 0.85, 1.0, 0.35))

	draw_set_transform_matrix(Transform2D.IDENTITY)
	_draw_overlays()


func _draw_overlays() -> void:
	if state == State.DIZZY:  # Spinning stars.
		var t := Time.get_ticks_msec() / 200.0
		for i in 3:
			var a := t + i * TAU / 3.0
			draw_circle(Vector2(cos(a) * 22, -120 + sin(a) * 6), 4, Color.YELLOW)

	draw_string(ThemeDB.fallback_font, Vector2(-30, -122), tag,
			HORIZONTAL_ALIGNMENT_CENTER, 60, 16, body_color.lightened(0.3))

	if show_hitboxes:
		draw_rect(LYING_HURTBOX if _lying else stand_hurtbox(), Color(0.2, 1, 0.3, 0.6), false, 1.0)
		if is_hitbox_active():
			var hit_color := Color(0.8, 0.3, 1.0) if _move["type"] == "grab" else Color(1, 0.2, 0.2)
			draw_rect(hitbox_rect(), hit_color, false, 2.0)


## Mirror a rectangle drawn "facing right" when we face left.
func _flip(r: Rect2) -> Rect2:
	if facing < 0:
		return Rect2(-r.position.x - r.size.x, r.position.y, r.size.x, r.size.y)
	return r


func hitbox_rect() -> Rect2:
	var size: Vector2 = _move["hitbox_size"]
	return Rect2(hitbox_shape.position - size / 2.0, size)
