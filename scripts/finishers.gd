class_name Finishers
extends RefCounted
## Each wrestler's finisher, as a little animation timeline.
##
## A finisher plays like a cut-scene: both wrestlers are locked in and moved
## by hand along these keyframes, so every one can be its own show. Offsets
## are in 2D pixels from where the finisher started (the attacker's feet),
## for an attacker facing right; they get mirrored when facing left. Negative
## y is up. Between keyframes the positions slide smoothly; the pose (a frame
## name from WrestlerView.Frame) and "flip" (face the other way) switch at
## each keyframe. "spin" is in full turns, forward. A sixth value moves them
## toward (+) or away from (-) the camera, so one can slip past the other.
## Keys: [time, offset, pose, spin, flip, depth].
##
## "impact" is the moment it lands: the damage, the big camera shake and the
## crowd pop. "damage" is how much it does. (It only starts if the finisher
## strike connects, see Wrestler.FINISHER_STRIKE; after that it can't be escaped.)
## "beats" are things along the way, [time, power, kind]: a strike on the
## "victim" (the default) or the "attacker" (a flash and a camera jolt, no
## damage), a "slam" into the canvas, the "ropes" rattling, or a "mat" tune-up:
## the attacker stomping or slapping the canvas ("mat_partner" for the partner).
## "calls" are shouted on screen, [time, text]. "tremble" shakes someone,
## [from, to, "attacker"/"victim"]. "slow" are slow-motion windows,
## [from, to, speed], for hang time at the top of a jump.
## "shots" pick the camera angle, [from, to, kind] (see RingCamera.SHOTS:
## "low" to look up at a lift, "high" for a dive, "tight", "reverse",
## "wide", "crash"). Right after the impact it crashes in on its own.
## "pops" are the crowd going up on a big moment, [time, strength 0..1]:
## camera flashes all round the building and the lights flare.
## "impact_slow" is the slow motion after the impact, [speed, seconds].
## "rope": this finisher needs a rope this far in front of the attacker (or
## behind, if negative); it plays toward whichever side of the ring is
## nearer. "corner": play it by the back turnbuckle.
## Hit outside the ring (see Wrestler._start_finisher), a finisher with a
## "rope" throws them into the ring first, and one with "outside": "ladder"
## (a dive off the top rope) has a ladder brought over to dive off instead.

const IMPACT_CRASH := 0.4  ## The camera stays slammed in on the impact this long.
const TOP_ROPE := 82.0     ## How high up a "perch" on the top turnbuckle is, above the mat.

