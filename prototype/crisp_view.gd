extends TextureRect

# The layout uses logical UI units. Render 3D in the physical pixels that
# actually cover this control, even when only the window's stretch changes.
var view := SubViewport.new()

func _init():
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	mouse_filter = Control.MOUSE_FILTER_STOP
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(view)
	texture = view.get_texture()

func _ready():
	resized.connect(sync_resolution)
	get_viewport().size_changed.connect(sync_resolution)
	sync_resolution()

func sync_resolution():
	if not is_inside_tree() or size.x <= 0 or size.y <= 0: return
	var transform := get_viewport().get_stretch_transform() * get_global_transform_with_canvas()
	var pixels := Vector2i((size * transform.get_scale().abs()).round()).maxi(2)
	view.msaa_3d = Viewport.MSAA_4X if pixels.x * pixels.y < 1000000 else Viewport.MSAA_2X
	if view.size != pixels: view.size = pixels

func viewport_point(local: Vector2) -> Vector2:
	return local * Vector2(view.size) / size.maxf(1.0)

func local_point(pixel: Vector2) -> Vector2:
	return pixel * size / Vector2(view.size)
