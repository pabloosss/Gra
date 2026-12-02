extends Control

const VARIANTS := ["plain", "common", "rare", "epic"]


func _ready() -> void:
	var grid := GridContainer.new()
	grid.columns = 12
	grid.position = Vector2(16, 16)
	add_child(grid)
	var shown := 0
	for i in WeaponIcons.NAMES.size():
		var r := TextureRect.new()
		r.texture = WeaponIcons.get_icon(WeaponIcons.NAMES[i], 32, VARIANTS[i % 4], 2)
		r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		r.tooltip_text = WeaponIcons.NAMES[i]
		grid.add_child(r)
		shown += 1
	print("ICON_DEMO shown=", shown)