const TIMELINES := {
	# Hank: shrugs off their punches, powers up, three big right hands, whips
	# them into the ropes, big boot on the way back, plays to both sides of
	# the crowd, then runs the ropes and drops the leg.
	"hurricane_leg_drop": {
		"name": "HURRICANE LEG DROP", "duration": 7.3, "impact": 5.85, "damage": 26.0, "rope": 225.0,
		"beats": [[0.15, 4.0, "attacker"], [0.45, 4.0, "attacker"], [0.75, 5.0, "attacker"],  # Their punches do nothing...
				[1.78, 7.0], [2.03, 8.0], [2.28, 10.0],                # ...his three right hands do.
				[2.96, 3.0, "ropes"], [3.3, 13.0], [3.55, 10.0, "slam"],  # Ropes, BOOT, down they go.
				[4.75, 3.0, "ropes"]],
		"calls": [[0.55, "HE'S NOT FEELING IT!"], [1.3, "NO... NO... NO!"], [3.7, "LISTEN TO 'EM!"]],
		"tremble": [[0.15, 1.2, "attacker"]],
		"slow": [[3.25, 3.36, 0.3], [5.42, 5.7, 0.3]],
		"shots": [[0.12, 1.2, "tight"], [5.18, 5.85, "low"]],
		"pops": [[3.3, 0.5], [3.65, 0.3], [3.95, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.12, Vector2(0, 0), "hulk"],           # Their punches bounce off him...
			[1.2, Vector2(2, 0), "hulk"],
			[1.25, Vector2(5, 0), "point"],          # ...wag the finger...
			[1.35, Vector2(5, 0), "idle"],
			[1.45, Vector2(5, 0), "point"],
			[1.55, Vector2(5, 0), "idle"],
			[1.7, Vector2(5, 0), "jab_wind"],        # ...one...
			[1.78, Vector2(14, 0), "jab"],
			[1.95, Vector2(16, 0), "jab_wind"],      # ...two...
			[2.03, Vector2(26, 0), "jab"],
			[2.2, Vector2(28, 0), "jab_wind"],       # ...three...
			[2.28, Vector2(38, 0), "lariat"],
			[2.45, Vector2(48, 0), "grab"],          # ...off the ropes you go...
			[2.6, Vector2(52, 0), "whip"],
			[2.9, Vector2(70, 0), "boot_wind"],
			[3.3, Vector2(78, 0), "big_boot"],       # ...BIG BOOT.
			[3.5, Vector2(78, 0), "idle"],
			[3.65, Vector2(78, 0), "taunt"],         # Cup an ear to one side...
			[3.95, Vector2(78, 0), "taunt", 0.0, true],  # ...and the other...
			[4.25, Vector2(78, 0), "flex"],
			[4.45, Vector2(60, 0), "run", 0.0, true],    # ...run the ropes...
			[4.75, Vector2(-30, 0), "run", 0.0, true],
			[4.8, Vector2(-30, 0), "run"],
			[5.1, Vector2(90, 0), "run"],
			[5.18, Vector2(100, 0), "crouch"],
			[5.25, Vector2(115, -40), "rise"],       # ...jump...
			[5.5, Vector2(150, -160), "apex"],
			[5.7, Vector2(165, -110), "leg_drop"],   # ...and drop the leg across them.
			[5.85, Vector2(170, 0), "leg_drop"],
			[6.3, Vector2(170, 0), "leg_drop"],
			[6.45, Vector2(150, 0), "getup"],
			[6.7, Vector2(145, 0), "flex"],          # Soak it in.
			[7.0, Vector2(145, 0), "taunt", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.1, Vector2(56, 0), "jab_wind"],       # Punch...
			[0.15, Vector2(50, 0), "jab"],
			[0.3, Vector2(52, 0), "idle"],
			[0.4, Vector2(55, 0), "jab_wind"],       # ...punch...
			[0.45, Vector2(50, 0), "jab"],
			[0.6, Vector2(52, 0), "idle"],
			[0.7, Vector2(55, 0), "jab_wind"],       # ...punch...
			[0.75, Vector2(48, 0), "jab"],
			[0.95, Vector2(56, 0), "idle"],          # ...uh oh.
			[1.3, Vector2(58, 0), "block"],
			[1.78, Vector2(62, 0), "hurt"],
			[1.85, Vector2(75, 0), "hurt"],
			[2.03, Vector2(78, 0), "hurt"],
			[2.1, Vector2(90, 0), "hurt"],
			[2.28, Vector2(92, 0), "hurt"],
			[2.35, Vector2(100, 0), "dizzy"],
			[2.62, Vector2(110, 0), "run", 0.0, true],
			[2.9, Vector2(220, 0), "run", 0.0, true],
			[2.96, Vector2(228, 0), "hurt", 0.0, true],
			[3.05, Vector2(215, 0), "run"],
			[3.3, Vector2(128, 0), "run"],
			[3.38, Vector2(150, -45), "bounce", -0.15, true],
			[3.55, Vector2(175, 0), "lie_up", 0.0, true],
			[5.85, Vector2(175, 0), "lie_up", 0.0, true],
			[5.9, Vector2(175, -24), "bounce", 0.0, true],
			[6.05, Vector2(175, 0), "lie_up", 0.0, true],
		],
	},
	# Duke: uppercut lays them out, he struts to the ropes, climbs to the top
	# by the turnbuckle, points to the sky, and comes down from way up there.
	"diamond_elbow": {
		"name": "DIAMOND ELBOW FROM THE SKY", "duration": 5.6, "impact": 3.9, "damage": 25.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 11.0], [0.5, 9.0, "slam"], [1.8, 2.0, "ropes"]],
		"calls": [[2.2, "TO THE TOP!"], [5.0, "DAZZLIN'!"]],
		"slow": [[3.2, 3.55, 0.3]],
		"shots": [[1.8, 3.0, "low"], [3.0, 3.9, "high"]],
		"pops": [[2.15, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "grab"],
			[0.12, Vector2(5, 0), "uppercut_wind"],
			[0.2, Vector2(12, 0), "uppercut"],       # Uppercut lays them out...
			[0.45, Vector2(5, 0), "idle"],
			[0.6, Vector2(5, 0), "point"],           # ..."you, stay there"...
			[0.95, Vector2(0, 0), "run", 0.0, true], # ...strut to the corner...
			[1.35, Vector2(-112, 0), "run", 0.0, true],
			[1.42, Vector2(-120, -25), "climb", 0.0, true],  # ...climb...
			[1.62, Vector2(-124, -55), "climb", 0.0, true],
			[1.8, Vector2(-128, -82), "perch", 0.0, true],
			[2.0, Vector2(-128, -82), "perch"],      # ...turn round on the top rope...
			[2.15, Vector2(-128, -82), "point_up"],  # ...point to the sky...
			[2.55, Vector2(-128, -82), "taunt"],
			[2.85, Vector2(-128, -82), "perch"],
			[3.0, Vector2(-95, -160), "rise"],       # ...leap way, way up...
			[3.3, Vector2(-20, -250), "apex"],
			[3.55, Vector2(60, -255), "elbow_wind"],
			[3.75, Vector2(100, -150), "elbow_drop"],  # ...and come down elbow first.
			[3.9, Vector2(112, -5), "elbow_drop"],
			[4.3, Vector2(112, 0), "elbow_drop"],
			[4.45, Vector2(100, 0), "getup"],
			[4.7, Vector2(95, 0), "point"],
			[5.0, Vector2(95, 0), "taunt"],
			[5.3, Vector2(95, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.3, Vector2(80, -50), "bounce", -0.15, true],
			[0.5, Vector2(110, 0), "lie_up", 0.0, true],
			[1.4, Vector2(110, 0), "lie_up", 0.0, true],
			[1.5, Vector2(110, -6), "lie_up", 0.0, true],   # Stirring...
			[1.7, Vector2(110, 0), "lie_up", 0.0, true],
			[3.9, Vector2(110, 0), "lie_up", 0.0, true],
			[3.95, Vector2(110, -26), "bounce", 0.0, true],
			[4.1, Vector2(110, 0), "lie_up", 0.0, true],
		],
	},
	# Rayo: whips them into the ropes, kicks them in the gut so they double
	# over by the ropes, throws up the hand signs, slides out to the apron,
	# swings all the way round the top rope and kicks them in the face, then
	# springboards back in with a flipping splash.
	"relampago_swing": {
		"name": "RELAMPAGO SWING", "duration": 5.7, "impact": 4.32, "damage": 22.0, "rope": 250.0,
		"beats": [[0.66, 3.0, "ropes"], [0.98, 7.0], [3.0, 14.0], [3.12, 3.0, "ropes"], [3.4, 4.0, "ropes"]],
		"calls": [[1.2, "UNO..."], [1.5, "DOS..."], [3.0, "RAYO!"]],
		"slow": [[2.9, 3.06, 0.25], [3.7, 4.0, 0.3]],
		"shots": [[1.15, 1.75, "tight"], [2.4, 3.2, "reverse"], [3.4, 4.32, "high"]],
		"pops": [[3.0, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.22, Vector2(8, 0), "whip"],           # Into the ropes...
			[0.6, Vector2(8, 0), "idle"],
			[0.72, Vector2(40, 0), "run"],
			[0.9, Vector2(95, 0), "kick_wind"],
			[0.98, Vector2(105, 0), "big_boot"],     # ...kick to the gut on the way back.
			[1.1, Vector2(100, 0), "idle"],
			[1.15, Vector2(95, 0), "sign"],          # Uno...
			[1.45, Vector2(95, 0), "point"],         # ...dos...
			[1.75, Vector2(95, 0), "crouch"],
			[1.85, Vector2(120, 0), "run", 0.0, false, -35.0],  # ...run past them...
			[2.05, Vector2(200, 0), "run", 0.0, false, -35.0],
			[2.12, Vector2(215, 25), "kick", 0.0, false, -35.0],  # ...slide out under the bottom rope...
			[2.3, Vector2(259, 25), "kick", 0.0, false, -35.0],
			[2.4, Vector2(259, 0), "crouch", 0.0, true, -15.0],
			[2.5, Vector2(259, 0), "swing", 0.0, true],          # ...grab the top rope on the apron...
			[2.62, Vector2(304, -34), "swing", -0.25, true],     # ...legs out over the floor...
			[2.7, Vector2(289, -71), "swing", -0.375, true],
			[2.78, Vector2(252, -86), "swing", -0.5, true],      # ...all the way over the top...
			[2.86, Vector2(215, -71), "swing", -0.625, true],
			[2.94, Vector2(200, -34), "swing_kick", -0.75, true],  # ...and round through the ropes...
			[3.0, Vector2(203, -16), "swing_kick", -0.806, true],  # ...BOOT to the face.
			[3.2, Vector2(259, 0), "crouch", -1.0, true],        # Back onto the apron.
			[3.32, Vector2(259, 0), "crouch", -1.0, true],
			[3.4, Vector2(252, -80), "perch", -1.0, true],       # Up onto the top rope...
			[3.55, Vector2(225, -150), "rise", -1.1, true],      # ...springboard...
			[3.8, Vector2(170, -225), "tuck", -1.5, true],       # ...flip...
			[4.05, Vector2(110, -195), "tuck", -2.0, true],
			[4.2, Vector2(85, -90), "splash", -2.0, true],       # ...and splash down on them.
			[4.32, Vector2(82, 28), "splash", -2.0, true],
			[4.4, Vector2(82, 18), "splash", -2.0, true],
			[4.6, Vector2(60, 10), "lie_down", -2.0, true],
			[4.7, Vector2(40, 0), "getup", -2.0, true],
			[4.95, Vector2(35, 0), "crouch", -2.0, true],
			[5.1, Vector2(35, 0), "sign", -2.0, true],
			[5.4, Vector2(35, 0), "point_up", -2.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.22, Vector2(70, 0), "hurt", 0.0, true],
			[0.3, Vector2(90, 0), "run", 0.0, true],
			[0.6, Vector2(232, 0), "run", 0.0, true],
			[0.66, Vector2(240, 0), "hurt", 0.0, true],  # Hit the ropes...
			[0.75, Vector2(225, 0), "run"],              # ...on the way back...
			[0.98, Vector2(150, 0), "run"],
			[1.02, Vector2(155, 0), "doubled"],          # ...doubled over by the ropes.
			[1.3, Vector2(170, 0), "doubled"],
			[1.7, Vector2(180, 0), "doubled"],
			[3.0, Vector2(180, 0), "doubled"],
			[3.06, Vector2(200, -10), "hurt", 0.05],     # Snapped back into the ropes...
			[3.12, Vector2(215, -8), "hurt"],
			[3.3, Vector2(190, 0), "dizzy"],             # ...staggering...
			[3.6, Vector2(120, 0), "dizzy", 0.0, true],
			[3.75, Vector2(95, -15), "bounce"],          # ...and down.
			[3.85, Vector2(80, 0), "lie_up"],
			[4.32, Vector2(80, 0), "lie_up"],
			[4.36, Vector2(80, -20), "bounce"],
			[4.5, Vector2(80, 0), "lie_up"],
		],
	},
	# Sunny Tavita: ducks their lariat, raises the eyebrow, two jabs, scoops
	# them up sideways across his chest, hoists them high, and drives them
	# down into the canvas. Then a flex for the people.
	"boulder_slam": {
		"name": "THE TIDAL SLAM", "duration": 3.9, "impact": 2.05, "damage": 24.0,
		"beats": [[0.82, 5.0], [1.02, 6.0]],
		"calls": [[0.45, "HE'S FIRED UP!"]],
		"tremble": [[1.4, 1.72, "attacker"]],
		"slow": [[1.75, 1.95, 0.3]],
		"shots": [[0.45, 0.75, "tight"], [1.15, 1.95, "low"]],
		"pops": [[0.45, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.12, Vector2(-2, 0), "crouch"],        # Ducks the lariat...
			[0.32, Vector2(-5, 0), "idle"],
			[0.45, Vector2(-5, 0), "point"],         # ...one eyebrow, right at them...
			[0.75, Vector2(0, 0), "jab_wind"],
			[0.82, Vector2(10, 0), "jab"],           # ...jab...
			[0.95, Vector2(12, 0), "jab_wind"],
			[1.02, Vector2(20, 0), "jab"],           # ...jab...
			[1.15, Vector2(25, 0), "cradle"],        # ...scoop them up across the chest...
			[1.4, Vector2(22, 0), "cradle"],
			[1.7, Vector2(20, -6), "press_up"],      # ...up, up...
			[1.95, Vector2(40, 0), "slam_kneel"],    # ...and DOWN.
			[2.6, Vector2(45, 0), "slam_kneel"],
			[2.8, Vector2(40, 0), "getup"],
			[3.05, Vector2(35, 0), "flex"],
			[3.45, Vector2(35, 0), "point"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.05, Vector2(58, 0), "lariat_wind"],   # Swing...
			[0.22, Vector2(45, 0), "lariat"],        # ...and a miss.
			[0.4, Vector2(52, 0), "idle"],
			[0.82, Vector2(55, 0), "hurt"],
			[0.88, Vector2(62, 0), "hurt"],
			[1.02, Vector2(60, 0), "hurt"],
			[1.08, Vector2(66, 0), "dizzy"],
			[1.15, Vector2(55, -10), "hurt", 0.1],
			[1.35, Vector2(35, -55), "carried", 0.25],
			[1.4, Vector2(35, -58), "carried", 0.25],
			[1.7, Vector2(30, -95), "carried", 0.27],
			[1.95, Vector2(75, -25), "carried", 0.25],
			[2.05, Vector2(85, 0), "lie_up"],
			[2.1, Vector2(85, -28), "bounce"],
			[2.25, Vector2(85, 0), "lie_up"],
		],
	},
	# The Colossus: their punches bounce off his chest, he hushes the crowd,
	# lays in a chop that echoes round the building, takes them by the throat,
	# lifts them up to his full height and chokeslams them through the mat.
	"colossus_chokeslam": {
		"name": "COLOSSAL CHOKESLAM", "duration": 5.6, "impact": 3.75, "damage": 26.0,
		"beats": [[0.15, 3.0, "attacker"], [0.45, 3.0, "attacker"], [0.75, 4.0, "attacker"],
				[1.75, 11.0]],
		"calls": [[0.6, "HE DIDN'T EVEN FLINCH!"], [1.1, "SHHHH..."], [2.35, "BY THE THROAT!"]],
		"tremble": [[2.35, 3.25, "victim"], [2.6, 3.25, "attacker"]],
		"slow": [[3.5, 3.72, 0.3]],
		"shots": [[1.1, 1.55, "tight"], [2.35, 3.6, "low"]],
		"pops": [[1.75, 0.4], [2.6, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.12, Vector2(0, 0), "idle"],           # Let them punch...
			[0.95, Vector2(0, 0), "point"],          # ..."you done?"...
			[1.1, Vector2(0, 0), "shush"],           # ...shhhh...
			[1.55, Vector2(2, 0), "lariat_wind"],
			[1.75, Vector2(14, 0), "lariat"],        # ...CHOP.
			[2.0, Vector2(14, 0), "idle"],
			[2.2, Vector2(22, 0), "grab"],
			[2.35, Vector2(22, 0), "choke_lift"],    # By the throat, up to his full height...
			[3.3, Vector2(22, 0), "choke_lift"],
			[3.45, Vector2(28, 0), "press_throw"],   # ...and DOWN.
			[3.75, Vector2(36, 0), "slam_kneel"],
			[4.4, Vector2(36, 0), "slam_kneel"],
			[4.6, Vector2(30, 0), "getup"],
			[4.85, Vector2(28, 0), "point"],         # Points down at what's left of them.
			[5.2, Vector2(28, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.1, Vector2(56, 0), "jab_wind"],       # Punch...
			[0.15, Vector2(48, 0), "jab"],
			[0.3, Vector2(52, 0), "idle"],
			[0.4, Vector2(54, 0), "jab_wind"],       # ...punch...
			[0.45, Vector2(48, 0), "jab"],
			[0.6, Vector2(52, 0), "idle"],
			[0.7, Vector2(54, 0), "jab_wind"],       # ...punch.
			[0.75, Vector2(46, 0), "jab"],
			[0.95, Vector2(58, 0), "idle"],          # Uh oh.
			[1.75, Vector2(62, 0), "hurt"],
			[1.85, Vector2(72, 0), "hurt"],          # The chop rocks them back.
			[2.0, Vector2(74, 0), "dizzy"],
			[2.25, Vector2(70, 0), "hurt"],
			[2.35, Vector2(62, -12), "carried"],     # Up by the neck...
			[2.7, Vector2(60, -70), "carried"],
			[3.3, Vector2(60, -78), "carried"],
			[3.45, Vector2(66, -88), "carried", -0.05],  # ...up there for a moment...
			[3.62, Vector2(84, -36), "bounce", -0.15, true],  # ...and driven down on their back.
			[3.75, Vector2(92, 0), "lie_up", 0.0, true],
			[3.8, Vector2(92, -30), "bounce", 0.0, true],
			[3.95, Vector2(92, 0), "lie_up", 0.0, true],
		],
	},
	# Wee Clover: kicks them square in the shin, does a jig while they hop
	# about, chop-blocks them down, scurries up the turnbuckle, and comes off
	# the top with a frog splash. Then another jig.
	"clover_splash": {
		"name": "SHAMROCK SPLASH", "duration": 6.0, "impact": 4.4, "damage": 21.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 8.0], [1.48, 8.0], [1.7, 6.0, "slam"], [2.6, 2.0, "ropes"]],
		"calls": [[0.3, "RIGHT IN THE SHIN!"], [0.75, "HE'S DANCING!"], [3.0, "THE LUCK OF THE IRISH!"]],
		"slow": [[3.75, 4.05, 0.3]],
		"shots": [[0.5, 1.25, "tight"], [2.6, 3.65, "low"], [3.65, 4.4, "high"]],
		"pops": [[2.95, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(14, 0), "big_boot"],       # Shin kick!
			[0.42, Vector2(8, 0), "idle"],
			[0.5, Vector2(8, -6), "jig"],            # A little jig...
			[0.65, Vector2(8, 0), "jig", 0.0, true],
			[0.8, Vector2(8, -6), "jig"],
			[0.95, Vector2(8, 0), "jig", 0.0, true],
			[1.1, Vector2(8, -6), "jig"],
			[1.25, Vector2(8, 0), "idle"],
			[1.32, Vector2(10, 0), "kick_wind"],
			[1.45, Vector2(36, -18), "kick"],        # ...and chop the leg out.
			[1.6, Vector2(40, 0), "lie_down"],
			[1.7, Vector2(38, 0), "getup"],
			[1.85, Vector2(30, 0), "run", 0.0, true],    # Scurry to the corner...
			[2.3, Vector2(-112, 0), "run", 0.0, true],
			[2.36, Vector2(-120, -25), "climb", 0.0, true],  # ...climb...
			[2.5, Vector2(-124, -55), "climb", 0.0, true],
			[2.6, Vector2(-128, -82), "perch", 0.0, true],
			[2.8, Vector2(-128, -82), "perch"],
			[2.95, Vector2(-128, -82), "point_up"],  # ...to the top...
			[3.3, Vector2(-128, -82), "jig"],
			[3.5, Vector2(-128, -82), "perch"],
			[3.65, Vector2(-95, -150), "rise"],      # ...leap...
			[3.9, Vector2(-15, -225), "splash"],     # ...arms and legs out like a frog...
			[4.15, Vector2(60, -190), "splash"],
			[4.32, Vector2(92, -60), "splash"],
			[4.4, Vector2(98, -6), "splash"],        # ...SPLAT.
			[4.75, Vector2(98, 0), "splash"],
			[4.9, Vector2(88, 0), "getup"],
			[5.1, Vector2(84, -6), "jig"],
			[5.3, Vector2(84, 0), "jig", 0.0, true],
			[5.5, Vector2(84, -6), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.35, Vector2(64, -16), "hurt"],        # Hopping on one leg...
			[0.5, Vector2(66, 0), "hurt"],
			[0.65, Vector2(64, -16), "hurt"],
			[0.8, Vector2(62, 0), "hurt"],
			[0.95, Vector2(60, -16), "hurt"],
			[1.1, Vector2(58, 0), "hurt"],
			[1.25, Vector2(58, 0), "dizzy"],
			[1.48, Vector2(62, 0), "hurt"],
			[1.55, Vector2(74, -30), "bounce", -0.15, true],  # ...legs swept out.
			[1.7, Vector2(100, 0), "lie_up", 0.0, true],
			[2.6, Vector2(100, 0), "lie_up", 0.0, true],
			[2.7, Vector2(100, -5), "lie_up", 0.0, true],
			[2.8, Vector2(100, 0), "lie_up", 0.0, true],
			[4.4, Vector2(100, 0), "lie_up", 0.0, true],
			[4.45, Vector2(100, -22), "bounce", 0.0, true],
			[4.6, Vector2(100, 0), "lie_up", 0.0, true],
		],
	},
	# Silas Graves: holds on to their wrist, yanks them back into a
	# short-arm clothesline, waits for them to stagger up, front facelock,
	# DDT. Then he goes to the corner for the bag, and lays the snake on them.
	"serpent_ddt": {
		"name": "THE GRAVES DDT", "duration": 6.9, "impact": 2.4, "damage": 24.0,
		"rope": -150.0, "corner": true,
		"beats": [[0.72, 9.0], [0.95, 5.0, "slam"]],
		"calls": [[0.75, "SHORT-ARM CLOTHESLINE!"], [1.95, "HE'S GOT HIM HOOKED..."], [2.45, "DDT!"],
				[3.6, "HE'S GOING FOR THE BAG!"], [4.5, "NOT THE BAG!"]],
		"tremble": [[1.95, 2.15, "victim"]],
		"slow": [[2.25, 2.45, 0.3]],
		"shots": [[1.8, 2.4, "tight"], [4.5, 6.45, "tight"]],
		"pops": [[4.5, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.12, Vector2(0, 0), "grab"],           # Hold the wrist...
			[0.2, Vector2(0, 0), "whip"],            # ...send them out...
			[0.5, Vector2(4, 0), "grab"],            # ...and yank them back...
			[0.6, Vector2(8, 0), "lariat_wind"],
			[0.72, Vector2(22, 0), "lariat"],        # ...into the short-arm clothesline.
			[0.95, Vector2(22, 0), "idle"],
			[1.15, Vector2(22, 0), "point"],         # "Get up."
			[1.6, Vector2(26, 0), "idle"],
			[1.8, Vector2(40, 0), "headlock"],       # Front facelock...
			[2.2, Vector2(40, 0), "headlock"],
			[2.4, Vector2(34, 0), "ddt_fall"],       # ...and drop back. DDT.
			[2.95, Vector2(34, 0), "ddt_fall"],
			[3.1, Vector2(32, 0), "getup"],
			[3.35, Vector2(30, 0), "idle"],
			[3.55, Vector2(30, 0), "point", 0.0, true],  # Looks over at the corner...
			[3.75, Vector2(20, 0), "run", 0.0, true],
			[4.15, Vector2(-112, 0), "run", 0.0, true],
			[4.2, Vector2(-112, 0), "crouch", 0.0, true],  # ...opens the bag...
			[4.5, Vector2(-112, 0), "present"],      # ...and out comes the snake.
			[4.85, Vector2(-112, 0), "present", 0.0, true],
			[5.1, Vector2(-112, 0), "present"],
			[5.6, Vector2(48, 0), "present"],        # Brings it over...
			[5.75, Vector2(52, 0), "kneel_over"],    # ...and lays it right on them.
			[6.45, Vector2(52, 0), "kneel_over"],
			[6.6, Vector2(48, 0), "present"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(66, 0), "hurt", 0.0, true],
			[0.25, Vector2(80, 0), "run", 0.0, true],  # Sent away...
			[0.45, Vector2(112, 0), "run", 0.0, true],
			[0.5, Vector2(110, 0), "hurt", 0.0, true],  # ...snapped back by the arm...
			[0.6, Vector2(88, 0), "hurt", 0.0, true],
			[0.72, Vector2(64, 0), "hurt", 0.0, true],
			[0.8, Vector2(66, -42), "bounce", 0.15],    # ...turned inside out...
			[0.95, Vector2(60, 0), "lie_up"],
			[1.45, Vector2(60, 0), "lie_up"],
			[1.5, Vector2(60, 0), "getup"],          # ...slowly up...
			[1.75, Vector2(66, 0), "dizzy"],
			[1.85, Vector2(70, 0), "doubled"],       # ...head tucked under his arm...
			[2.2, Vector2(70, 0), "doubled"],
			[2.32, Vector2(66, -20), "carried", -0.3],  # ...and spiked on their head.
			[2.4, Vector2(60, 0), "lie_down"],
			[2.45, Vector2(60, -14), "lie_down"],
			[2.55, Vector2(60, 0), "lie_down"],
			[3.0, Vector2(72, 0), "lie_up", 0.0, true],  # Rolled over, out cold.
		],
	},
	# Hard Luck Hollis: kick to the gut, they double over, he turns, grabs the
	# head over his shoulder and sits down: the Hard Luck Drop. They pop up and flop
	# back down. Then two cans, smashed together, and a long drink.
	"ice_cold_stunner": {
		"name": "THE HARD LUCK DROP", "duration": 6.0, "impact": 0.95, "damage": 25.0,
		"beats": [[0.2, 8.0], [1.42, 8.0, "slam"], [2.75, 3.0, "attacker"], [3.8, 3.0, "attacker"]],
		"calls": [[0.25, "KICK TO THE GUT!"], [0.8, "HARD LUCK DROP!"], [2.2, "SOMEBODY GIVE HIM A DRINK!"],
				[4.4, "AND THAT'S THE FINAL WORD!"],
				[5.1, "THAT'S HARD LUCK!"]],
		"slow": [[0.82, 0.95, 0.3], [1.15, 1.42, 0.35]],
		"impact_slow": [0.22, 0.8],
		"shots": [[0.4, 0.95, "tight"], [1.12, 1.9, "low"], [2.15, 4.4, "tight"]],
		"pops": [[2.75, 0.5], [3.8, 0.4], [5.1, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(16, 0), "big_boot"],	   # Kick to the gut...
			[0.32, Vector2(16, 0), "boot_recover"],
			[0.4, Vector2(18, 0), "idle"],
			[0.46, Vector2(24, 0), "idle", 0.0, true],		 # ...spin round...
			[0.52, Vector2(30, 0), "stunner_grab", 0.0, true], # ...grab the head...
			[0.82, Vector2(32, 0), "stunner_grab", 0.0, true],
			[0.95, Vector2(32, 0), "sit_drop", 0.0, true],	 # ...and sit down. HARD LUCK DROP.
			[1.5, Vector2(32, 0), "sit_drop", 0.0, true],
			[1.65, Vector2(30, 0), "getup"],
			[1.85, Vector2(28, 0), "getup_rise"],
			[2.0, Vector2(28, 0), "idle"],
			[2.15, Vector2(28, 0), "toast"],		 # Two cans from ringside...
			[2.5, Vector2(28, 0), "toast", 0.0, true],
			[2.75, Vector2(28, 0), "toast"],		 # ...smashed together...
			[2.95, Vector2(28, 0), "point_up"],	  # ...and down the hatch.
			[3.5, Vector2(28, 0), "toast", 0.0, true],
			[3.8, Vector2(28, 0), "toast", 0.0, true],
			[4.0, Vector2(28, 0), "point_up", 0.0, true],
			[4.5, Vector2(28, 0), "toast"],
			[4.9, Vector2(28, 0), "flex"],
			[5.15, Vector2(28, 0), "point"],		 # 'Cause he said so.
			[5.6, Vector2(28, 0), "toast"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(58, 0), "hurt_gut"],
			[0.25, Vector2(56, 0), "doubled"],	   # Doubled over...
			[0.82, Vector2(58, 0), "doubled"],
			[0.95, Vector2(60, -16), "hurt", -0.05], # ...jaw on his shoulder...
			[1.03, Vector2(64, -62), "hurt", -0.1],  # ...shot straight up...
			[1.15, Vector2(74, -108), "bounce", -0.22, true],   # ...way up...
			[1.3, Vector2(90, -82), "bounce", -0.32, true],	 # ...and over backwards...
			[1.42, Vector2(100, 0), "lie_up", 0.0, true],	   # ...flat on their back.
			[1.48, Vector2(100, -34), "bounce", 0.0, true],
			[1.62, Vector2(102, 0), "lie_up", 0.0, true],
			[1.7, Vector2(102, -10), "bounce", 0.0, true],
			[1.8, Vector2(102, 0), "lie_up", 0.0, true],
		],
	},
	# The Night Warden: uppercut, they knock him flat... and he sits straight
	# up. They back off. He draws a thumb across his throat, turns them upside
	# down, drops to his knees: the Nightfall. Arms crossed on their chest.
	"tombstone_drop": {
		"name": "THE NIGHTFALL", "duration": 7.0, "impact": 4.1, "damage": 27.0,
		"beats": [[0.2, 8.0], [0.78, 6.0, "attacker"], [2.7, 3.0, "attacker"]],
		"calls": [[1.1, "THEY'VE DONE IT!"], [1.8, "HE SAT UP!"], [2.75, "LIGHTS OUT..."],
				[4.9, "GOOD... NIGHT."]],
		"tremble": [[3.4, 3.75, "attacker"], [1.95, 2.4, "victim"]],
		"slow": [[3.85, 4.12, 0.35]],
		"shots": [[1.8, 2.45, "tight"], [2.75, 3.1, "tight"], [3.45, 4.1, "low"]],
		"pops": [[1.8, 0.6], [4.75, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "uppercut_wind"],
			[0.2, Vector2(12, 0), "uppercut"],       # Uppercut...
			[0.45, Vector2(10, 0), "idle"],
			[0.78, Vector2(8, 0), "hurt"],           # ...they fight back...
			[0.88, Vector2(-8, -30), "bounce", 0.15, true],  # ...and he goes down.
			[1.05, Vector2(-30, 0), "lie_up", 0.0, true],
			[1.75, Vector2(-30, 0), "lie_up", 0.0, true],
			[1.8, Vector2(-30, 0), "sit_up"],        # Sits. Straight. Up.
			[2.3, Vector2(-30, 0), "sit_up"],
			[2.45, Vector2(-24, 0), "getup"],
			[2.65, Vector2(-20, 0), "idle"],
			[2.75, Vector2(-18, 0), "throat_slash"], # Thumb across the throat...
			[3.1, Vector2(-10, 0), "idle"],
			[3.3, Vector2(26, 0), "clinch"],
			[3.45, Vector2(28, 0), "cradle"],        # ...turns them upside down...
			[3.8, Vector2(28, 0), "cradle"],
			[4.1, Vector2(30, 0), "kneel_both"],     # ...and drops to his knees.
			[4.6, Vector2(30, 0), "kneel_both"],
			[4.75, Vector2(34, 0), "kneel_over"],    # Arms crossed on their chest.
			[6.1, Vector2(34, 0), "kneel_over"],
			[6.3, Vector2(30, 0), "getup"],
			[6.55, Vector2(28, 0), "throat_slash"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.3, Vector2(76, 0), "dizzy"],
			[0.6, Vector2(66, 0), "lariat_wind"],    # Swing...
			[0.78, Vector2(50, 0), "lariat"],        # ...connects!
			[1.05, Vector2(56, 0), "idle"],
			[1.15, Vector2(56, 0), "taunt", 0.0, true],  # Showing off to the crowd...
			[1.75, Vector2(56, 0), "taunt", 0.0, true],
			[1.85, Vector2(60, 0), "idle"],          # ...turn round...
			[1.95, Vector2(72, 0), "block"],         # ...and back away. Slowly.
			[2.4, Vector2(92, 0), "block"],
			[3.1, Vector2(92, 0), "block"],
			[3.3, Vector2(70, 0), "hurt"],
			[3.45, Vector2(62, -20), "carried", 0.25],
			[3.65, Vector2(52, -40), "carried", 0.5],   # Upside down, head down...
			[3.8, Vector2(52, -44), "carried", 0.5],
			[4.1, Vector2(54, -6), "carried", 0.5],     # ...SPIKED.
			[4.25, Vector2(62, -20), "bounce", 0.6],
			[4.4, Vector2(66, 0), "lie_up"],
		],
	},
	# Dandy Rex Royal: two chops, a strut for the ladies, begs off
	# when they fight back, flops face first, then chop-blocks the knee and
	# locks in the figure four.
	"royal_figure_four": {
		"name": "ROYAL FIGURE FOUR", "duration": 7.0, "impact": 4.7, "damage": 24.0,
		"beats": [[0.3, 7.0], [0.72, 8.0], [1.95, 4.0, "attacker"], [2.25, 5.0, "attacker"], [2.45, 3.0, "slam"],
				[3.4, 8.0], [3.6, 6.0, "slam"], [5.3, 2.0, "slam"], [5.8, 2.0, "slam"], [6.2, 2.0, "slam"]],
		"calls": [[0.32, "STRUTTIN'!"], [0.74, "STRUTTIN'!"], [1.1, "LOOK AT THAT STRUT!"], [2.45, "THE FLOP!"],
				[4.3, "FIGURE FOUR!"], [5.6, "STRUTTIN'!"]],
		"tremble": [[4.7, 6.4, "victim"], [4.7, 6.4, "attacker"]],
		"slow": [[2.35, 2.5, 0.4]],
		"shots": [[0.95, 1.75, "wide"], [2.35, 2.5, "crash"], [4.7, 6.4, "tight"]],
		"pops": [[0.3, 0.3], [0.72, 0.3], [5.6, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(2, 0), "lariat_wind"],
			[0.3, Vector2(14, 0), "lariat"],         # CHOP!
			[0.55, Vector2(16, 0), "lariat_wind"],
			[0.72, Vector2(28, 0), "lariat"],        # CHOP!
			[0.95, Vector2(28, 0), "strut", 0.0, true],  # Strut for the crowd...
			[1.15, Vector2(16, 0), "idle", 0.0, true],
			[1.35, Vector2(4, 0), "strut", 0.0, true],
			[1.55, Vector2(4, 0), "strut"],
			[1.75, Vector2(16, 0), "idle"],
			[1.95, Vector2(14, 0), "hurt"],          # They fight back...
			[2.05, Vector2(12, 0), "block"],         # ..."no, no, wait!"...
			[2.25, Vector2(12, 0), "hurt"],
			[2.35, Vector2(22, -10), "hurt", 0.12],  # ...and he flops, face first.
			[2.45, Vector2(30, 0), "lie_down"],
			[3.05, Vector2(30, 0), "lie_down"],
			[3.15, Vector2(28, 0), "getup"],
			[3.3, Vector2(36, 0), "sweep_wind"],
			[3.4, Vector2(44, 0), "leg_sweep"],      # Chop block to the knee.
			[3.7, Vector2(44, 0), "getup"],
			[3.9, Vector2(44, 0), "point", 0.0, true],   # To the crowd...
			[4.25, Vector2(44, 0), "stomp_wind"],    # ...step over the leg...
			[4.5, Vector2(36, 0), "crouch"],
			[4.7, Vector2(30, 0), "leg_lock"],       # ...and lock it in.
			[6.4, Vector2(30, 0), "leg_lock"],
			[6.55, Vector2(30, 0), "getup"],
			[6.75, Vector2(28, 0), "strut", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(64, 0), "hurt"],
			[0.45, Vector2(70, 0), "dizzy"],
			[0.72, Vector2(76, 0), "hurt"],
			[0.9, Vector2(84, 0), "dizzy"],
			[1.6, Vector2(76, 0), "idle"],
			[1.85, Vector2(60, 0), "jab_wind"],      # Punch...
			[1.95, Vector2(50, 0), "jab"],
			[2.1, Vector2(52, 0), "jab_wind"],       # ...punch...
			[2.25, Vector2(46, 0), "jab"],
			[2.5, Vector2(64, 0), "taunt", 0.0, true],   # ...showing off...
			[3.2, Vector2(64, 0), "idle"],
			[3.4, Vector2(66, 0), "hurt"],
			[3.48, Vector2(74, -26), "bounce", -0.15, true],  # ...knee gone...
			[3.6, Vector2(84, 0), "lie_up", 0.0, true],
			[5.2, Vector2(84, 0), "lie_up", 0.0, true],
			[5.3, Vector2(84, -10), "bounce", 0.0, true],     # ...slapping the mat in agony.
			[5.4, Vector2(84, 0), "lie_up", 0.0, true],
			[5.8, Vector2(84, -10), "bounce", 0.0, true],
			[5.9, Vector2(84, 0), "lie_up", 0.0, true],
			[6.2, Vector2(84, -10), "bounce", 0.0, true],
			[6.3, Vector2(84, 0), "lie_up", 0.0, true],
		],
	},
	# Magnus the Mountain: a headbutt from way up there, both hands round the
	# throat, a body slam that shakes the building, then he sits on them.
	"giant_sitdown": {
		"name": "THE MOUNTAIN SIT-DOWN", "duration": 6.0, "impact": 4.3, "damage": 28.0,
		"beats": [[0.35, 10.0], [2.25, 9.0, "slam"]],
		"calls": [[0.7, "HE'S CHOKING HIM!"], [1.6, "BODY SLAM!"], [3.4, "OH NO..."], [4.35, "HE SAT ON HIM!"]],
		"tremble": [[0.6, 1.4, "victim"], [1.65, 1.95, "attacker"]],
		"slow": [[4.05, 4.3, 0.3]],
		"shots": [[0.65, 1.4, "low"], [1.65, 2.25, "low"], [3.85, 4.3, "high"]],
		"pops": [[2.25, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(0, 0), "headbutt_wind"],
			[0.35, Vector2(12, 0), "headbutt"],      # Headbutt...
			[0.55, Vector2(12, 0), "grab"],
			[0.65, Vector2(16, 0), "choke_lift"],    # ...both hands round the throat...
			[1.4, Vector2(16, 0), "choke_lift"],
			[1.5, Vector2(12, 0), "clinch"],
			[1.65, Vector2(10, 0), "cradle"],        # ...scoop...
			[1.95, Vector2(10, -4), "press_up"],
			[2.15, Vector2(16, 0), "press_throw"],   # ...SLAM.
			[2.5, Vector2(16, 0), "idle"],
			[2.65, Vector2(16, 0), "point", 0.0, true],  # Shows the crowd...
			[3.0, Vector2(16, 0), "flex"],
			[3.4, Vector2(40, 0), "idle"],           # ...wanders over...
			[3.65, Vector2(70, 0), "crouch"],
			[3.85, Vector2(74, -40), "rise"],        # ...up...
			[4.1, Vector2(80, -24), "sit_drop"],     # ...and sits right down on them.
			[4.3, Vector2(80, -6), "sit_drop"],
			[5.2, Vector2(80, -6), "sit_drop"],
			[5.35, Vector2(76, 0), "getup"],
			[5.6, Vector2(72, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.35, Vector2(64, 0), "hurt"],
			[0.45, Vector2(72, 0), "dizzy"],
			[0.65, Vector2(60, -6), "hurt"],         # Choked, up on their toes.
			[1.4, Vector2(58, -6), "hurt"],
			[1.6, Vector2(46, -30), "carried", 0.25],
			[1.95, Vector2(36, -100), "carried", 0.25],  # Way up...
			[2.15, Vector2(70, -40), "carried", 0.25],
			[2.25, Vector2(84, 0), "lie_up", 0.0, true],
			[2.3, Vector2(84, -26), "bounce", 0.0, true],
			[2.45, Vector2(84, 0), "lie_up", 0.0, true],
			[4.3, Vector2(84, 0), "lie_up", 0.0, true],
			[4.34, Vector2(84, -14), "bounce", 0.0, true],
			[4.45, Vector2(84, 0), "lie_up", 0.0, true],
		],
	},
	# The Mangler: double-arm DDT, digs a sock out of his tights, shows it to
	# everybody, then the claw: they sink to their knees and pass out.
	"mangler_claw": {
		"name": "THE MANGLER CLAW", "duration": 6.4, "impact": 3.95, "damage": 25.0,
		"beats": [[0.85, 9.0, "slam"]],
		"calls": [[0.4, "DOUBLE-ARM DDT!"], [1.6, "HERE COMES THE CLAW!"], [2.6, "THE CLAW!"], [4.1, "IT'S OVER!"]],
		"tremble": [[2.5, 3.6, "victim"], [2.5, 3.6, "attacker"]],
		"slow": [[0.66, 0.85, 0.3], [3.55, 3.95, 0.35]],
		"shots": [[0.15, 0.66, "tight"], [1.3, 2.2, "tight"], [2.5, 3.6, "low"]],
		"pops": [[1.5, 0.6], [2.9, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(8, 0), "headlock"],	   # Hooks both arms...
			[0.6, Vector2(8, 0), "headlock"],
			[0.68, Vector2(6, -14), "headlock"],	 # ...a hop...
			[0.76, Vector2(6, 0), "ddt_fall"],	   # ...and drops back. DDT.
			[1.05, Vector2(6, 0), "ddt_fall"],
			[1.15, Vector2(8, 0), "getup"],
			[1.3, Vector2(8, 0), "crouch"],		  # Digs around in his tights...
			[1.5, Vector2(8, 0), "claw", 0.0, true],  # ...the sock!
			[1.9, Vector2(8, 0), "claw"],
			[2.2, Vector2(24, 0), "idle"],
			[2.5, Vector2(34, 0), "claw"],		   # Right in the mouth...
			[2.85, Vector2(36, 0), "choke_lift"],	# ...lifted off their feet by it...
			[3.4, Vector2(36, 0), "choke_lift"],
			[3.6, Vector2(40, 6), "claw"],		   # ...down they go...
			[3.95, Vector2(42, 8), "claw"],
			[4.2, Vector2(40, 0), "idle"],
			[4.5, Vector2(40, 0), "taunt", 0.0, true],
			[5.0, Vector2(40, 0), "claw", 0.0, true],  # The sock takes a bow.
			[5.7, Vector2(40, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(36, 0), "doubled"],	   # Bent over, arms hooked...
			[0.6, Vector2(36, 0), "doubled"],
			[0.68, Vector2(34, -30), "carried", -0.22],
			[0.78, Vector2(30, -18), "carried", -0.36],
			[0.85, Vector2(30, 0), "lie_down"],	  # ...face first.
			[0.9, Vector2(30, -14), "lie_down"],
			[1.0, Vector2(30, 0), "lie_down"],
			[1.6, Vector2(30, 0), "lie_down"],
			[1.7, Vector2(30, 0), "push_up"],		# Up, dazed...
			[1.85, Vector2(36, 0), "getup"],
			[2.1, Vector2(60, 0), "dizzy"],
			[2.5, Vector2(62, 0), "hurt"],		   # ...clawed...
			[2.85, Vector2(62, -34), "hurt"],		# ...up on the end of his arm...
			[3.4, Vector2(62, -38), "hurt"],
			[3.6, Vector2(64, 0), "kneel_both"],	 # ...sinking to their knees...
			[3.95, Vector2(66, 0), "kneel_both"],
			[4.0, Vector2(74, -8), "bounce", -0.1, true],  # ...out.
			[4.15, Vector2(84, 0), "lie_up", 0.0, true],
		],
	},
	# Switchblade Santos: jab, backhand, flicks his toothpick at them, then
	# hoists them up crucifix style, parades them round, and powerbombs them.
	"switchblade_edge": {
		"name": "THE SWITCHBLADE EDGE", "duration": 5.6, "impact": 3.3, "damage": 25.0,
		"beats": [[0.2, 6.0], [0.5, 8.0]],
		"calls": [[0.85, "FLICKS THE TOOTHPICK!"], [1.7, "HE'S GOT HIM UP!"], [4.3, "HERE COMES THE SWITCHBLADE!"]],
		"tremble": [[1.6, 2.7, "attacker"]],
		"slow": [[3.05, 3.3, 0.3]],
		"shots": [[0.85, 1.2, "tight"], [1.6, 2.8, "low"]],
		"pops": [[2.0, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(2, 0), "jab_wind"],
			[0.2, Vector2(12, 0), "jab"],            # Jab...
			[0.35, Vector2(12, 0), "lariat_wind"],
			[0.5, Vector2(20, 0), "lariat"],         # ...backhand...
			[0.75, Vector2(20, 0), "idle"],
			[0.85, Vector2(20, 0), "point"],         # ...flick.
			[1.2, Vector2(24, 0), "grab"],
			[1.3, Vector2(26, 0), "clinch"],
			[1.6, Vector2(24, 0), "press_up"],       # Up, arms out like a cross...
			[2.0, Vector2(24, 0), "press_up", 0.0, true],  # ...show them off...
			[2.4, Vector2(24, 0), "press_up"],
			[2.8, Vector2(30, 0), "press_throw"],    # ...and DOWN.
			[3.3, Vector2(36, 0), "slam_kneel"],
			[3.8, Vector2(36, 0), "slam_kneel"],
			[3.95, Vector2(32, 0), "getup"],
			[4.2, Vector2(30, 0), "point"],
			[4.7, Vector2(30, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.5, Vector2(66, 0), "hurt"],
			[0.6, Vector2(72, 0), "dizzy"],
			[1.2, Vector2(60, 0), "dizzy"],
			[1.35, Vector2(46, -40), "carried", 0.25],
			[1.6, Vector2(28, -112), "carried", 0.25],  # Held high, flat across his hands.
			[2.7, Vector2(28, -112), "carried", 0.25],
			[2.95, Vector2(66, -80), "carried", 0.4],
			[3.2, Vector2(84, -20), "bounce", -0.15, true],
			[3.3, Vector2(90, 0), "lie_up", 0.0, true],
			[3.35, Vector2(90, -26), "bounce", 0.0, true],
			[3.5, Vector2(90, 0), "lie_up", 0.0, true],
		],
	},
	# Cap Valor: two shoulder blocks, a wave in front of the face ("you
	# can't see me"), the five-finger shuffle, then up on the shoulders and
	# thrown down hard.
	"hustle_adjustment": {
		"name": "THE VALOR DROP", "duration": 7.2, "impact": 5.6, "damage": 26.0,
		"beats": [[0.28, 6.0], [0.5, 5.0, "slam"], [1.3, 6.0], [1.55, 5.0, "slam"], [3.3, 9.0]],
		"calls": [[1.7, "HE'S FIRED UP..."], [2.65, "THE FIST DROP!"], [4.8, "VALOR DROP!"]],
		"tremble": [[4.75, 5.3, "attacker"]],
		"slow": [[5.35, 5.6, 0.3]],
		"shots": [[1.65, 2.45, "tight"], [2.45, 3.05, "wide"], [4.7, 5.4, "low"]],
		"pops": [[1.65, 0.4], [3.3, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-4, 0), "spear_wind"],
			[0.28, Vector2(30, 0), "run"],           # Shoulder block!
			[0.5, Vector2(34, 0), "idle"],
			[1.0, Vector2(40, 0), "spear_wind"],
			[1.3, Vector2(64, 0), "run"],            # Again!
			[1.5, Vector2(68, 0), "idle"],
			[1.65, Vector2(68, 0), "wave", 0.0, true],  # Can't see me...
			[2.1, Vector2(68, 0), "wave"],
			[2.45, Vector2(68, 0), "strut"],         # ...the shuffle...
			[2.6, Vector2(76, 0), "strut", 0.0, true],
			[2.75, Vector2(84, 0), "strut"],
			[2.9, Vector2(90, 0), "strut", 0.0, true],
			[3.05, Vector2(96, 0), "crouch"],
			[3.15, Vector2(104, -40), "rise"],
			[3.3, Vector2(112, -6), "elbow_drop"],   # ...the fist drop.
			[3.6, Vector2(112, 0), "elbow_drop"],
			[3.75, Vector2(108, 0), "getup"],
			[4.0, Vector2(104, 0), "point"],
			[4.5, Vector2(112, 0), "clinch"],
			[4.7, Vector2(112, 0), "cradle"],        # Up on the shoulders...
			[4.9, Vector2(112, 0), "hulk"],
			[5.3, Vector2(112, 0), "hulk"],
			[5.4, Vector2(118, 0), "press_throw"],   # ...and DOWN.
			[5.6, Vector2(122, 0), "slam_kneel"],
			[6.1, Vector2(122, 0), "slam_kneel"],
			[6.3, Vector2(118, 0), "getup"],
			[6.5, Vector2(116, 0), "wave"],
			[6.9, Vector2(116, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.28, Vector2(64, 0), "hurt"],
			[0.36, Vector2(76, -30), "bounce", -0.15, true],
			[0.5, Vector2(90, 0), "lie_up", 0.0, true],
			[0.75, Vector2(90, 0), "getup"],
			[1.0, Vector2(92, 0), "idle"],
			[1.3, Vector2(96, 0), "hurt"],
			[1.4, Vector2(110, -30), "bounce", -0.15, true],
			[1.55, Vector2(126, 0), "lie_up", 0.0, true],
			[3.3, Vector2(126, 0), "lie_up", 0.0, true],
			[3.35, Vector2(126, -20), "bounce", 0.0, true],
			[3.5, Vector2(126, 0), "lie_up", 0.0, true],
			[3.9, Vector2(126, 0), "getup"],
			[4.3, Vector2(136, 0), "dizzy"],
			[4.55, Vector2(134, -20), "carried", 0.2],
			[4.75, Vector2(114, -74), "carried", 0.25],  # Across his shoulders.
			[5.3, Vector2(114, -74), "carried", 0.25],
			[5.45, Vector2(150, -70), "carried", 0.45],
			[5.6, Vector2(168, 0), "lie_up", 0.0, true],
			[5.65, Vector2(168, -24), "bounce", 0.0, true],
			[5.8, Vector2(168, 0), "lie_up", 0.0, true],
		],
	},
	# Kahu the Chief: leaping punch puts them down, he backs into a corner,
	# crouches and pounds the mat, roars, and spears them in half.
	"rulers_spear": {
		"name": "THE CHIEF'S SPEAR", "duration": 6.0, "impact": 4.25, "damage": 26.0,
		"beats": [[0.42, 11.0], [0.75, 6.0, "slam"], [1.7, 6.0, "mat"], [2.0, 6.0, "mat"]],
		"calls": [[0.45, "LEAPING PUNCH!"], [1.7, "HE'S SETTING UP..."], [2.6, "HEAR HIM ROAR!"],
				[5.2, "BOW TO THE CHIEF!"]],
		"tremble": [[2.55, 3.0, "attacker"]],
		"slow": [[4.15, 4.4, 0.3]],
		"shots": [[1.5, 3.4, "tight"], [3.6, 4.25, "reverse"]],
		"pops": [[1.7, 0.3], [2.0, 0.3], [2.55, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-10, 0), "crouch"],
			[0.25, Vector2(10, -34), "rise"],        # Off one foot...
			[0.42, Vector2(36, -20), "jab"],         # ...LEAPING PUNCH.
			[0.6, Vector2(44, 0), "crouch"],
			[0.75, Vector2(44, 0), "idle"],
			[0.95, Vector2(30, 0), "run", 0.0, true],    # Back off...
			[1.4, Vector2(-80, 0), "run", 0.0, true],
			[1.5, Vector2(-80, 0), "crouch"],        # ...crouch, pounding the mat...
			[1.7, Vector2(-80, 0), "slam_kneel"],
			[1.85, Vector2(-80, 0), "crouch"],
			[2.0, Vector2(-80, 0), "slam_kneel"],
			[2.15, Vector2(-80, 0), "crouch"],
			[2.55, Vector2(-80, 0), "hulk"],         # ...ROAR.
			[3.0, Vector2(-80, 0), "crouch"],
			[3.4, Vector2(-78, 0), "spear_wind"],
			[3.6, Vector2(-30, 0), "run"],
			[4.2, Vector2(84, 0), "run"],            # SPEAR.
			[4.4, Vector2(140, 0), "lie_down"],
			[4.9, Vector2(140, 0), "lie_down"],
			[5.1, Vector2(136, 0), "getup"],
			[5.35, Vector2(132, 0), "point_up"],
			[5.7, Vector2(132, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.42, Vector2(62, 0), "hurt"],
			[0.55, Vector2(90, -36), "bounce", -0.15, true],
			[0.75, Vector2(110, 0), "lie_up", 0.0, true],
			[2.3, Vector2(110, 0), "lie_up", 0.0, true],
			[2.45, Vector2(108, 0), "getup"],        # Getting up... bad idea.
			[2.9, Vector2(104, 0), "dizzy"],
			[3.4, Vector2(98, 0), "idle"],
			[4.25, Vector2(100, 0), "hurt"],
			[4.35, Vector2(140, -50), "bounce", -0.2, true],  # Folded in half.
			[4.5, Vector2(170, 0), "lie_up", 0.0, true],
			[4.55, Vector2(170, -22), "bounce", 0.0, true],
			[4.7, Vector2(170, 0), "lie_up", 0.0, true],
		],
	},
	# Golden Gage: forearm, up to the top rope for an elbow, kips up,
	# tunes up the band (stomp, stomp, stomp...), and superkicks them.
	"sweet_chin_serenade": {
		"name": "THE GOLDEN BOOT", "duration": 7.4, "impact": 6.3, "damage": 25.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 7.0], [0.45, 5.0, "slam"], [1.2, 2.0, "ropes"], [2.65, 10.0],
				[3.9, 4.0, "mat"], [4.3, 4.0, "mat"], [4.6, 5.0, "mat"], [4.84, 5.0, "mat"], [5.04, 6.0, "mat"], [5.2, 6.0, "mat"]],
		"calls": [[1.5, "TO THE TOP!"], [3.7, "HE'S STOMPING THE MAT!"], [6.35, "THE GOLDEN BOOT!"]],
		"slow": [[6.2, 6.45, 0.25]],
		"shots": [[1.6, 2.65, "high"], [3.7, 5.3, "tight"], [5.3, 6.3, "reverse"]],
		"pops": [[3.1, 0.4], [4.6, 0.3], [5.04, 0.4], [5.2, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.12, Vector2(2, 0), "jab_wind"],
			[0.2, Vector2(12, 0), "jab"],            # Forearm...
			[0.4, Vector2(10, 0), "idle"],
			[0.6, Vector2(0, 0), "run", 0.0, true],  # ...to the corner...
			[1.0, Vector2(-112, 0), "run", 0.0, true],
			[1.05, Vector2(-120, -25), "climb", 0.0, true],
			[1.25, Vector2(-124, -55), "climb", 0.0, true],
			[1.4, Vector2(-128, -82), "perch", 0.0, true],
			[1.6, Vector2(-128, -82), "perch"],
			[1.7, Vector2(-128, -82), "point_up"],
			[1.95, Vector2(-90, -150), "rise"],      # ...flying...
			[2.2, Vector2(0, -220), "apex"],
			[2.4, Vector2(60, -200), "elbow_wind"],
			[2.55, Vector2(90, -80), "elbow_drop"],
			[2.65, Vector2(98, -5), "elbow_drop"],   # ...elbow!
			[2.9, Vector2(98, 0), "elbow_drop"],
			[3.0, Vector2(92, 0), "lie_up", 0.0, true],
			[3.1, Vector2(88, -30), "tuck"],         # Kip up!
			[3.3, Vector2(80, 0), "crouch"],
			[3.4, Vector2(60, 0), "run", 0.0, true],
			[3.6, Vector2(36, 0), "idle"],
			[3.7, Vector2(36, 0), "stomp_wind"],     # Stomp...
			[3.9, Vector2(36, 0), "stomp"],
			[4.1, Vector2(36, 0), "stomp_wind"],     # ...stomp...
			[4.3, Vector2(36, 0), "stomp"],
			[4.45, Vector2(36, 0), "stomp_wind"],    # ...faster...
			[4.6, Vector2(36, 0), "stomp"],
			[4.72, Vector2(36, 0), "stomp_wind"],
			[4.84, Vector2(36, 0), "stomp"],
			[4.94, Vector2(36, 0), "stomp_wind"],
			[5.04, Vector2(36, 0), "stomp"],
			[5.12, Vector2(36, 0), "stomp_wind"],
			[5.2, Vector2(36, 0), "stomp"],
			[5.3, Vector2(36, 0), "crouch"],         # ...waiting...
			[6.05, Vector2(36, 0), "boot_wind"],
			[6.3, Vector2(50, 0), "big_boot"],       # SUPERKICK.
			[6.55, Vector2(50, 0), "big_boot"],
			[6.7, Vector2(46, 0), "idle"],
			[6.9, Vector2(46, 0), "point_up"],
			[7.15, Vector2(46, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.3, Vector2(85, -30), "bounce", -0.15, true],
			[0.45, Vector2(100, 0), "lie_up", 0.0, true],
			[2.65, Vector2(100, 0), "lie_up", 0.0, true],
			[2.7, Vector2(100, -22), "bounce", 0.0, true],
			[2.85, Vector2(100, 0), "lie_up", 0.0, true],
			[4.6, Vector2(100, 0), "lie_up", 0.0, true],
			[4.7, Vector2(100, 0), "getup"],         # Up... slowly...
			[5.3, Vector2(96, 0), "getup"],
			[5.5, Vector2(92, 0), "dizzy"],          # ...turns round...
			[6.3, Vector2(88, 0), "dizzy"],
			[6.32, Vector2(90, -6), "hurt", -0.05],
			[6.45, Vector2(130, -60), "bounce", -0.2, true],
			[6.6, Vector2(150, 0), "lie_up", 0.0, true],
			[6.65, Vector2(150, -22), "bounce", 0.0, true],
			[6.8, Vector2(150, 0), "lie_up", 0.0, true],
		],
	},
	# Mr. Bigsby: the power walk, there and back again, a slap that spins
	# them round twice, "YOU'RE DONE HERE!", and a cheap elbow on the way out.
	"pink_slip": {
		"name": "THE PINK SLIP", "duration": 6.8, "impact": 2.45, "damage": 22.0,
		"beats": [[3.15, 6.0, "slam"], [4.9, 7.0]],
		"calls": [[0.3, "THE BOSS WALK!"], [2.6, "WHAT A SLAP!"], [3.35, "YOU'RE DONE HERE!"], [5.0, "AND STAY OUT!"]],
		"slow": [[2.36, 2.45, 0.3], [4.66, 4.84, 0.3]],
		"impact_slow": [0.22, 0.9],
		"shots": [[0.15, 2.15, "wide"], [2.15, 2.45, "tight"], [3.25, 3.85, "tight"], [4.5, 4.9, "high"]],
		"pops": [[1.35, 0.3], [3.3, 0.8], [4.9, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-6, 0), "strut", 0.0, true],   # Power walk away...
			[0.35, Vector2(-22, 0), "idle", 0.0, true],
			[0.55, Vector2(-38, 0), "strut", 0.0, true],
			[0.75, Vector2(-54, 0), "idle", 0.0, true],
			[0.95, Vector2(-70, 0), "strut", 0.0, true],
			[1.15, Vector2(-74, 0), "point", 0.0, true],
			[1.35, Vector2(-74, 0), "strut"],		# ...and back.
			[1.55, Vector2(-50, 0), "idle"],
			[1.75, Vector2(-26, 0), "strut"],
			[1.95, Vector2(-2, 0), "idle"],
			[2.15, Vector2(20, 0), "strut"],
			[2.3, Vector2(24, 0), "jab_wind"],
			[2.45, Vector2(30, 0), "jab"],		   # SLAP.
			[2.6, Vector2(30, 0), "jab_recover"],
			[2.75, Vector2(30, 0), "idle"],
			[3.3, Vector2(30, 0), "point"],		  # YOU'RE DONE HERE!
			[3.8, Vector2(30, 0), "strut", 0.0, true],
			[4.1, Vector2(30, 0), "strut"],
			[4.45, Vector2(56, 0), "crouch"],
			[4.58, Vector2(64, -70), "rise"],		# Up...
			[4.72, Vector2(76, -92), "apex"],
			[4.82, Vector2(84, -50), "elbow_drop"],  # ...and a cheap elbow on the way out.
			[4.9, Vector2(90, -6), "elbow_drop"],
			[5.25, Vector2(90, 0), "elbow_drop"],
			[5.4, Vector2(86, 0), "getup"],
			[5.65, Vector2(80, 0), "strut", 0.0, true],
			[5.95, Vector2(64, 0), "strut", 0.0, true],
			[6.3, Vector2(60, 0), "point"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.4, Vector2(60, 0), "idle"],
			[0.6, Vector2(60, 0), "point"],		  # Laughing at him...
			[1.0, Vector2(60, 0), "taunt", 0.0, true],
			[1.6, Vector2(60, 0), "idle"],
			[2.45, Vector2(62, 0), "hurt"],		  # ...spun round...
			[2.52, Vector2(66, -10), "dizzy", 0.0, true],
			[2.6, Vector2(68, -16), "hurt"],
			[2.68, Vector2(70, -16), "dizzy", 0.0, true],
			[2.76, Vector2(72, -12), "hurt"],
			[2.84, Vector2(74, -6), "dizzy", 0.0, true],
			[2.92, Vector2(76, 0), "stagger"],
			[3.0, Vector2(84, -26), "bounce", -0.15, true],  # ...and down.
			[3.15, Vector2(96, 0), "lie_up", 0.0, true],
			[4.9, Vector2(96, 0), "lie_up", 0.0, true],
			[4.95, Vector2(96, -24), "bounce", 0.0, true],
			[5.1, Vector2(96, 0), "lie_up", 0.0, true],
		],
	},
	# Chip Bigsby: shuffling punches, whips them into the corner where they
	# slump down, runs to the far corner, climbs, and flies the whole width of
	# the ring with a dropkick. Corner to corner!
	"coast_to_coast": {
		"name": "CORNER TO CORNER", "duration": 5.9, "impact": 4.35, "damage": 24.0, "rope": 225.0, "corner": true,
		"beats": [[0.15, 4.0], [0.45, 5.0], [0.75, 7.0], [1.4, 4.0, "ropes"], [2.9, 2.0, "ropes"]],
		"calls": [[0.3, "SHUFFLE, SHUFFLE..."], [1.6, "HE'S GOING CORNER TO CORNER!"], [4.4, "CORNER TO CORNER!"]],
		"slow": [[3.75, 4.2, 0.45]],
		"shots": [[3.0, 3.55, "low"], [3.55, 4.35, "wide"]],
		"pops": [[3.15, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, -10), "jab_wind"],
			[0.15, Vector2(10, -6), "jab"],          # Hop...
			[0.3, Vector2(14, 0), "jab_wind"],
			[0.45, Vector2(22, -10), "jab"],         # ...hop...
			[0.6, Vector2(26, 0), "jab_wind"],
			[0.75, Vector2(34, -8), "jab"],          # ...punch!
			[0.9, Vector2(36, 0), "grab"],
			[1.05, Vector2(38, 0), "whip"],          # Into the corner...
			[1.45, Vector2(38, 0), "point"],
			[1.7, Vector2(20, 0), "run", 0.0, true], # ...all the way to the other one...
			[2.5, Vector2(-487, 0), "run", 0.0, true],
			[2.55, Vector2(-492, -25), "climb", 0.0, true],
			[2.7, Vector2(-495, -55), "climb", 0.0, true],
			[2.85, Vector2(-499, -82), "perch", 0.0, true],
			[3.0, Vector2(-499, -82), "perch"],
			[3.15, Vector2(-499, -82), "point"],     # ...lines it up...
			[3.4, Vector2(-499, -82), "perch"],
			[3.55, Vector2(-450, -170), "rise"],     # ...and FLIES...
			[3.9, Vector2(-160, -260), "kick_wind"],
			[4.2, Vector2(110, -120), "kick"],
			[4.35, Vector2(170, -42), "kick"],       # ...dropkick, right in the corner.
			[4.5, Vector2(150, 0), "lie_up", 0.0, true],
			[4.9, Vector2(150, 0), "lie_up", 0.0, true],
			[5.0, Vector2(146, 0), "getup"],
			[5.25, Vector2(140, 0), "point_up"],
			[5.6, Vector2(140, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(64, 0), "hurt"],
			[0.45, Vector2(72, 0), "hurt"],
			[0.75, Vector2(82, 0), "hurt"],
			[0.9, Vector2(86, 0), "dizzy"],
			[1.05, Vector2(92, 0), "run", 0.0, true],
			[1.35, Vector2(200, 0), "run", 0.0, true],
			[1.4, Vector2(208, 0), "hurt"],          # Slam into the turnbuckle...
			[1.6, Vector2(204, 0), "sit_up"],        # ...and slump down.
			[4.35, Vector2(204, 0), "sit_up"],
			[4.4, Vector2(208, -8), "hurt", -0.1],
			[4.55, Vector2(196, 0), "lie_up", 0.0, true],
		],
	},
	# Bram Steele: backbreaker, second-rope elbow, then he steps through the
	# legs, turns them over and sits back in the Sharpshooter.
	"brent_sharpshooter": {
		"name": "THE SHARPSHOOTER", "duration": 7.4, "impact": 4.7, "damage": 25.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.45, 9.0], [2.45, 9.0], [5.6, 2.0, "slam"], [6.1, 2.0, "slam"]],
		"calls": [[0.5, "BACKBREAKER!"], [1.7, "OFF THE SECOND ROPE!"], [4.5, "SHARPSHOOTER!"],
				[6.9, "TEXTBOOK!"]],
		"tremble": [[4.7, 6.5, "attacker"], [4.7, 6.5, "victim"]],
		"slow": [[2.3, 2.45, 0.35]],
		"shots": [[1.6, 2.45, "low"], [4.5, 6.5, "tight"]],
		"pops": [[4.5, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.2, Vector2(8, 0), "knee_up"],         # Backbreaker...
			[0.6, Vector2(8, 0), "knee_up"],
			[0.8, Vector2(6, 0), "getup"],
			[1.0, Vector2(0, 0), "run", 0.0, true],  # ...to the corner...
			[1.4, Vector2(-112, 0), "run", 0.0, true],
			[1.45, Vector2(-118, -20), "climb", 0.0, true],
			[1.6, Vector2(-122, -46), "perch", 0.0, true],  # ...second rope...
			[1.8, Vector2(-122, -46), "perch"],
			[1.95, Vector2(-80, -110), "rise"],
			[2.15, Vector2(-10, -130), "elbow_wind"],
			[2.35, Vector2(50, -40), "elbow_drop"],
			[2.45, Vector2(56, -4), "elbow_drop"],   # ...elbow.
			[2.75, Vector2(56, 0), "elbow_drop"],
			[2.9, Vector2(50, 0), "getup"],
			[3.1, Vector2(44, 0), "point", 0.0, true],  # A point to the crowd...
			[3.5, Vector2(30, 0), "idle"],
			[3.7, Vector2(26, 0), "stomp_wind"],     # ...step through the legs...
			[3.9, Vector2(24, 0), "crouch"],
			[4.3, Vector2(24, 0), "crouch"],
			[4.5, Vector2(22, 0), "sharpshoot"],     # ...turn them over and sit back.
			[6.5, Vector2(20, 0), "sharpshoot"],
			[6.65, Vector2(20, 0), "getup"],
			[6.9, Vector2(18, 0), "point"],
			[7.2, Vector2(18, 0), "point", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(30, -40), "carried", 0.25],
			[0.45, Vector2(24, -46), "carried", 0.25],  # Across the knee...
			[0.6, Vector2(24, -44), "carried", 0.25],
			[0.8, Vector2(60, 0), "lie_up", 0.0, true],
			[2.45, Vector2(60, 0), "lie_up", 0.0, true],
			[2.5, Vector2(60, -22), "bounce", 0.0, true],
			[2.65, Vector2(60, 0), "lie_up", 0.0, true],
			[4.3, Vector2(60, 0), "lie_up", 0.0, true],
			[4.4, Vector2(60, -14), "bounce", 0.0, true],   # Turned over...
			[4.5, Vector2(60, 0), "lie_down", 0.0, true],
			[5.6, Vector2(60, 0), "lie_down", 0.0, true],
			[5.65, Vector2(60, -8), "lie_down", 0.0, true],  # ...slapping the mat...
			[5.75, Vector2(60, 0), "lie_down", 0.0, true],
			[6.1, Vector2(60, -8), "lie_down", 0.0, true],
			[6.2, Vector2(60, 0), "lie_down", 0.0, true],
		],
	},
	# Jukebox Johnny: shakes his hips for the crowd, grabs his guitar from
	# ringside and serenades them, smashes it over the head of whoever comes
	# at him, then a side headlock, a swing round, and a neckbreaker.
	"shimmy_rattle_roll": {
		"name": "THE JUKEBOX SMASH", "duration": 6.6, "impact": 4.35, "damage": 23.0,
		"beats": [[2.6, 12.0]],
		"calls": [[0.2, "HE SAYS HE'S THE GREATEST!"], [1.3, "HE'S GOT HIS GUITAR!"], [2.62, "OVER THE HEAD!"],
				[4.4, "THE JUKEBOX SMASH!"], [5.4, "WHAT A SHOW!"]],
		"tremble": [[3.55, 3.85, "victim"]],
		"slow": [[2.52, 2.72, 0.2], [4.15, 4.35, 0.3]],
		"shots": [[1.2, 2.2, "tight"], [2.4, 2.8, "crash"], [3.9, 4.35, "low"]],
		"pops": [[1.2, 0.3], [2.6, 0.9], [5.4, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-4, 0), "strut", 0.0, true],  # Shake those hips...
			[0.35, Vector2(-4, -4), "jig", 0.0, true],
			[0.55, Vector2(-4, 0), "strut", 0.0, true],
			[0.75, Vector2(-4, -4), "jig"],
			[1.0, Vector2(-6, 0), "crouch", 0.0, true],  # ...grab the guitar from ringside...
			[1.2, Vector2(-6, 0), "strum", 0.0, true],   # ...a little number for the fans...
			[1.45, Vector2(-6, -3), "strum", 0.0, true],
			[1.7, Vector2(-6, 0), "strum", 0.0, true],
			[1.95, Vector2(-6, -3), "strum", 0.0, true],
			[2.2, Vector2(-6, 0), "strum"],              # ...here they come...
			[2.4, Vector2(-2, 0), "guitar_up"],
			[2.6, Vector2(10, 0), "guitar_smash"],       # ...CRASH.
			[3.0, Vector2(10, 0), "idle"],
			[3.4, Vector2(28, 0), "grab"],
			[3.55, Vector2(30, 0), "headlock"],          # Side headlock...
			[3.85, Vector2(30, 0), "headlock"],
			[4.05, Vector2(36, -22), "headlock", 0.0, true],  # ...swing round...
			[4.2, Vector2(40, -16), "headlock"],
			[4.35, Vector2(40, 0), "sit_drop"],          # ...and drop. Neckbreaker.
			[4.8, Vector2(40, 0), "sit_drop"],
			[4.95, Vector2(36, 0), "getup"],
			[5.15, Vector2(32, 0), "strut", 0.0, true],
			[5.4, Vector2(32, -4), "jig", 0.0, true],
			[5.65, Vector2(32, 0), "strut"],
			[5.9, Vector2(32, -4), "jig"],
			[6.2, Vector2(32, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(66, 0), "idle"],
			[0.9, Vector2(66, 0), "point"],              # "Are you kidding me?"
			[1.6, Vector2(66, 0), "idle"],
			[1.95, Vector2(62, 0), "run"],               # Charging in...
			[2.35, Vector2(36, 0), "lariat_wind"],
			[2.6, Vector2(34, 0), "hurt"],               # ...and a guitar to the head.
			[2.66, Vector2(40, -8), "hurt", -0.06],
			[2.76, Vector2(46, 0), "stagger"],
			[2.95, Vector2(46, 0), "dizzy"],
			[3.4, Vector2(52, 0), "dizzy"],
			[3.55, Vector2(52, 0), "doubled"],           # Head under his arm...
			[3.85, Vector2(52, 0), "doubled"],
			[4.05, Vector2(60, -34), "hurt", -0.15],     # ...swung round, feet off the mat...
			[4.2, Vector2(64, -52), "carried", -0.3],
			[4.35, Vector2(64, 0), "lie_up"],            # ...flat on their back.
			[4.4, Vector2(64, -26), "bounce"],
			[4.55, Vector2(64, 0), "lie_up"],
		],
	},
	# Lakeshore Lars: two kicks to the chest, a word for the crowd, then up
	# on his shoulders, dropped, and a knee right in the face as they fall.
	"go_to_sleep": {
		"name": "LIGHTS OUT KNEE", "duration": 5.5, "impact": 3.28, "damage": 25.0,
		"beats": [[0.3, 6.0], [0.85, 7.0]],
		"calls": [[1.15, "UP ON THE SHOULDERS!"], [2.45, "LIGHTS OUT KNEE!"], [4.1, "GOODNIGHT!"]],
		"tremble": [[2.3, 2.85, "attacker"]],
		"slow": [[3.08, 3.28, 0.2]],
		"impact_slow": [0.22, 0.8],
		"shots": [[1.15, 1.6, "tight"], [1.8, 2.95, "low"], [2.95, 3.28, "tight"]],
		"pops": [[1.15, 0.4], [2.25, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-2, 0), "boot_wind"],
			[0.3, Vector2(6, 0), "big_boot"],		# Kick...
			[0.42, Vector2(6, 0), "boot_recover"],
			[0.5, Vector2(6, 0), "idle"],
			[0.65, Vector2(8, 0), "boot_wind"],
			[0.85, Vector2(14, 0), "big_boot"],	  # ...kick.
			[0.97, Vector2(14, 0), "boot_recover"],
			[1.05, Vector2(14, 0), "idle"],
			[1.15, Vector2(14, 0), "point"],		 # A word for the crowd...
			[1.6, Vector2(14, 0), "idle"],
			[1.8, Vector2(40, 0), "grab"],
			[2.0, Vector2(44, 0), "cradle"],		 # ...up on the shoulders...
			[2.25, Vector2(44, 0), "hulk"],
			[2.95, Vector2(44, 0), "hulk"],
			[3.05, Vector2(46, -8), "press_up"],	 # ...tossed up off them...
			[3.17, Vector2(48, 0), "crouch"],
			[3.28, Vector2(50, -12), "knee"],		# ...KNEE.
			[3.65, Vector2(50, 0), "knee"],
			[3.8, Vector2(48, 0), "idle"],
			[4.1, Vector2(48, 0), "point"],
			[4.7, Vector2(48, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(62, 0), "hurt_gut"],
			[0.36, Vector2(66, 0), "doubled"],
			[0.6, Vector2(66, 0), "idle"],
			[0.85, Vector2(68, 0), "hurt_gut"],
			[0.9, Vector2(72, 0), "doubled"],
			[1.2, Vector2(70, 0), "dizzy"],
			[1.8, Vector2(62, 0), "dizzy"],
			[2.0, Vector2(56, -12), "hurt", 0.1],
			[2.25, Vector2(46, -66), "carried", 0.25],   # Across his shoulders.
			[2.95, Vector2(46, -66), "carried", 0.25],
			[3.08, Vector2(56, -98), "carried", 0.08],   # Tossed up...
			[3.2, Vector2(60, -48), "hurt", -0.02],	  # ...falling face first...
			[3.28, Vector2(62, -26), "hurt", -0.05],	 # ...into the knee...
			[3.36, Vector2(70, -46), "bounce", -0.25],   # ...snapped back...
			[3.5, Vector2(80, -12), "bounce", -0.15],
			[3.6, Vector2(84, 0), "lie_down"],		   # ...and out cold.
			[3.65, Vector2(84, -14), "lie_down"],
			[3.78, Vector2(84, 0), "lie_down"],
		],
	},
	# Bjorn Halvorsen: a trip to German suplexes (three German suplexes, each one
	# back the other way), then up on his shoulders for the Tornado Toss.
	"beast_f5": {
		"name": "THE TORNADO TOSS", "duration": 7.4, "impact": 5.95, "damage": 28.0,
		"beats": [[0.95, 7.0, "slam"], [2.45, 7.0, "slam"], [3.95, 8.0, "slam"]],
		"calls": [[0.75, "GERMAN SUPLEX!"], [2.3, "TWO!"], [3.8, "AND ANOTHER ONE!"], [5.0, "HE'S GOT HIM ON HIS SHOULDERS!"],
				[6.4, "TORNADO TOSS!"]],
		"tremble": [[5.05, 5.55, "attacker"]],
		"slow": [[0.82, 0.95, 0.4], [5.75, 5.95, 0.3]],
		"shots": [[0.6, 0.95, "low"], [2.0, 2.45, "reverse"], [3.5, 3.95, "low"], [5.05, 5.95, "low"]],
		"pops": [[0.95, 0.4], [2.45, 0.5], [3.95, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.2, Vector2(20, 0), "walk_a"],
			[0.3, Vector2(34, 0), "grab"],           # Round the waist from behind...
			[0.45, Vector2(40, 0), "clinch"],
			[0.6, Vector2(40, 0), "suplex_lift"],
			[0.82, Vector2(40, 0), "bridge"],        # ...German!
			[1.2, Vector2(40, 0), "bridge"],
			[1.35, Vector2(38, 0), "getup"],
			[1.55, Vector2(30, 0), "idle", 0.0, true],
			[1.8, Vector2(22, 0), "clinch", 0.0, true],
			[2.0, Vector2(22, 0), "suplex_lift", 0.0, true],
			[2.3, Vector2(22, 0), "bridge", 0.0, true],  # German!
			[2.7, Vector2(22, 0), "bridge", 0.0, true],
			[2.85, Vector2(24, 0), "getup", 0.0, true],
			[3.05, Vector2(40, 0), "idle"],
			[3.3, Vector2(52, 0), "clinch"],
			[3.5, Vector2(52, 0), "suplex_lift"],
			[3.8, Vector2(52, 0), "bridge"],         # GERMAN!
			[4.2, Vector2(52, 0), "bridge"],
			[4.35, Vector2(50, 0), "getup"],
			[4.6, Vector2(48, 0), "flex", 0.0, true],   # Bounces around the ring...
			[4.9, Vector2(46, 0), "grab", 0.0, true],
			[5.05, Vector2(42, 0), "cradle", 0.0, true],  # ...up on the shoulders...
			[5.25, Vector2(42, 0), "hulk", 0.0, true],
			[5.6, Vector2(42, 0), "hulk", 0.0, true],
			[5.75, Vector2(40, 0), "toss", 0.0, true],   # ...swing the legs out...
			[5.95, Vector2(38, 0), "press_throw", 0.0, true],  # ...Tornado Toss.
			[6.4, Vector2(38, 0), "idle", 0.0, true],
			[6.6, Vector2(38, 0), "hulk", 0.0, true],
			[7.1, Vector2(38, 0), "flex", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(56, 0), "dizzy", 0.0, true],  # Stumbles, back turned...
			[0.45, Vector2(50, 0), "dizzy", 0.0, true],
			[0.6, Vector2(48, -20), "carried", -0.1, true],
			[0.82, Vector2(30, -60), "carried", -0.3, true],
			[0.95, Vector2(10, 0), "lie_up", 0.0, true],   # ...on their head.
			[1.0, Vector2(10, -20), "bounce", 0.0, true],
			[1.15, Vector2(10, 0), "lie_up", 0.0, true],
			[1.45, Vector2(12, 0), "getup"],
			[1.8, Vector2(12, 0), "dizzy"],
			[2.0, Vector2(14, -20), "carried", -0.1],
			[2.3, Vector2(32, -60), "carried", -0.3],
			[2.45, Vector2(62, 0), "lie_up"],              # Back the other way.
			[2.5, Vector2(62, -20), "bounce"],
			[2.65, Vector2(62, 0), "lie_up"],
			[2.95, Vector2(62, 0), "getup", 0.0, true],
			[3.3, Vector2(62, 0), "dizzy", 0.0, true],
			[3.5, Vector2(60, -20), "carried", -0.1, true],
			[3.8, Vector2(42, -64), "carried", -0.3, true],
			[3.95, Vector2(20, 0), "lie_up", 0.0, true],
			[4.0, Vector2(20, -24), "bounce", 0.0, true],
			[4.15, Vector2(20, 0), "lie_up", 0.0, true],
			[4.45, Vector2(22, 0), "getup", 0.0, true],
			[4.85, Vector2(30, 0), "dizzy", 0.0, true],
			[5.05, Vector2(36, -20), "carried", 0.2, true],
			[5.25, Vector2(40, -74), "carried", 0.25, true],   # Across his shoulders...
			[5.6, Vector2(40, -74), "carried", 0.25, true],
			[5.75, Vector2(24, -60), "carried", 0.5, true],    # ...legs swung out...
			[5.95, Vector2(10, 0), "lie_down", 0.0, true],     # ...face first.
			[6.0, Vector2(10, -18), "lie_down", 0.0, true],
			[6.15, Vector2(10, 0), "lie_down", 0.0, true],
		],
	},
	# The Creeper: eats a handful of worms, stuffs the rest in their mouth,
	# lifts them in a pumphandle and falls back with them.
	"pumphandle_fallaway": {
		"name": "PUMPHANDLE FALLAWAY SLAM", "duration": 5.9, "impact": 3.65, "damage": 25.0,
		"beats": [[1.65, 4.0]],
		"calls": [[0.3, "HERE COMES THE CREEPER!"], [1.7, "WORMS IN THE MOUTH!"]],
		"tremble": [[0.2, 1.1, "attacker"], [1.7, 2.3, "victim"], [2.65, 3.35, "attacker"]],
		"slow": [[3.35, 3.62, 0.25]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.15, 1.2, "tight"], [1.5, 2.3, "tight"], [2.65, 3.42, "low"], [3.42, 3.65, "high"]],
		"pops": [[1.65, 0.6], [3.0, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-4, 0), "worm_eat"],	  # A handful of worms...
			[1.2, Vector2(-4, 0), "worm_eat"],
			[1.35, Vector2(20, 0), "walk_a"],
			[1.5, Vector2(34, 0), "grab"],		   # ...and the rest go in their mouth.
			[2.3, Vector2(34, 0), "grab"],
			[2.45, Vector2(38, 0), "clinch"],
			[2.65, Vector2(38, 0), "suplex_lift"],   # Up in the pumphandle...
			[3.0, Vector2(38, -4), "press_up"],	  # ...all the way up...
			[3.35, Vector2(38, -4), "press_up"],
			[3.48, Vector2(34, -10), "suplex_lift"],
			[3.55, Vector2(36, 0), "bridge"],		# ...and falling back.
			[4.1, Vector2(36, 0), "bridge"],
			[4.3, Vector2(34, 0), "getup"],
			[4.55, Vector2(34, 0), "getup_rise"],
			[4.7, Vector2(34, 0), "idle"],
			[4.9, Vector2(34, 0), "worm_eat"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(64, 0), "idle"],
			[0.6, Vector2(64, 0), "point"],
			[1.0, Vector2(62, 0), "idle"],
			[1.5, Vector2(56, 0), "hurt"],
			[1.65, Vector2(56, 0), "doubled"],
			[2.3, Vector2(54, 0), "dizzy"],
			[2.65, Vector2(48, -30), "carried", 0.2],
			[3.0, Vector2(42, -100), "carried", 0.25],   # Held way up there...
			[3.35, Vector2(38, -112), "carried", 0.28],
			[3.5, Vector2(22, -78), "carried", 0.45],	# ...flung back over his head...
			[3.65, Vector2(6, 0), "lie_up", 0.0, true],  # ...flat on their back behind him.
			[3.7, Vector2(6, -26), "bounce", 0.0, true],
			[3.85, Vector2(6, 0), "lie_up", 0.0, true],
		],
	},
	# Major Mayhem: a salute, a couple of right hands, the Cannonball Clothesline, then
	# the Drill Clutch until they go to sleep on their knees.
	"cobra_clutch_finish": {
		"name": "THE DRILL CLUTCH", "duration": 6.4, "impact": 5.0, "damage": 25.0,
		"beats": [[1.2, 6.0], [1.45, 7.0], [2.05, 9.0]],
		"calls": [[0.3, "DROP AND GIVE ME TWENTY!"], [2.1, "CANNONBALL CLOTHESLINE!"], [3.7, "THE DRILL CLUTCH!"]],
		"tremble": [[3.7, 5.0, "victim"]],
		"slow": [[1.95, 2.1, 0.3], [4.6, 5.0, 0.4]],
		"shots": [[0.15, 1.0, "low"], [1.9, 2.3, "reverse"], [3.7, 5.0, "tight"]],
		"pops": [[0.2, 0.4], [2.05, 0.7], [4.6, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-2, 0), "salute"],        # Attention!
			[1.0, Vector2(-2, 0), "idle"],
			[1.1, Vector2(2, 0), "jab_wind"],
			[1.2, Vector2(10, 0), "jab"],            # Right hand...
			[1.35, Vector2(12, 0), "jab_wind"],
			[1.45, Vector2(20, 0), "jab"],           # ...right hand...
			[1.65, Vector2(10, 0), "spear_wind"],
			[1.9, Vector2(30, 0), "run"],
			[2.05, Vector2(44, 0), "lariat"],        # ...CANNONBALL CLOTHESLINE.
			[2.3, Vector2(48, 0), "idle"],
			[2.6, Vector2(48, 0), "point"],
			[3.2, Vector2(52, 0), "idle"],
			[3.45, Vector2(60, 0), "grab"],
			[3.7, Vector2(62, 0), "headlock"],       # Drill Clutch, from behind...
			[4.4, Vector2(62, 2), "headlock"],
			[5.0, Vector2(62, 6), "headlock"],
			[5.3, Vector2(58, 0), "idle"],
			[5.5, Vector2(58, 0), "salute"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(62, 0), "idle"],
			[1.2, Vector2(62, 0), "hurt"],
			[1.3, Vector2(66, 0), "hurt"],
			[1.45, Vector2(70, 0), "hurt"],
			[1.55, Vector2(74, 0), "dizzy"],
			[2.05, Vector2(74, 0), "hurt"],
			[2.12, Vector2(90, -54), "bounce", -0.25],   # Turned inside out...
			[2.22, Vector2(104, -40), "bounce", -0.35],
			[2.32, Vector2(110, 0), "lie_up"],
			[2.36, Vector2(110, -22), "bounce"],
			[2.48, Vector2(108, 0), "lie_up"],
			[2.8, Vector2(104, 0), "getup"],
			[3.2, Vector2(90, 0), "dizzy", 0.0, true],   # Up, back turned...
			[3.7, Vector2(78, 0), "hurt", 0.0, true],    # ...caught...
			[4.4, Vector2(78, 0), "hurt", 0.0, true],
			[4.6, Vector2(78, 0), "kneel_both", 0.0, true],  # ...fading...
			[5.0, Vector2(84, 0), "lie_down", 0.0, true],    # ...out.
		],
	},
	# Vance Vandal: a kick puts them down, he coils on the mat, pounding
	# it, and when they get up: the Snap, out of nowhere.
	"viper_rko": {
		"name": "THE SNAP", "duration": 5.4, "impact": 3.05, "damage": 25.0,
		"beats": [[0.3, 7.0], [1.3, 5.0, "mat"], [1.8, 5.0, "mat"], [2.15, 6.0, "mat"]],
		"calls": [[1.2, "HE'S WAITING..."], [2.9, "THE SNAP! OUT OF THE BLUE!"]],
		"tremble": [[1.0, 2.6, "attacker"]],
		"slow": [[2.7, 2.98, 0.2]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.95, 2.3, "tight"], [2.3, 2.66, "low"], [2.66, 3.05, "low"]],
		"pops": [[1.3, 0.3], [1.8, 0.4], [2.15, 0.5], [2.75, 0.8]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-2, 0), "boot_wind"],
			[0.3, Vector2(8, 0), "big_boot"],		# Down they go.
			[0.45, Vector2(8, 0), "boot_recover"],
			[0.55, Vector2(8, 0), "idle"],
			[0.8, Vector2(30, 0), "walk_a"],
			[1.0, Vector2(40, 0), "all_fours"],	  # Coiled on the mat...
			[1.3, Vector2(40, 0), "crouch"],		 # ...pounding it...
			[1.55, Vector2(40, 0), "all_fours"],
			[1.8, Vector2(40, 0), "crouch"],
			[2.0, Vector2(40, 0), "all_fours"],
			[2.15, Vector2(40, 0), "crouch"],
			[2.35, Vector2(42, 0), "all_fours"],	 # ...waiting...
			[2.6, Vector2(46, 0), "crouch"],
			[2.68, Vector2(54, -52), "rise"],		# ...STRIKE, out of nowhere...
			[2.82, Vector2(68, -96), "apex"],
			[2.92, Vector2(76, -70), "headlock"],	# ...head caught in mid-air...
			[3.05, Vector2(84, 0), "sit_drop"],	  # ...and down.
			[3.55, Vector2(84, 0), "sit_drop"],
			[3.75, Vector2(80, 0), "push_up"],
			[3.95, Vector2(78, 0), "getup"],
			[4.15, Vector2(76, 0), "idle"],
			[4.35, Vector2(76, 0), "taunt"],
			[4.9, Vector2(76, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(64, 0), "hurt"],
			[0.38, Vector2(80, -30), "bounce", -0.15],
			[0.55, Vector2(96, 0), "lie_down"],
			[1.6, Vector2(96, 0), "push_up"],
			[1.95, Vector2(96, 0), "all_fours"],
			[2.3, Vector2(94, 0), "getup_rise"],
			[2.6, Vector2(92, 0), "dizzy"],		  # Up, groggy, turning round...
			[2.82, Vector2(90, 0), "stagger"],
			[2.92, Vector2(90, -18), "hurt", -0.08], # ...yanked down by the head...
			[2.99, Vector2(96, -14), "carried", -0.2],
			[3.05, Vector2(100, 0), "lie_down"],	 # ...face first.
			[3.1, Vector2(100, -18), "lie_down"],
			[3.25, Vector2(100, 0), "lie_down"],
			[3.75, Vector2(100, 0), "lie_down"],
			[3.85, Vector2(102, 0), "lie_up", 0.0, true],  # Rolls over, out cold.
		],
	},
	# The Wildfire: shakes the ropes, comes off them with a
	# clothesline, presses them over his head, drops them and splashes them.
	"press_and_splash": {
		"name": "PRESS AND SPLASH", "duration": 6.4, "impact": 4.6, "damage": 26.0, "rope": -70.0,
		"beats": [[0.4, 3.0, "ropes"], [0.6, 3.0, "ropes"], [0.8, 3.0, "ropes"], [1.0, 4.0, "ropes"],
				[1.6, 8.0], [3.8, 8.0, "slam"]],
		"calls": [[0.4, "HE'S SHAKING THE ROPES!"], [2.85, "GORILLA PRESS!"], [4.3, "THE SPLASH!"]],
		"tremble": [[0.3, 1.2, "attacker"], [2.8, 3.5, "attacker"]],
		"slow": [[4.4, 4.6, 0.3]],
		"shots": [[0.3, 1.2, "tight"], [2.75, 3.65, "low"], [4.1, 4.6, "high"]],
		"pops": [[1.0, 0.4], [3.0, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-30, 0), "run", 0.0, true],
			[0.3, Vector2(-44, 0), "hulk", 0.0, true],   # Shaking the ropes...
			[0.5, Vector2(-44, 0), "flex", 0.0, true],
			[0.7, Vector2(-44, 0), "hulk", 0.0, true],
			[0.9, Vector2(-44, 0), "flex", 0.0, true],
			[1.1, Vector2(-44, 0), "hulk", 0.0, true],
			[1.3, Vector2(-40, 0), "run"],
			[1.5, Vector2(30, 0), "lariat_wind"],
			[1.6, Vector2(42, 0), "lariat"],         # ...clothesline...
			[1.85, Vector2(44, 0), "idle"],
			[2.3, Vector2(64, 0), "walk_a"],
			[2.5, Vector2(70, 0), "grab"],
			[2.75, Vector2(72, 0), "press_up"],      # ...Gorilla Press...
			[3.5, Vector2(72, 0), "press_up"],
			[3.65, Vector2(74, 0), "press_throw"],   # ...drop...
			[3.9, Vector2(74, 0), "idle"],
			[4.1, Vector2(76, 0), "crouch"],
			[4.25, Vector2(84, -50), "rise"],
			[4.45, Vector2(96, -36), "splash"],      # ...SPLASH.
			[4.6, Vector2(100, -8), "splash"],
			[5.0, Vector2(100, -8), "splash"],
			[5.2, Vector2(96, 0), "getup"],
			[5.45, Vector2(94, 0), "hulk"],
			[5.9, Vector2(94, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(62, 0), "idle"],
			[0.6, Vector2(62, 0), "point"],
			[1.2, Vector2(60, 0), "idle"],
			[1.6, Vector2(58, 0), "hurt"],
			[1.68, Vector2(74, -30), "bounce", -0.15],
			[1.85, Vector2(90, 0), "lie_up"],
			[2.2, Vector2(90, 0), "getup"],
			[2.5, Vector2(86, 0), "dizzy"],
			[2.75, Vector2(74, -96), "carried", 0.25],   # Held up at arm's length.
			[3.5, Vector2(74, -100), "carried", 0.25],
			[3.65, Vector2(96, -60), "carried", 0.25],
			[3.8, Vector2(104, 0), "lie_up"],
			[3.85, Vector2(104, -24), "bounce"],
			[4.0, Vector2(104, 0), "lie_up"],
			[4.6, Vector2(104, 0), "lie_up"],
			[4.65, Vector2(104, -14), "bounce"],
			[4.8, Vector2(104, 0), "lie_up"],
		],
	},
	# Royce Ransom: spits water into the lights, a sledgehammer to the gut,
	# then hooks both arms and drops them face first: the Ransom Drop.
	"pedigree": {
		"name": "THE RANSOM DROP", "duration": 5.4, "impact": 3.15, "damage": 26.0,
		"beats": [[1.15, 9.0]],
		"calls": [[0.2, "HE'S HOOKED THE ARMS!"], [2.3, "RANSOM DROP!"], [3.9, "IT'S OVER!"]],
		"tremble": [[1.15, 1.6, "victim"], [2.1, 2.62, "attacker"]],
		"slow": [[2.78, 3.12, 0.25]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.1, 0.75, "low"], [0.85, 1.3, "tight"], [2.0, 2.7, "tight"], [2.7, 3.15, "low"]],
		"pops": [[0.35, 0.6], [1.15, 0.4], [4.0, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-4, 0), "spit"],		   # Water into the lights...
			[0.75, Vector2(-4, 0), "idle"],
			[0.85, Vector2(-2, 0), "sledge_up"],	 # ...the sledgehammer...
			[1.15, Vector2(8, 0), "sledge_swing"],
			[1.5, Vector2(8, 0), "idle"],
			[1.8, Vector2(30, 0), "grab"],
			[2.0, Vector2(34, 0), "clinch"],		 # ...both arms hooked behind them...
			[2.62, Vector2(34, 0), "clinch"],
			[2.72, Vector2(36, -30), "rise"],		# ...a hop...
			[2.92, Vector2(40, -22), "crouch"],
			[3.15, Vector2(42, 0), "kneel_both"],	# ...and face first into the canvas.
			[3.7, Vector2(42, 0), "kneel_both"],
			[3.9, Vector2(40, 0), "getup_rise"],
			[4.05, Vector2(40, 0), "point"],
			[4.6, Vector2(40, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "idle"],
			[1.15, Vector2(60, 0), "hurt_gut"],
			[1.22, Vector2(62, 0), "doubled"],	   # Right in the gut.
			[2.62, Vector2(58, 0), "doubled"],
			[2.72, Vector2(58, -36), "carried", -0.2],   # Taken up with him...
			[2.92, Vector2(62, -26), "carried", -0.32],  # ...head first...
			[3.15, Vector2(64, 0), "lie_down"],
			[3.2, Vector2(64, -18), "lie_down"],
			[3.35, Vector2(64, 0), "lie_down"],
		],
	},
	# Shimmer: presents himself to the crowd, an uppercut, then lifts them
	# across his back and falls back on them: the Final Bow.
	"curtain_call": {
		"name": "THE FINAL BOW", "duration": 5.2, "impact": 2.85, "damage": 24.0,
		"beats": [[1.35, 7.0]],
		"calls": [[0.2, "WHAT A SHOW!"], [2.5, "THE FINAL BOW!"]],
		"tremble": [[2.0, 2.62, "attacker"]],
		"slow": [[2.62, 2.85, 0.25]],
		"impact_slow": [0.25, 0.7],
		"shots": [[0.1, 1.05, "wide"], [1.8, 2.62, "low"], [2.62, 2.85, "high"]],
		"pops": [[0.1, 0.4], [2.35, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-4, 0), "present"],		# Look at me...
			[0.6, Vector2(-4, 0), "strut"],
			[0.85, Vector2(4, 0), "strut", 0.0, true],
			[1.05, Vector2(14, 0), "point"],
			[1.25, Vector2(24, 0), "uppercut_wind"],
			[1.35, Vector2(32, 0), "uppercut"],	  # ...uppercut...
			[1.5, Vector2(34, 0), "uppercut_recover"],
			[1.6, Vector2(34, 0), "idle"],
			[1.8, Vector2(44, 0), "clinch", 0.0, true],  # ...back to back...
			[2.0, Vector2(46, 0), "suplex_lift", 0.0, true],  # ...across his back...
			[2.25, Vector2(46, -4), "press_up", 0.0, true],   # ...all the way up...
			[2.62, Vector2(46, -4), "press_up", 0.0, true],
			[2.72, Vector2(50, -26), "bounce", -0.1, true],   # ...and falls back...
			[2.85, Vector2(52, 0), "lie_up", 0.0, true],	  # ...right down on top of them.
			[3.4, Vector2(52, 0), "lie_up", 0.0, true],
			[3.6, Vector2(50, 0), "sit_up", 0.0, true],
			[3.8, Vector2(50, 0), "getup", 0.0, true],
			[4.05, Vector2(48, 0), "present", 0.0, true],
			[4.7, Vector2(48, 0), "point", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(62, 0), "idle"],
			[1.35, Vector2(58, 0), "hurt"],
			[1.45, Vector2(62, -10), "dizzy"],
			[1.8, Vector2(58, 0), "dizzy", 0.0, true],
			[2.0, Vector2(52, -40), "carried", -0.2, true],   # Up across his back...
			[2.25, Vector2(48, -92), "carried", -0.25, true], # ...held up high...
			[2.62, Vector2(48, -96), "carried", -0.25, true],
			[2.74, Vector2(56, -58), "carried", -0.4, true],
			[2.85, Vector2(62, 0), "lie_up"],				 # ...and flat on theirs.
			[2.9, Vector2(62, -20), "lie_up"],
			[3.05, Vector2(62, 0), "lie_up"],
		],
	},
	# Inferno: an uppercut, both arms up... and down, and fire shoots off
	# every post. Then by the throat, and the chokeslam.
	"inferno_chokeslam": {
		"name": "INFERNO CHOKESLAM", "duration": 5.5, "impact": 3.55, "damage": 26.0,
		"beats": [[0.2, 8.0], [1.4, 4.0, "attacker"], [5.0, 3.0, "attacker"]],
		"calls": [[0.25, "UPPERCUT!"], [0.7, "HE'S RAISING HIS ARMS..."], [1.45, "FIRE!"], [2.3, "BY THE THROAT!"],
				[3.7, "CHOKESLAM!"]],
		"tremble": [[0.6, 1.3, "attacker"], [2.3, 3.1, "victim"]],
		"slow": [[3.3, 3.52, 0.3]],
		"shots": [[0.6, 1.7, "low"], [2.3, 3.4, "low"]],
		"pops": [[1.4, 0.8], [3.6, 0.5], [5.0, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "uppercut_wind"],
			[0.2, Vector2(12, 0), "uppercut"],       # Uppercut...
			[0.45, Vector2(12, 0), "idle"],
			[0.6, Vector2(12, 0), "taunt"],          # ...arms up...
			[1.3, Vector2(12, 0), "taunt"],
			[1.4, Vector2(12, 0), "slam_kneel"],     # ...and DOWN. Fire.
			[1.7, Vector2(12, 0), "slam_kneel"],
			[1.85, Vector2(14, 0), "getup"],
			[2.0, Vector2(18, 0), "idle"],
			[2.15, Vector2(22, 0), "grab"],
			[2.3, Vector2(22, 0), "choke_lift"],     # By the throat...
			[3.1, Vector2(22, 0), "choke_lift"],
			[3.25, Vector2(28, 0), "press_throw"],   # ...and down.
			[3.55, Vector2(36, 0), "slam_kneel"],
			[4.2, Vector2(36, 0), "slam_kneel"],
			[4.4, Vector2(30, 0), "getup"],
			[4.65, Vector2(28, 0), "taunt"],         # Arms up again...
			[5.0, Vector2(28, 0), "slam_kneel"],     # ...and more fire.
			[5.3, Vector2(28, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.32, Vector2(74, 0), "stagger"],
			[0.6, Vector2(74, 0), "dizzy"],
			[2.1, Vector2(70, 0), "dizzy"],
			[2.2, Vector2(66, 0), "hurt"],
			[2.3, Vector2(62, -12), "carried"],      # Up by the neck...
			[2.65, Vector2(60, -70), "carried"],
			[3.1, Vector2(60, -78), "carried"],
			[3.25, Vector2(66, -88), "carried", -0.05],
			[3.42, Vector2(84, -36), "bounce", -0.15, true],  # ...and driven down.
			[3.55, Vector2(92, 0), "lie_up", 0.0, true],
			[3.6, Vector2(92, -30), "bounce", 0.0, true],
			[3.75, Vector2(92, 0), "lie_up", 0.0, true],
		],
	},
	# Brakus the Brute: a clothesline, thumbs up to the crowd... thumbs
	# down. Doubled over between his legs, up high, and a sit-out powerbomb.
	"animal_bomb": {
		"name": "THE BRUTE BOMB", "duration": 5.4, "impact": 3.1, "damage": 26.0,
		"beats": [[0.22, 8.0], [0.45, 5.0, "slam"]],
		"calls": [[0.7, "HE'S SIZING HIM UP..."], [1.25, "LIGHTS OUT!"], [2.35, "HE'S GOT HIM UP!"], [3.3, "BRUTE BOMB!"]],
		"tremble": [[2.3, 2.9, "attacker"]],
		"slow": [[2.95, 3.1, 0.3]],
		"shots": [[0.6, 1.7, "tight"], [2.2, 3.0, "low"]],
		"pops": [[0.7, 0.3], [1.25, 0.6], [3.2, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "lariat_wind"],
			[0.22, Vector2(14, 0), "lariat"],        # Clothesline.
			[0.45, Vector2(14, 0), "idle"],
			[0.6, Vector2(14, 0), "point_up"],       # Thumbs up...
			[1.1, Vector2(14, 0), "point_up"],
			[1.2, Vector2(14, 0), "point"],          # ...thumbs DOWN.
			[1.7, Vector2(14, 0), "point"],
			[1.85, Vector2(22, 0), "grab"],
			[2.0, Vector2(26, 0), "clinch"],
			[2.3, Vector2(26, 0), "press_up"],       # Up high...
			[2.9, Vector2(26, 0), "press_up"],
			[3.1, Vector2(30, 0), "sit_drop"],       # ...and sits out with them.
			[3.7, Vector2(30, 0), "sit_drop"],
			[3.9, Vector2(30, 0), "getup"],
			[4.15, Vector2(28, 0), "getup_rise"],
			[4.3, Vector2(28, 0), "hulk"],
			[4.8, Vector2(28, 0), "flex"],
			[5.2, Vector2(28, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.22, Vector2(62, 0), "hurt"],
			[0.3, Vector2(76, -30), "bounce", -0.1, true],
			[0.45, Vector2(84, 0), "lie_up", 0.0, true],
			[1.3, Vector2(84, 0), "lie_up", 0.0, true],
			[1.4, Vector2(76, 0), "getup"],
			[1.65, Vector2(66, 0), "getup_rise"],
			[1.8, Vector2(56, 0), "doubled"],
			[2.0, Vector2(46, 0), "doubled"],
			[2.15, Vector2(40, -40), "carried", 0.25],
			[2.3, Vector2(28, -112), "carried", 0.25],  # Held high...
			[2.9, Vector2(28, -112), "carried", 0.25],
			[3.0, Vector2(50, -80), "carried", 0.4],
			[3.1, Vector2(58, 0), "lie_up", 0.0, true],  # ...and planted.
			[3.15, Vector2(58, -22), "bounce", 0.0, true],
			[3.3, Vector2(58, 0), "lie_up", 0.0, true],
		],
	},
	# Gold Medal Gus: a forearm, "gold medal!", up on the shoulders, spun out
	# into the Gold Medal Slam, then he grabs the ankle and wrenches it.
	"olympic_slam": {
		"name": "THE GOLD MEDAL SLAM", "duration": 6.0, "impact": 2.45, "damage": 25.0,
		"beats": [[0.2, 7.0], [3.5, 3.0], [3.9, 3.0], [4.3, 3.0]],
		"calls": [[0.6, "GOLD MEDAL!"], [0.95, "PURE GOLD!"], [2.6, "GOLD MEDAL SLAM!"], [3.5, "ANKLE LOCK!"]],
		"tremble": [[3.5, 4.6, "victim"]],
		"slow": [[2.25, 2.45, 0.3]],
		"shots": [[0.5, 1.2, "tight"], [1.4, 2.4, "low"], [3.4, 4.6, "tight"]],
		"pops": [[0.95, 0.4], [2.5, 0.5], [3.5, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.2, Vector2(14, 0), "jab"],
			[0.4, Vector2(14, 0), "idle"],
			[0.55, Vector2(14, 0), "point_up"],      # It's true...
			[0.95, Vector2(14, 0), "point"],         # ...it's damn true.
			[1.25, Vector2(18, 0), "grab"],
			[1.4, Vector2(24, 0), "cradle"],         # Up on the shoulders...
			[1.55, Vector2(24, 0), "hulk"],
			[2.1, Vector2(24, 0), "hulk"],
			[2.25, Vector2(26, 0), "toss"],          # ...spun out...
			[2.45, Vector2(30, 0), "slam_kneel"],    # ...SLAM.
			[2.9, Vector2(30, 0), "slam_kneel"],
			[3.05, Vector2(30, 0), "getup"],
			[3.25, Vector2(34, 0), "crouch"],
			[3.4, Vector2(40, 0), "sharpshoot"],     # Grabs the ankle...
			[4.6, Vector2(40, 0), "sharpshoot"],     # ...and wrenches it.
			[4.75, Vector2(36, 0), "getup"],
			[4.95, Vector2(32, 0), "point_up"],
			[5.4, Vector2(32, 0), "flex"],
			[5.7, Vector2(32, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.35, Vector2(72, 0), "dizzy"],
			[1.25, Vector2(60, 0), "dizzy"],
			[1.4, Vector2(40, -40), "carried", 0.2],
			[1.55, Vector2(24, -74), "carried", 0.25],  # Across his shoulders...
			[2.1, Vector2(24, -74), "carried", 0.25],
			[2.25, Vector2(40, -60), "carried", 0.5],
			[2.45, Vector2(62, 0), "lie_up", 0.0, true],  # ...and flat on their back.
			[2.5, Vector2(62, -22), "bounce", 0.0, true],
			[2.65, Vector2(62, 0), "lie_up", 0.0, true],
			[3.3, Vector2(62, 0), "lie_up", 0.0, true],
			[3.4, Vector2(66, 0), "lie_down", 0.0, true],  # Rolled over by the ankle.
			[4.6, Vector2(66, 0), "lie_down", 0.0, true],
		],
	},
	# Ziggy Rush: kick to the gut, Twister, then up to the top
	# turnbuckle, the guns to the crowd, and the Sky Bomb.
	"swanton_bomb": {
		"name": "THE SKY BOMB", "duration": 6.3, "impact": 4.2, "damage": 25.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 8.0], [0.95, 7.0, "slam"], [2.6, 2.0, "ropes"]],
		"calls": [[0.95, "THE TWISTER!"], [2.95, "HE'S GOING UP TOP!"], [4.3, "SKY BOMB!"]],
		"slow": [[3.65, 4.0, 0.3]],
		"shots": [[0.4, 0.95, "tight"], [2.6, 3.5, "low"], [3.5, 4.2, "high"]],
		"pops": [[1.0, 0.4], [2.95, 0.5], [4.3, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(14, 0), "big_boot"],       # Kick to the gut...
			[0.35, Vector2(16, 0), "boot_recover"],
			[0.45, Vector2(22, 0), "idle", 0.0, true],
			[0.52, Vector2(30, 0), "stunner_grab", 0.0, true],  # ...head in a facelock...
			[0.8, Vector2(32, 0), "stunner_grab", 0.0, true],
			[0.95, Vector2(32, 0), "sit_drop", 0.0, true],      # ...Twister.
			[1.35, Vector2(32, 0), "sit_drop", 0.0, true],
			[1.5, Vector2(30, 0), "getup"],
			[1.7, Vector2(28, 0), "getup_rise"],
			[1.85, Vector2(20, 0), "run", 0.0, true],    # To the corner...
			[2.3, Vector2(-112, 0), "run", 0.0, true],
			[2.36, Vector2(-120, -25), "climb", 0.0, true],
			[2.5, Vector2(-124, -55), "climb", 0.0, true],
			[2.6, Vector2(-128, -82), "perch", 0.0, true],
			[2.8, Vector2(-128, -82), "perch"],
			[2.95, Vector2(-128, -82), "sign"],      # ...the guns...
			[3.35, Vector2(-128, -82), "perch"],
			[3.5, Vector2(-95, -150), "rise"],       # ...and off, flipping over...
			[3.75, Vector2(-20, -215), "tuck", 0.5],
			[4.0, Vector2(50, -170), "tuck", 0.9],
			[4.15, Vector2(80, -40), "lie_up", 1.0],
			[4.2, Vector2(84, -6), "lie_up", 1.0],   # ...back first onto them.
			[4.6, Vector2(84, 0), "lie_up", 1.0],
			[4.8, Vector2(80, 0), "getup", 1.0],
			[5.0, Vector2(78, 0), "getup_rise", 1.0],
			[5.15, Vector2(78, 0), "sign", 1.0],
			[5.6, Vector2(78, 0), "point_up", 1.0],
			[6.0, Vector2(78, 0), "idle", 1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(58, 0), "hurt_gut"],
			[0.25, Vector2(56, 0), "doubled"],
			[0.8, Vector2(58, 0), "doubled"],
			[0.88, Vector2(56, -10), "carried", -0.15],
			[0.95, Vector2(56, 0), "lie_down"],      # Face first.
			[1.05, Vector2(56, -12), "lie_down"],
			[1.15, Vector2(56, 0), "lie_down"],
			[1.6, Vector2(70, 0), "lie_up", 0.0, true],  # Rolls over...
			[1.8, Vector2(88, 0), "lie_up", 0.0, true],
			[4.2, Vector2(88, 0), "lie_up", 0.0, true],
			[4.25, Vector2(88, -22), "bounce", 0.0, true],
			[4.4, Vector2(88, 0), "lie_up", 0.0, true],
		],
	},
	# Mo Rush: kick to the gut, "GONE!", the Twister, and more
	# "GONE!" over what's left of them.
	"twist_of_fate": {
		"name": "THE TWISTER", "duration": 4.5, "impact": 1.62, "damage": 24.0,
		"beats": [[0.2, 8.0]],
		"calls": [[0.55, "GONE!"], [0.8, "GONE!"], [1.15, "THE TWISTER!"], [2.7, "GONE! GONE! GONE!"]],
		"tremble": [[1.15, 1.5, "victim"]],
		"slow": [[1.5, 1.62, 0.3]],
		"shots": [[0.4, 1.1, "tight"], [1.1, 1.7, "low"]],
		"pops": [[1.65, 0.5], [2.7, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(14, 0), "big_boot"],       # Kick to the gut...
			[0.35, Vector2(16, 0), "boot_recover"],
			[0.5, Vector2(18, 0), "point"],          # ...DELETE...
			[0.7, Vector2(18, 0), "point", 0.0, true],
			[0.9, Vector2(18, 0), "point"],
			[1.05, Vector2(22, 0), "idle", 0.0, true],
			[1.12, Vector2(30, 0), "stunner_grab", 0.0, true],  # ...facelock...
			[1.5, Vector2(32, 0), "stunner_grab", 0.0, true],
			[1.62, Vector2(32, 0), "sit_drop", 0.0, true],      # ...Twister.
			[2.1, Vector2(32, 0), "sit_drop", 0.0, true],
			[2.25, Vector2(30, 0), "getup"],
			[2.45, Vector2(28, 0), "getup_rise"],
			[2.6, Vector2(28, 0), "point"],
			[2.85, Vector2(28, 0), "point_up"],
			[3.1, Vector2(28, 0), "point"],
			[3.35, Vector2(28, 0), "point_up"],
			[3.6, Vector2(28, 0), "flex"],
			[4.2, Vector2(28, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(58, 0), "hurt_gut"],
			[0.25, Vector2(56, 0), "doubled"],
			[1.5, Vector2(58, 0), "doubled"],
			[1.56, Vector2(56, -12), "carried", -0.15],
			[1.62, Vector2(56, 0), "lie_down"],      # Face first.
			[1.72, Vector2(56, -14), "lie_down"],
			[1.85, Vector2(56, 0), "lie_down"],
			[2.4, Vector2(60, 0), "lie_up", 0.0, true],
		],
	},
	# Iron Ike: a clothesline, a snort, held upside down up there forever,
	# and dropped forward: the Jackhammer. Who's next?
	"brick_jackhammer": {
		"name": "THE JACKHAMMER", "duration": 5.3, "impact": 2.95, "damage": 27.0,
		"beats": [[0.2, 8.0]],
		"calls": [[0.6, "ANOTHER ONE DOWN!"], [1.7, "HE'S HOLDING HIM UP THERE!"], [3.1, "JACKHAMMER!"], [4.3, "ANOTHER ONE DOWN!"]],
		"tremble": [[0.55, 1.1, "attacker"], [1.6, 2.6, "attacker"]],
		"slow": [[2.75, 2.95, 0.3]],
		"shots": [[0.5, 1.1, "tight"], [1.5, 2.9, "low"]],
		"pops": [[0.6, 0.4], [2.1, 0.4], [3.0, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "lariat_wind"],
			[0.2, Vector2(14, 0), "lariat"],
			[0.4, Vector2(14, 0), "idle"],
			[0.55, Vector2(14, 0), "hulk"],          # Snorting...
			[1.1, Vector2(14, 0), "hulk"],
			[1.25, Vector2(22, 0), "grab"],
			[1.4, Vector2(26, 0), "clinch"],
			[1.6, Vector2(26, 0), "suplex_lift"],    # ...straight up...
			[2.6, Vector2(26, 0), "suplex_lift"],
			[2.75, Vector2(32, 0), "press_throw"],
			[2.95, Vector2(40, 0), "slam_kneel"],    # ...and DOWN.
			[3.5, Vector2(40, 0), "slam_kneel"],
			[3.65, Vector2(36, 0), "getup"],
			[3.85, Vector2(34, 0), "getup_rise"],
			[4.0, Vector2(34, 0), "point"],
			[4.5, Vector2(34, 0), "hulk"],
			[5.0, Vector2(34, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.3, Vector2(74, 0), "stagger"],
			[0.6, Vector2(70, 0), "dizzy"],
			[1.25, Vector2(60, 0), "dizzy"],
			[1.4, Vector2(44, 0), "hurt"],
			[1.6, Vector2(36, -60), "carried", -0.5],
			[2.1, Vector2(30, -115), "carried", -0.5],  # Upside down, way up...
			[2.6, Vector2(30, -115), "carried", -0.5],
			[2.75, Vector2(48, -90), "carried", -0.3],
			[2.95, Vector2(66, 0), "lie_up", 0.0, true],  # ...flat on their back.
			[3.0, Vector2(66, -24), "bounce", 0.0, true],
			[3.15, Vector2(66, 0), "lie_up", 0.0, true],
		],
	},
	# Nightwatch: a right hand, "he's here!", the Night Drop, then
	# the legs tied up in the Nightlock.
	"scorpion_death_drop": {
		"name": "THE NIGHT DROP", "duration": 5.7, "impact": 1.85, "damage": 25.0,
		"beats": [[0.2, 7.0], [3.0, 3.0], [3.4, 3.0], [3.8, 3.0]],
		"calls": [[0.6, "HE'S HERE!"], [1.95, "THE NIGHT DROP!"], [3.0, "THE NIGHTLOCK!"]],
		"tremble": [[2.9, 4.2, "victim"]],
		"slow": [[1.72, 1.85, 0.3]],
		"shots": [[0.5, 1.0, "tight"], [1.3, 1.85, "low"], [2.9, 4.2, "tight"]],
		"pops": [[0.6, 0.5], [1.9, 0.5], [3.0, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.2, Vector2(14, 0), "jab"],
			[0.4, Vector2(14, 0), "idle"],
			[0.55, Vector2(14, 0), "point_up"],      # It's showtime...
			[1.0, Vector2(14, 0), "idle"],
			[1.15, Vector2(30, 0), "walk_a"],
			[1.3, Vector2(44, 0), "headlock"],       # ...head tucked from behind...
			[1.7, Vector2(44, 0), "headlock"],
			[1.85, Vector2(38, 0), "ddt_fall"],      # ...and dropped back on it.
			[2.4, Vector2(38, 0), "ddt_fall"],
			[2.55, Vector2(36, 0), "getup"],
			[2.75, Vector2(40, 0), "crouch"],
			[2.9, Vector2(42, 0), "sharpshoot"],     # The legs tied up...
			[4.2, Vector2(42, 0), "sharpshoot"],
			[4.35, Vector2(40, 0), "getup"],
			[4.55, Vector2(38, 0), "point_up"],
			[5.0, Vector2(38, 0), "taunt"],
			[5.4, Vector2(38, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.35, Vector2(70, 0), "dizzy"],
			[0.9, Vector2(66, 0), "dizzy", 0.0, true],
			[1.3, Vector2(62, 0), "dizzy", 0.0, true],
			[1.35, Vector2(60, 0), "doubled", 0.0, true],
			[1.7, Vector2(60, 0), "doubled", 0.0, true],
			[1.78, Vector2(62, -24), "carried", 0.3, true],
			[1.85, Vector2(64, 0), "lie_up", 0.0, true],
			[1.9, Vector2(64, -14), "lie_up", 0.0, true],
			[2.0, Vector2(64, 0), "lie_up", 0.0, true],
			[2.8, Vector2(66, 0), "lie_down", 0.0, true],  # Turned over.
		],
	},
	# Ryu Ishida: a kick, the wobbly "come on!" dance, down on his knees
	# across the ring, then a running knee to the head. Ishida Knee.
	"boma_ye": {
		"name": "THE ISHIDA KNEE", "duration": 5.0, "impact": 3.12, "damage": 25.0,
		"beats": [[0.2, 7.0]],
		"calls": [[1.15, "COME ON!"], [3.25, "ISHIDA KNEE!"]],
		"tremble": [[0.55, 1.15, "attacker"]],
		"slow": [[3.0, 3.15, 0.3]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.5, 1.5, "tight"], [2.6, 3.1, "low"]],
		"pops": [[1.2, 0.4], [3.2, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "kick_wind"],
			[0.2, Vector2(16, 0), "kick"],
			[0.4, Vector2(14, 0), "idle"],
			[0.55, Vector2(10, 0), "jig"],           # The wobble...
			[0.75, Vector2(10, 0), "jig", 0.0, true],
			[0.95, Vector2(10, 0), "jig"],
			[1.15, Vector2(10, 0), "taunt"],         # ...come on!
			[1.5, Vector2(10, 0), "idle"],
			[1.6, Vector2(0, 0), "run", 0.0, true],
			[1.9, Vector2(-70, 0), "run", 0.0, true],
			[1.95, Vector2(-72, 0), "kneel_both"],   # On his knees, waiting...
			[2.4, Vector2(-72, 0), "kneel_both"],
			[2.5, Vector2(-70, 0), "getup_rise"],
			[2.6, Vector2(-60, 0), "run"],
			[2.95, Vector2(20, 0), "run"],
			[3.05, Vector2(36, -30), "knee_up"],     # ...and the knee.
			[3.15, Vector2(46, -10), "knee"],
			[3.3, Vector2(50, 0), "crouch"],
			[3.5, Vector2(50, 0), "idle"],
			[3.7, Vector2(50, 0), "taunt"],
			[4.2, Vector2(50, 0), "jig"],
			[4.6, Vector2(50, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt_gut"],
			[0.3, Vector2(64, 0), "doubled"],
			[1.2, Vector2(64, 0), "doubled"],
			[1.4, Vector2(66, 0), "getup_rise"],
			[1.7, Vector2(70, 0), "stagger"],
			[2.4, Vector2(70, 0), "dizzy"],
			[3.05, Vector2(70, 0), "dizzy"],
			[3.12, Vector2(70, 0), "hurt"],
			[3.2, Vector2(90, -40), "bounce", -0.2, true],
			[3.35, Vector2(105, 0), "lie_down", 0.0, true],  # Out cold, face down.
			[3.4, Vector2(105, -14), "lie_down", 0.0, true],
			[3.5, Vector2(105, 0), "lie_down", 0.0, true],
		],
	},
	# Buddy Boone: shakes it, three bionic elbows, then up the corner and
	# the Cosmic Elbow off the top.
	"cosmic_elbow": {
		"name": "THE COSMIC ELBOW", "duration": 6.0, "impact": 4.1, "damage": 24.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.75, 6.0], [1.0, 6.0], [1.25, 7.0], [1.45, 4.0, "slam"], [2.55, 2.0, "ropes"]],
		"calls": [[0.75, "ROUNDHOUSE ELBOW!"], [2.9, "HE'S GOING UP!"], [4.2, "THE COSMIC ELBOW!"]],
		"tremble": [[0.1, 0.65, "attacker"]],
		"slow": [[3.6, 3.95, 0.3]],
		"shots": [[0.6, 1.3, "tight"], [2.55, 3.45, "low"], [3.45, 4.1, "high"]],
		"pops": [[0.75, 0.4], [2.9, 0.4], [4.2, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(0, 0), "jig"],             # Shake it...
			[0.3, Vector2(0, 0), "jig", 0.0, true],
			[0.5, Vector2(0, 0), "jig"],
			[0.65, Vector2(4, 0), "hammer_wind"],
			[0.75, Vector2(14, 0), "hammer"],        # ...elbow...
			[0.9, Vector2(14, 0), "hammer_wind"],
			[1.0, Vector2(20, 0), "hammer"],         # ...elbow...
			[1.15, Vector2(20, 0), "hammer_wind"],
			[1.25, Vector2(26, 0), "hammer"],        # ...ELBOW.
			[1.45, Vector2(26, 0), "point"],
			[1.75, Vector2(20, 0), "run", 0.0, true],
			[2.25, Vector2(-112, 0), "run", 0.0, true],
			[2.31, Vector2(-120, -25), "climb", 0.0, true],
			[2.45, Vector2(-124, -55), "climb", 0.0, true],
			[2.55, Vector2(-128, -82), "perch", 0.0, true],
			[2.75, Vector2(-128, -82), "perch"],
			[2.9, Vector2(-128, -82), "point_up"],
			[3.3, Vector2(-128, -82), "perch"],
			[3.45, Vector2(-95, -150), "rise"],      # Off the top...
			[3.7, Vector2(-10, -200), "elbow_wind"],
			[3.95, Vector2(60, -120), "elbow_drop"],
			[4.1, Vector2(80, -10), "elbow_drop"],   # ...elbow first.
			[4.5, Vector2(80, 0), "elbow_drop"],
			[4.7, Vector2(78, 0), "getup"],
			[4.9, Vector2(76, 0), "getup_rise"],
			[5.05, Vector2(76, 0), "jig"],
			[5.5, Vector2(76, 0), "point"],
			[5.8, Vector2(76, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.75, Vector2(62, 0), "hurt"],
			[0.85, Vector2(66, 0), "stagger"],
			[1.0, Vector2(66, 0), "hurt"],
			[1.1, Vector2(70, 0), "stagger"],
			[1.25, Vector2(70, 0), "hurt"],
			[1.32, Vector2(84, -30), "bounce", -0.1, true],
			[1.45, Vector2(96, 0), "lie_up", 0.0, true],
			[4.1, Vector2(96, 0), "lie_up", 0.0, true],
			[4.15, Vector2(96, -20), "bounce", 0.0, true],
			[4.3, Vector2(96, 0), "lie_up", 0.0, true],
		],
	},
	# Kenny Kestrel: two chops, up the corner, and a flying crossbody off
	# the top onto them.
	"dragon_crossbody": {
		"name": "KESTREL CROSSBODY", "duration": 5.7, "impact": 3.55, "damage": 24.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 6.0], [0.5, 7.0], [1.95, 2.0, "ropes"]],
		"calls": [[0.2, "CHOP!"], [0.5, "CHOP!"], [2.3, "THE KESTREL'S UP TOP!"], [3.7, "FLYING CROSSBODY!"]],
		"slow": [[3.0, 3.5, 0.35]],
		"shots": [[0.1, 0.7, "tight"], [1.95, 2.8, "low"], [2.8, 3.55, "high"]],
		"pops": [[0.5, 0.3], [2.3, 0.4], [3.65, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(2, 0), "chop_wind"],
			[0.2, Vector2(12, 0), "chop"],
			[0.4, Vector2(12, 0), "chop_wind"],
			[0.5, Vector2(20, 0), "chop"],
			[0.7, Vector2(20, 0), "idle"],
			[0.85, Vector2(20, 0), "point_up"],
			[1.15, Vector2(10, 0), "run", 0.0, true],
			[1.65, Vector2(-112, 0), "run", 0.0, true],
			[1.71, Vector2(-120, -25), "climb", 0.0, true],
			[1.85, Vector2(-124, -55), "climb", 0.0, true],
			[1.95, Vector2(-128, -82), "perch", 0.0, true],
			[2.15, Vector2(-128, -82), "perch"],
			[2.3, Vector2(-128, -82), "point"],
			[2.65, Vector2(-128, -82), "perch"],
			[2.8, Vector2(-95, -150), "rise"],       # Off the top...
			[3.1, Vector2(-10, -170), "splash"],
			[3.35, Vector2(50, -70), "splash"],
			[3.5, Vector2(64, -20), "splash"],       # ...body first.
			[3.6, Vector2(70, -4), "lie_down"],
			[4.3, Vector2(70, -4), "lie_down"],
			[4.5, Vector2(64, 0), "getup"],
			[4.7, Vector2(62, 0), "getup_rise"],
			[4.85, Vector2(62, 0), "point_up"],
			[5.4, Vector2(62, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.5, Vector2(72, 0), "hurt"],
			[0.7, Vector2(76, 0), "stagger"],
			[1.2, Vector2(70, 0), "dizzy"],
			[3.5, Vector2(70, 0), "dizzy"],
			[3.52, Vector2(72, 0), "hurt"],
			[3.6, Vector2(80, -20), "bounce", -0.15, true],
			[3.7, Vector2(90, 0), "lie_up", 0.0, true],
			[3.75, Vector2(90, -14), "bounce", 0.0, true],
			[3.85, Vector2(90, 0), "lie_up", 0.0, true],
		],
	},
	# The Big Spender: laughs in their face, two right hands, and the
	# Big Spender Sleeper from behind until they fade out.
	"billion_dollar_dream": {
		"name": "THE BIG SPENDER SLEEPER", "duration": 5.8, "impact": 4.2, "damage": 25.0,
		"beats": [[1.4, 6.0], [1.65, 7.0]],
		"calls": [[0.3, "MONEY TALKS!"], [0.9, "HA HA HA HA!"], [2.7, "THE BIG SPENDER SLEEPER!"]],
		"tremble": [[2.65, 4.2, "victim"]],
		"slow": [[3.8, 4.2, 0.4]],
		"shots": [[0.15, 1.0, "tight"], [2.65, 4.2, "tight"]],
		"pops": [[0.9, 0.3], [2.7, 0.5], [4.3, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-2, 0), "taunt"],         # The laugh...
			[0.9, Vector2(-2, 0), "point"],
			[1.2, Vector2(-2, 0), "idle"],
			[1.3, Vector2(2, 0), "jab_wind"],
			[1.4, Vector2(10, 0), "jab"],
			[1.55, Vector2(12, 0), "jab_wind"],
			[1.65, Vector2(20, 0), "jab"],
			[1.85, Vector2(20, 0), "idle"],
			[2.2, Vector2(30, 0), "walk_a"],
			[2.45, Vector2(44, 0), "grab"],
			[2.65, Vector2(46, 0), "headlock"],      # ...and the Dream, from behind.
			[3.4, Vector2(46, 2), "headlock"],
			[4.2, Vector2(46, 6), "headlock"],
			[4.5, Vector2(42, 0), "idle"],
			[4.7, Vector2(42, 0), "taunt"],
			[5.2, Vector2(42, 0), "point"],
			[5.5, Vector2(42, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(62, 0), "idle"],
			[1.4, Vector2(62, 0), "hurt"],
			[1.5, Vector2(66, 0), "hurt"],
			[1.65, Vector2(70, 0), "hurt"],
			[1.75, Vector2(72, 0), "stagger"],
			[2.0, Vector2(70, 0), "dizzy", 0.0, true],   # Back turned...
			[2.65, Vector2(62, 0), "hurt", 0.0, true],   # ...caught...
			[3.4, Vector2(62, 0), "hurt", 0.0, true],
			[3.7, Vector2(62, 0), "kneel_both", 0.0, true],  # ...fading...
			[4.2, Vector2(68, 0), "lie_down", 0.0, true],    # ...out.
		],
	},
	# Gary Gleam: "absolutely flawless", a slap, a leg hooked, and the
	# fisherman suplex, bridged all the way: the fisherman suplex.
	"flawless_plex": {
		"name": "THE FISHERMAN SUPLEX", "duration": 4.7, "impact": 1.92, "damage": 25.0,
		"beats": [[0.7, 6.0]],
		"calls": [[0.3, "NOT A HAIR OUT OF PLACE!"], [2.0, "FISHERMAN SUPLEX!"]],
		"tremble": [[2.1, 3.0, "attacker"]],
		"slow": [[1.78, 1.92, 0.3]],
		"shots": [[0.1, 1.0, "tight"], [1.4, 2.4, "low"]],
		"pops": [[0.7, 0.3], [1.95, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(0, 0), "point"],          # Absolutely flawless...
			[0.6, Vector2(2, 0), "jab_wind"],
			[0.7, Vector2(12, 0), "jab"],            # ...slap.
			[0.9, Vector2(12, 0), "idle"],
			[1.05, Vector2(20, 0), "headlock"],      # Head and a leg hooked...
			[1.4, Vector2(22, 0), "clinch"],
			[1.6, Vector2(22, 0), "suplex_lift"],
			[1.85, Vector2(18, 0), "bridge"],        # ...over, and bridge.
			[3.0, Vector2(18, 0), "bridge"],
			[3.15, Vector2(18, 0), "getup", 0.0, true],
			[3.35, Vector2(18, 0), "getup_rise", 0.0, true],
			[3.5, Vector2(18, 0), "point", 0.0, true],
			[4.0, Vector2(18, 0), "flex", 0.0, true],
			[4.4, Vector2(18, 0), "idle", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.7, Vector2(62, 0), "hurt"],
			[0.8, Vector2(70, 0), "stagger"],
			[0.95, Vector2(66, 0), "dizzy"],
			[1.05, Vector2(50, 0), "doubled"],
			[1.4, Vector2(46, 0), "doubled"],
			[1.6, Vector2(36, -50), "carried", -0.25],
			[1.78, Vector2(10, -80), "carried", -0.5],
			[1.92, Vector2(-20, 0), "lie_up", 0.0, true],
			[1.97, Vector2(-20, -18), "bounce", 0.0, true],
			[2.1, Vector2(-20, 0), "lie_up", 0.0, true],
		],
	},
	# Big Takumi: a clothesline, an arm up to the crowd, a slow climb to the
	# second rope, and he sits down on them: the Banzai Drop.
	"banzai_drop": {
		"name": "THE BANZAI DROP", "duration": 6.0, "impact": 4.05, "damage": 27.0,
		"rope": -130.0, "corner": true, "outside": "ladder",
		"beats": [[0.22, 8.0], [0.45, 6.0, "slam"], [2.6, 2.0, "ropes"]],
		"calls": [[0.7, "BANZAI!"], [3.0, "HE'S GOING UP!"], [4.15, "BANZAI DROP!"]],
		"tremble": [[4.05, 4.4, "victim"]],
		"slow": [[3.6, 3.95, 0.35]],
		"shots": [[2.4, 3.5, "low"], [3.5, 4.05, "high"]],
		"pops": [[1.0, 0.4], [3.0, 0.5], [4.15, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "lariat_wind"],
			[0.22, Vector2(16, 0), "lariat"],
			[0.45, Vector2(16, 0), "idle"],
			[0.6, Vector2(16, 0), "point_up"],
			[1.0, Vector2(16, 0), "hulk"],
			[1.4, Vector2(4, 0), "walk_a", 0.0, true],   # A slow walk to the corner...
			[1.8, Vector2(-60, 0), "walk_b", 0.0, true],
			[2.1, Vector2(-100, 0), "walk_a", 0.0, true],
			[2.2, Vector2(-108, -20), "climb", 0.0, true],
			[2.45, Vector2(-112, -45), "climb", 0.0, true],
			[2.6, Vector2(-114, -50), "perch", 0.0, true],  # ...up to the second rope...
			[2.8, Vector2(-114, -50), "perch"],
			[2.95, Vector2(-114, -50), "point"],
			[3.35, Vector2(-114, -50), "perch"],
			[3.5, Vector2(-80, -110), "rise"],
			[3.75, Vector2(-10, -120), "sit_drop"],
			[3.95, Vector2(56, -30), "sit_drop"],
			[4.05, Vector2(64, -6), "sit_drop"],     # ...and sits on them.
			[4.6, Vector2(64, -6), "sit_drop"],
			[4.8, Vector2(60, 0), "getup"],
			[5.0, Vector2(58, 0), "getup_rise"],
			[5.15, Vector2(58, 0), "hulk"],
			[5.7, Vector2(58, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.22, Vector2(62, 0), "hurt"],
			[0.3, Vector2(76, -30), "bounce", -0.1, true],
			[0.45, Vector2(84, 0), "lie_up", 0.0, true],
			[4.05, Vector2(84, 0), "lie_up", 0.0, true],
			[4.1, Vector2(84, -14), "bounce", 0.0, true],
			[4.25, Vector2(84, 0), "lie_up", 0.0, true],
		],
	},
	# The Grand Vizier: a flex, a boot to the gut, stomps, then sat on their
	# back with the chin pulled up: the Camel Clutch.
	"steel_camel_clutch": {
		"name": "THE CAMEL CLUTCH", "duration": 5.8, "impact": 4.0, "damage": 25.0,
		"beats": [[1.0, 6.0], [1.65, 4.0], [1.95, 4.0]],
		"calls": [[0.3, "HE'S TRAPPED!"], [2.5, "THE CAMEL CLUTCH!"]],
		"tremble": [[2.4, 4.0, "victim"]],
		"slow": [[3.6, 4.0, 0.4]],
		"shots": [[0.1, 0.9, "tight"], [2.4, 4.0, "tight"]],
		"pops": [[0.6, 0.3], [2.5, 0.5], [4.0, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(0, 0), "flex"],
			[0.6, Vector2(0, 0), "point"],
			[0.9, Vector2(4, 0), "boot_wind"],
			[1.0, Vector2(16, 0), "big_boot"],       # Boot to the gut...
			[1.2, Vector2(16, 0), "boot_recover"],
			[1.35, Vector2(20, 0), "idle"],
			[1.55, Vector2(30, 0), "stomp_wind"],
			[1.65, Vector2(36, 0), "stomp"],         # ...stomp...
			[1.85, Vector2(36, 0), "stomp_wind"],
			[1.95, Vector2(40, 0), "stomp"],         # ...stomp...
			[2.2, Vector2(46, 0), "idle"],
			[2.4, Vector2(60, -14), "headlock"],     # ...sat on the back, chin pulled up.
			[3.3, Vector2(60, -14), "headlock"],
			[4.3, Vector2(60, -16), "headlock"],
			[4.5, Vector2(56, 0), "getup_rise"],
			[4.7, Vector2(56, 0), "flex"],
			[5.2, Vector2(56, 0), "point_up"],
			[5.5, Vector2(56, 0), "idle"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[1.0, Vector2(62, 0), "hurt_gut"],
			[1.1, Vector2(64, 0), "doubled"],
			[1.3, Vector2(70, 0), "doubled"],
			[1.4, Vector2(72, 0), "lie_down", 0.0, true],
			[1.65, Vector2(72, -6), "lie_down", 0.0, true],
			[1.75, Vector2(72, 0), "lie_down", 0.0, true],
			[1.95, Vector2(72, -6), "lie_down", 0.0, true],
			[2.05, Vector2(72, 0), "lie_down", 0.0, true],
		],
	},
	# --- Tag team finishers (scripts/tag_teams.gd) ---
	# These have a third track, "partner": the tag partner, who comes in off
	# the apron (or over from across the ring) to help. TagTeams' first member
	# plays the "attacker" part and their partner the "partner" part,
	# whichever of them lands it (Finishers.team_show).
	#
	# The Superstars: Hank's big boot lays them out, Duke goes up top, the
	# elbow from the sky, then Hank drops the leg.
	"mega_powers_drop": {
		"name": "THE SUPERSTARS DROP", "duration": 5.6, "impact": 3.7, "damage": 30.0,
		"rope": -150.0, "corner": true,
		"beats": [[0.3, 12.0], [0.55, 8.0, "slam"], [0.95, 2.0, "ropes"], [2.65, 10.0], [2.7, 6.0, "slam"]],
		"calls": [[0.8, "TO THE TOP!"], [1.65, "DAZZLIN'!"], [2.7, "THE ELBOW!"], [3.2, "AND THE LEG DROP!"],
				[4.4, "THE SUPERSTARS!"]],
		"slow": [[2.4, 2.6, 0.3], [3.5, 3.7, 0.3]],
		"shots": [[1.0, 1.9, "low"], [1.9, 2.65, "high"], [3.1, 3.7, "low"]],
		"pops": [[1.65, 0.5], [2.7, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(2, 0), "boot_wind"],
			[0.3, Vector2(14, 0), "big_boot"],       # Big boot...
			[0.55, Vector2(14, 0), "boot_recover"],
			[0.75, Vector2(14, 0), "point", 0.0, true],  # ..."go on, up you go"...
			[1.2, Vector2(14, 0), "point_up", 0.0, true],
			[1.5, Vector2(14, 0), "hulk"],           # ...powers up while he climbs...
			[2.3, Vector2(14, 0), "hulk"],
			[2.45, Vector2(14, 0), "flex"],
			[2.9, Vector2(20, 0), "idle"],
			[3.1, Vector2(60, 0), "crouch"],
			[3.2, Vector2(75, -40), "rise"],         # ...jump...
			[3.4, Vector2(100, -110), "apex"],
			[3.55, Vector2(108, -60), "leg_drop"],   # ...and the leg drop on top of the elbow.
			[3.7, Vector2(110, 0), "leg_drop"],
			[4.2, Vector2(110, 0), "leg_drop"],
			[4.35, Vector2(96, 0), "getup"],
			[4.6, Vector2(95, 0), "flex"],
			[5.2, Vector2(95, 0), "point_up"],
		],
		"partner": [
			[0.0, Vector2(-30, 0), "run", 0.0, true],
			[0.6, Vector2(-30, 0), "run", 0.0, true],
			[0.9, Vector2(-126, 0), "run", 0.0, true],   # Over to the corner...
			[0.95, Vector2(-130, -25), "climb", 0.0, true],
			[1.15, Vector2(-134, -55), "climb", 0.0, true],
			[1.3, Vector2(-138, -82), "perch", 0.0, true],
			[1.5, Vector2(-138, -82), "perch"],
			[1.65, Vector2(-138, -82), "point_up"],      # ...to the sky...
			[1.95, Vector2(-100, -160), "rise"],
			[2.2, Vector2(-10, -230), "apex"],
			[2.4, Vector2(60, -200), "elbow_wind"],
			[2.55, Vector2(98, -80), "elbow_drop"],
			[2.65, Vector2(106, -5), "elbow_drop"],      # ...ELBOW.
			[2.95, Vector2(106, 0), "elbow_drop"],
			[3.05, Vector2(118, 0), "getup"],
			[3.3, Vector2(145, 0), "point", 0.0, true],  # Out of the way: "do it."
			[3.8, Vector2(145, 0), "point", 0.0, true],
			[4.1, Vector2(145, 0), "sign", 0.0, true],
			[4.8, Vector2(145, 0), "point_up", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.3, Vector2(62, 0), "hurt"],
			[0.38, Vector2(85, -35), "bounce", -0.15, true],
			[0.55, Vector2(110, 0), "lie_up", 0.0, true],
			[2.65, Vector2(110, 0), "lie_up", 0.0, true],
			[2.7, Vector2(110, -22), "bounce", 0.0, true],
			[2.85, Vector2(110, 0), "lie_up", 0.0, true],
			[3.7, Vector2(110, 0), "lie_up", 0.0, true],
			[3.75, Vector2(110, -24), "bounce", 0.0, true],
			[3.9, Vector2(110, 0), "lie_up", 0.0, true],
		],
	},
	# The Odd Fellows: Sunny Tavita rocks them, the Mangler comes
	# round behind with the sock and the claw takes them down, and while he
	# holds it on, Sunny Tavita runs the ropes for his elbow.
	"socko_elbow": {
		"name": "THE ODD FELLOWS", "duration": 4.8, "impact": 3.05, "damage": 30.0, "rope": 175.0,
		"beats": [[0.18, 6.0], [0.43, 7.0], [1.3, 3.0], [1.95, 3.0, "ropes"], [3.05, 6.0, "slam"]],
		"calls": [[0.9, "HERE COMES THE CLAW!"], [1.4, "THE CLAW!"], [2.0, "THE ELBOW!"], [3.5, "THE ODD FELLOWS!"]],
		"tremble": [[1.3, 3.05, "victim"], [1.3, 3.05, "partner"]],
		"slow": [[2.95, 3.05, 0.3]],
		"shots": [[1.1, 1.7, "tight"], [2.7, 3.05, "high"]],
		"pops": [[1.4, 0.5], [3.1, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.18, Vector2(14, 0), "jab"],           # Jab...
			[0.35, Vector2(14, 0), "jab_wind"],
			[0.43, Vector2(20, 0), "jab"],           # ...jab...
			[0.6, Vector2(20, 0), "idle"],
			[0.7, Vector2(20, 0), "point"],
			[1.1, Vector2(20, 0), "taunt"],          # ...play to them...
			[1.45, Vector2(20, 0), "toss"],          # ...elbow pad into the crowd...
			[1.6, Vector2(26, 0), "run", 0.0, false, 32.0],
			[1.95, Vector2(160, 0), "run", 0.0, false, 32.0],   # ...off the ropes...
			[2.0, Vector2(160, 0), "run", 0.0, true, 32.0],
			[2.35, Vector2(-20, 0), "run", 0.0, true, 32.0],
			[2.4, Vector2(-20, 0), "run", 0.0, false, 0.0],
			[2.6, Vector2(52, 0), "run"],
			[2.65, Vector2(58, 0), "boot_wind"],
			[2.75, Vector2(58, 0), "kick"],
			[2.85, Vector2(58, 0), "boot_wind", 0.0, true],
			[2.93, Vector2(60, 0), "kick", 0.0, true],
			[3.0, Vector2(62, 0), "crouch"],
			[3.05, Vector2(68, 0), "elbow_drop"],    # ...and the elbow.
			[3.35, Vector2(68, 0), "elbow_drop"],
			[3.5, Vector2(64, 0), "getup"],
			[3.7, Vector2(60, 0), "point"],
			[4.2, Vector2(60, 0), "flex"],
		],
		"partner": [
			[0.0, Vector2(-40, 0), "run", 0.0, false, 30.0],
			[0.6, Vector2(-40, 0), "run", 0.0, false, 30.0],
			[0.9, Vector2(104, 0), "run", 0.0, false, 30.0],    # Round behind them...
			[1.0, Vector2(104, 0), "idle", 0.0, true],
			[1.1, Vector2(98, 0), "claw", 0.0, true],
			[1.3, Vector2(86, 0), "claw", 0.0, true],            # ...the sock, in the mouth...
			[1.8, Vector2(88, 0), "claw", 0.0, true],
			[2.1, Vector2(92, 0), "kneel_over", 0.0, true],      # ...all the way down, and he holds it on.
			[3.1, Vector2(92, 0), "kneel_over", 0.0, true],
			[3.3, Vector2(96, 0), "getup", 0.0, true],
			[3.6, Vector2(100, 0), "claw", 0.0, true],
			[4.2, Vector2(100, 0), "taunt", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.18, Vector2(62, 0), "hurt"],
			[0.43, Vector2(66, 0), "hurt"],
			[0.6, Vector2(66, 0), "dizzy"],
			[1.25, Vector2(68, 0), "dizzy"],
			[1.3, Vector2(70, 0), "hurt"],          # Clawed...
			[1.8, Vector2(70, 0), "hurt"],
			[2.0, Vector2(70, 0), "kneel_both"],    # ...sinking...
			[2.2, Vector2(70, 0), "lie_up", 0.0, true],
			[3.05, Vector2(70, 0), "lie_up", 0.0, true],
			[3.1, Vector2(70, -16), "bounce", 0.0, true],
			[3.25, Vector2(70, 0), "lie_up", 0.0, true],
		],
	},
	# The Heartthrobs: side by side, they tune up the band together, then two
	# superkicks at once.
	"stereo_superkicks": {
		"name": "STEREO SUPERKICKS", "duration": 3.9, "impact": 2.0, "damage": 28.0,
		"beats": [[0.05, 3.0, "slam"], [1.05, 4.0, "mat"], [1.1, 4.0, "mat_partner"], [1.32, 5.0, "mat"],
				[1.36, 5.0, "mat_partner"], [1.54, 6.0, "mat"], [1.57, 6.0, "mat_partner"]],
		"calls": [[0.9, "THEY'RE STOMPING THE MAT!"], [2.05, "STEREO SUPERKICKS!"], [2.9, "THE HEARTTHROBS!"]],
		"slow": [[1.88, 2.05, 0.25]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.6, 1.6, "tight"], [1.65, 2.0, "reverse"]],
		"pops": [[0.6, 0.4], [1.2, 0.3], [2.05, 0.8]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.3, Vector2(-4, 0), "idle", 0.0, false, -18.0],
			[0.6, Vector2(-4, 0), "point_up", 0.0, false, -18.0],
			[0.9, Vector2(-4, 0), "stomp_wind", 0.0, false, -18.0],  # Stomp...
			[1.05, Vector2(-4, 0), "stomp", 0.0, false, -18.0],
			[1.2, Vector2(-4, 0), "stomp_wind", 0.0, false, -18.0],  # ...stomp...
			[1.32, Vector2(-4, 0), "stomp", 0.0, false, -18.0],
			[1.44, Vector2(-4, 0), "stomp_wind", 0.0, false, -18.0], # ...faster...
			[1.54, Vector2(-4, 0), "stomp", 0.0, false, -18.0],
			[1.65, Vector2(-4, 0), "crouch", 0.0, false, -18.0],
			[1.8, Vector2(-2, 0), "superkick_wind", 0.0, false, -18.0],
			[2.0, Vector2(12, 0), "superkick", 0.0, false, -18.0],   # SUPERKICK.
			[2.3, Vector2(12, 0), "superkick", 0.0, false, -18.0],
			[2.45, Vector2(8, 0), "idle", 0.0, false, -18.0],
			[2.7, Vector2(8, 0), "point_up", 0.0, false, -18.0],
			[3.2, Vector2(8, 0), "jig", 0.0, false, -18.0],
		],
		"partner": [
			[0.0, Vector2(-40, 0), "run", 0.0, false, 18.0],
			[0.6, Vector2(-6, 0), "point_up", 0.0, false, 18.0],
			[0.95, Vector2(-6, 0), "stomp_wind", 0.0, false, 18.0],
			[1.1, Vector2(-6, 0), "stomp", 0.0, false, 18.0],
			[1.25, Vector2(-6, 0), "stomp_wind", 0.0, false, 18.0],
			[1.36, Vector2(-6, 0), "stomp", 0.0, false, 18.0],
			[1.47, Vector2(-6, 0), "stomp_wind", 0.0, false, 18.0],
			[1.57, Vector2(-6, 0), "stomp", 0.0, false, 18.0],
			[1.65, Vector2(-6, 0), "crouch", 0.0, false, 18.0],
			[1.8, Vector2(-4, 0), "superkick_wind", 0.0, false, 18.0],
			[2.0, Vector2(10, 0), "superkick", 0.0, false, 18.0],
			[2.3, Vector2(10, 0), "superkick", 0.0, false, 18.0],
			[2.45, Vector2(6, 0), "idle", 0.0, false, 18.0],
			[2.7, Vector2(6, 0), "point_up", 0.0, false, 18.0],
			[3.2, Vector2(6, 0), "jig", 0.0, false, 18.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.6, Vector2(66, 0), "stagger"],
			[1.0, Vector2(64, 0), "dizzy"],
			[1.95, Vector2(62, 0), "dizzy"],
			[2.0, Vector2(62, 0), "hurt"],
			[2.04, Vector2(64, -8), "hurt", -0.05],
			[2.15, Vector2(100, -60), "bounce", -0.2, true],
			[2.3, Vector2(125, 0), "lie_up", 0.0, true],
			[2.35, Vector2(125, -22), "bounce", 0.0, true],
			[2.5, Vector2(125, 0), "lie_up", 0.0, true],
		],
	},
	# The Family Business: the Forge comes round behind them and hoists them
	# up, and Bram comes off the ropes with the clothesline. The Slingshot Clothesline.
	"hart_attack": {
		"name": "THE SLINGSHOT CLOTHESLINE", "duration": 3.9, "impact": 1.95, "damage": 28.0, "rope": -150.0,
		"beats": [[0.18, 6.0], [1.2, 3.0, "ropes"], [2.1, 8.0, "slam"]],
		"calls": [[1.25, "THE FORGE'S GOT HIM UP!"], [2.0, "SLINGSHOT CLOTHESLINE!"], [3.0, "THE FAMILY BUSINESS!"]],
		"tremble": [[1.3, 1.9, "partner"]],
		"slow": [[1.8, 1.95, 0.3]],
		"shots": [[1.25, 1.75, "low"], [1.75, 1.95, "reverse"]],
		"pops": [[1.25, 0.4], [1.98, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.18, Vector2(14, 0), "jab"],           # Rock them...
			[0.4, Vector2(14, 0), "idle"],
			[0.6, Vector2(14, 0), "point"],          # ..."get him up"...
			[0.85, Vector2(4, 0), "run", 0.0, true],
			[1.2, Vector2(-135, 0), "run", 0.0, true],   # ...off the ropes...
			[1.25, Vector2(-135, 0), "run"],
			[1.75, Vector2(40, 0), "run"],
			[1.82, Vector2(50, 0), "lariat_wind"],
			[1.95, Vector2(64, 0), "lariat"],        # ...CLOTHESLINE.
			[2.15, Vector2(66, 0), "lariat_follow"],
			[2.35, Vector2(64, 0), "idle"],
			[2.6, Vector2(64, 0), "point"],
			[3.0, Vector2(64, 0), "flex"],
		],
		"partner": [
			[0.0, Vector2(-40, 0), "run", 0.0, false, 30.0],
			[0.6, Vector2(-40, 0), "run", 0.0, false, 30.0],
			[0.9, Vector2(112, 0), "run", 0.0, false, 30.0],   # Round behind them...
			[1.0, Vector2(110, 0), "idle", 0.0, true],
			[1.1, Vector2(98, 0), "grab", 0.0, true],
			[1.25, Vector2(96, 0), "suplex_lift", 0.0, true],  # ...up they go...
			[1.95, Vector2(96, 0), "suplex_lift", 0.0, true],
			[2.05, Vector2(96, 0), "idle", 0.0, true],
			[2.3, Vector2(96, 0), "hulk", 0.0, true],
			[2.9, Vector2(96, 0), "flex", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.18, Vector2(62, 0), "hurt"],
			[0.4, Vector2(66, 0), "dizzy"],
			[1.05, Vector2(74, 0), "dizzy"],
			[1.15, Vector2(78, 0), "hurt"],
			[1.3, Vector2(80, -42), "carried", 0.22],    # ...held up for him...
			[1.95, Vector2(80, -44), "carried", 0.22],
			[2.0, Vector2(84, -60), "bounce", -0.5, true],
			[2.1, Vector2(86, 0), "lie_up", 0.0, true],
			[2.15, Vector2(86, -22), "bounce", 0.0, true],
			[2.3, Vector2(86, 0), "lie_up", 0.0, true],
		],
	},
	# The Degenerates: Royce's sledgehammer to the gut, Gage's superkick
	# rocks them, and Royce catches them and plants them with the Ransom Drop.
	"degeneration_pedigree": {
		"name": "SUPERKICK... RANSOM DROP!", "duration": 4.9, "impact": 3.0, "damage": 30.0,
		"beats": [[0.3, 8.0], [1.4, 10.0]],
		"calls": [[0.7, "HERE THEY COME!"], [1.45, "SUPERKICK!"], [2.3, "RANSOM DROP!"], [3.6, "PARTY'S OVER!"]],
		"tremble": [[0.3, 0.8, "victim"]],
		"slow": [[1.3, 1.45, 0.3], [2.78, 3.0, 0.25]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.6, 1.3, "tight"], [1.3, 1.5, "reverse"], [2.55, 3.0, "low"]],
		"pops": [[0.7, 0.4], [1.45, 0.6], [3.6, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-2, 0), "sledge_up"],      # The sledgehammer...
			[0.3, Vector2(8, 0), "sledge_swing"],
			[0.6, Vector2(8, 0), "idle"],
			[0.75, Vector2(-10, 0), "walk_a", 0.0, false, -26.0],
			[1.0, Vector2(-16, 0), "point", 0.0, false, -26.0],   # ..."all yours"...
			[1.6, Vector2(-16, 0), "idle", 0.0, false, -26.0],
			[1.8, Vector2(40, 0), "grab"],
			[2.0, Vector2(44, 0), "clinch"],         # ...hooks the arms...
			[2.48, Vector2(44, 0), "clinch"],
			[2.58, Vector2(46, -30), "rise"],
			[2.78, Vector2(50, -22), "crouch"],
			[3.0, Vector2(52, 0), "kneel_both"],     # ...Ransom Drop.
			[3.55, Vector2(52, 0), "kneel_both"],
			[3.75, Vector2(50, 0), "getup_rise"],
			[3.9, Vector2(50, 0), "point"],
			[4.4, Vector2(50, 0), "flex"],
		],
		"partner": [
			[0.0, Vector2(-50, 0), "run", 0.0, false, 26.0],
			[0.6, Vector2(-20, 0), "idle", 0.0, false, 26.0],
			[0.75, Vector2(-20, 0), "stomp_wind", 0.0, false, 26.0],  # Tuning up the band...
			[0.9, Vector2(-20, 0), "stomp", 0.0, false, 26.0],
			[1.0, Vector2(-20, 0), "stomp_wind", 0.0, false, 26.0],
			[1.1, Vector2(-20, 0), "stomp", 0.0, false, 26.0],
			[1.2, Vector2(-14, 0), "superkick_wind", 0.0, false, 10.0],
			[1.4, Vector2(4, 0), "superkick", 0.0, false, 0.0],       # ...SUPERKICK.
			[1.65, Vector2(4, 0), "superkick", 0.0, false, 0.0],
			[1.8, Vector2(-20, 0), "idle", 0.0, false, 28.0],
			[2.2, Vector2(-24, 0), "point_up", 0.0, false, 28.0],
			[3.6, Vector2(-24, 0), "sign", 0.0, false, 28.0],
			[4.2, Vector2(-24, 0), "taunt", 0.0, false, 28.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.3, Vector2(58, 0), "hurt_gut"],
			[0.36, Vector2(60, 0), "doubled"],
			[1.0, Vector2(54, 0), "doubled"],
			[1.15, Vector2(52, 0), "getup"],        # Straightens up... into the superkick.
			[1.4, Vector2(52, 0), "hurt"],
			[1.5, Vector2(64, -10), "hurt", -0.08],
			[1.7, Vector2(70, 0), "stagger"],
			[1.95, Vector2(68, 0), "doubled"],
			[2.48, Vector2(66, 0), "doubled"],
			[2.58, Vector2(66, -36), "carried", -0.2],
			[2.78, Vector2(70, -26), "carried", -0.32],
			[3.0, Vector2(72, 0), "lie_down"],
			[3.05, Vector2(72, -18), "lie_down"],
			[3.2, Vector2(72, 0), "lie_down"],
		],
	},
	# Tomorrow: Big Bruno hoists them up on his shoulders, and his partner
	# comes off the top rope to take them down with him: the Daybreak.
	"midnight_hour": {
		"name": "THE DAYBREAK", "duration": 4.8, "impact": 2.75, "damage": 30.0,
		"rope": -150.0, "corner": true,
		"beats": [[0.2, 8.0], [0.95, 2.0, "ropes"]],
		"calls": [[0.5, "TOMORROW!"], [1.6, "THE DAYBREAK!"], [3.3, "TOMORROW IS NOW!"]],
		"tremble": [[0.7, 1.2, "attacker"]],
		"slow": [[2.45, 2.75, 0.3]],
		"impact_slow": [0.3, 0.7],
		"shots": [[0.6, 1.3, "low"], [1.5, 2.3, "high"], [2.3, 2.75, "low"]],
		"pops": [[0.5, 0.4], [1.6, 0.4], [2.8, 0.7]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "spear_wind"],
			[0.2, Vector2(18, 0), "lariat"],         # A big belly-to-belly-sized shove...
			[0.35, Vector2(18, 0), "idle"],
			[0.5, Vector2(18, 0), "flex"],           # ...the straps come down...
			[0.7, Vector2(30, 0), "grab"],
			[0.85, Vector2(34, 0), "clinch"],
			[1.2, Vector2(34, 0), "press_up"],       # ...up on his shoulders...
			[2.6, Vector2(34, 0), "press_up"],
			[2.75, Vector2(40, 0), "slam_kneel"],    # ...and down with them.
			[3.3, Vector2(40, 0), "slam_kneel"],
			[3.5, Vector2(36, 0), "getup"],
			[3.7, Vector2(36, 0), "flex"],
			[4.3, Vector2(36, 0), "point_up"],
		],
		"partner": [
			[0.0, Vector2(-30, 0), "run", 0.0, true],
			[0.6, Vector2(-30, 0), "run", 0.0, true],
			[0.9, Vector2(-126, 0), "run", 0.0, true],   # To the corner...
			[0.95, Vector2(-130, -25), "climb", 0.0, true],
			[1.1, Vector2(-134, -55), "climb", 0.0, true],
			[1.25, Vector2(-138, -82), "perch", 0.0, true],
			[1.45, Vector2(-138, -82), "perch"],
			[1.6, Vector2(-138, -82), "point_up"],
			[1.9, Vector2(-100, -150), "rise"],          # ...off the top...
			[2.2, Vector2(-20, -180), "apex"],
			[2.45, Vector2(30, -130), "tuck", 0.5],
			[2.6, Vector2(52, -70), "tuck", 0.9],        # ...flipping round them...
			[2.75, Vector2(70, 0), "lie_up", 1.0],       # ...and down.
			[3.2, Vector2(70, 0), "lie_up", 1.0],
			[3.4, Vector2(70, 0), "getup", 1.0],
			[3.6, Vector2(72, 0), "getup_rise", 1.0],
			[3.75, Vector2(72, 0), "jig", 1.0],
			[4.3, Vector2(72, 0), "point_up", 1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "dizzy"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.3, Vector2(70, 0), "stagger"],
			[0.6, Vector2(64, 0), "dizzy"],
			[0.85, Vector2(50, -10), "hurt", 0.1],
			[1.2, Vector2(36, -96), "carried", 0.25],   # Up on his shoulders...
			[2.6, Vector2(36, -100), "carried", 0.25],
			[2.7, Vector2(52, -60), "carried", 0.5],
			[2.75, Vector2(60, 0), "lie_up"],            # ...down on their head.
			[2.8, Vector2(60, -24), "bounce"],
			[2.95, Vector2(60, 0), "lie_up"],
		],
	},
	# --- The tag partners' own finishers ---
	# Trent Lightning: kick to the gut, then he leaps up, hooks their head with
	# his leg, and sits out: the Lightning Drop.
	"rocker_dropper": {
		"name": "THE LIGHTNING DROP", "duration": 3.4, "impact": 1.25, "damage": 24.0,
		"beats": [[0.2, 8.0]],
		"calls": [[1.3, "LIGHTNING DROP!"]],
		"slow": [[1.05, 1.25, 0.3]],
		"shots": [[0.5, 1.2, "low"]],
		"pops": [[0.55, 0.3], [1.3, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(14, 0), "big_boot"],       # Kick to the gut...
			[0.35, Vector2(14, 0), "boot_recover"],
			[0.55, Vector2(14, 0), "point_up"],
			[0.85, Vector2(16, 0), "crouch"],
			[1.0, Vector2(30, -40), "rise"],         # ...up, a leg over their head...
			[1.15, Vector2(46, -26), "tuck"],
			[1.25, Vector2(52, 0), "sit_drop"],      # ...and sits out. Face first.
			[1.8, Vector2(52, 0), "sit_drop"],
			[2.0, Vector2(48, 0), "getup"],
			[2.25, Vector2(46, 0), "point_up"],
			[2.8, Vector2(46, 0), "jig"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(58, 0), "hurt_gut"],
			[0.25, Vector2(56, 0), "doubled"],
			[1.15, Vector2(56, 0), "doubled"],
			[1.2, Vector2(56, -10), "carried", -0.15],
			[1.25, Vector2(56, 0), "lie_down"],
			[1.35, Vector2(56, -14), "lie_down"],
			[1.5, Vector2(56, 0), "lie_down"],
			[2.4, Vector2(60, 0), "lie_up", 0.0, true],
		],
	},
	# The Forge: wraps them in a bearhug and squeezes, then swings them round
	# and drops them across his knee: the Forge Crush.
	"anvil_crush": {
		"name": "THE FORGE CRUSH", "duration": 4.2, "impact": 2.5, "damage": 25.0,
		"beats": [[0.15, 6.0], [0.35, 7.0], [1.0, 3.0], [1.5, 3.0]],
		"calls": [[0.9, "BEARHUG!"], [2.55, "THE FORGE CRUSH!"]],
		"tremble": [[0.75, 2.0, "attacker"], [0.75, 2.0, "victim"]],
		"slow": [[2.35, 2.5, 0.3]],
		"shots": [[0.75, 1.9, "tight"], [2.1, 2.5, "low"]],
		"pops": [[1.6, 0.3], [2.55, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.08, Vector2(4, 0), "hammer_wind"],
			[0.15, Vector2(12, 0), "hammer"],        # Clubbing blows...
			[0.28, Vector2(14, 0), "hammer_wind"],
			[0.35, Vector2(18, 0), "hammer"],
			[0.55, Vector2(22, 0), "grab"],
			[0.75, Vector2(30, 0), "clinch"],        # ...a bearhug, and he squeezes...
			[2.0, Vector2(30, 0), "clinch"],
			[2.15, Vector2(30, 0), "suplex_lift"],   # ...lifts them...
			[2.5, Vector2(34, 0), "slam_kneel"],     # ...and across the knee.
			[3.0, Vector2(34, 0), "slam_kneel"],
			[3.2, Vector2(32, 0), "getup"],
			[3.4, Vector2(30, 0), "hulk"],
			[3.9, Vector2(30, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(62, 0), "hurt"],
			[0.35, Vector2(64, 0), "hurt"],
			[0.55, Vector2(60, 0), "dizzy"],
			[0.75, Vector2(48, -6), "carried", 0.05],  # Off their feet...
			[2.0, Vector2(48, -8), "carried", 0.05],
			[2.15, Vector2(40, -50), "carried", 0.3],
			[2.5, Vector2(46, -14), "lie_up"],         # ...bent across his knee...
			[3.0, Vector2(46, -14), "lie_up"],
			[3.15, Vector2(60, 0), "lie_up"],          # ...and off.
			[3.2, Vector2(62, -14), "bounce"],
			[3.35, Vector2(62, 0), "lie_up"],
		],
	},
	# Ozzie Steele: a missile dropkick off the top rope, then up he springs
	# with a spinning heel kick.
	"owen_heel_kick": {
		"name": "THE SPINNING HEEL KICK", "duration": 4.6, "impact": 3.2, "damage": 24.0,
		"rope": -140.0, "corner": true, "outside": "ladder",
		"beats": [[0.2, 6.0], [0.9, 2.0, "ropes"], [1.85, 9.0], [2.0, 5.0, "slam"]],
		"calls": [[1.35, "TO THE TOP!"], [1.9, "MISSILE DROPKICK!"], [3.25, "SPINNING HEEL KICK!"]],
		"slow": [[1.7, 1.85, 0.3], [3.05, 3.2, 0.3]],
		"shots": [[1.0, 1.7, "low"], [1.7, 1.9, "high"], [2.9, 3.2, "tight"]],
		"pops": [[1.9, 0.5], [3.25, 0.5]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.2, Vector2(14, 0), "jab"],            # Rocks them...
			[0.4, Vector2(12, 0), "idle"],
			[0.5, Vector2(0, 0), "run", 0.0, true],  # ...to the corner...
			[0.85, Vector2(-112, 0), "run", 0.0, true],
			[0.9, Vector2(-120, -25), "climb", 0.0, true],
			[1.05, Vector2(-124, -55), "climb", 0.0, true],
			[1.2, Vector2(-128, -82), "perch", 0.0, true],
			[1.35, Vector2(-128, -82), "perch"],
			[1.55, Vector2(-80, -120), "rise"],      # ...off the top, feet first...
			[1.7, Vector2(-20, -90), "kick"],
			[1.85, Vector2(30, -40), "kick"],        # ...dropkick!
			[2.0, Vector2(30, 0), "lie_up", 0.0, true],
			[2.3, Vector2(30, 0), "lie_up", 0.0, true],
			[2.4, Vector2(32, -26), "kip_tuck"],     # Kips up...
			[2.55, Vector2(34, 0), "kip_spring"],
			[2.7, Vector2(36, 0), "crouch"],
			[2.95, Vector2(40, 0), "kick_wind", 0.5],  # ...spins...
			[3.2, Vector2(56, -6), "kick", 1.0],       # ...and the heel kick.
			[3.45, Vector2(56, 0), "idle", 1.0],
			[3.7, Vector2(56, 0), "point_up", 1.0],
			[4.2, Vector2(56, 0), "flex", 1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.3, Vector2(66, 0), "stagger"],
			[0.6, Vector2(60, 0), "dizzy"],
			[1.85, Vector2(58, 0), "dizzy"],
			[1.9, Vector2(64, -10), "hurt", -0.05],
			[2.0, Vector2(80, -30), "bounce", -0.1, true],
			[2.15, Vector2(90, 0), "lie_up", 0.0, true],
			[2.5, Vector2(90, 0), "lie_up", 0.0, true],
			[2.6, Vector2(88, 0), "getup"],
			[2.9, Vector2(86, 0), "dizzy"],          # Up... into it.
			[3.2, Vector2(84, 0), "dizzy"],
			[3.24, Vector2(88, -6), "hurt", -0.05],
			[3.35, Vector2(110, -50), "bounce", -0.2, true],
			[3.5, Vector2(126, 0), "lie_up", 0.0, true],
			[3.55, Vector2(126, -20), "bounce", 0.0, true],
			[3.7, Vector2(126, 0), "lie_up", 0.0, true],
		],
	},
	# Big Ben Barker: hoists them up for a long delayed suplex, then catches
	# them on the way back up and runs them into the running powerslam.
	"bulldog_powerslam": {
		"name": "THE RUNNING POWERSLAM", "duration": 4.7, "impact": 3.1, "damage": 25.0,
		"beats": [[1.45, 8.0, "slam"]],
		"calls": [[0.6, "HE'S HOLDING HIM UP THERE!"], [3.15, "RUNNING POWERSLAM!"]],
		"tremble": [[0.5, 1.3, "attacker"]],
		"slow": [[2.95, 3.1, 0.3]],
		"shots": [[0.4, 1.3, "low"], [2.6, 3.1, "low"]],
		"pops": [[1.45, 0.5], [3.15, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(14, 0), "clinch"],
			[0.4, Vector2(16, 0), "suplex_lift"],    # Up for the suplex... and he holds it...
			[1.3, Vector2(16, 0), "suplex_lift"],
			[1.45, Vector2(10, 0), "bridge"],        # ...over.
			[1.8, Vector2(10, 0), "bridge"],
			[2.0, Vector2(12, 0), "getup"],
			[2.25, Vector2(20, 0), "idle"],
			[2.4, Vector2(34, 0), "cradle"],         # Scoops them up...
			[2.55, Vector2(40, 0), "run"],           # ...runs...
			[2.9, Vector2(100, 0), "run"],
			[3.1, Vector2(112, 0), "slam_kneel"],    # ...POWERSLAM.
			[3.6, Vector2(112, 0), "slam_kneel"],
			[3.8, Vector2(108, 0), "getup"],
			[4.0, Vector2(106, 0), "point_up"],
			[4.4, Vector2(106, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(34, 0), "hurt"],
			[0.4, Vector2(22, -70), "carried", -0.5],    # Upside down up there...
			[1.3, Vector2(22, -74), "carried", -0.5],
			[1.45, Vector2(-22, 0), "lie_up", 0.0, true], # ...over onto their back.
			[1.5, Vector2(-22, -18), "bounce", 0.0, true],
			[1.65, Vector2(-22, 0), "lie_up", 0.0, true],
			[1.9, Vector2(-10, 0), "getup", 0.0, true],
			[2.2, Vector2(20, 0), "dizzy", 0.0, true],
			[2.3, Vector2(56, 0), "dizzy"],
			[2.45, Vector2(44, -40), "carried", 0.25],
			[2.9, Vector2(104, -45), "carried", 0.25],
			[3.0, Vector2(124, -25), "carried", 0.25],
			[3.1, Vector2(132, 0), "lie_up"],
			[3.15, Vector2(132, -26), "bounce"],
			[3.3, Vector2(132, 0), "lie_up"],
		],
	},
	# Kwame Coast: dances on the spot, hops up, and spins into a kick to
	# the side of the head: Island Kick.
	"trouble_in_paradise": {
		"name": "THE ISLAND KICK", "duration": 3.6, "impact": 1.55, "damage": 24.0,
		"beats": [[0.2, 6.0]],
		"calls": [[0.55, "BOOM!"], [1.6, "THE ISLAND KICK!"]],
		"slow": [[1.35, 1.55, 0.3]],
		"impact_slow": [0.25, 0.8],
		"shots": [[0.4, 1.2, "tight"], [1.2, 1.55, "reverse"]],
		"pops": [[0.55, 0.4], [1.6, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.2, Vector2(14, 0), "jab"],
			[0.4, Vector2(10, 0), "jig"],            # Dancing...
			[0.6, Vector2(10, 0), "point_up"],
			[0.8, Vector2(10, 0), "jig"],
			[1.0, Vector2(8, 0), "crouch"],
			[1.15, Vector2(16, -30), "kick_wind", 0.3],  # ...up and round...
			[1.4, Vector2(30, -36), "kick", 0.8],
			[1.55, Vector2(36, -20), "kick", 1.0],   # ...THE ISLAND KICK.
			[1.75, Vector2(36, 0), "crouch", 1.0],
			[2.0, Vector2(36, 0), "point_up", 1.0],
			[2.6, Vector2(36, 0), "jig", 1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.3, Vector2(68, 0), "stagger"],
			[0.7, Vector2(62, 0), "dizzy"],
			[1.55, Vector2(62, 0), "dizzy"],
			[1.58, Vector2(66, -8), "hurt", -0.05],
			[1.7, Vector2(96, -50), "bounce", -0.25, true],
			[1.85, Vector2(112, 0), "lie_up", 0.0, true],
			[1.9, Vector2(112, -22), "bounce", 0.0, true],
			[2.05, Vector2(112, 0), "lie_up", 0.0, true],
		],
	},
	# Big Bruno: the straps down, onto his shoulders, and a sit-out
	# side slam: the Big Finish.
	"big_ending": {
		"name": "THE BIG FINISH", "duration": 4.2, "impact": 2.2, "damage": 26.0,
		"beats": [[0.2, 7.0]],
		"calls": [[0.6, "STRAPS DOWN!"], [2.25, "THE BIG FINISH!"]],
		"tremble": [[1.0, 1.6, "attacker"]],
		"slow": [[2.0, 2.2, 0.3]],
		"shots": [[0.5, 1.0, "tight"], [1.0, 2.2, "low"]],
		"pops": [[0.6, 0.4], [2.25, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "spear_wind"],
			[0.2, Vector2(16, 0), "lariat"],
			[0.4, Vector2(16, 0), "idle"],
			[0.55, Vector2(16, 0), "flex"],          # Straps down...
			[0.9, Vector2(26, 0), "grab"],
			[1.0, Vector2(30, 0), "clinch"],
			[1.3, Vector2(30, 0), "press_up"],       # ...up on the shoulders...
			[1.95, Vector2(30, 0), "press_up"],
			[2.2, Vector2(38, 0), "sit_drop"],       # ...and down.
			[2.8, Vector2(38, 0), "sit_drop"],
			[3.0, Vector2(36, 0), "getup"],
			[3.2, Vector2(34, 0), "flex"],
			[3.8, Vector2(34, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "hurt"],
			[0.3, Vector2(72, 0), "stagger"],
			[0.7, Vector2(64, 0), "dizzy"],
			[1.0, Vector2(48, -10), "hurt", 0.1],
			[1.3, Vector2(32, -96), "carried", 0.25],
			[1.95, Vector2(32, -100), "carried", 0.25],
			[2.1, Vector2(56, -40), "carried", 0.4],
			[2.2, Vector2(66, 0), "lie_up"],
			[2.25, Vector2(66, -24), "bounce"],
			[2.4, Vector2(66, 0), "lie_up"],
		],
	},
	# Felix Ferrell: a facelock, a run up the turnbuckle and round, and
	# a tornado DDT on the way down: Felix Twist.
	"lost_in_the_woods": {
		"name": "THE FELIX TWIST", "duration": 3.9, "impact": 1.9, "damage": 24.0,
		"beats": [[0.2, 6.0], [0.95, 2.0, "ropes"]],
		"calls": [[0.5, "LEVEL UP!"], [1.95, "TORNADO DDT!"]],
		"slow": [[1.6, 1.9, 0.3]],
		"shots": [[0.6, 1.6, "low"], [1.6, 1.9, "tight"]],
		"pops": [[1.0, 0.4], [1.95, 0.6]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "jab_wind"],
			[0.2, Vector2(14, 0), "jab"],
			[0.4, Vector2(18, 0), "point_up"],
			[0.7, Vector2(26, 0), "headlock"],       # Facelock...
			[0.9, Vector2(26, 0), "headlock"],
			[1.1, Vector2(10, -60), "rise", -0.3],   # ...up and round...
			[1.35, Vector2(0, -80), "apex", -0.6],
			[1.6, Vector2(16, -50), "headlock", -0.85],
			[1.9, Vector2(26, 0), "ddt_fall", -1.0],   # ...DDT.
			[2.3, Vector2(26, 0), "ddt_fall", -1.0],
			[2.5, Vector2(26, 0), "getup", -1.0],
			[2.8, Vector2(26, 0), "point_up", -1.0],
			[3.3, Vector2(26, 0), "jig", -1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(62, 0), "hurt"],
			[0.4, Vector2(58, 0), "dizzy"],
			[0.7, Vector2(40, 0), "doubled"],
			[1.6, Vector2(38, 0), "doubled"],
			[1.75, Vector2(36, -16), "carried", -0.25],
			[1.9, Vector2(34, 0), "lie_down"],
			[2.0, Vector2(34, -14), "lie_down"],
			[2.15, Vector2(34, 0), "lie_down"],
			[2.7, Vector2(38, 0), "lie_up", 0.0, true],
		],
	},
}


