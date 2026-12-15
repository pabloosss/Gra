extends ConfigFile

# Only these options belong to the three resettable settings tabs.
const DEFAULTS := {
	"fullscreen": false, "resolution": 0, "limit": 165, "vsync": false,
	"shadows": 100, "msaa": 0, "distance": 180,
	"volume": 100, "effects": 100, "mute_background": false,
	"sensitivity": 100, "fov": 75, "ui_scale": 100, "fps": true,
	"crosshair": true, "numbers": true, "shake": true, "ranges": true,
}
const PROFILES := {
	"Niskie": {"shadows": 0, "distance": 45, "msaa": 0},
	"Średnie": {"shadows": 25, "distance": 75, "msaa": 0},
	"Wysokie": {"shadows": 60, "distance": 120, "msaa": 1},
	"Ultra": {"shadows": 100, "distance": 180, "msaa": 2},
}

func option(key: String) -> Variant:
	return get_value("game", key, DEFAULTS[key])

func apply_profile(preset: String) -> void:
	var profile: Dictionary = PROFILES[preset]
	for key in profile:
		set_value("game", key, profile[key])

func reset_options() -> void:
	for key in DEFAULTS:
		if has_section_key("game", key):
			erase_section_key("game", key)
