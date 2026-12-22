class_name CrewProp
extends Node3D
## An item or track piece with the toon look. Starts its looping clip by itself.
## Looks and animation only: add your own Area3D or body for collisions.

const SHADER := preload("res://crew_items/shaders/toon.gdshader")

@export var toon_look := true
@export var autoplay := true

@onready var anim: AnimationPlayer = $Model.get_node_or_null("AnimationPlayer")

var _loop := ""

func _ready() -> void:
	if toon_look:
		_apply_toon()
	if anim == null:
		return
	for clip in anim.get_animation_list():
		if anim.get_animation(clip).loop_mode != Animation.LOOP_NONE:
			_loop = clip
			break
	# lists are alphabetical, so prefer the calm clip where there are two
	for calm in ["Idle", "Sleep"]:
		if anim.has_animation(calm):
			_loop = calm
	if _loop != "":
		anim.play(_loop)
		if not autoplay:
			anim.stop()

## Plays a clip. One-shots can be awaited: [code]await box.play("Open"); box.queue_free()[/code]
func play(clip: String) -> void:
	if anim == null or not anim.has_animation(clip):
		push_warning("%s has no clip %s" % [name, clip])
		return
	anim.play(clip)
	if anim.get_animation(clip).loop_mode == Animation.LOOP_NONE:
		await anim.animation_finished

## Goes back to the looping clip, for example after a hit.
func rest() -> void:
	if _loop != "":
		anim.play(_loop, 0.15)

func _apply_toon() -> void:
	var made := {}
	for mi: MeshInstance3D in $Model.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null:
				continue
			if not made.has(src):
				if src.resource_name.begins_with("KartPaint"):
					var t := ShaderMaterial.new()
					t.shader = SHADER
					t.set_shader_parameter("tex", src.albedo_texture)
					made[src] = t
				else:
					var m := src.duplicate() as BaseMaterial3D
					m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					made[src] = m
			mi.set_surface_override_material(s, made[src])
