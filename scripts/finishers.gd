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
## each keyframe. "spin" is in full turns, forward.
##
## "impact" is the moment it lands: the damage, the big camera shake and the
## crowd pop. "damage" is how much it does (it can't be blocked).

const TIMELINES := {
	"hurricane_leg_drop": {
		"name": "HURRICANE LEG DROP", "duration": 2.7, "impact": 2.0, "damage": 26.0,
		"attacker": [
			[0.0, Vector2(0, 0), "grab"],
			[0.25, Vector2(15, 0), "big_boot"],     # Boot to the face...
			[0.55, Vector2(10, 0), "idle"],
			[0.7, Vector2(0, 0), "taunt"],          # ...cup an ear to the crowd...
			[1.3, Vector2(0, 0), "run"],
			[1.5, Vector2(30, -10), "air"],          # ...jump...
			[1.7, Vector2(55, -150), "air"],
			[1.85, Vector2(80, -110), "leg_drop"],   # ...and drop the leg across them.
			[2.0, Vector2(90, 0), "leg_drop"],
			[2.4, Vector2(90, 0), "leg_drop"],
			[2.6, Vector2(80, 0), "getup"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.3, Vector2(65, 0), "hurt"],
			[0.45, Vector2(80, -30), "bounce", 0.0],
			[0.6, Vector2(100, 0), "lie_up"],
			[2.0, Vector2(100, 0), "lie_up"],
			[2.05, Vector2(100, -18), "bounce"],
			[2.2, Vector2(100, 0), "lie_up"],
		],
	},
	"diamond_elbow": {
		"name": "DIAMOND ELBOW FROM THE SKY", "duration": 2.8, "impact": 2.15, "damage": 25.0,
		"attacker": [
			[0.0, Vector2(0, 0), "grab"],
			[0.2, Vector2(10, 0), "uppercut"],      # Uppercut lays them out...
			[0.5, Vector2(0, 0), "idle"],
			[0.65, Vector2(-10, 0), "taunt"],       # ...point to the sky...
			[1.15, Vector2(-15, 0), "air"],
			[1.45, Vector2(10, -220), "air"],        # ...leap way, way up...
			[1.75, Vector2(60, -330), "air"],
			[1.95, Vector2(95, -200), "elbow_drop"], # ...and come down elbow first.
			[2.15, Vector2(105, -5), "elbow_drop"],
			[2.55, Vector2(105, 0), "elbow_drop"],
			[2.75, Vector2(90, 0), "getup"],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.25, Vector2(70, -40), "bounce"],
			[0.45, Vector2(115, 0), "lie_up"],
			[2.15, Vector2(115, 0), "lie_up"],
			[2.2, Vector2(115, -20), "bounce"],
			[2.35, Vector2(115, 0), "lie_up"],
		],
	},
	"lightning_springboard": {
		"name": "LIGHTNING SPRINGBOARD", "duration": 2.5, "impact": 1.7, "damage": 22.0,
		"attacker": [
			[0.0, Vector2(0, 0), "jab"],             # Two quick jabs leave them dazed...
			[0.15, Vector2(5, 0), "idle"],
			[0.3, Vector2(5, 0), "jab"],
			[0.45, Vector2(0, 0), "run", 0.0, true], # ...run back at the ropes...
			[0.85, Vector2(-170, 0), "run", 0.0, true],
			[0.95, Vector2(-185, -40), "air", 0.0, true],  # ...springboard off them...
			[1.15, Vector2(-130, -200), "air", -0.5],      # ...flip through the air...
			[1.4, Vector2(-40, -170), "air", -1.0],
			[1.6, Vector2(20, -80), "kick", -1.0],          # ...and dropkick them.
			[1.7, Vector2(40, -55), "kick", -1.0],
			[1.95, Vector2(30, 0), "air", -1.0],
			[2.2, Vector2(30, 0), "idle", -1.0],
		],
		"victim": [
			[0.0, Vector2(60, 0), "hurt"],
			[0.35, Vector2(62, 0), "dizzy"],
			[1.7, Vector2(62, 0), "dizzy"],
			[1.75, Vector2(80, -40), "hurt", 0.1],
			[2.05, Vector2(190, -50), "hurt", 0.6],
			[2.3, Vector2(230, 0), "lie_down", 1.0],
		],
	},
	"boulder_slam": {
		"name": "THE BOULDER SLAM", "duration": 2.6, "impact": 1.65, "damage": 24.0,
		"attacker": [
			[0.0, Vector2(0, 0), "clinch"],          # Scoop them up...
			[0.3, Vector2(0, 0), "press_up"],
			[1.35, Vector2(0, 0), "press_up"],       # ...hold them up there (one eyebrow raised)...
			[1.5, Vector2(10, 0), "press_throw"],    # ...and slam them down.
			[2.1, Vector2(10, 0), "press_throw"],
			[2.3, Vector2(0, 0), "taunt"],
		],
		"victim": [
			[0.0, Vector2(40, 0), "hurt"],
			[0.3, Vector2(8, -105), "carried", 0.25],
			[1.35, Vector2(8, -115), "carried", 0.25],
			[1.55, Vector2(45, -30), "carried", 0.25],
			[1.65, Vector2(55, 0), "lie_up"],
			[1.72, Vector2(55, -25), "bounce"],
			[1.9, Vector2(55, 0), "lie_up"],
		],
	},
}


## Where a finisher's cast are at time `t`: [offset, pose, spin, flip].
## `track` is TIMELINES[id]["attacker"] or ["victim"].
static func sample(track: Array, t: float) -> Array:
	var prev: Array = track[0]
	for i in range(1, track.size()):
		var next: Array = track[i]
		if t < next[0]:
			var u := clampf((t - prev[0]) / maxf(next[0] - prev[0], 0.001), 0.0, 1.0)
			var spin := lerpf(_spin(prev), _spin(next), u)
			return [prev[1].lerp(next[1], u), prev[2], spin, _flip(prev)]
		prev = next
	return [prev[1], prev[2], _spin(prev), _flip(prev)]


static func _spin(key: Array) -> float:
	return key[3] if key.size() > 3 else 0.0


static func _flip(key: Array) -> bool:
	return key[4] if key.size() > 4 else false
