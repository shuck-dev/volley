## Measures Control layout as numbers: rects, stylebox margins and drawn text boxes.
## Pure static functions over a node tree, with no scene state.

class_name LayoutProbe
extends RefCounted

## A node carrying this meta, and everything under it, is left out of a snapshot.
const SKIP_META := &"layout_probe_skip"

const _SIDES: Array[Side] = [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]
const _BUTTON_STYLES := {
	BaseButton.DRAW_PRESSED: &"pressed",
	BaseButton.DRAW_HOVER: &"hover",
	BaseButton.DRAW_HOVER_PRESSED: &"hover_pressed",
	BaseButton.DRAW_DISABLED: &"disabled",
}
const _SIDE_NAMES: Array[String] = ["left", "top", "right", "bottom"]


## One entry per visible Control under root (root included), in tree order.
static func snapshot(root: Node) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []

	_collect(root, root, entries)

	return entries


static func vertical_centre(rect: Rect2) -> float:
	return rect.position.y + rect.size.y * 0.5


static func horizontal_centre(rect: Rect2) -> float:
	return rect.position.x + rect.size.x * 0.5


## The space between inner and outer on each side, negative where inner pokes out.
static func gaps(inner: Rect2, outer: Rect2) -> Dictionary:
	return {
		"top": inner.position.y - outer.position.y,
		"bottom": outer.end.y - inner.end.y,
		"left": inner.position.x - outer.position.x,
		"right": outer.end.x - inner.end.x,
	}


## The rect left once each side is pulled in by its margin.
static func inset(rect: Rect2, margins: Dictionary) -> Rect2:
	var left: float = margins.get("left", 0.0)
	var top: float = margins.get("top", 0.0)
	var right: float = margins.get("right", 0.0)
	var bottom: float = margins.get("bottom", 0.0)

	return Rect2(
		rect.position + Vector2(left, top),
		Vector2(rect.size.x - left - right, rect.size.y - top - bottom)
	)


## Where a block of the given size lands inside a content rect, as a Label places its text.
static func aligned_box(
	content: Rect2, box_size: Vector2, horizontal: HorizontalAlignment, vertical: VerticalAlignment
) -> Rect2:
	var offset := Vector2.ZERO

	if horizontal == HORIZONTAL_ALIGNMENT_CENTER:
		offset.x = (content.size.x - box_size.x) * 0.5
	elif horizontal == HORIZONTAL_ALIGNMENT_RIGHT:
		offset.x = content.size.x - box_size.x

	if vertical == VERTICAL_ALIGNMENT_CENTER:
		offset.y = (content.size.y - box_size.y) * 0.5
	elif vertical == VERTICAL_ALIGNMENT_BOTTOM:
		offset.y = content.size.y - box_size.y

	return Rect2(content.position + offset, box_size)


## The stylebox a Control draws right now, or null when it has none worth measuring.
static func active_stylebox(control: Control) -> StyleBox:
	var style_name := &""

	if control is Button:
		style_name = _button_style_name(control as Button)
	elif control is PanelContainer or control is Panel:
		style_name = &"panel"
	elif control is Label:
		style_name = &"normal"

	if style_name == &"" or not control.has_theme_stylebox(style_name):
		return null

	var style := control.get_theme_stylebox(style_name)

	if style is StyleBoxEmpty:
		return null

	return style


## The stylebox's content and expand margins, and the content rect they leave inside a Control rect.
static func stylebox_report(style: StyleBox, rect: Rect2) -> Dictionary:
	var content_margins := {}
	var expand_margins := {}
	var has_expand := style is StyleBoxFlat or style is StyleBoxTexture

	for index in _SIDES.size():
		var side_name := _SIDE_NAMES[index]
		content_margins[side_name] = style.get_margin(_SIDES[index])
		expand_margins[side_name] = style.get("expand_margin_" + side_name) if has_expand else 0.0

	return {
		"class": style.get_class(),
		"content_margins": content_margins,
		"expand_margins": expand_margins,
		"content_rect": inset(rect, content_margins),
	}


## The drawn text's box in global coordinates, with its baseline and glyph top, or empty for no text.
static func text_report(label: Label, rect: Rect2, style: StyleBox) -> Dictionary:
	if label.text.is_empty():
		return {}

	var font := label.get_theme_font(&"font")
	var font_size := label.get_theme_font_size(&"font_size")
	var margins := {}

	if style != null:
		margins = stylebox_report(style, rect)["content_margins"]

	var content := inset(rect, margins)
	var wrap_width := -1.0

	if label.autowrap_mode != TextServer.AUTOWRAP_OFF:
		wrap_width = content.size.x

	var text_size := font.get_multiline_string_size(
		label.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		wrap_width,
		font_size,
		-1,
		TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	)
	var box := aligned_box(content, text_size, label.horizontal_alignment, label.vertical_alignment)
	var ascent := font.get_ascent(font_size)
	var baseline := box.position.y + ascent

	return {
		"text": label.text,
		"font_size": font_size,
		"box": box,
		"ascent": ascent,
		"descent": font.get_descent(font_size),
		"baseline": baseline,
		"glyph_top": baseline - _glyph_rise(label.text, font, font_size, ascent),
	}


