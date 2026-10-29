extends Control
## Controls > Touch Layout: the touch controls' layout editor on its own
## (the same one as Pause > Touch Layout). Done goes back to Controls.

@export_file("*.tscn") var back_scene: String = "res://scenes/controls_menu.tscn"


func _ready() -> void:
	var touch: TouchControls = load("res://scenes/touch_controls.tscn").instantiate()
	add_child(touch)
	touch.edit()
	touch.editing_done.connect(func(): get_tree().change_scene_to_file(back_scene))
