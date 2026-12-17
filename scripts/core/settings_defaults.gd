class_name SettingsDefaults
extends Resource

@export_group("Window")
## Default DisplayServer.WindowMode index, 0 windowed, 3 fullscreen and 4 exclusive fullscreen.
@export var default_window_mode: int = 0

## Default VSync enabled, as the compatibility renderer only supports on/off.
@export var default_vsync: bool = true

@export_group("Frame rate")
## Default frame rate cap in frames per second, 0 for uncapped.
@export var default_fps_cap: int = 0

## Ordered list of available FPS cap choices (0 = uncapped).
@export var fps_cap_options: Array[int] = [0, 30, 60, 120, 144, 165, 240]

@export_group("Resolution")
## Default windowed resolution when no saved value is present.
@export var default_resolution: Vector2i = Vector2i(1920, 1080)

## Hardcoded 16 by 9 resolutions filtered at runtime against screen size.
@export var resolution_list: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

@export_group("Volume")
## Default linear volume for Master bus (0.0 to 1.0).
@export_range(0.0, 1.0) var default_master_volume: float = 1.0

## Default linear volume for Music bus (0.0 to 1.0).
@export_range(0.0, 1.0) var default_music_volume: float = 1.0

## Default linear volume for SFX bus (0.0 to 1.0).
@export_range(0.0, 1.0) var default_sfx_volume: float = 1.0
