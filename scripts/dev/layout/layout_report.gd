## Turns probe results into JSON-friendly plain values and readable text tables.
## Pure static functions, kept apart from LayoutProbe's measuring.

class_name LayoutReport
extends RefCounted


## Rect2, Rect2i, Vector2 and Vector2i values as plain dictionaries and arrays, so JSON keeps them readable.
static func to_plain(value: Variant) -> Variant:
	if value is Rect2i:
		var whole_rect: Rect2i = value

		return to_plain(Rect2(whole_rect))

	if value is Vector2i:
		var whole_vector: Vector2i = value

		return to_plain(Vector2(whole_vector))

	if value is Rect2:
		var rect: Rect2 = value

		return {"x": rect.position.x, "y": rect.position.y, "w": rect.size.x, "h": rect.size.y}

	if value is Vector2:
		var vector: Vector2 = value

		return {"x": vector.x, "y": vector.y}

	if value is Dictionary:
		var source: Dictionary = value
		var plain := {}

		for key: Variant in source:
			plain[key] = to_plain(source[key])

		return plain

	if value is Array:
		var source_array: Array = value
		var plain_array := []

		for item: Variant in source_array:
			plain_array.append(to_plain(item))

		return plain_array

	return value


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