## Whether a selector names a node: by its name, its path, or a glob over either.
## A path also matches when the selector names only its tail, such as "Row/*" for "Bar/Row/Kit".
static func selector_matches(path: String, selector: String) -> bool:
	if selector.is_empty():
		return false

	var segments := path.split("/")

	for start in segments.size():
		var tail := "/".join(segments.slice(start))

		if tail == selector or tail.match(selector):
			return true

	return false


## Every matched node under root with its rect, content rect and a per-child alignment summary.
## Each result also lists the visible Controls beneath the match, as snapshot entries.
static func query(root: Node, selector: String) -> Array[Dictionary]:
	var entries := snapshot(root)
	var results: Array[Dictionary] = []

	for entry in entries:
		var path: String = entry["path"]

		if selector_matches(path, selector):
			results.append(_match_result(entry, entries))

	return results


static func _collect(node: Node, root: Node, entries: Array[Dictionary]) -> void:
	if node.has_meta(SKIP_META):
		return

	if node is CanvasLayer and not (node as CanvasLayer).visible:
		return

	if node is Control:
		var control: Control = node

		if not control.is_visible_in_tree():
			return

		entries.append(_entry(control, root))

	for child in node.get_children():
		_collect(child, root, entries)


static func _entry(control: Control, root: Node) -> Dictionary:
	var rect := control.get_global_rect()
	var entry := {
		"path": str(root.get_path_to(control)),
		"class": control.get_class(),
		"rect": rect,
		"minimum_size": control.get_combined_minimum_size(),
	}
	var style := active_stylebox(control)

	if style != null:
		entry["stylebox"] = stylebox_report(style, rect)

	if control is Label:
		var text := text_report(control as Label, rect, style)

		if not text.is_empty():
			entry["text"] = text

	return entry


static func _button_style_name(button: Button) -> StringName:
	return _BUTTON_STYLES.get(button.get_draw_mode(), &"normal")


# Reads the tallest glyph's outline, since the font's ascent is the line box and not the ink.
static func _glyph_rise(text: String, font: Font, font_size: int, fallback: float) -> float:
	var server := TextServerManager.get_primary_interface()
	var line := TextLine.new()

	line.add_string(text, font, font_size)

	var rise := 0.0

	for glyph: Dictionary in server.shaped_text_get_glyphs(line.get_rid()):
		var font_rid: RID = glyph["font_rid"]
		var glyph_size: int = glyph["font_size"]
		var glyph_index: int = glyph["index"]
		var contours := server.font_get_glyph_contours(font_rid, glyph_size, glyph_index)
		var points: PackedVector3Array = contours.get("points", PackedVector3Array())

		for point in points:
			rise = maxf(rise, -point.y)

	if rise <= 0.0:
		return fallback

	return rise


static func _match_result(entry: Dictionary, entries: Array[Dictionary]) -> Dictionary:
	var path: String = entry["path"]
	var rect: Rect2 = entry["rect"]
	var content: Rect2 = rect

	if entry.has("stylebox"):
		content = entry["stylebox"]["content_rect"]

	var prefix := "" if path == "." else path + "/"
	var descendants: Array[Dictionary] = []
	var children: Array[Dictionary] = []

	for other in entries:
		var other_path: String = other["path"]

		if other_path == path or not other_path.begins_with(prefix):
			continue

		descendants.append(other)

		if not other_path.substr(prefix.length()).contains("/"):
			children.append(_child_summary(other, content))

	return {
		"path": path,
		"class": entry["class"],
		"rect": rect,
		"content_rect": content,
		"children": children,
		"descendants": descendants,
	}


static func _child_summary(child: Dictionary, content: Rect2) -> Dictionary:
	var child_rect: Rect2 = child["rect"]
	var summary := {
		"path": child["path"],
		"rect": child_rect,
		"gaps": gaps(child_rect, content),
		"vertical_centre_offset": vertical_centre(child_rect) - vertical_centre(content),
	}

	if child.has("text"):
		summary["glyph_top"] = child["text"]["glyph_top"]
		summary["baseline"] = child["text"]["baseline"]

	return summary
