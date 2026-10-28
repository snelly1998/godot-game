extends SceneTree
# Rebuilds ui/theme.tres (the project-wide menu look) from scripts/ui_style.gd.
# Run after changing UiStyle:
#   godot --headless -s tools/make_theme.gd

func _initialize() -> void:
	var theme: Theme = load("res://scripts/ui_style.gd").build()
	var err := ResourceSaver.save(theme, "res://ui/theme.tres")
	print("ui/theme.tres saved" if err == OK else "save failed: %d" % err)
	quit()
