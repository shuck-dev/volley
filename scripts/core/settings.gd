extends Node

## Holds the player's display and audio settings.

const _CONFIG_PATH := "user://settings.cfg"
const _SECTION_DISPLAY := "display"
const _SECTION_AUDIO := "audio"

const _AUDIO_BUSES: Dictionary[String, String] = {
	"master_volume": "Master",
	"music_volume": "Music",
	"sfx_volume": "SFX",
}

var _config: ConfigFile

var _config_path: String = _CONFIG_PATH


func _init(config_path: String = _CONFIG_PATH) -> void:
	_config_path = config_path
	_config = ConfigFile.new()


func _enter_tree() -> void:
	_config.load(_config_path)
	_apply_all()


func _exit_tree() -> void:
	_save()


## Test seam that goes back to the defaults and stops writing the settings file.
func keep_in_memory() -> void:
	_config = ConfigFile.new()
	_config_path = ""
	_apply_all()


## Stores a setting, applies it and saves the file, doing nothing when the value is unchanged.
func set_value(section: String, key: String, value: Variant) -> void:
	if _config.has_section_key(section, key):
		var current: Variant = _config.get_value(section, key)

		if current == value:
			return

	_config.set_value(section, key, value)
	_apply(section, key, value)
	_save()


## Returns the stored setting, or [param default] when that section and key are unset.
func get_value(section: String, key: String, default: Variant = null) -> Variant:
	return _config.get_value(section, key, default)


## Returns the linear volume stored under [param key], or its default when none is stored.
func get_volume(key: String) -> float:
	assert(_AUDIO_BUSES.has(key), "%s is not a volume setting" % key)

	return _config.get_value(_SECTION_AUDIO, key, _audio_default(key))


## Stores, applies and saves the linear volume under [param key].
func set_volume(key: String, linear: float) -> void:
	set_value(_SECTION_AUDIO, key, linear)


## Plays the linear volume under [param key] without storing it, for a slider still being dragged.
func preview_volume(key: String, linear: float) -> void:
	assert(_AUDIO_BUSES.has(key), "%s is not a volume setting" % key)

	_apply_audio_key(key, linear)


## Lists the configured resolutions that fit within the screen.
func get_available_resolutions() -> Array[Vector2i]:
	var screen: Vector2i = DisplayServer.screen_get_size()
	var result: Array[Vector2i] = []

	for res: Vector2i in SettingsDefaults.RESOLUTION_LIST:
		if res.x <= screen.x and res.y <= screen.y:
			result.append(res)

	return result


func _save() -> void:
	if _config_path.is_empty():
		return

	_config.save(_config_path)


func _apply_all() -> void:
	_apply_audio()
	_apply_display()


func _apply_audio() -> void:
	for key: String in _AUDIO_BUSES:
		_apply_audio_key(key, get_volume(key))


func _apply_display() -> void:
	for key: String in ["window_mode", "vsync", "fps_cap", "resolution"]:
		_apply_display_key(key, _config.get_value(_SECTION_DISPLAY, key, _display_default(key)))


func _audio_default(key: String) -> Variant:
	match key:
		"master_volume":
			return SettingsDefaults.MASTER_VOLUME

		"music_volume":
			return SettingsDefaults.MUSIC_VOLUME

		"sfx_volume":
			return SettingsDefaults.SFX_VOLUME

	return null


func _display_default(key: String) -> Variant:
	match key:
		"window_mode":
			return SettingsDefaults.WINDOW_MODE

		"vsync":
			return SettingsDefaults.VSYNC

		"fps_cap":
			return SettingsDefaults.FPS_CAP

		"resolution":
			return SettingsDefaults.RESOLUTION

	return null


func _apply(section: String, key: String, value: Variant) -> void:
	match section:
		_SECTION_AUDIO:
			_apply_audio_key(key, value)

		_SECTION_DISPLAY:
			_apply_display_key(key, value)


func _apply_audio_key(key: String, value: Variant) -> void:
	if _AUDIO_BUSES.has(key):
		var linear: float = value

		_set_bus_volume(_AUDIO_BUSES[key], linear)


func _apply_display_key(key: String, value: Variant) -> void:
	match key:
		"window_mode":
			var window_mode: DisplayServer.WindowMode = value

			DisplayServer.window_set_mode(window_mode)

		"vsync":
			DisplayServer.window_set_vsync_mode(
				DisplayServer.VSYNC_ENABLED if value else DisplayServer.VSYNC_DISABLED
			)

		"fps_cap":
			Engine.max_fps = value

		"resolution":
			if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED:
				var window_size: Vector2i = value

				DisplayServer.window_set_size(window_size)


func _set_bus_volume(bus_name: String, linear: float) -> void:
	var index: int = AudioServer.get_bus_index(bus_name)

	if index == -1:
		return

	AudioServer.set_bus_volume_db(index, linear_to_db(linear))
