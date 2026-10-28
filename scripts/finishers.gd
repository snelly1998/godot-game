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
## damage), a "slam" into the canvas, or the "ropes" rattling.
## "calls" are shouted on screen, [time, text]. "tremble" shakes someone,
## [from, to, "attacker"/"victim"]. "slow" are slow-motion windows,
## [from, to, speed], for hang time at the top of a jump.
## "rope": this finisher needs a rope this far in front of the attacker (or
## behind, if negative); it plays toward whichever side of the ring is
## nearer. "corner": play it by the back turnbuckle.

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
		"rope": -140.0, "corner": true,
		"beats": [[0.2, 11.0], [0.5, 9.0, "slam"], [1.8, 2.0, "ropes"]],
		"calls": [[2.2, "TO THE TOP!"], [5.0, "DAZZLIN'!"]],
		"slow": [[3.2, 3.55, 0.3]],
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
	# The Boulder: ducks their lariat, raises the eyebrow, two jabs, scoops
	# them up sideways across his chest, hoists them high, and drives them
	# down into the canvas. Then a flex for the people.
	"boulder_slam": {
		"name": "THE BOULDER SLAM", "duration": 3.9, "impact": 2.05, "damage": 24.0,
		"beats": [[0.82, 5.0], [1.02, 6.0]],
		"calls": [[0.45, "THE EYEBROW IS UP!"]],
		"tremble": [[1.4, 1.72, "attacker"]],
		"slow": [[1.75, 1.95, 0.3]],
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
		"rope": -140.0, "corner": true,
		"beats": [[0.2, 8.0], [1.48, 8.0], [1.7, 6.0, "slam"], [2.6, 2.0, "ropes"]],
		"calls": [[0.3, "RIGHT IN THE SHIN!"], [0.75, "HE'S DANCING!"], [3.0, "THE LUCK OF THE IRISH!"]],
		"slow": [[3.75, 4.05, 0.3]],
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
	# Silas the Serpent: holds on to their wrist, yanks them back into a
	# short-arm clothesline, waits for them to stagger up, front facelock,
	# DDT. Then he goes to the corner for the bag, and lays the snake on them.
	"serpent_ddt": {
		"name": "THE SERPENT DDT", "duration": 6.9, "impact": 2.4, "damage": 24.0,
		"rope": -150.0, "corner": true,
		"beats": [[0.72, 9.0], [0.95, 5.0, "slam"]],
		"calls": [[0.75, "SHORT-ARM CLOTHESLINE!"], [1.95, "HE'S GOT HIM HOOKED..."], [2.45, "DDT!"],
				[3.6, "HE'S GOING FOR THE BAG!"], [4.5, "NOT THE SNAKE!"]],
		"tremble": [[1.95, 2.15, "victim"]],
		"slow": [[2.25, 2.45, 0.3]],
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
	# Ice Cold Clint: kick to the gut, they double over, he turns, grabs the
	# head over his shoulder and sits down: the Stunner. They pop up and flop
	# back down. Then two cans, smashed together, and a long drink.
	"ice_cold_stunner": {
		"name": "ICE COLD STUNNER", "duration": 5.8, "impact": 0.95, "damage": 25.0,
		"beats": [[0.2, 8.0], [1.35, 6.0, "slam"], [2.55, 3.0, "attacker"], [3.6, 3.0, "attacker"]],
		"calls": [[0.25, "KICK TO THE GUT!"], [0.8, "STUNNER!"], [2.0, "SOMEBODY GIVE HIM A DRINK!"],
				[4.2, "AND THAT'S THE FINAL WORD!"],
				[4.9, "'CAUSE ICE COLD SAID SO!"]],
		"slow": [[0.9, 1.15, 0.25]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(4, 0), "boot_wind"],
			[0.2, Vector2(16, 0), "big_boot"],       # Kick to the gut...
			[0.4, Vector2(16, 0), "idle"],
			[0.5, Vector2(30, 0), "stunner_grab", 0.0, true],  # ...turn, grab the head...
			[0.82, Vector2(32, 0), "stunner_grab", 0.0, true],
			[0.95, Vector2(32, 0), "sit_drop", 0.0, true],     # ...and sit down. STUNNER.
			[1.4, Vector2(32, 0), "sit_drop", 0.0, true],
			[1.55, Vector2(30, 0), "getup"],
			[1.8, Vector2(28, 0), "idle"],
			[1.95, Vector2(28, 0), "toast"],         # Two cans from ringside...
			[2.3, Vector2(28, 0), "toast", 0.0, true],
			[2.55, Vector2(28, 0), "toast"],         # ...smashed together...
			[2.75, Vector2(28, 0), "point_up"],      # ...and down the hatch.
			[3.3, Vector2(28, 0), "toast", 0.0, true],
			[3.6, Vector2(28, 0), "toast", 0.0, true],
			[3.8, Vector2(28, 0), "point_up", 0.0, true],
			[4.3, Vector2(28, 0), "toast"],
			[4.7, Vector2(28, 0), "flex"],
			[4.95, Vector2(28, 0), "point"],         # 'Cause he said so.
			[5.4, Vector2(28, 0), "toast"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(58, 0), "hurt"],
			[0.25, Vector2(56, 0), "doubled"],       # Doubled over...
			[0.82, Vector2(58, 0), "doubled"],
			[0.95, Vector2(60, -16), "hurt", -0.05], # ...jaw on his shoulder...
			[1.15, Vector2(78, -60), "bounce", -0.18, true],  # ...pops up...
			[1.35, Vector2(98, 0), "lie_up", 0.0, true],      # ...and flops down.
			[1.4, Vector2(98, -20), "bounce", 0.0, true],
			[1.55, Vector2(98, 0), "lie_up", 0.0, true],
		],
	},
	# The Gravedigger: uppercut, they knock him flat... and he sits straight
	# up. They back off. He draws a thumb across his throat, turns them upside
	# down, drops to his knees: the Tombstone. Arms crossed on their chest.
	"tombstone_drop": {
		"name": "THE TOMBSTONE", "duration": 7.0, "impact": 4.1, "damage": 27.0,
		"beats": [[0.2, 8.0], [0.78, 6.0, "attacker"], [2.7, 3.0, "attacker"]],
		"calls": [[1.1, "THEY'VE DONE IT!"], [1.8, "HE SAT UP!"], [2.75, "LIGHTS OUT..."],
				[4.9, "REST... IN... PEACE."]],
		"tremble": [[3.4, 3.75, "attacker"], [1.95, 2.4, "victim"]],
		"slow": [[3.85, 4.12, 0.35]],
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
	# Dandy Rex Royal: two chops (WOOO!), a strut for the ladies, begs off
	# when they fight back, flops face first, then chop-blocks the knee and
	# locks in the figure four.
	"royal_figure_four": {
		"name": "ROYAL FIGURE FOUR", "duration": 7.0, "impact": 4.7, "damage": 24.0,
		"beats": [[0.3, 7.0], [0.72, 8.0], [1.95, 4.0, "attacker"], [2.25, 5.0, "attacker"], [2.45, 3.0, "slam"],
				[3.4, 8.0], [3.6, 6.0, "slam"], [5.3, 2.0, "slam"], [5.8, 2.0, "slam"], [6.2, 2.0, "slam"]],
		"calls": [[0.32, "WOOOO!"], [0.74, "WOOOO!"], [1.1, "LOOK AT THAT STRUT!"], [2.45, "THE FLOP!"],
				[4.3, "FIGURE FOUR!"], [5.6, "WOOOO!"]],
		"tremble": [[4.7, 6.4, "victim"], [4.7, 6.4, "attacker"]],
		"slow": [[2.35, 2.5, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(2, 0), "lariat_wind"],
			[0.3, Vector2(14, 0), "lariat"],         # CHOP! WOOO!
			[0.55, Vector2(16, 0), "lariat_wind"],
			[0.72, Vector2(28, 0), "lariat"],        # CHOP! WOOO!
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
	# Jacques the Giant: a headbutt from way up there, both hands round the
	# throat, a body slam that shakes the building, then he sits on them.
	"giant_sitdown": {
		"name": "THE GIANT SIT-DOWN", "duration": 6.0, "impact": 4.3, "damage": 28.0,
		"beats": [[0.35, 10.0], [2.25, 9.0, "slam"]],
		"calls": [[0.7, "HE'S CHOKING HIM!"], [1.6, "BODY SLAM!"], [3.4, "OH NO..."], [4.35, "HE SAT ON HIM!"]],
		"tremble": [[0.6, 1.4, "victim"], [1.65, 1.95, "attacker"]],
		"slow": [[4.05, 4.3, 0.3]],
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
		"name": "THE MANGLER CLAW", "duration": 6.2, "impact": 3.9, "damage": 25.0,
		"beats": [[0.85, 9.0, "slam"]],
		"calls": [[0.4, "DOUBLE-ARM DDT!"], [1.6, "SAY HELLO TO THE SOCK!"], [2.6, "THE CLAW!"], [4.0, "IT'S OVER!"]],
		"tremble": [[2.5, 3.9, "victim"], [2.5, 3.9, "attacker"]],
		"slow": [[0.7, 0.85, 0.4]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(8, 0), "headlock"],       # Hooks both arms...
			[0.6, Vector2(8, 0), "headlock"],
			[0.72, Vector2(6, 0), "ddt_fall"],       # ...and drops back. DDT.
			[1.0, Vector2(6, 0), "ddt_fall"],
			[1.15, Vector2(8, 0), "getup"],
			[1.3, Vector2(8, 0), "crouch"],          # Digs around in his tights...
			[1.5, Vector2(8, 0), "claw", 0.0, true],  # ...the sock!
			[1.9, Vector2(8, 0), "claw"],
			[2.2, Vector2(24, 0), "idle"],
			[2.5, Vector2(34, 0), "claw"],           # Right in the mouth...
			[3.0, Vector2(36, 0), "claw"],
			[3.4, Vector2(40, 6), "claw"],           # ...down they go...
			[3.9, Vector2(42, 8), "claw"],
			[4.1, Vector2(40, 0), "idle"],
			[4.4, Vector2(40, 0), "taunt", 0.0, true],
			[4.9, Vector2(40, 0), "claw", 0.0, true],  # The sock takes a bow.
			[5.5, Vector2(40, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.15, Vector2(36, 0), "doubled"],       # Bent over, arms hooked...
			[0.6, Vector2(36, 0), "doubled"],
			[0.78, Vector2(30, -14), "carried", -0.3],
			[0.85, Vector2(30, 0), "lie_down"],      # ...face first.
			[1.6, Vector2(30, 0), "lie_down"],
			[1.7, Vector2(30, 0), "getup"],          # Up, dazed...
			[2.1, Vector2(60, 0), "dizzy"],
			[2.5, Vector2(62, 0), "hurt"],           # ...clawed...
			[3.0, Vector2(64, 0), "hurt"],
			[3.4, Vector2(64, 0), "getup"],          # ...sinking to their knees...
			[3.9, Vector2(64, 0), "getup"],
			[3.95, Vector2(74, -8), "bounce", -0.1, true],  # ...out.
			[4.1, Vector2(84, 0), "lie_up", 0.0, true],
		],
	},
	# Switchblade Santos: jab, backhand, flicks his toothpick at them, then
	# hoists them up crucifix style, parades them round, and powerbombs them.
	"switchblade_edge": {
		"name": "THE SWITCHBLADE EDGE", "duration": 5.6, "impact": 3.3, "damage": 25.0,
		"beats": [[0.2, 6.0], [0.5, 8.0]],
		"calls": [[0.85, "FLICKS THE TOOTHPICK!"], [1.7, "HE'S GOT HIM UP!"], [4.3, "SAY HELLO TO THE SWITCHBLADE!"]],
		"tremble": [[1.6, 2.7, "attacker"]],
		"slow": [[3.05, 3.3, 0.3]],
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
	# Big Jon Hustle: two shoulder blocks, a wave in front of the face ("you
	# can't see me"), the five-finger shuffle, then up on the shoulders and
	# thrown down hard.
	"hustle_adjustment": {
		"name": "THE HUSTLE ADJUSTMENT", "duration": 7.2, "impact": 5.6, "damage": 26.0,
		"beats": [[0.28, 6.0], [0.5, 5.0, "slam"], [1.3, 6.0], [1.55, 5.0, "slam"], [3.3, 9.0]],
		"calls": [[1.7, "NOW YOU SEE HIM..."], [2.65, "THE FIVE-FINGER SHUFFLE!"], [4.8, "ADJUSTMENT TIME!"]],
		"tremble": [[4.75, 5.3, "attacker"]],
		"slow": [[5.35, 5.6, 0.3]],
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
	# Ronan the Ruler: Superman punch puts them down, he backs into a corner,
	# crouches and pounds the mat, roars, and spears them in half.
	"rulers_spear": {
		"name": "THE RULER'S SPEAR", "duration": 6.0, "impact": 4.25, "damage": 26.0,
		"beats": [[0.42, 11.0], [0.75, 6.0, "slam"], [1.7, 2.0, "attacker"], [2.0, 2.0, "attacker"]],
		"calls": [[0.45, "SUPERMAN PUNCH!"], [1.7, "HE'S SETTING UP..."], [2.6, "HEAR HIM ROAR!"],
				[5.2, "BOW TO THE RULER!"]],
		"tremble": [[2.55, 3.0, "attacker"]],
		"slow": [[4.15, 4.4, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-10, 0), "crouch"],
			[0.25, Vector2(10, -34), "rise"],        # Off one foot...
			[0.42, Vector2(36, -20), "jab"],         # ...SUPERMAN PUNCH.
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
	# Heartthrob Hayden: forearm, up to the top rope for an elbow, kips up,
	# tunes up the band (stomp, stomp, stomp...), and superkicks them.
	"sweet_chin_serenade": {
		"name": "SWEET CHIN SERENADE", "duration": 7.4, "impact": 6.3, "damage": 25.0,
		"rope": -140.0, "corner": true,
		"beats": [[0.2, 7.0], [0.45, 5.0, "slam"], [1.2, 2.0, "ropes"], [2.65, 10.0]],
		"calls": [[1.5, "TO THE TOP!"], [3.7, "HE'S TUNING UP THE BAND!"], [6.35, "SWEET CHIN SERENADE!"]],
		"slow": [[6.2, 6.45, 0.25]],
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
	# Mr. McMann: the power walk, there and back again, a slap that spins
	# them round twice, "YOU'RE FIRED!", and a cheap elbow on the way out.
	"pink_slip": {
		"name": "THE PINK SLIP", "duration": 6.6, "impact": 2.45, "damage": 22.0,
		"beats": [[3.15, 6.0, "slam"], [4.85, 6.0]],
		"calls": [[0.3, "THE POWER WALK!"], [2.5, "WHAT A SLAP!"], [3.35, "YOU'RE FIRED!"], [4.95, "AND STAY FIRED!"]],
		"slow": [[2.4, 2.55, 0.35]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-6, 0), "strut", 0.0, true],   # Power walk away...
			[0.35, Vector2(-22, 0), "idle", 0.0, true],
			[0.55, Vector2(-38, 0), "strut", 0.0, true],
			[0.75, Vector2(-54, 0), "idle", 0.0, true],
			[0.95, Vector2(-70, 0), "strut", 0.0, true],
			[1.15, Vector2(-74, 0), "point", 0.0, true],
			[1.35, Vector2(-74, 0), "strut"],        # ...and back.
			[1.55, Vector2(-50, 0), "idle"],
			[1.75, Vector2(-26, 0), "strut"],
			[1.95, Vector2(-2, 0), "idle"],
			[2.15, Vector2(20, 0), "strut"],
			[2.3, Vector2(24, 0), "jab_wind"],
			[2.45, Vector2(30, 0), "jab"],           # SLAP.
			[2.7, Vector2(30, 0), "idle"],
			[3.3, Vector2(30, 0), "point"],          # YOU'RE FIRED!
			[3.8, Vector2(30, 0), "strut", 0.0, true],
			[4.1, Vector2(30, 0), "strut"],
			[4.45, Vector2(56, 0), "crouch"],
			[4.6, Vector2(66, -36), "rise"],
			[4.85, Vector2(90, -6), "elbow_drop"],   # A cheap elbow on the way out.
			[5.15, Vector2(90, 0), "elbow_drop"],
			[5.3, Vector2(86, 0), "getup"],
			[5.55, Vector2(80, 0), "strut", 0.0, true],
			[5.85, Vector2(64, 0), "strut", 0.0, true],
			[6.2, Vector2(60, 0), "point"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.4, Vector2(60, 0), "idle"],
			[0.6, Vector2(60, 0), "point"],          # Laughing at him...
			[1.0, Vector2(60, 0), "taunt", 0.0, true],
			[1.6, Vector2(60, 0), "idle"],
			[2.45, Vector2(62, 0), "hurt"],          # ...spun round...
			[2.55, Vector2(66, 0), "dizzy", 0.0, true],
			[2.65, Vector2(68, 0), "hurt"],
			[2.75, Vector2(70, 0), "dizzy", 0.0, true],
			[2.85, Vector2(72, 0), "hurt"],
			[3.0, Vector2(82, -24), "bounce", -0.15, true],  # ...and down.
			[3.15, Vector2(96, 0), "lie_up", 0.0, true],
			[4.85, Vector2(96, 0), "lie_up", 0.0, true],
			[4.9, Vector2(96, -20), "bounce", 0.0, true],
			[5.05, Vector2(96, 0), "lie_up", 0.0, true],
		],
	},
	# Shay McMann: shuffling punches, whips them into the corner where they
	# slump down, runs to the far corner, climbs, and flies the whole width of
	# the ring with a dropkick. Coast to coast!
	"coast_to_coast": {
		"name": "COAST TO COAST", "duration": 5.9, "impact": 4.35, "damage": 24.0, "rope": 225.0, "corner": true,
		"beats": [[0.15, 4.0], [0.45, 5.0], [0.75, 7.0], [1.4, 4.0, "ropes"], [2.9, 2.0, "ropes"]],
		"calls": [[0.3, "SHUFFLE, SHUFFLE..."], [1.6, "HE'S GOING COAST TO COAST!"], [4.4, "COAST TO COAST!"]],
		"slow": [[3.75, 4.2, 0.45]],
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
	# Brent Hartley: backbreaker, second-rope elbow, then he steps through the
	# legs, turns them over and sits back in the Sharpshooter.
	"brent_sharpshooter": {
		"name": "THE SHARPSHOOTER", "duration": 7.4, "impact": 4.7, "damage": 25.0,
		"rope": -140.0, "corner": true,
		"beats": [[0.45, 9.0], [2.45, 9.0], [5.6, 2.0, "slam"], [6.1, 2.0, "slam"]],
		"calls": [[0.5, "BACKBREAKER!"], [1.7, "OFF THE SECOND ROPE!"], [4.5, "SHARPSHOOTER!"],
				[6.9, "THE BEST THERE IS!"]],
		"tremble": [[4.7, 6.5, "attacker"], [4.7, 6.5, "victim"]],
		"slow": [[2.3, 2.45, 0.35]],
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
		"name": "SHIMMY, RATTLE AND ROLL", "duration": 6.6, "impact": 4.35, "damage": 23.0,
		"beats": [[2.6, 12.0]],
		"calls": [[0.2, "HE SAYS HE'S THE GREATEST!"], [1.3, "HE'S GOT HIS GUITAR!"], [2.62, "OVER THE HEAD!"],
				[4.4, "SHIMMY, RATTLE AND ROLL!"], [5.4, "THANK YOU VERY MUCH!"]],
		"tremble": [[3.55, 3.85, "victim"]],
		"slow": [[2.55, 2.7, 0.3], [4.2, 4.4, 0.35]],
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
			[4.05, Vector2(36, -10), "headlock", 0.0, true],  # ...swing round...
			[4.2, Vector2(40, -6), "headlock"],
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
			[2.72, Vector2(44, 0), "dizzy"],
			[3.4, Vector2(52, 0), "dizzy"],
			[3.55, Vector2(52, 0), "doubled"],           # Head under his arm...
			[3.85, Vector2(52, 0), "doubled"],
			[4.05, Vector2(60, -12), "hurt", -0.1],      # ...swung round...
			[4.2, Vector2(64, -24), "carried", -0.22],
			[4.35, Vector2(64, 0), "lie_up"],            # ...flat on their back.
			[4.4, Vector2(64, -18), "bounce"],
			[4.55, Vector2(64, 0), "lie_up"],
		],
	},
	# Second City Spike: two kicks to the chest, a word for the crowd, then up
	# on his shoulders, dropped, and a knee right in the face as they fall.
	"go_to_sleep": {
		"name": "GO TO SLEEP", "duration": 5.4, "impact": 3.25, "damage": 25.0,
		"beats": [[0.3, 6.0], [0.85, 7.0]],
		"calls": [[1.15, "IT'S CLOBBERIN' TIME!"], [2.45, "GO TO SLEEP!"], [4.0, "BEST IN THE WORLD!"]],
		"tremble": [[2.3, 2.85, "attacker"]],
		"slow": [[3.12, 3.35, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-2, 0), "boot_wind"],
			[0.3, Vector2(6, 0), "big_boot"],        # Kick...
			[0.5, Vector2(6, 0), "idle"],
			[0.65, Vector2(8, 0), "boot_wind"],
			[0.85, Vector2(14, 0), "big_boot"],      # ...kick.
			[1.05, Vector2(14, 0), "idle"],
			[1.15, Vector2(14, 0), "point"],         # A word for the crowd...
			[1.6, Vector2(14, 0), "idle"],
			[1.8, Vector2(40, 0), "grab"],
			[2.0, Vector2(44, 0), "cradle"],         # ...up on the shoulders...
			[2.25, Vector2(44, 0), "hulk"],
			[2.95, Vector2(44, 0), "hulk"],
			[3.1, Vector2(46, 0), "press_throw"],    # ...drop them...
			[3.25, Vector2(48, 0), "knee"],          # ...KNEE.
			[3.6, Vector2(48, 0), "knee"],
			[3.75, Vector2(46, 0), "idle"],
			[4.0, Vector2(46, 0), "point"],
			[4.6, Vector2(46, 0), "point_up"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(62, 0), "hurt"],
			[0.36, Vector2(66, 0), "doubled"],
			[0.6, Vector2(66, 0), "idle"],
			[0.85, Vector2(68, 0), "hurt"],
			[0.9, Vector2(72, 0), "doubled"],
			[1.2, Vector2(70, 0), "dizzy"],
			[1.8, Vector2(62, 0), "dizzy"],
			[2.0, Vector2(56, -12), "hurt", 0.1],
			[2.25, Vector2(46, -66), "carried", 0.25],   # Across his shoulders.
			[2.95, Vector2(46, -66), "carried", 0.25],
			[3.1, Vector2(58, -44), "carried", 0.1],     # Dropped...
			[3.25, Vector2(60, -20), "hurt", -0.05],     # ...face first into the knee...
			[3.4, Vector2(70, -30), "hurt", -0.15],
			[3.55, Vector2(78, 0), "lie_down"],          # ...and out cold.
		],
	},
	# Bjorn the Beast: a trip to Suplex City (three German suplexes, each one
	# back the other way), then up on his shoulders for the F-5.
	"beast_f5": {
		"name": "THE F-5", "duration": 7.4, "impact": 5.95, "damage": 28.0,
		"beats": [[0.95, 7.0, "slam"], [2.45, 7.0, "slam"], [3.95, 8.0, "slam"]],
		"calls": [[0.75, "WELCOME TO SUPLEX CITY!"], [2.3, "TWO!"], [3.8, "SUPLEX CITY, BITCH!"], [5.0, "HERE COMES THE PAIN!"],
				[6.4, "F-5!"]],
		"tremble": [[5.05, 5.55, "attacker"]],
		"slow": [[0.82, 0.95, 0.4], [5.75, 5.95, 0.3]],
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
			[5.95, Vector2(38, 0), "press_throw", 0.0, true],  # ...F-5.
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
		"name": "PUMPHANDLE FALLAWAY SLAM", "duration": 5.8, "impact": 3.6, "damage": 25.0,
		"beats": [[1.65, 4.0]],
		"calls": [[0.3, "I'M THE CREEPER... AND I'M COMING TO GET YA!"], [1.7, "WORMS IN THE MOUTH!"]],
		"tremble": [[0.2, 1.1, "attacker"], [1.7, 2.3, "victim"]],
		"slow": [[3.35, 3.6, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.15, Vector2(-4, 0), "worm_eat"],      # A handful of worms...
			[1.2, Vector2(-4, 0), "worm_eat"],
			[1.35, Vector2(20, 0), "walk_a"],
			[1.5, Vector2(34, 0), "grab"],           # ...and the rest go in their mouth.
			[2.3, Vector2(34, 0), "grab"],
			[2.45, Vector2(38, 0), "clinch"],
			[2.65, Vector2(38, 0), "suplex_lift"],   # Up in the pumphandle...
			[3.0, Vector2(38, 0), "hulk"],
			[3.35, Vector2(38, 0), "suplex_lift"],
			[3.5, Vector2(36, 0), "bridge"],         # ...and falling back.
			[4.0, Vector2(36, 0), "bridge"],
			[4.2, Vector2(34, 0), "getup"],
			[4.5, Vector2(34, 0), "idle"],
			[4.7, Vector2(34, 0), "worm_eat"],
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
			[3.0, Vector2(42, -70), "carried", 0.25],
			[3.35, Vector2(36, -78), "carried", 0.3],
			[3.6, Vector2(6, 0), "lie_up", 0.0, true],    # Flat on their back behind him.
			[3.65, Vector2(6, -22), "bounce", 0.0, true],
			[3.8, Vector2(6, 0), "lie_up", 0.0, true],
		],
	},
	# Sgt. Smash: a salute, a couple of right hands, the Sarge Cannon, then
	# the Cobra Clutch until they go to sleep on their knees.
	"cobra_clutch_finish": {
		"name": "THE COBRA CLUTCH", "duration": 6.4, "impact": 5.0, "damage": 25.0,
		"beats": [[1.2, 6.0], [1.45, 7.0], [2.05, 9.0]],
		"calls": [[0.3, "DROP AND GIVE ME TWENTY!"], [2.1, "SARGE CANNON!"], [3.7, "THE COBRA CLUTCH!"]],
		"tremble": [[3.7, 5.0, "victim"]],
		"slow": [[1.95, 2.1, 0.35]],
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
			[2.05, Vector2(44, 0), "lariat"],        # ...SARGE CANNON.
			[2.3, Vector2(48, 0), "idle"],
			[2.6, Vector2(48, 0), "point"],
			[3.2, Vector2(52, 0), "idle"],
			[3.45, Vector2(60, 0), "grab"],
			[3.7, Vector2(62, 0), "headlock"],       # Cobra Clutch, from behind...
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
			[2.12, Vector2(88, -30), "bounce", -0.2],
			[2.3, Vector2(98, 0), "lie_up"],
			[2.8, Vector2(98, 0), "getup"],
			[3.2, Vector2(90, 0), "dizzy", 0.0, true],   # Up, back turned...
			[3.7, Vector2(78, 0), "hurt", 0.0, true],    # ...caught...
			[4.4, Vector2(78, 0), "hurt", 0.0, true],
			[4.6, Vector2(78, 0), "kneel_both", 0.0, true],  # ...fading...
			[5.0, Vector2(84, 0), "lie_down", 0.0, true],    # ...out.
		],
	},
	# Vance the Viper: a kick puts them down, he coils on the mat, pounding
	# it, and when they get up: the RKO, out of nowhere.
	"viper_rko": {
		"name": "RKO", "duration": 5.2, "impact": 3.0, "damage": 25.0,
		"beats": [[0.3, 7.0], [1.3, 2.0, "slam"], [1.8, 2.0, "slam"]],
		"calls": [[1.2, "HE'S COILED..."], [2.85, "RKO! OUTTA NOWHERE!"]],
		"tremble": [[1.0, 2.5, "attacker"]],
		"slow": [[2.72, 2.98, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-2, 0), "boot_wind"],
			[0.3, Vector2(8, 0), "big_boot"],        # Down they go.
			[0.55, Vector2(8, 0), "idle"],
			[0.8, Vector2(30, 0), "walk_a"],
			[1.0, Vector2(40, 0), "all_fours"],      # Coiled on the mat...
			[1.3, Vector2(40, 0), "crouch"],         # ...pounding it...
			[1.55, Vector2(40, 0), "all_fours"],
			[1.8, Vector2(40, 0), "crouch"],
			[2.05, Vector2(40, 0), "all_fours"],
			[2.4, Vector2(42, 0), "crouch"],
			[2.6, Vector2(48, 0), "crouch"],
			[2.75, Vector2(60, -40), "rise"],        # ...STRIKE.
			[2.88, Vector2(70, -34), "headlock"],
			[3.0, Vector2(76, 0), "sit_drop"],
			[3.5, Vector2(76, 0), "sit_drop"],
			[3.75, Vector2(72, 0), "getup"],
			[4.0, Vector2(70, 0), "idle"],
			[4.2, Vector2(70, 0), "taunt"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(64, 0), "hurt"],
			[0.38, Vector2(80, -30), "bounce", -0.15],
			[0.55, Vector2(96, 0), "lie_down"],
			[1.6, Vector2(96, 0), "push_up"],
			[1.95, Vector2(96, 0), "all_fours"],
			[2.3, Vector2(94, 0), "getup_rise"],
			[2.6, Vector2(92, 0), "dizzy"],
			[2.88, Vector2(90, -10), "hurt", -0.08],
			[3.0, Vector2(96, 0), "lie_down"],       # Face first.
			[3.05, Vector2(96, -16), "lie_down"],
			[3.2, Vector2(96, 0), "lie_down"],
		],
	},
	# The Wildfire Warrior: shakes the ropes, comes off them with a
	# clothesline, presses them over his head, drops them and splashes them.
	"press_and_splash": {
		"name": "PRESS AND SPLASH", "duration": 6.4, "impact": 4.6, "damage": 26.0, "rope": -70.0,
		"beats": [[0.4, 3.0, "ropes"], [0.6, 3.0, "ropes"], [0.8, 3.0, "ropes"], [1.0, 4.0, "ropes"],
				[1.6, 8.0], [3.8, 8.0, "slam"]],
		"calls": [[0.4, "HE'S SHAKING THE ROPES!"], [2.85, "GORILLA PRESS!"], [4.3, "THE SPLASH!"]],
		"tremble": [[0.3, 1.2, "attacker"], [2.8, 3.5, "attacker"]],
		"slow": [[4.4, 4.6, 0.3]],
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
	# Hunter Kingsley: spits water into the lights, a sledgehammer to the gut,
	# then hooks both arms and drops them face first: the Pedigree.
	"pedigree": {
		"name": "THE PEDIGREE", "duration": 5.2, "impact": 3.1, "damage": 26.0,
		"beats": [[1.15, 9.0]],
		"calls": [[0.2, "IT'S TIME TO PLAY THE GAME!"], [2.3, "PEDIGREE!"], [3.8, "THE KING OF KINGS!"]],
		"tremble": [[1.15, 1.6, "victim"]],
		"slow": [[2.9, 3.1, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-4, 0), "spit"],           # Water into the lights...
			[0.75, Vector2(-4, 0), "idle"],
			[0.85, Vector2(-2, 0), "sledge_up"],     # ...the sledgehammer...
			[1.15, Vector2(8, 0), "sledge_swing"],
			[1.5, Vector2(8, 0), "idle"],
			[1.8, Vector2(30, 0), "grab"],
			[2.0, Vector2(34, 0), "clinch"],         # ...both arms hooked...
			[2.6, Vector2(34, 0), "clinch"],
			[2.85, Vector2(38, 0), "crouch"],
			[3.1, Vector2(42, 0), "kneel_both"],     # ...face first.
			[3.6, Vector2(42, 0), "kneel_both"],
			[3.8, Vector2(40, 0), "idle"],
			[4.0, Vector2(40, 0), "point"],
			[4.5, Vector2(40, 0), "flex"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.2, Vector2(64, 0), "idle"],
			[1.15, Vector2(60, 0), "hurt"],
			[1.22, Vector2(62, 0), "doubled"],       # Right in the gut.
			[2.6, Vector2(58, 0), "doubled"],
			[2.85, Vector2(60, -14), "hurt", -0.12],
			[3.1, Vector2(62, 0), "lie_down"],
			[3.15, Vector2(62, -16), "lie_down"],
			[3.3, Vector2(62, 0), "lie_down"],
		],
	},
	# Glitterdust: presents himself to the crowd, an uppercut, then lifts them
	# across his back and falls back on them: the Curtain Call.
	"curtain_call": {
		"name": "THE CURTAIN CALL", "duration": 5.0, "impact": 2.75, "damage": 24.0,
		"beats": [[1.35, 7.0]],
		"calls": [[0.2, "THE BIZARRE ONE!"], [2.4, "CURTAIN CALL!"]],
		"tremble": [[2.0, 2.4, "attacker"]],
		"slow": [[2.5, 2.75, 0.3]],
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],
			[0.1, Vector2(-4, 0), "present"],        # Look at me...
			[0.6, Vector2(-4, 0), "strut"],
			[0.85, Vector2(4, 0), "strut", 0.0, true],
			[1.05, Vector2(14, 0), "point"],
			[1.25, Vector2(24, 0), "uppercut_wind"],
			[1.35, Vector2(32, 0), "uppercut"],      # ...uppercut...
			[1.6, Vector2(34, 0), "idle"],
			[1.8, Vector2(44, 0), "clinch", 0.0, true],  # ...back to back...
			[2.0, Vector2(46, 0), "suplex_lift", 0.0, true],  # ...across his back...
			[2.4, Vector2(46, 0), "suplex_lift", 0.0, true],
			[2.75, Vector2(52, 0), "lie_up", 0.0, true],  # ...and down on top of them.
			[3.3, Vector2(52, 0), "lie_up", 0.0, true],
			[3.6, Vector2(50, 0), "getup", 0.0, true],
			[3.9, Vector2(48, 0), "present", 0.0, true],
			[4.5, Vector2(48, 0), "point", 0.0, true],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(62, 0), "idle"],
			[1.35, Vector2(58, 0), "hurt"],
			[1.45, Vector2(62, -8), "dizzy"],
			[1.8, Vector2(58, 0), "dizzy", 0.0, true],
			[2.0, Vector2(52, -40), "carried", -0.2, true],   # Up across his back...
			[2.4, Vector2(50, -54), "carried", -0.25, true],
			[2.75, Vector2(62, 0), "lie_up"],                 # ...and flat on theirs.
			[2.8, Vector2(62, -16), "lie_up"],
			[2.95, Vector2(62, 0), "lie_up"],
		],
	},
}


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