## Finisher `key`'s name on screen (yours, if you renamed it: CustomNames).
static func name_of(key: String) -> String:
	return CustomNames.finisher(key)


## A team finisher (one with a "partner" track) from the partner's side:
## whoever lands it plays their own part (TagTeams members[1] plays the
## "partner" track), so the attacker and partner tracks swap, and it all
## shifts so the one doing it starts where they stand.
static func team_show(id: String, swap: bool) -> Dictionary:
	var show: Dictionary = TIMELINES[id]
	if not swap:
		return show
	show = show.duplicate(true)
	var lead: Array = show["partner"]
	show["partner"] = show["attacker"]
	show["attacker"] = lead
	var dx: float = (lead[0][1] as Vector2).x
	for track in ["attacker", "victim", "partner"]:
		for key in show[track]:
			key[1] = (key[1] as Vector2) - Vector2(dx, 0)
	var who := {"attacker": "partner", "partner": "attacker", "mat": "mat_partner", "mat_partner": "mat"}
	for beat in show.get("beats", []):
		if beat.size() > 2 and who.has(beat[2]):
			beat[2] = who[beat[2]]
	for tr in show.get("tremble", []):
		if who.has(tr[2]):
			tr[2] = who[tr[2]]
	if show.has("rope"):
		show["rope"] = float(show["rope"]) - dx
	return show


