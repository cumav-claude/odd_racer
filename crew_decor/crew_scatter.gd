@tool
class_name CrewScatter
extends Node3D
## Fills an area with decor. Put it above your ground, choose scenes, press Scatter.
## The ground needs a collision shape. Everything lands as normal child nodes you can move or delete.

## What to place. Add a scene twice to see it twice as often.
@export var scenes: Array[PackedScene] = []
@export var count := 60
## Size of the area around this node, in metres.
@export var area := Vector2(80, 80)
@export var scale_range := Vector2(0.8, 1.4)
## Smallest gap between two pieces.
@export var spacing := 3.0
## Steeper ground than this stays empty.
@export_range(0, 90, 1, "degrees") var max_slope := 35.0
@export var random_seed := 1
@export_flags_3d_physics var ground_mask := 1
@export_group("Keep the road clear")
## Optional: the line of your track.
@export var road: Path3D
## Free space on both sides of that line. Half your road width plus a little.
@export var road_clearance := 12.0
@export_group("")
## Fill the area when the game starts instead of in the editor.
@export var scatter_on_start := false
@export_tool_button("Scatter") var scatter_button := scatter
@export_tool_button("Clear") var clear_button := clear

func _ready() -> void:
	if scatter_on_start and not Engine.is_editor_hint():
		scatter()

## Removes earlier pieces, then places new ones. Returns how many found a spot, use it with await.
func scatter() -> int:
	clear()
	if scenes.is_empty():
		push_warning("CrewScatter: add some scenes first.")
		return 0
	# the editor pauses physics, so wake it up for a moment to find the ground
	var in_editor := Engine.is_editor_hint()
	if in_editor:
		PhysicsServer3D.set_active(true)
	for i in 3:
		await get_tree().physics_frame
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var space := get_world_3d().direct_space_state
	var taken: Array[Vector3] = []
	for attempt in count * 12:
		if taken.size() >= count:
			break
		var from := global_transform * Vector3((rng.randf() - 0.5) * area.x, 0, (rng.randf() - 0.5) * area.y)
		var ray := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 200, from + Vector3.DOWN * 200, ground_mask)
		var hit := space.intersect_ray(ray)
		if hit.is_empty() or hit.normal.angle_to(Vector3.UP) > deg_to_rad(max_slope):
			continue
		var p: Vector3 = hit.position
		if _on_road(p) or taken.any(func(q: Vector3) -> bool: return q.distance_to(p) < spacing):
			continue
		taken.append(p)
		var piece: Node3D = scenes[rng.randi() % scenes.size()].instantiate()
		add_child(piece, true)
		piece.global_transform = Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(scale_range.x, scale_range.y)), p + Vector3.DOWN * 0.08)
		piece.set_meta("scattered", true)
		if in_editor:
			piece.owner = get_tree().edited_scene_root
	if in_editor:
		PhysicsServer3D.set_active(false)
	if taken.is_empty():
		push_warning("CrewScatter: no ground found. Does it have a collision shape on the chosen layer?")
	return taken.size()

func clear() -> void:
	for c in get_children():
		if c.has_meta("scattered"):
			remove_child(c)
			c.queue_free()

func _on_road(p: Vector3) -> bool:
	if road == null or road.curve == null or road.curve.point_count < 2:
		return false
	var q := road.to_global(road.curve.get_closest_point(road.to_local(p)))
	return Vector2(p.x - q.x, p.z - q.z).length() < road_clearance
