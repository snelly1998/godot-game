class_name RingCamera
extends Camera3D
## Follows the wrestlers like a TV camera: keeps them in frame, pulls back
## when they're far apart, and shakes on big hits. It looks down on the ring
## at an angle, so you can see how far toward or away from it everyone is.

@export var min_distance: float = 5.5
@export var max_distance: float = 10.0
@export var height: float = 1.1           ## How far above the action the camera sits...
@export var tilt: float = 0.42            ## ...plus this much per meter away, so it looks down on the ring.
@export var follow_speed: float = 3.0     ## Higher = snappier.

var wrestlers: Array = []                 ## Set by arena.gd.
var cinematic: bool = false               ## Move in close for a finisher (main.gd).
## Which angle the finisher is shot from right now (finishers.gd "shots";
## main.gd sets it): "" is the usual low side angle, see SHOTS for the rest.
var cine_shot: String = ""
var extra_points: Array = []              ## More things to keep in shot (the Cash Grab briefcase).
var guests: Dictionary = {}               ## Anyone else to keep in shot for now: node -> point (a manager getting involved).
var max_height: float = 3.0               ## Highest the camera follows anyone up (more on top of Satan's Shed)...
var max_z: float = 3.0                    ## ...and how far toward it.
var x_center: float = 0.0                 ## The middle of where the fight is (No Holds Barred: backstage is off to the side).
## A cut-scene shot (story.gd): {"focus": Vector3, "distance": float}, plus
## optional "tilt", "side" (sideways offset, for an angle), "speed" and
## "cut" (true: jump straight there).
## Empty = follow the action as usual.
var shot: Dictionary = {}
var _side: float = 0.0
var _tilt: float = -1.0
var _focus := Vector3(0, 0.6, 0)
var _distance: float = 8.0
var _trauma: float = 0.0                  ## 0 to 1. Shake strength, fades out.
var _punch: float = 0.0                   ## 0 to 1. A quick zoom-in on a big hit, snaps back.
var _yaw: float = 0.0                     ## Swings round to a low side angle for finishers.
var _base_fov: float = 45.0
var _lift_k: float = 1.0                  ## Finisher shots: how high the camera sits (1 = as usual)...
var _dist_k: float = 1.0                  ## ...how close it is...
var _look_y: float = 0.1                  ## ...and how far above the wrestlers it looks.

## The finisher angles: "yaw" swings the camera round (radians, + is to the
## right), "lift" is how high it sits, "dist" how far back and "look" how far
## above the action it aims.
const SHOTS := {
	"": {"yaw": 0.38, "lift": 0.55, "dist": 1.0, "look": 0.1},
	"low": {"yaw": 0.55, "lift": 0.05, "dist": 0.85, "look": 0.75},     # Down by the mat, looking up at a lift.
	"high": {"yaw": 0.2, "lift": 1.7, "dist": 1.15, "look": -0.1},     # Up in the rafters for a dive.
	"tight": {"yaw": 0.3, "lift": 0.45, "dist": 0.62, "look": 0.15},   # Right in their faces.
	"reverse": {"yaw": -0.5, "lift": 0.4, "dist": 0.9, "look": 0.2},   # Round the other side.
	"wide": {"yaw": 0.15, "lift": 0.8, "dist": 1.45, "look": 0.1},     # The whole ring.
	"crash": {"yaw": 0.42, "lift": 0.3, "dist": 0.6, "look": 0.05},    # Slammed in on the impact.
}
var _snap: bool = false
var _pin_spot := Vector3.ZERO            ## Where the cover is (kept while easing back out after it).
var _pin_zoom: float = 0.0               ## 0 to 1: closing in on a pin as the count gets nearer 3.
const PIN_ZOOM_START := 0.3              ## How far in we are when the cover goes on...
const PIN_ZOOM_DIST := 0.5               ## ...and on 3 we're this much of min_distance away.


func _ready() -> void:
	_base_fov = fov


func add_shake(amount: float) -> void:
	_trauma = minf(_trauma + amount, 1.0)


## Jump straight to the action next frame instead of easing over (a cut).
func snap() -> void:
	_snap = true


## Kick the zoom in for a moment (0.2 for a lariat, 1 for a finisher).
func punch(amount: float) -> void:
	_punch = minf(maxf(_punch, amount), 1.0)


