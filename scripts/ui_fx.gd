extends CanvasLayer
## Menu motion, for every screen (an autoload, so no screen has to ask):
##  - a new menu screen fades in from black,
##  - the button the keyboard / pad cursor lands on gives a little bounce.
## The match scene skips the fade (the loading screen covers that).

const FADE_TIME := 0.22
const BOUNCE := 1.06             ## How big a newly focused button grows...
const BOUNCE_TIME := 0.16        ## ...and how quickly it settles back.

var _cover: ColorRect
var _last_scene: Node = null


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover = ColorRect.new()
	_cover.color = UiStyle.INK
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.modulate.a = 0.0
	add_child(_cover)
	get_viewport().gui_focus_changed.connect(_on_focus)


func _process(_delta: float) -> void:
	var scene := get_tree().current_scene
	if scene != _last_scene:
		_last_scene = scene
		if scene is Control:  # A menu screen (the match is a Node2D).
			fade_in()


## Fade the screen in from black (also used when a menu flips to another page).
func fade_in(time := FADE_TIME) -> void:
	_cover.modulate.a = 1.0
	create_tween().set_ignore_time_scale().tween_property(_cover, "modulate:a", 0.0, time)


func _on_focus(control: Control) -> void:
	if not control is Button or not control.is_visible_in_tree():
		return
	control.pivot_offset = control.size / 2.0
	control.scale = Vector2.ONE * BOUNCE
	var tween := create_tween().set_ignore_time_scale().bind_node(control).set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tween.tween_property(control, "scale", Vector2.ONE, BOUNCE_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
