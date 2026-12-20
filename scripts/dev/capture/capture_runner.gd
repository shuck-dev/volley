## Stages deterministic UI scenarios in the venue and writes screenshots, crops and layout JSON.
## [code]capture.gd[/code] adds it to the tree, where the autoloads it drives resolve.

class_name CaptureRunner
extends Node

const SCENARIOS: Array[String] = [
	"fresh",
	"full_bar",
	"best_tag",
	"autoplay_tag",
	"shop_open",
	"settings_open",
	"feeder_dial",
	"feeder_countdown",
	"feeder_spark",
	"feeder_reach",
	"feeder_hopper",
	"feeder_hopper_full",
]

const MOMENT_SCENARIOS: Array[String] = ["feeder_spark"]
const SPARK_CAPTURE_SECONDS := 0.1
const COUNTDOWN_NOTCH := 4
const CROPPED_NODES: Array[String] = ["InterfaceBar", "KitZone", "Scoreboard", "ActionZone", "Shop"]
const CROP_MARGIN := 12.0
const FEEDER_BODY_OFFSET := Vector2(0.0, -55.0)
const STALE_FILES: Array[String] = ["animation.gif", "contact_sheet.png"]
const SETTLE_SECONDS := 0.6

const VALUE_FLAGS: Array[String] = [
	"--out", "--scenarios", "--query", "--frames", "--frame-seconds"
]

const READOUT_UPGRADES: Array[StringName] = [&"volley_count_readout", &"personal_best_readout"]
const KIT_UPGRADE := &"kit_size"
const KIT_BALLS: Array[String] = ["standard_ball", "cadence_ball"]
const HOPPER_BALLS := 3
const FULL_CAPACITY_LEVELS := 3
const STAGED_VOLLEY_COUNT := 12
const STAGED_PERSONAL_BEST := 34
const TAG_PERSONAL_BEST := 47

var _out_directory := ""
var _scenario_names: Array[String] = SCENARIOS.duplicate()
var _is_overlay_enabled := false
var _selectors: Array[String] = []
var _frame_count := 1
var _frame_seconds := 0.04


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
		if arguments[index] in VALUE_FLAGS and index + 1 >= arguments.size():
			push_error("capture: %s needs a value" % arguments[index])

			return false

		match arguments[index]:
			"--out":
				index += 1
				_out_directory = arguments[index]

			"--scenarios":
				index += 1
				_scenario_names.assign(arguments[index].split(",", false))

			"--query":
				index += 1
				_selectors.append(arguments[index])

			"--frames":
				index += 1
				_frame_count = arguments[index].to_int()

			"--frame-seconds":
				index += 1
				_frame_seconds = arguments[index].to_float()

			"--overlay":
				_is_overlay_enabled = true

		index += 1

	if _frame_count < 1 or _frame_seconds <= 0.0:
		push_error("capture: --frames needs at least 1 and --frame-seconds above 0")

		return false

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

	if scenario not in MOMENT_SCENARIOS and not _is_filming():
		await _settle()

	await _write_outputs(scenario, venue)

	if overlay != null:
		overlay.detach()

	remove_child(venue)
	venue.free()


func _reset_progress() -> void:
	SaveManager.set_storage(InMemorySaveStorage.new())
	SaveManager.clear_save()
	SaveManager.unblock_writes()


func _stage_progress(scenario: String) -> void:
	if scenario != "fresh":
		SaveManager.upgrades.levels[UpgradeManager.SHOP_KEY] = 1
		SaveManager.unlocks.shop_unlocked = true

	if scenario == "fresh" or scenario == "shop_open":
		return

	if scenario.begins_with("feeder_"):
		SaveManager.upgrades.levels[UpgradeManager.FEEDER_KEY] = 1

	if scenario == "feeder_hopper_full":
		SaveManager.upgrades.levels[UpgradeManager.FEEDER_CAPACITY_KEY] = FULL_CAPACITY_LEVELS

	if scenario.begins_with("feeder_hopper"):
		var extra_tiers: int = FULL_CAPACITY_LEVELS if scenario == "feeder_hopper_full" else 0
		var loaded_count: int = HOPPER_BALLS * (1 + extra_tiers)

		for _index in loaded_count:
			BallManager.load_into_feeder(BallManager.take(KIT_BALLS[0]))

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

		"feeder_dial":
			await _hover_feeder(venue)

		"feeder_countdown":
			var feeder: Feeder = await _hover_feeder(venue)

			# Below the break threshold of quick turns, onto a short interval the needles sweep.
			feeder.knob.unlocked_notches = COUNTDOWN_NOTCH

			for _turn in COUNTDOWN_NOTCH - 1:
				feeder.knob.turn_up()

		"feeder_reach":
			var feeder: Feeder = await _hover_feeder(venue)

			_warp_mouse_to_world(feeder.dial_inset.global_position)

			await _settle()

			var hovered_control: Control = get_viewport().gui_get_hovered_control()

			print("feeder_reach: control under the inset: %s" % hovered_control)

		"feeder_spark":
			var feeder: Feeder = await _hover_feeder(venue)

			feeder.knob.unlocked_notches = 1
			feeder.knob.turn_up()

			await get_tree().create_timer(SPARK_CAPTURE_SECONDS).timeout

			return

		"shop_open":
			var shop := venue.find_child("Shop", true, false) as Shop

			shop.toggle_table()

		"settings_open":
			var settings_menu := venue.find_child("SettingsMenu", true, false) as SettingsMenu

			settings_menu.cog_button.pressed.emit()

	# An animation is filmed from the trigger, so settling first would swallow it.
	if not _is_filming():
		await _settle()


