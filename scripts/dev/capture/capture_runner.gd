## Stages deterministic UI scenarios in the venue and writes screenshots, crops and layout JSON.
## Capture.gd adds it, because a SceneTree script cannot name the autoloads it drives.

class_name CaptureRunner
extends Node

const SCENARIOS: Array[String] = ["fresh", "full_bar", "best_tag", "autoplay_tag", "shop_open"]
const CROPPED_NODES: Array[String] = ["InterfaceBar", "KitZone", "Scoreboard", "ActionZone", "Shop"]
const CROP_MARGIN := 12.0
const READOUT_UPGRADES: Array[StringName] = [&"volley_count_readout", &"personal_best_readout"]
const KIT_UPGRADE := &"kit_size"
const KIT_BALLS: Array[String] = ["standard_ball", "cadence_ball"]
const STAGED_VOLLEY_COUNT := 12
const STAGED_PERSONAL_BEST := 34
const TAG_PERSONAL_BEST := 47

var _out_directory := ""
var _scenario_names: Array[String] = SCENARIOS.duplicate()
var _is_overlay_enabled := false
var _settle_seconds := 0.6
var _has_captured := false
var _selectors: Array[String] = []


func _ready() -> void:
	if not _parse_arguments():
		get_tree().quit(2)

		return

	for scenario in _scenario_names:
		await _capture_scenario(scenario)

	get_tree().quit()


func _parse_arguments() -> bool:
	var arguments := OS.get_cmdline_user_args()
	var index := 0

	while index < arguments.size():
		match arguments[index]:
			"--out":
				index += 1
				_out_directory = arguments[index] if index < arguments.size() else ""

			"--scenarios":
				index += 1
				_scenario_names.assign(arguments[index].split(",", false))

			"--settle":
				index += 1
				_settle_seconds = float(arguments[index])

			"--query":
				index += 1
				_selectors.append(arguments[index] if index < arguments.size() else "")

			"--overlay":
				_is_overlay_enabled = true

		index += 1

	if _out_directory.is_empty() or not _out_directory.is_absolute_path():
		push_error("capture: --out needs an absolute directory")

		return false

	for scenario in _scenario_names:
		if scenario not in SCENARIOS:
			push_error("capture: unknown scenario %s, expected one of %s" % [scenario, SCENARIOS])

			return false

	return true


func _capture_scenario(scenario: String) -> void:
	_reset_progress()
	_stage_progress(scenario)

	var main_scene_path: String = ProjectSettings.get_setting("application/run/main_scene")
	var main_scene: PackedScene = load(main_scene_path)
	var venue := main_scene.instantiate()

	add_child(venue)

	await _settle()

	await _stage_events(scenario, venue)

	var overlay: LayoutOverlay = null

	if _is_overlay_enabled:
		overlay = LayoutOverlay.attach(get_window())

	await _settle()

	await _write_outputs(scenario, venue)

	if overlay != null:
		overlay.detach()

	remove_child(venue)
	venue.free()


func _reset_progress() -> void:
	if _has_captured:
		SaveManager.clear_save()
		SaveManager.unblock_writes()

	_has_captured = true

	SaveManager.lock_save()


func _stage_progress(scenario: String) -> void:
	if scenario == "fresh" or scenario == "shop_open":
		return

	for upgrade_key in READOUT_UPGRADES:
		SaveManager.upgrades.levels[upgrade_key] = 1

	SaveManager.upgrades.levels[KIT_UPGRADE] = KIT_BALLS.size()
	SaveManager.records.personal_volley_best = STAGED_PERSONAL_BEST

	for slot_index in KIT_BALLS.size():
		var instance_key := BallManager.take(KIT_BALLS[slot_index])

		BallManager.add_to_kit(instance_key, slot_index)


func _stage_events(scenario: String, venue: Node) -> void:
	var court := venue.find_child("Court", true, false) as Court

	match scenario:
		"full_bar":
			court.volley_count_changed.emit(STAGED_VOLLEY_COUNT)

			ProgressionManager.partner_recruit_available.emit(ProgressionManager.partners_roster[0])

		"best_tag":
			court.personal_volley_best_changed.emit(TAG_PERSONAL_BEST)

		"autoplay_tag":
			court.auto_play_changed.emit(true)

		"shop_open":
			var shop := venue.find_child("Shop", true, false) as Shop

			shop.toggle_table()

	await _settle()


func _write_outputs(scenario: String, venue: Node) -> void:
	var directory := (
		"%s/%dx%d/%s" % [_out_directory, get_window().size.x, get_window().size.y, scenario]
	)

	DirAccess.make_dir_recursive_absolute(directory)

	await RenderingServer.frame_post_draw

	var image := get_viewport().get_texture().get_image()
	var crops := {}
	var skipped_crops := {}

	image.save_png("%s/full.png" % directory)

	for node_name in CROPPED_NODES:
		var node := venue.find_child(node_name, true, false)

		if not node is Control:
			skipped_crops[node_name] = "node not found"

			continue

		var control: Control = node

		if not control.is_visible_in_tree():
			skipped_crops[node_name] = "node hidden"

			continue

		var crop_rect := _screen_crop_rect(control, image.get_size())

		image.get_region(crop_rect).save_png("%s/%s.png" % [directory, node_name])

		crops[node_name] = crop_rect

	var report := {
		"scenario": scenario,
		"window_size": Vector2(get_window().size),
		"overlay": _is_overlay_enabled,
		"crops": crops,
		"skipped_crops": skipped_crops,
		"layout": LayoutProbe.snapshot(venue),
	}
	var file := FileAccess.open("%s/layout.json" % directory, FileAccess.WRITE)

	file.store_string(JSON.stringify(LayoutReport.to_plain(report), "\t"))

	for selector in _selectors:
		_write_query(scenario, venue, directory, selector)


func _write_query(scenario: String, venue: Node, directory: String, selector: String) -> void:
	var matches := LayoutProbe.query(venue, selector)
	var file_name := selector.replace("/", "_").replace("*", "star").replace("?", "q")
	var file := FileAccess.open("%s/layout.%s.json" % [directory, file_name], FileAccess.WRITE)

	file.store_string(JSON.stringify(LayoutReport.to_plain(matches), "\t"))

	print("== %s: %s (%d matches)" % [scenario, selector, matches.size()])
	print(LayoutReport.format_matches(matches))


func _screen_crop_rect(control: Control, image_size: Vector2i) -> Rect2i:
	var to_screen := get_window().get_final_transform() * control.get_global_transform_with_canvas()
	var screen_rect := to_screen * Rect2(Vector2.ZERO, control.size)
	var margin := CROP_MARGIN * get_window().get_final_transform().get_scale().x
	var grown := screen_rect.grow(margin)

	return Rect2i(grown).intersection(Rect2i(Vector2i.ZERO, image_size))


func _settle() -> void:
	await get_tree().create_timer(_settle_seconds).timeout
