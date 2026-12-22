class_name CrewDecor
extends Node3D
## A piece of landscape with the toon look. Its loop starts by itself, out of step with its neighbours.

const SHADER := preload("res://crew_decor/shaders/toon.gdshader")

@export var toon_look := true
## Not drawn beyond this distance. 0 = always drawn.
@export var draw_distance := 0.0

static var _shared := {} # all copies use the same materials, which keeps big scenes cheap

func _ready() -> void:
	for mi: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		mi.visibility_range_end = draw_distance
		if toon_look:
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, _restyle(mi.mesh.surface_get_material(s)))
	var anim: AnimationPlayer = $Model.get_node_or_null("AnimationPlayer")
	if anim:
		for clip in anim.get_animation_list():
			if anim.get_animation(clip).loop_mode != Animation.LOOP_NONE:
				anim.play(clip)
				anim.seek(randf() * anim.current_animation_length)
				break
		# asleep while off screen, so hundreds of pieces stay cheap
		var watch := VisibleOnScreenEnabler3D.new()
		watch.aabb = AABB(Vector3(-4, -2, -4), Vector3(8, 9, 8)) if draw_distance > 0.0 else AABB(Vector3(-30, -20, -30), Vector3(60, 60, 60))
		add_child(watch)

## Plays a clip, for example "Squish" on the pillow bale.
func play(clip: String) -> void:
	($Model/AnimationPlayer as AnimationPlayer).play(clip)

static func _restyle(src: Material) -> Material:
	if not _shared.has(src):
		var base := src as BaseMaterial3D
		if base.resource_name.begins_with("KartPaint"):
			var t := ShaderMaterial.new()
			t.shader = SHADER
			t.set_shader_parameter("tex", base.albedo_texture)
			_shared[src] = t
		else:
			var m := base.duplicate() as BaseMaterial3D
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			_shared[src] = m
	return _shared[src]
