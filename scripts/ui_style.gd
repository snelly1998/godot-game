class_name UiStyle
## The look of every menu: fonts, buttons, panels, text boxes. It's saved as
## ui/theme.tres, the project's theme (Project Settings > GUI > Theme), so every
## screen picks it up, including the pause menu and the in-match text.
## After changing anything here, rebuild that file:
##   godot --headless -s tools/make_theme.gd
##
## Fonts: Barlow Condensed for text and buttons, Anton for big titles
## (both SIL Open Font License, see ui/fonts/). A Label gets the title font
## with  label.theme_type_variation = &"Title".

const GOLD := Color(1.0, 0.8, 0.25)
const INK := Color(0.06, 0.04, 0.1)           ## Darkest background.
const PLUM := Color(0.17, 0.12, 0.26)         ## Button / panel fill.
const PLUM_LIGHT := Color(0.26, 0.19, 0.38)   ## Hovered / focused fill.
const TEXT := Color(0.95, 0.93, 1.0)
const TEXT_DIM := Color(0.62, 0.58, 0.72)
## A little slant on buttons, like a TV graphic.
const SKEW := 0.18

const TEXT_FONT := preload("res://ui/fonts/BarlowCondensed-SemiBold.ttf")
const BOLD_FONT := preload("res://ui/fonts/BarlowCondensed-Bold.ttf")
const TITLE_FONT := preload("res://ui/fonts/Anton-Regular.ttf")


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = TEXT_FONT
	t.default_font_size = 22

	# Buttons: slanted plum plates; the focused one (where the pad cursor is)
	# lights up gold, so it's easy to see from the sofa.
	t.set_stylebox("normal", "Button", _plate(PLUM, Color(1, 1, 1, 0.08), 2))
	t.set_stylebox("hover", "Button", _plate(PLUM_LIGHT, Color(1, 1, 1, 0.25), 2))
	t.set_stylebox("pressed", "Button", _plate(Color(1.0, 0.93, 0.6), Color.WHITE, 2))
	t.set_stylebox("disabled", "Button", _plate(Color(0.11, 0.09, 0.15, 0.8), Color(1, 1, 1, 0.04), 2))
	var focus := _plate(GOLD, Color(1.0, 0.93, 0.6), 2)
	focus.shadow_color = Color(1.0, 0.75, 0.2, 0.3)
	focus.shadow_size = 8
	t.set_stylebox("focus", "Button", focus)
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_hover_pressed_color", "Button", INK)
	t.set_color("font_pressed_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.3))
	# A thin dark edge keeps white text readable if the mouse is over the gold one.
	t.set_color("font_outline_color", "Button", Color(0.05, 0.03, 0.08, 0.7))
	t.set_constant("outline_size", "Button", 3)
	t.set_font("font", "Button", BOLD_FONT)

	# Panels and boxes: dark glass with a faint edge.
	var panel := _box(Color(0.08, 0.06, 0.13, 0.82), Color(1, 1, 1, 0.1), 2, 6)
	t.set_stylebox("panel", "Panel", panel)
	t.set_stylebox("panel", "PanelContainer", panel)

	# Text boxes (Create a Wrestler's name, the touch keyboard).
	var edit := _box(Color(0.05, 0.04, 0.09), Color(1, 1, 1, 0.14), 2, 4)
	edit.content_margin_left = 10
	edit.content_margin_right = 10
	t.set_stylebox("normal", "LineEdit", edit)
	var edit_focus := _box(Color(0.05, 0.04, 0.09), GOLD, 3, 4)
	edit_focus.draw_center = false
	t.set_stylebox("focus", "LineEdit", edit_focus)
	t.set_color("font_color", "LineEdit", TEXT)
	t.set_color("font_placeholder_color", "LineEdit", TEXT_DIM)
	t.set_color("caret_color", "LineEdit", GOLD)

	# Labels: a dark outline, so text stays readable over the arena too.
	t.set_color("font_color", "Label", TEXT)
	t.set_color("font_outline_color", "Label", Color.BLACK)
	t.set_constant("outline_size", "Label", 6)
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", TITLE_FONT)
	t.set_color("font_color", "Title", Color.WHITE)
	t.set_color("font_shadow_color", "Title", Color(0.55, 0.1, 0.25, 0.9))
	t.set_constant("shadow_offset_x", "Title", 4)
	t.set_constant("shadow_offset_y", "Title", 4)
	t.set_constant("outline_size", "Title", 10)

	# Scroll bars (the move list): thin and gold.
	var grab := _box(GOLD.darkened(0.2), GOLD.darkened(0.2), 0, 3)
	grab.content_margin_left = 4
	grab.content_margin_right = 4
	t.set_stylebox("grabber", "VScrollBar", grab)
	t.set_stylebox("grabber_highlight", "VScrollBar", _box(GOLD, GOLD, 0, 3))
	t.set_stylebox("grabber_pressed", "VScrollBar", _box(GOLD, GOLD, 0, 3))
	t.set_stylebox("scroll", "VScrollBar", _box(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 3))

	# Sliders (the instant replay timeline).
	t.set_stylebox("slider", "HSlider", _box(Color(1, 1, 1, 0.15), Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber_area", "HSlider", _box(GOLD.darkened(0.15), Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _box(GOLD, Color(0, 0, 0, 0), 0, 3))
	return t


## A slanted button plate with a darker strip along the bottom.
static func _plate(fill: Color, edge: Color, width: int) -> StyleBoxFlat:
	var s := _box(fill, edge, width, 3)
	s.border_width_bottom = width + 2
	s.skew = Vector2(SKEW, 0)
	s.content_margin_left = 14
	s.content_margin_right = 14
	return s


## A wrestler's standing frame (frame 0 of their sheet) cropped to `crop`,
## in 48 px frame units: FULL_BODY for the whole of them, HEAD for a close-up.
const FULL_BODY := Rect2(12, 0, 24, 48)
const HEAD := Rect2(12, 1, 24, 24)

static func portrait(sheet: Texture2D, crop := FULL_BODY) -> AtlasTexture:
	var frame := AtlasTexture.new()
	frame.atlas = sheet
	var full := WrestlerView.frame_region(sheet, 0)
	var scale := full.size.x / 48.0
	frame.region = Rect2(full.position + crop.position * scale, crop.size * scale)
	return frame


## A crisp (pixel art) picture of `tex`, `dims` big, that ignores the mouse.
static func picture(tex: Texture2D, dims: Vector2) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = tex
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.size = dims
	rect.custom_minimum_size = dims
	return rect


## A dark glass card with a coloured edge along the top, like the select screen's.
static func card(edge := GOLD, fill := Color(0.08, 0.06, 0.13, 0.92)) -> StyleBoxFlat:
	var s := _box(fill, Color(1, 1, 1, 0.1), 2, 6)
	s.border_color = edge
	s.border_width_left = 0
	s.border_width_right = 0
	s.border_width_bottom = 0
	s.border_width_top = 4
	return s


static func _box(fill: Color, edge: Color, width: int, corner: int) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = edge
	s.set_border_width_all(width)
	s.set_corner_radius_all(corner)
	s.anti_aliasing = true
	return s
