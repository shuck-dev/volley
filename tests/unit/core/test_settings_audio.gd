extends GutTest

# Settings is a Node autoload, so these cases use a scratch instance on a throwaway config path.
# Results are read back from AudioServer, the way the player hears them.

const SCRATCH_PATH := "user://test_settings_audio.cfg"
const SECTION_AUDIO := "audio"

# Each row is what the original per-key match blocks did.
var audio_cases: Array = (
	ParameterFactory
	. named_parameters(
		["key", "bus_name"],
		[
			["master_volume", "Master"],  # master key drives the Master bus
			["music_volume", "Music"],  # music key drives the Music bus
			["sfx_volume", "SFX"],  # sfx key drives the SFX bus
		]
	)
)

var _saved_volumes: Dictionary = {}


func before_each() -> void:
	_remove_scratch()

	for bus_name: String in ["Master", "Music", "SFX"]:
		_saved_volumes[bus_name] = AudioServer.get_bus_volume_db(
			AudioServer.get_bus_index(bus_name)
		)


func after_each() -> void:
	for bus_name: String in _saved_volumes:
		AudioServer.set_bus_volume_db(AudioServer.get_bus_index(bus_name), _saved_volumes[bus_name])

	_remove_scratch()


func after_all() -> void:
	_remove_scratch()


func test_set_value_drives_only_the_keys_bus(p = use_parameters(audio_cases)) -> void:
	var settings: Node = autofree(_new_settings())
	var bus_index := AudioServer.get_bus_index(p.bus_name)
	var untouched_db: Dictionary = _bus_volumes_except(p.bus_name)

	settings.set_value(SECTION_AUDIO, p.key, 0.5)

	assert_almost_eq(AudioServer.get_bus_volume_db(bus_index), linear_to_db(0.5), 0.001)
	assert_eq(_bus_volumes_except(p.bus_name), untouched_db)


func test_unknown_audio_key_changes_no_bus() -> void:
	var settings: Node = autofree(_new_settings())
	var before: Dictionary = _bus_volumes_except("")

	settings.set_value(SECTION_AUDIO, "ambient_volume", 0.1)

	assert_eq(_bus_volumes_except(""), before)


func test_missing_config_applies_default_volume_to_each_bus(
	p = use_parameters(audio_cases)
) -> void:
	var bus_index := AudioServer.get_bus_index(p.bus_name)
	var defaults := SettingsDefaults.new()

	AudioServer.set_bus_volume_db(bus_index, -20.0)

	var settings: Node = _new_settings()
	add_child_autofree(settings)

	var expected_linear: float = defaults.get("default_" + p.key)

	assert_almost_eq(AudioServer.get_bus_volume_db(bus_index), linear_to_db(expected_linear), 0.001)


func test_saved_volume_overrides_default_on_load() -> void:
	var config := ConfigFile.new()
	config.set_value(SECTION_AUDIO, "music_volume", 0.25)
	config.save(SCRATCH_PATH)

	var settings: Node = _new_settings()
	add_child_autofree(settings)

	var music_index := AudioServer.get_bus_index("Music")

	assert_almost_eq(AudioServer.get_bus_volume_db(music_index), linear_to_db(0.25), 0.001)


func _new_settings() -> Node:
	var script: GDScript = load("res://scripts/core/settings.gd")

	return script.new(SCRATCH_PATH)


func _bus_volumes_except(excluded_bus: String) -> Dictionary:
	var volumes: Dictionary = {}

	for bus_name: String in ["Master", "Music", "SFX"]:
		if bus_name != excluded_bus:
			volumes[bus_name] = AudioServer.get_bus_volume_db(AudioServer.get_bus_index(bus_name))

	return volumes


func _remove_scratch() -> void:
	if FileAccess.file_exists(SCRATCH_PATH):
		DirAccess.remove_absolute(SCRATCH_PATH)