## Where a finisher's cast are at time `t`: [offset, pose, spin, flip, depth].
## `track` is TIMELINES[id]["attacker"] or ["victim"].
static func sample(track: Array, t: float) -> Array:
	var prev: Array = track[0]
	for i in range(1, track.size()):
		var next: Array = track[i]
		if t < next[0]:
			var u := clampf((t - prev[0]) / maxf(next[0] - prev[0], 0.001), 0.0, 1.0)
			var spin := lerpf(_spin(prev), _spin(next), u)
			return [prev[1].lerp(next[1], u), prev[2], spin, _flip(prev), lerpf(_depth(prev), _depth(next), u)]
		prev = next
	return [prev[1], prev[2], _spin(prev), _flip(prev), _depth(prev)]


## Which camera angle the finisher is shot from at time `t`.
static func shot(timeline: Dictionary, t: float) -> String:
	for window in timeline.get("shots", []):
		if t >= window[0] and t < window[1]:
			return window[2]
	var impact := float(timeline["impact"])
	return "crash" if t >= impact and t < impact + IMPACT_CRASH else ""


## A shake on top of the timeline ("tremble": powering up, straining under a lift).
static func tremble(timeline: Dictionary, who: String, t: float) -> Vector2:
	for window in timeline.get("tremble", []):
		if window[2] == who and t >= window[0] and t < window[1]:
			return Vector2(randf_range(-2.5, 2.5), randf_range(-1.0, 1.0))
	return Vector2.ZERO


