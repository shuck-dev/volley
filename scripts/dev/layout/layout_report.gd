## Turns probe results into JSON-friendly plain values and readable text tables.
## Pure static functions, kept apart from LayoutProbe's measuring.

class_name LayoutReport
extends RefCounted


## Rect2, Rect2i, Vector2 and Vector2i values as plain dictionaries and arrays, so JSON reads well.
static func to_plain(value: Variant) -> Variant:
	var plain: Variant = value

	match typeof(value):
		TYPE_RECT2I:
			var whole_rect: Rect2i = value

			plain = to_plain(Rect2(whole_rect))

		TYPE_VECTOR2I:
			var whole_vector: Vector2i = value

			plain = to_plain(Vector2(whole_vector))

		TYPE_RECT2:
			var rect: Rect2 = value

			plain = {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}

		TYPE_VECTOR2:
			var vector: Vector2 = value

			plain = {"x": vector.x, "y": vector.y}

		TYPE_DICTIONARY:
			var source: Dictionary = value
			var converted := {}

			for key: Variant in source:
				converted[key] = to_plain(source[key])

			plain = converted

		TYPE_ARRAY:
			var source_array: Array = value

			plain = source_array.map(to_plain)

	return plain


## The query results as an aligned text table.
static func format_matches(matches: Array[Dictionary]) -> String:
	var lines := PackedStringArray()

	for found in matches:
		lines.append(
			"%s  rect %s  content %s" % [found["path"], found["rect"], found["content_rect"]]
		)

		for child: Dictionary in found["children"]:
			var gap: Dictionary = child["gaps"]

			var line := (
				"  %s  top %.1f  bottom %.1f  left %.1f  right %.1f  centre_offset_y %.1f"
				% [
					child["path"],
					gap["top"],
					gap["bottom"],
					gap["left"],
					gap["right"],
					child["vertical_centre_offset"]
				]
			)

			if child.has("glyph_top"):
				line += "  glyph_top %.1f  baseline %.1f" % [child["glyph_top"], child["baseline"]]

			lines.append(line)

	return "\n".join(lines)
