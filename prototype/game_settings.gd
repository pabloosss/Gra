extends ConfigFile

const PATH := "user://settings.cfg"
const FULL_HD := Vector2i(1920,1080)
# Leave space for the title bar and frame inside the desktop work area.
const WINDOW_MARGIN := Vector2i(16,64)

# Reset gameplay settings without losing language, account or journal preferences.
const DEFAULTS := {
	"fullscreen": false, "resolution": FULL_HD.x, "limit": 165, "vsync": false,
	"shadows": 100, "msaa": 0, "distance": 180,
	"volume": 100, "music": 55, "effects": 100, "world_volume": 100, "skull_volume": 55,
	"mute_all": false, "mute_background": false,
	"invert_y": false, "toggle_sprint": false, "hit_stop": true,
	"reticle": 0, "reticle_color": 0, "reticle_size": 100, "hit_marker": true,
	"quest_tracker": true, "background_fps": 30,
	"sensitivity": 100, "fov": 75, "ui_scale": 100, "fps": true,
	"game_cursor": true, "crosshair": true, "numbers": true, "shake": true, "ranges": true,
}
const PROFILES := {
	"Niskie": {"shadows": 0, "distance": 45, "msaa": 0},
	"Średnie": {"shadows": 25, "distance": 75, "msaa": 0},
	"Wysokie": {"shadows": 60, "distance": 120, "msaa": 1},
	"Ultra": {"shadows": 100, "distance": 180, "msaa": 2},
}

var applied_width := -1

func language() -> String:
	return "en" if get_value("game","language","pl") == "en" else "pl"

func option(key: String) -> Variant:
	return get_value("game", key, DEFAULTS[key])

func fullscreen_for(usable: Vector2i) -> bool:
	if has_section_key("game","fullscreen") or has_section_key("game","resolution"):
		return option("fullscreen")
	var available := usable - WINDOW_MARGIN
	return available.x < FULL_HD.x or available.y < FULL_HD.y

static func fitted_size(width: int, usable: Vector2i) -> Vector2i:
	var available := usable - WINDOW_MARGIN
	var maximum := mini(available.x,floori(available.y * 16.0 / 9.0))
	var actual := maxi(1,mini(width,maximum) if width > 0 else maximum)
	return Vector2i(actual,roundi(actual * 9.0 / 16.0))

func apply_window(window: Window) -> void:
	var scale := clampf(float(option("ui_scale")) / 100.0,0.8,1.2)
	if not is_equal_approx(window.content_scale_factor,scale):
		window.content_scale_factor = scale
	# In embedded play the editor owns the native window and its input origin.
	if DisplayServer.get_name() == "headless" or Engine.is_embedded_in_editor(): return
	var area := DisplayServer.screen_get_usable_rect(window.current_screen)
	if not area.has_area(): return
	var fullscreen := fullscreen_for(area.size)
	var was_fullscreen := window.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen != was_fullscreen:
		window.mode = Window.MODE_FULLSCREEN if fullscreen else Window.MODE_WINDOWED
	var width := int(option("resolution"))
	if fullscreen or (applied_width == width and not was_fullscreen): return
	applied_width = width
	var target := fitted_size(width,area.size)
	if window.size != target or was_fullscreen:
		window.size = target
		window.position = area.get_center() - target / 2

func apply_profile(preset: String) -> void:
	var profile: Dictionary = PROFILES[preset]
	for key in profile:
		set_value("game", key, profile[key])

func reset_options() -> void:
	applied_width = -1
	for key in DEFAULTS:
		if has_section_key("game", key):
			erase_section_key("game", key)