static func _spin(key: Array) -> float:
	return key[3] if key.size() > 3 else 0.0


static func _flip(key: Array) -> bool:
	return key[4] if key.size() > 4 else false


static func _depth(key: Array) -> float:
	return key[5] if key.size() > 5 else 0.0


## What a finisher needs when it's hit outside the ring: "ring" (thrown in
## first, it works the ropes), "ladder" (something to dive off) or "".
static func outside_need(timeline: Dictionary) -> String:
	return timeline.get("outside", "ring" if timeline.has("rope") else "")


## A top-rope finisher done off a ladder `height` tall on the floor: the
## climb goes all the way up, and the dive starts that much higher (the
## extra fades away by the time they come down). Everyone else is the same.
static func on_ladder(timeline: Dictionary, height: float) -> Dictionary:
	var out := timeline.duplicate(true)
	var track: Array = out["attacker"]
	var scale := height / TOP_ROPE
	var last := -1  # The last key up on top.
	for i in track.size():
		# The climb, and everything done up there (pointing to the sky, a
		# taunt...: the same height as the key before it), until the leap.
		var up_top: bool = track[i][2] in ["climb", "perch"]
		if last >= 0 and last == i - 1 and not up_top:
			up_top = absf(timeline["attacker"][i][1].y - timeline["attacker"][last][1].y) < 2.0
		if up_top:
			track[i][1] = Vector2(track[i][1].x, timeline["attacker"][i][1].y * scale)
			last = i
		elif last >= 0:
			break
	if last < 0:
		return out
	var lift: float = track[last][1].y - timeline["attacker"][last][1].y
	var from: float = track[last][0]
	var land := track.size() - 1  # The first key back down on the ground.
	for i in range(last + 1, track.size()):
		if timeline["attacker"][i][1].y > -10.0:
			land = i
			break
	var to: float = track[land][0]
	for i in range(last + 1, land):
		var fade := 1.0 - clampf((track[i][0] - from) / maxf(to - from, 0.01), 0.0, 1.0)
		track[i][1] = Vector2(track[i][1].x, track[i][1].y + lift * fade)
	return out
