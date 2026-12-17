extends SceneTree

const WORLD := "res://popielny_trakt.tscn"
const Chart := preload("res://trakt_chart.gd")
const MODELS := [
	"Przesiek","Ostrokol","SpalonaKaplica","Sztab","Schronienie","Rumowisko",
	"Handlarz","Znachorka","Kladka","Kociol","Obelisk","Sosna","MartwyDab","Sitowie"
]
var failures := PackedStringArray()

func _initialize():
	run.call_deferred()

# Sample actual mapped colours after GLB import. A white default material,
# missing atlas or UVs that all point at one pixel must fail this check.
func has_colour(mesh: MeshInstance3D) -> bool:
	var material := mesh.get_active_material(0) as BaseMaterial3D
	if not material or not material.albedo_texture: return false
	var image := material.albedo_texture.get_image()
	if not image or image.is_empty(): return false
	if image.is_compressed() and image.decompress() != OK: return false
	var arrays := mesh.mesh.surface_get_arrays(0)
	if arrays[Mesh.ARRAY_TEX_UV] == null: return false
	var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var samples := {}
	var chromatic := 0
	for point in uv:
		if not Rect2(0,0,1,1).has_point(point): continue
		var colour := image.get_pixelv(Vector2i(point * Vector2(image.get_size()))) * material.albedo_color
		if colour.s > 0.15 and colour.v > 0.18: chromatic += 1
		samples[colour.to_rgba32()] = true
		if samples.size() >= 12 and chromatic > 12: return true
	return false

func run():
	var scene := load(WORLD) as PackedScene
	if not scene:
		quit(1)
		return
	var world := scene.instantiate()
	root.add_child(world)
	world.get_node("Rynek").set_process(false) # This test checks the scenery alone.
	var chart := Chart.new()
	root.add_child(chart)
	chart.setup(world)
	await process_frame
	await process_frame
	if chart.shelters.size() != 5: failures.append("Brak namiotów na planie.")
	for model in MODELS:
		var file := "res://art/village/%s.glb" % model
		if not ResourceLoader.has_cached(file):
			failures.append("W scenie brakuje modelu " + model)
			continue
		var prop := (load(file) as PackedScene).instantiate()
		var meshes := prop.find_children("*","MeshInstance3D",true,false)
		if meshes.is_empty() or not has_colour(meshes[0]):
			failures.append("Brak kolorowej tekstury po imporcie modelu " + model)
		prop.free()
	chart.queue_free()
	world.queue_free()
	await process_frame
	for failure in failures: printerr(failure)
	if failures.is_empty(): print("OK · Tekstury 14 modeli obozu i namioty na planie osady")
	quit(0 if failures.is_empty() else 1)
