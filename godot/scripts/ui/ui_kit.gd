class_name UiKit
extends RefCounted

const PURPLE := Color("7b22c9")
const RED := Color("d51f36")
const BLUE := Color("1797e0")
const GREEN := Color("35b52a")
const YELLOW := Color("ffc21a")
const NAVY := Color(0.04, 0.05, 0.1, 0.82)
const GLASS := Color(0.08, 0.09, 0.12, 0.55)
const FONT_PATH := "res://fonts/exo2-italic.ttf"


static func theme() -> Theme:
	var result := Theme.new()
	result.default_font = font(700)
	result.default_font_size = 18
	for type in ["Button", "OptionButton"]:
		result.set_stylebox("normal", type, box(Color("173b63"), 0.12))
		result.set_stylebox("hover", type, box(Color("1f4d80"), 0.12))
		result.set_stylebox("pressed", type, box(BLUE, 0.12))
		result.set_stylebox("disabled", type, box(Color("3a3f4a"), 0.12))
		result.set_stylebox("focus", type, StyleBoxEmpty.new())
	result.set_stylebox("normal", "LineEdit", box(Color("10243d"), 0.0))
	return result


static func font(weight: int) -> Font:
	var variation := FontVariation.new()
	variation.base_font = load(FONT_PATH)
	variation.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
	return variation


static func box(color: Color, skew: float = 0.2, border: Color = Color(1, 1, 1, 0.75), width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.skew = Vector2(skew, 0.0)
	style.border_color = border
	style.set_border_width_all(width)
	style.set_corner_radius_all(5)
	style.set_content_margin_all(10)
	style.shadow_color = Color(0, 0, 0, 0.45)
	style.shadow_size = 5
	style.shadow_offset = Vector2(0, 3)
	return style


static func button(text: String, color: Color, min_size: Vector2, font_size: int = 22, skew: float = 0.2) -> Button:
	var result := Button.new()
	result.text = text
	result.focus_mode = Control.FOCUS_NONE
	result.custom_minimum_size = min_size
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_font_override("font", font(900))
	result.add_theme_stylebox_override("normal", box(color, skew))
	result.add_theme_stylebox_override("hover", box(color.lightened(0.12), skew))
	result.add_theme_stylebox_override("pressed", box(color.darkened(0.22), skew))
	return result


static func label(text: String, font_size: int, color: Color = Color.WHITE, weight: int = 800) -> Label:
	var result := Label.new()
	result.text = text
	result.add_theme_font_override("font", font(weight))
	result.add_theme_font_size_override("font_size", font_size)
	result.add_theme_color_override("font_color", color)
	result.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	result.add_theme_constant_override("outline_size", 4)
	return result


static func place(node: Control, parent: Node, preset: Control.LayoutPreset, rect: Rect2) -> Control:
	parent.add_child(node)
	node.set_anchors_preset(preset)
	node.offset_left = rect.position.x
	node.offset_top = rect.position.y
	node.offset_right = rect.end.x
	node.offset_bottom = rect.end.y
	return node
