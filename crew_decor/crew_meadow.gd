@tool
class_name CrewMeadow
extends CrewScatter
## Thousands of light grass and flower tufts, drawn in big batches. Works like CrewScatter:
## put it above ground that has a collision shape and press Scatter. Leave "scenes" empty.

@export_group("Meadow")
## One tuft in this many is a flower patch.
@export var flower_every := 4
@export var draw_distance := 130.0
## 0 = an even carpet, 1 = separate patches with open ground between them.
@export_range(0, 1) var patchy := 0.6

const GRASS := preload("res://crew_decor/models/grass_lite.glb")
const FLOWERS := preload("res://crew_decor/models/flowers_lite.glb")
const CELL := 45.0

func scatter() -> int:
	clear()
	var in_editor := Engine.is_editor_hint()
	if in_editor:
		PhysicsServer3D.set_active(true)
	for i in 3:
		await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var space := get_world_3d().direct_space_state
	var noise := FastNoiseLite.new()
	noise.seed = random_seed
	noise.frequency = 0.022
	var cells := {}
	var placed := 0
	for attempt in count * 10:
		if placed >= count:
			break
		var from := global_transform * Vector3((rng.randf() - 0.5) * area.x, 0, (rng.randf() - 0.5) * area.y)
		if _on_road(from) or noise.get_noise_2d(from.x, from.z) < patchy * 0.5 - 0.3 + rng.randf() * 0.12:
			continue
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 200, from + Vector3.DOWN * 200, ground_mask))
		if hit.is_empty() or hit.normal.angle_to(Vector3.UP) > deg_to_rad(max_slope):
			continue
		var local := to_local(hit.position)
		var key := Vector3i(floori(local.x / CELL), floori(local.z / CELL), 1 if placed % flower_every == 0 else 0)
		if not cells.has(key):
			cells[key] = []
		cells[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(scale_range.x, scale_range.y)), local))
		placed += 1
	var kinds := [_paint(GRASS), _paint(FLOWERS)]
	for key: Vector3i in cells:
		var center := Vector3((key.x + 0.5) * CELL, cells[key][0].origin.y, (key.y + 0.5) * CELL)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = kinds[key.z]
		mm.instance_count = cells[key].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D(cells[key][i].basis, cells[key][i].origin - center))
		var batch := MultiMeshInstance3D.new()
		batch.multimesh = mm
		batch.position = center
		batch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		batch.visibility_range_end = draw_distance
		batch.set_meta("scattered", true)
		add_child(batch, true)
		if in_editor:
			batch.owner = get_tree().edited_scene_root
	if in_editor:
		PhysicsServer3D.set_active(false)
	return placed

func _paint(scene: PackedScene) -> ArrayMesh:
	var s := scene.instantiate()
	var mesh: ArrayMesh = (s.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate()
	s.free()
	for i in mesh.get_surface_count():
		var src := mesh.surface_get_material(i) as BaseMaterial3D
		if src.albedo_texture:
			var t := ShaderMaterial.new()
			t.shader = preload("res://crew_decor/shaders/toon.gdshader")
			t.set_shader_parameter("tex", src.albedo_texture)
			t.set_shader_parameter("rim", 0.0)
			mesh.surface_set_material(i, t)
		else:
			var ink := src.duplicate() as BaseMaterial3D
			ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			mesh.surface_set_material(i, ink)
	return mesh
