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
## crowd pop. "damage" is how much it does (it can't be blocked).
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
