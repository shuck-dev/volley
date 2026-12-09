extends GutTest

var selector_cases: Array = (
	ParameterFactory
	. named_parameters(
		["path", "selector", "expected"],
		[
			["Bar/Row/Kit", "Kit", true],
			["Bar/Row/Kit", "Row/Kit", true],
			["Bar/Row/Kit", "Bar/Row/Kit", true],
			["Bar/Row/Kit", "Bar/Row/*", true],
			["Bar/Row/Kit", "Row/*", true],
			["Bar/ShopButton", "*Button", true],
			["Bar/Row/Kit", "Ki", false],
			["Bar/Row/Kit", "Row", false],
			["Bar/Row/Kit", "Other/*", false],
			["Bar/Row/Kit", "", false],
			[".", ".", true],
		]
	)
)


func _build_tree() -> Control:
	var root: Control = add_child_autofree(Control.new())
	var panel := Panel.new()
	var style := StyleBoxFlat.new()
	var label := Label.new()
	var hidden := Control.new()

	root.position = Vector2(100, 100)
	root.size = Vector2(300, 200)

	style.content_margin_left = 10.0
	style.content_margin_top = 20.0
	style.content_margin_right = 30.0
	style.content_margin_bottom = 40.0
	panel.add_theme_stylebox_override(&"panel", style)
	panel.name = "Frame"
	panel.position = Vector2(0, 0)
	panel.size = Vector2(300, 200)

	label.name = "Caption"
	label.text = "Best"
	label.position = Vector2(50, 60)
	label.size = Vector2(80, 30)

	hidden.name = "Ghost"
	hidden.visible = false

	root.add_child(panel)
	panel.add_child(label)
	panel.add_child(hidden)

	return root


func test_gaps_measure_each_side_between_inner_and_outer() -> void:
	var gap := LayoutProbe.gaps(Rect2(10, 20, 50, 30), Rect2(0, 0, 100, 80))

	assert_eq(gap["top"], 20.0)
	assert_eq(gap["bottom"], 30.0)
	assert_eq(gap["left"], 10.0)
	assert_eq(gap["right"], 40.0)


func test_gaps_are_negative_where_inner_pokes_out() -> void:
	var gap := LayoutProbe.gaps(Rect2(-5, 0, 120, 80), Rect2(0, 0, 100, 80))

	assert_eq(gap["left"], -5.0)
	assert_eq(gap["right"], -15.0)


func test_centres_of_an_empty_rect_are_its_position() -> void:
	var rect := Rect2(4, 6, 0, 0)

	assert_eq(LayoutProbe.vertical_centre(rect), 6.0)
	assert_eq(LayoutProbe.horizontal_centre(Rect2(10, 0, 20, 8)), 20.0)


func test_inset_pulls_each_side_in_and_ignores_missing_margins() -> void:
	var inner := LayoutProbe.inset(Rect2(0, 0, 100, 50), {"left": 10.0, "bottom": 5.0})

	assert_eq(inner, Rect2(10, 0, 90, 45))


func test_aligned_box_places_text_by_alignment() -> void:
	var content := Rect2(0, 0, 100, 50)
	var size := Vector2(20, 10)

	assert_eq(
		LayoutProbe.aligned_box(
			content, size, HORIZONTAL_ALIGNMENT_CENTER, VERTICAL_ALIGNMENT_CENTER
		),
		Rect2(40, 20, 20, 10)
	)
	assert_eq(
		LayoutProbe.aligned_box(
			content, size, HORIZONTAL_ALIGNMENT_RIGHT, VERTICAL_ALIGNMENT_BOTTOM
		),
		Rect2(80, 40, 20, 10)
	)
	assert_eq(
		LayoutProbe.aligned_box(content, size, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP),
		Rect2(0, 0, 20, 10)
	)


func test_selector_matches_names_paths_and_globs(p = use_parameters(selector_cases)) -> void:
	assert_eq(LayoutProbe.selector_matches(p.path, p.selector), p.expected)


func test_to_plain_turns_rects_into_dictionaries_at_any_depth() -> void:
	var plain: Dictionary = LayoutReport.to_plain({"inner": [Rect2(1, 2, 3, 4)]})

	assert_eq(plain["inner"][0], {"x": 1.0, "y": 2.0, "w": 3.0, "h": 4.0})


func test_query_reports_content_rect_and_child_gaps() -> void:
	var root := _build_tree()
	var matches := LayoutProbe.query(root, "Frame")

	assert_eq(matches.size(), 1)
	assert_eq(matches[0]["content_rect"], Rect2(110, 120, 260, 140))

	var child: Dictionary = matches[0]["children"][0]

	assert_eq(child["path"], "Frame/Caption")
	assert_eq(child["gaps"]["top"], 40.0)
	assert_eq(child["gaps"]["left"], 40.0)
	assert_true(child.has("baseline"))


func test_query_skips_hidden_controls_and_lists_descendants() -> void:
	var root := _build_tree()
	var matches := LayoutProbe.query(root, "Frame")

	assert_eq(matches[0]["descendants"].size(), 1)
	assert_eq(LayoutProbe.query(root, "Ghost").size(), 0)


func test_query_with_no_match_or_empty_selector_returns_nothing() -> void:
	var root := _build_tree()

	assert_eq(LayoutProbe.query(root, "Nowhere").size(), 0)
	assert_eq(LayoutProbe.query(root, "").size(), 0)
