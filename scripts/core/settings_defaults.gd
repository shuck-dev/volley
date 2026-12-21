## The values a setting takes before the player changes it, and the choices it offers.

class_name SettingsDefaults

## Default window mode as a [enum DisplayServer.WindowMode], [code]0[/code] for windowed.
const WINDOW_MODE: int = 0

## Default VSync enabled, as the compatibility renderer only supports on/off.
const VSYNC: bool = true

## Default frame rate cap in frames per second, 0 for uncapped.
const FPS_CAP: int = 0

## Ordered list of available FPS cap choices (0 = uncapped).
const FPS_CAP_OPTIONS: Array[int] = [0, 30, 60, 120, 144, 165, 240]

## Default windowed resolution when no saved value is present.
const RESOLUTION := Vector2i(1920, 1080)

## Hardcoded 16:9 resolutions filtered at runtime against screen size.
const RESOLUTION_LIST: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080),
	Vector2i(2560, 1440),
	Vector2i(3840, 2160),
]

## Default linear volume for Master bus (0.0 to 1.0).
const MASTER_VOLUME: float = 1.0

## Default linear volume for Music bus (0.0 to 1.0).
const MUSIC_VOLUME: float = 1.0

## Default linear volume for SFX bus (0.0 to 1.0).
const SFX_VOLUME: float = 1.0
