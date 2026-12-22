class_name CrewKart
extends Node3D
## One kart with its driver. Handles looks, animation and effects, no driving physics:
## put it under your own CharacterBody3D or RigidBody3D. The nose points along +Z.

signal special_hit ## the moment the phone, tears or glove reach their target

const TOON := preload("res://crew_karts/shaders/toon.gdshader")

@export var toon_look := true
## Seconds into the Special clip at which it lands.
@export var hit_time := 1.0

var _toon: Array[ShaderMaterial] = []
var _steer := 0
var _boosting := false
var _busy := false

@onready var model: Node3D = $Model
@onready var anim: AnimationPlayer = $Model/AnimationPlayer
@onready var drift_fx: Node3D = $DriftFx
@onready var boost_fx: Node3D = $BoostFx
@onready var special_fx: Node3D = $SpecialFx

func _ready() -> void:
	if toon_look:
		_apply_toon()
	anim.animation_finished.connect(_on_finished)
	idle()

func idle() -> void:
	_play("Idle")

## Call every frame with -1 (right) .. 1 (left) and how fast the kart is, 1 = top speed.
func drive(steer := 0.0, speed := 1.0) -> void:
	_steer = 0 if absf(steer) < 0.25 else int(signf(steer))
	if _busy:
		return
	if _boosting:
		_play("Boost")
	elif speed < 0.03:
		_play("Idle")
	else:
		_play(["Drive", "SteerL", "SteerR"][_steer])
		anim.speed_scale = clampf(speed, 0.2, 1.5)
		return
	anim.speed_scale = 1.0

func drift(on: bool) -> void:
	_emit(drift_fx, on)

func boost(seconds := 1.2) -> void:
	_boosting = true
	_emit(boost_fx, true)
	if not _busy:
		_play("Boost")
	await get_tree().create_timer(seconds).timeout
	_boosting = false
	_emit(boost_fx, false)
	if not _busy:
		_play("Drive")

## Phone boomerang, meltdown or knockout punch. Await special_hit to deal the effect.
func special() -> void:
	if _busy:
		return
	_once("Special")
	await get_tree().create_timer(hit_time).timeout
	if anim.current_animation == "Special":
		_emit(special_fx, true)
		special_hit.emit()

func hit() -> void:
	_once("Hit")

func win() -> void:
	_busy = false
	_play("Win")

## Freezes this kart into a black and white photo, for being caught by the bird's selfie.
func freeze_photo(seconds := 1.6) -> void:
	anim.pause()
	_photo(1.0)
	await get_tree().create_timer(seconds).timeout
	_photo(0.0)
	anim.play()

func _photo(v: float) -> void:
	for m in _toon:
		m.set_shader_parameter("photo", v)

func _once(clip: String) -> void:
	_busy = true
	anim.speed_scale = 1.0
	anim.stop(true)
	anim.play(clip, 0.12)

func _play(clip: String) -> void:
	if anim.current_animation != clip or not anim.is_playing():
		anim.play(clip, 0.18)

func _on_finished(_clip: StringName) -> void:
	_busy = false
	_play("Boost" if _boosting else "Drive")

func _emit(root: Node, on: bool) -> void:
	for p: CPUParticles3D in root.find_children("*", "CPUParticles3D"):
		if p.one_shot:
			if on:
				p.restart()
		else:
			p.emitting = on

func _apply_toon() -> void:
	var made := {}
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if mi.skin != null:
			mi.extra_cull_margin = 4.0
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null:
				continue
			if not made.has(src):
				made[src] = _restyle(src)
			mi.set_surface_override_material(s, made[src])

func _restyle(src: BaseMaterial3D) -> Material:
	var id := src.resource_name
	if id.begins_with("KartPaint") or id.begins_with("Paint"):
		var t := ShaderMaterial.new()
		t.shader = TOON
		if src.albedo_texture:
			t.set_shader_parameter("tex", src.albedo_texture)
		_toon.append(t)
		return t
	var m := src.duplicate() as BaseMaterial3D
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return m
