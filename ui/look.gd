class_name Look
extends RefCounted
## The style shared by every panel, and short helpers for making controls.

## Size of all text. Unit: multiplier. Range: one of Settings.TEXTS. Changed by: Settings.apply().
static var text: float = 1.0


## The theme for the whole interface.
static func theme() -> Theme:
	var out := Theme.new() # the theme
	var font := FontVariation.new() # the engine's own font, plus the symbols it lacks; a browser has no other fonts to fall back on
	font.base_font = ThemeDB.fallback_font
	font.fallbacks = [preload("res://fonts/symbols.ttf")]
	out.default_font = font
	out.default_font_size = roundi(14 * text)
	out.set_stylebox("panel", "PanelContainer", box(Color(Art.NIGHT, 0.94), Art.INK, 10))
	out.set_stylebox("normal", "Button", box(Color("3b3a52"), Color("55546e"), 6))
	out.set_stylebox("hover", "Button", box(Color("4c4b68"), Art.GOLD, 6))
	for state in [["pressed", "8a6722"], ["hover_pressed", "9c7730"]]: # whatever is selected, on every screen
		var chosen := box(Color(state[1]), Art.GOLD, 6) # filled with gold, in a thick edge
		chosen.set_border_width_all(2)
		out.set_stylebox(state[0], "Button", chosen)
	out.set_stylebox("disabled", "Button", box(Color("2f2e42"), Color("3b3a52"), 6))
	var ring := box(Color.TRANSPARENT, Art.BONE, 6) # keyboard focus
	out.set_stylebox("focus", "Button", ring)
	for state in ["font_color", "font_hover_color", "font_focus_color"]:
		out.set_color(state, "Button", Art.BONE)
	out.set_color("font_pressed_color", "Button", Color.WHITE)
	out.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	out.set_color("font_disabled_color", "Button", Art.SLATE)
	out.set_color("font_color", "Label", Art.BONE)
	for kind in ["LineEdit", "TextEdit"]:
		out.set_stylebox("normal", kind, box(Art.INK, Color("55546e"), 6))
		out.set_stylebox("focus", kind, box(Color.TRANSPARENT, Art.GOLD, 6))
		out.set_color("font_color", kind, Art.BONE)
	out.set_stylebox("panel", "TooltipPanel", box(Art.INK, Art.SLATE, 8))
	out.set_color("font_color", "TooltipLabel", Art.BONE)
	out.set_constant("separation", "VBoxContainer", 6)
	out.set_constant("separation", "HBoxContainer", 6)
	return out


## A flat box filled with `fill`, edged with `edge`, with `pad` pixels of space inside.
static func box(fill: Color, edge: Color, pad: int) -> StyleBoxFlat:
	var out := StyleBoxFlat.new() # the box
	out.bg_color = fill
	out.border_color = edge
	out.set_border_width_all(1)
	out.set_corner_radius_all(3)
	out.set_content_margin_all(pad)
	return out


## Adds a label reading `words` to `parent` in `colour` at `points` size. It wraps if `width` is above 0.
static func label(parent: Node, words: String, colour: Color = Art.BONE, points: int = 14, width: int = 0) -> Label:
	var out := Label.new() # the label
	out.text = Settings.words(words)
	out.add_theme_color_override("font_color", colour)
	out.add_theme_font_size_override("font_size", roundi(points * text))
	if width:
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		out.custom_minimum_size.x = width
	parent.add_child(out)
	return out


## Adds a button reading `words` to `parent` that calls `action`. `hint` shows on hover; `icon` is an atlas place, or -1 for none.
static func button(parent: Node, words: String, action: Callable, hint: String = "", icon: int = -1) -> Button:
	var out := Button.new() # the button
	out.text = Settings.words(words)
	out.tooltip_text = Settings.words(hint)
	if icon >= 0:
		out.icon = Art.icon(icon)
	out.pressed.connect(action)
	parent.add_child(out)
	return out


## Adds a button for something that can be selected, lit up while it is `on`. The rest is as in button(): `parent`, `words`, `action` and `hint`.
## Use it for every choice, so that a choice looks the same on every screen.
static func choice(parent: Node, words: String, on: bool, action: Callable, hint: String = "") -> Button:
	var out := button(parent, words, action, hint) # the button
	out.toggle_mode = true
	out.set_pressed_no_signal(on)
	return out


## Adds a bar to `parent` showing `value` from 0 to 1 in `colour`, `width` by `height` pixels. Returns it, so its value can change.
static func bar(parent: Node, value: float, colour: Color, width: int = 90, height: int = 8) -> ProgressBar:
	var out := ProgressBar.new() # the bar
	out.max_value = 1.0
	out.step = 0.001
	out.value = value
	out.show_percentage = false
	out.custom_minimum_size = Vector2(width, height)
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	out.add_theme_stylebox_override("background", box(Art.INK, Art.INK, 0))
	out.add_theme_stylebox_override("fill", box(colour, colour, 0))
	out.mouse_filter = Control.MOUSE_FILTER_PASS
	parent.add_child(out)
	return out


## Adds a row to `parent` for controls that sit side by side.
static func row(parent: Node) -> HBoxContainer:
	var out := HBoxContainer.new() # the row
	parent.add_child(out)
	return out


## Colour of a line that a system wrote for a card, by its tone `kind`: "good", "bad", "plain", "title" or "quiet".
static func tone(kind: String) -> Color:
	return {"good": Art.LEAF, "bad": Art.EMBER, "plain": Art.BONE, "title": Art.GOLD, "quiet": Art.SLATE}[kind]


## Colour for a value from 0 (bad) to 1 (good) given as `value`.
static func health_colour(value: float) -> Color:
	return Art.EMBER if value < 0.3 else (Art.GOLD if value < 0.6 else Art.LEAF)


## Makes all text in `node` and below it `ratio` times as large, for when the player chooses another size of text.
static func rescale(node: Node, ratio: float) -> void:
	if node is Control:
		if node.theme:
			node.theme = theme()
		if node.has_theme_font_size_override("font_size"):
			node.add_theme_font_size_override("font_size", roundi(node.get_theme_font_size("font_size") * ratio))
	for child in node.get_children():
		rescale(child, ratio)


## Removes every child of `parent` at once.
static func clear(parent: Node) -> void:
	for child in parent.get_children():
		parent.remove_child(child)
		child.queue_free()