func _process(delta: float) -> void:
	var points: Array[Vector3] = []
	for w in wrestlers:
		if w.is_in_play():
			points.append(Arena.to_3d(w.smooth_position(), w.smooth_depth()) + Vector3(0, 0.6, 0))
	for p in extra_points:
		points.append(p)
	for p in guests.values():
		points.append(p)
	if points.is_empty():
		points.append(Vector3(0, 0.6, 0))

	var low := points[0]
	var high := points[0]
	for p in points:
		low = low.min(p)
		high = high.max(p)
	var center := (low + high) / 2.0
	center.x = clampf(center.x, x_center - 4.5, x_center + 4.5)   # Don't chase people off into the void.
	center.y = clampf(center.y, -1.0, max_height)
	center.z = clampf(center.z, -2.5, max_z)
	var spread := maxf(maxf(high.x - low.x, (high.y - low.y) * 1.6), (high.z - low.z) * 1.4)
	var target_distance := clampf(min_distance + spread * 0.5, min_distance, max_distance)
	if cinematic:
		# Close in, but pull back enough to keep a high flyer in the shot.
		target_distance = min_distance * 0.62 + spread * 0.55 + maxf(high.y - low.y - 1.0, 0.0) * 0.9

	# A cover: close in on it, a little more with every count.
	var pin_at := Vector3.ZERO
	var pin_k := 0.0
	for w in wrestlers:
		if w.state == Wrestler.State.PINNING and w._hold_target:
			pin_k = PIN_ZOOM_START + (1.0 - PIN_ZOOM_START) * w.hold_progress()
			pin_at = Arena.to_3d(w._hold_target.global_position, w._hold_target.depth) + Vector3(0, 0.3, 0)
	_pin_zoom = lerpf(_pin_zoom, pin_k, 1.0 - exp(-(4.0 if pin_k > _pin_zoom else 2.0) * delta))
	if _pin_zoom > 0.01 and not cinematic:
		if pin_k > 0.0:
			_pin_spot = pin_at
		center = center.lerp(_pin_spot, _pin_zoom)
		target_distance = lerpf(target_distance, min_distance * PIN_ZOOM_DIST, _pin_zoom)

	var speed := follow_speed * (2.6 if cinematic else 1.0) * (1.0 + 1.5 * _pin_zoom)
	var target_side := 0.0
	var target_tilt := tilt
	if not shot.is_empty():
		center = shot["focus"]
		target_distance = shot["distance"]
		target_side = shot.get("side", 0.0)
		target_tilt = shot.get("tilt", tilt)
		speed = shot.get("speed", follow_speed)

	# Ease toward the target instead of snapping (frame-rate independent).
	var t := 1.0 - exp(-speed * delta)
	if shot.get("cut", false) or _snap:  # Jump straight there (a new scene).
		t = 1.0
		shot.erase("cut")
		_snap = false
	if _tilt < 0.0:
		_tilt = tilt
	_focus = _focus.lerp(center, t)
	_distance = lerpf(_distance, target_distance, t)
	_side = lerpf(_side, target_side, t)
	_tilt = lerpf(_tilt, target_tilt, t)

	# Finishers: swing round to a lower, more dramatic angle (or whichever
	# shot the finisher asks for).
	var want: Dictionary = SHOTS.get(cine_shot, SHOTS[""]) if cinematic else {"yaw": 0.0, "lift": 1.0, "dist": 1.0, "look": 0.1}
	var blend := 1.0 - exp(-(6.0 if cinematic and cine_shot == "crash" else 2.5) * delta)
	_yaw = lerpf(_yaw, want["yaw"], blend)
	_lift_k = lerpf(_lift_k, want["lift"], blend)
	_dist_k = lerpf(_dist_k, want["dist"], blend)
	_look_y = lerpf(_look_y, want["look"], blend)
	var dist := _distance * _dist_k
	var lift := (height + dist * _tilt) * _lift_k
	position = _focus + Vector3(sin(_yaw) * dist + _side, lift, cos(_yaw) * dist)
	look_at(_focus + Vector3(0, _look_y, 0))
	_punch = maxf(_punch - delta * 4.0, 0.0)
	fov = _base_fov * (1.0 - 0.14 * _punch * _punch)

	# Screen shake. Squaring the trauma makes small hits subtle, big ones wild.
	_trauma = maxf(_trauma - delta * 1.5, 0.0)
	var shake := _trauma * _trauma * 0.25
	h_offset = randf_range(-shake, shake)
	v_offset = randf_range(-shake, shake)