func _is_filming() -> bool:
	return _frame_count > 1


func _write_outputs(scenario: String, venue: Node) -> void:
	var directory := (
		"%s/%dx%d/%s" % [_out_directory, get_window().size.x, get_window().size.y, scenario]
	)

	DirAccess.make_dir_recursive_absolute(directory)

	_remove_stale_animation(directory)

	await RenderingServer.frame_post_draw

	var first_frame_usec := Time.get_ticks_usec()
	var image := get_viewport().get_texture().get_image()
	var crops := {}
	var skipped_crops := {}

	for node_name in CROPPED_NODES:
		var control := venue.find_child(node_name, true, false) as Control

		if control == null or not control.is_visible_in_tree():
			skipped_crops[node_name] = "missing or hidden"

			continue

		crops[node_name] = _screen_crop_rect(control, image.get_size())

	var report := {
		"scenario": scenario,
		"window_size": Vector2(get_window().size),
		"overlay": _is_overlay_enabled,
		"crops": crops,
		"skipped_crops": skipped_crops,
		"layout": LayoutProbe.snapshot(venue),
	}
	var query_matches := {}

	for selector in _selectors:
		query_matches[selector] = LayoutProbe.query(venue, selector)

	# Everything above is measured on frame 0, and the saves wait so they do not delay the filming.
	await _write_frames(directory, image, first_frame_usec)

	image.save_png("%s/full.png" % directory)

	for node_name: String in crops:
		var crop_rect: Rect2i = crops[node_name]

		image.get_region(crop_rect).save_png("%s/%s.png" % [directory, node_name])

	_write_json("%s/layout.json" % directory, report)

	for selector: String in query_matches:
		var matches: Array[Dictionary] = query_matches[selector]

		_write_query(scenario, directory, selector, matches)


func _remove_stale_animation(directory: String) -> void:
	var frames_directory := "%s/frames" % directory

	if DirAccess.dir_exists_absolute(frames_directory):
		for file_name in DirAccess.get_files_at(frames_directory):
			DirAccess.remove_absolute("%s/%s" % [frames_directory, file_name])

		DirAccess.remove_absolute(frames_directory)

	for file_name in STALE_FILES:
		DirAccess.remove_absolute("%s/%s" % [directory, file_name])


func _write_frames(directory: String, first_frame: Image, first_frame_usec: int) -> void:
	if not _is_filming():
		return

	var frames: Array[Image] = [first_frame]
	var elapsed_seconds: Array[float] = [0.0]

	for _frame in range(1, _frame_count):
		await get_tree().create_timer(_frame_seconds).timeout

		await RenderingServer.frame_post_draw

		elapsed_seconds.append((Time.get_ticks_usec() - first_frame_usec) / 1_000_000.0)
		frames.append(get_viewport().get_texture().get_image())

	DirAccess.make_dir_recursive_absolute("%s/frames" % directory)

	var times := FileAccess.open("%s/frames/times.txt" % directory, FileAccess.WRITE)

	for frame_index in frames.size():
		frames[frame_index].save_png("%s/frames/frame_%03d.png" % [directory, frame_index])

		times.store_line("%d %.4f" % [frame_index, elapsed_seconds[frame_index]])


func _write_query(
	scenario: String, directory: String, selector: String, matches: Array[Dictionary]
) -> void:
	var file_name := selector.replace("/", "_").replace("*", "star").replace("?", "q")

	_write_json("%s/layout.%s.json" % [directory, file_name], matches)

	print("== %s: %s (%d matches)" % [scenario, selector, matches.size()])
	print(LayoutReport.format_matches(matches))


func _write_json(path: String, value: Variant) -> void:
	FileAccess.open(path, FileAccess.WRITE).store_string(
		JSON.stringify(LayoutReport.to_plain(value), "\t")
	)


func _screen_crop_rect(control: Control, image_size: Vector2i) -> Rect2i:
	var to_screen := get_window().get_final_transform() * control.get_global_transform_with_canvas()
	var screen_rect := to_screen * Rect2(Vector2.ZERO, control.size)
	var margin := CROP_MARGIN * get_window().get_final_transform().get_scale().x
	var grown := screen_rect.grow(margin)

	return Rect2i(grown).intersection(Rect2i(Vector2i.ZERO, image_size))


func _hover_feeder(venue: Node) -> Feeder:
	var feeder := venue.find_child("Feeder", true, false) as Feeder

	assert(feeder != null, "the feeder scenarios buy the feeder")

	_warp_mouse_to_world(feeder.global_position + FEEDER_BODY_OFFSET)

	await _settle()

	return feeder


func _warp_mouse_to_world(world_position: Vector2) -> void:
	get_viewport().warp_mouse(get_viewport().get_canvas_transform() * world_position)


func _settle() -> void:
	await get_tree().create_timer(SETTLE_SECONDS).timeout
