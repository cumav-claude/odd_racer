class_name Track
extends Node3D
## A race track. Everything is built from the child Path3D "Road" when the scene starts:
## road, kerbs, landscape, walls, pads, ramps and scenery. Edit the path in the editor to
## change the layout. Positions "along the lap" run from 0 (start line) to 1.

@export var title := "Track"
@export var tagline := ""
@export var laps := 3
@export var music := "music_meadow"
@export var half_width := 11.0
## 1 = normal, lower = icy
@export var grip := 1.0
@export_group("Colours")
@export var sky_top := Color("ff9f45")
@export var sky_low := Color("ffe07a")
@export var cloud := Color("fff3c9")
@export var ground_a := Color("7fd1a8")
@export var ground_b := Color("6cc29a")
@export var road := Color("5b4b8a")
@export var kerb_a := Color("e8394a")
@export var kerb_b := Color("fff6df")
@export_group("Landscape")
@export var hill_height := 10.0
@export var meadow_count := 1500
@export var forest: Array[PackedScene] = []
@export var forest_count := 120
@export var small_decor: Array[PackedScene] = []
@export var small_count := 90
@export_group("On the road")
## Rows of item balloons, along the lap.
@export var item_rows: PackedFloat32Array = []
## x = along the lap, y = metres right of the centre line.
@export var boost_pads: PackedVector2Array = []
@export var ramps: PackedVector2Array = []
@export var tunnels: PackedFloat32Array = []
@export var snail_crossings: PackedFloat32Array = []
## The volcano spits onto the road between these two places. Zero = never.
@export var lob_zone := Vector2.ZERO

const STEP := 2.0
const SHOULDER := 7.0 ## metres of rough ground between kerb and wall
const CELL := 5.0
const RAMP_LEN := 13.5
const RAMP_W := 4.9
const RAMP_LOW := 0.15
const RAMP_H := 2.65

var length := 0.0
var count := 0
var step := STEP
var pos: PackedVector3Array = []
var tan3: PackedVector3Array = []
var rgt: PackedVector3Array = []
var curv: PackedFloat32Array = [] ## signed, + = the road bends left
var wall: PackedFloat32Array = []
var bales: Array[Dictionary] = []
var map_points: PackedVector2Array = []
var pads: Array[Node3D] = []
var ramp_nodes: Array[Node3D] = []
var lights: CrewProp

var _grid_h: PackedFloat32Array = []
var _gw := 0
var _gd := 0
var _origin := Vector2.ZERO
var _noise := FastNoiseLite.new()

func _ready() -> void:
	_sample()
	_make_sky()
	_make_terrain()
	_make_road()
	_make_props()
	for n: Node3D in $Landmarks.get_children():
		if not n.name.begins_with("SleepySun"):
			n.position.y += height_at(n.position.x, n.position.z)
	_make_scenery()

# --- the line -----------------------------------------------------------------------------

func _sample() -> void:
	var c: Curve3D = ($Road as Path3D).curve
	length = c.get_baked_length()
	count = int(round(length / STEP))
	step = length / count
	for i in count:
		pos.append(c.sample_baked(i * step, true))
	for i in count:
		var t := (pos[(i + 1) % count] - pos[(i - 1 + count) % count]).normalized()
		tan3.append(t)
		rgt.append(Vector3(-t.z, 0, t.x).normalized())
		map_points.append(Vector2(pos[i].x, pos[i].z))
	for i in count:
		var a := tan3[(i - 3 + count) % count]
		var b := tan3[(i + 3) % count]
		curv.append(angle_difference(atan2(a.x, a.z), atan2(b.x, b.z)) / (6.0 * step))
		wall.append(half_width + SHOULDER)
	for t in tunnels:
		var mid := int(t * count)
		for k in range(-22, 23):
			var i := (mid + k + count) % count
			var squeeze := clampf((22 - absi(k)) / 10.0, 0.0, 1.0)
			wall[i] = minf(wall[i], lerpf(half_width + SHOULDER, half_width - 0.6, squeeze))

func point(s: float, lat := 0.0) -> Vector3:
	s = fposmod(s, length)
	var i := int(s / step) % count
	var f := s / step - floorf(s / step)
	var j := (i + 1) % count
	return pos[i].lerp(pos[j], f) + rgt[i].lerp(rgt[j], f) * lat

func right_at(s: float) -> Vector3:
	return rgt[int(fposmod(s, length) / step) % count]

func forward_at(s: float) -> Vector3:
	var i := int(fposmod(s, length) / step) % count
	var t := tan3[i]
	return Vector3(t.x, 0, t.z).normalized()

func curve_at(s: float) -> float:
	return curv[int(fposmod(s, length) / step) % count]

func wall_at(s: float) -> float:
	return wall[int(fposmod(s, length) / step) % count]

## Where a point is on the lap: x = metres from the start line, y = metres right of the centre.
## "near" is the last known distance; pass -1 to search the whole lap.
func locate(p: Vector3, near := -1.0) -> Vector2:
	var best := 0
	var bd := INF
	var from := 0
	var to := count
	if near >= 0.0:
		var m := int(near / step)
		from = m - 14
		to = m + 15
	for k in range(from, to):
		var i := posmod(k, count)
		var d := Vector2(p.x - pos[i].x, p.z - pos[i].z).length_squared()
		if d < bd:
			bd = d
			best = i
	var off := p - pos[best]
	var fw := Vector3(tan3[best].x, 0, tan3[best].z).normalized()
	var s := best * step + clampf(off.dot(fw), -step, step)
	var q := p - point(s)
	return Vector2(fposmod(s, length), q.dot(right_at(s)))

## Height a kart drives on, ramps included.
func surface(s: float, lat: float) -> float:
	var y := point(s).y - 0.3 * smoothstep(half_width - 0.2, half_width + 0.8, absf(lat))
	for r in ramps:
		var ds := wrapf(s - r.x * length, -length * 0.5, length * 0.5)
		if ds >= 0.0 and ds <= RAMP_LEN and absf(lat - r.y) < RAMP_W:
			y += lerpf(RAMP_LOW, RAMP_H, ds / RAMP_LEN)
	return y

func on_pad(s: float, lat: float) -> bool:
	for p in boost_pads:
		if absf(wrapf(s - p.x * length, -length * 0.5, length * 0.5)) < 4.0 and absf(lat - p.y) < 3.4:
			return true
	return false

## The nearest tongue slurps, the nearest ramp wobbles.
func react(list: Array[Node3D], where: Vector3, clip: String) -> void:
	for n in list:
		if n.position.distance_to(where) < 14.0 and not n.anim.current_animation == clip:
			await n.play(clip)
			n.rest()

# --- landscape ----------------------------------------------------------------------------

func height_at(x: float, z: float) -> float:
	var u := clampf((x - _origin.x) / CELL, 0, _gw - 1.001)
	var v := clampf((z - _origin.y) / CELL, 0, _gd - 1.001)
	var i := int(u)
	var j := int(v)
	var a := lerpf(_grid_h[j * _gw + i], _grid_h[j * _gw + i + 1], u - i)
	var b := lerpf(_grid_h[(j + 1) * _gw + i], _grid_h[(j + 1) * _gw + i + 1], u - i)
	return lerpf(a, b, v - j)

func _make_terrain() -> void:
	var lo := Vector2(INF, INF)
	var hi := -lo
	for p in map_points:
		lo = lo.min(p)
		hi = hi.max(p)
	const EDGE := 170.0
	const REACH := 65.0
	_origin = lo - Vector2.ONE * EDGE
	_gw = int((hi.x - lo.x + EDGE * 2) / CELL) + 1
	_gd = int((hi.y - lo.y + EDGE * 2) / CELL) + 1
	var n := _gw * _gd
	var near: PackedFloat32Array = []
	near.resize(n)
	near.fill(REACH)
	var wsum: PackedFloat32Array = []
	wsum.resize(n)
	var hsum: PackedFloat32Array = []
	hsum.resize(n)
	# every bit of road presses its height into the ground around it
	var r := int(REACH / CELL)
	for k in range(0, count, 2):
		var p := pos[k]
		var ci := int((p.x - _origin.x) / CELL)
		var cj := int((p.z - _origin.y) / CELL)
		for j in range(cj - r, cj + r + 1):
			var dz := _origin.y + j * CELL - p.z
			for i in range(ci - r, ci + r + 1):
				var dx := _origin.x + i * CELL - p.x
				var d2 := dx * dx + dz * dz
				if d2 > REACH * REACH:
					continue
				var id := j * _gw + i
				var w := 1.0 / (d2 * d2 * d2 + 1.0)
				wsum[id] += w
				hsum[id] += w * p.y
				near[id] = minf(near[id], sqrt(d2))
	_noise.seed = title.hash()
	_noise.frequency = 0.009
	_grid_h.resize(n)
	var verts: PackedVector3Array = []
	verts.resize(n)
	for j in _gd:
		for i in _gw:
			var id := j * _gw + i
			var x := _origin.x + i * CELL
			var z := _origin.y + j * CELL
			var base := hsum[id] / wsum[id] if wsum[id] > 0.0 else 0.0
			var blend := smoothstep(half_width + SHOULDER + 3.0, REACH, near[id])
			var hills := (_noise.get_noise_2d(x, z) * 0.9 + 0.35) * hill_height
			var rim := minf(minf(i, _gw - 1 - i), minf(j, _gd - 1 - j)) * CELL
			hills += (1.0 - smoothstep(0.0, 110.0, rim)) * hill_height * 1.2
			var h := lerpf(base - 0.35, maxf(hills, -1.0), blend)
			_grid_h[id] = h
			verts[id] = Vector3(x, h, z)
	var norms: PackedVector3Array = []
	norms.resize(n)
	var idx: PackedInt32Array = []
	for j in _gd:
		for i in _gw:
			var id := j * _gw + i
			var l := _grid_h[j * _gw + maxi(i - 1, 0)]
			var rr := _grid_h[j * _gw + mini(i + 1, _gw - 1)]
			var u := _grid_h[maxi(j - 1, 0) * _gw + i]
			var d := _grid_h[mini(j + 1, _gd - 1) * _gw + i]
			norms[id] = Vector3(l - rr, CELL * 2, u - d).normalized()
			if i < _gw - 1 and j < _gd - 1:
				idx.append_array([id, id + 1, id + _gw, id + 1, id + _gw + 1, id + _gw])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var ground := MeshInstance3D.new()
	ground.name = "Ground"
	ground.mesh = mesh
	ground.material_override = _mat("ground", {"col_a": ground_a, "col_b": ground_b, "fog": sky_low})
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)
	# CrewScatter and CrewMeadow look for the ground with a ray, so it needs a collider
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	body.add_child(shape)
	add_child(body)
	# the land beyond the edge
	var far := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 3000
	far.mesh = plane
	far.position = Vector3((lo.x + hi.x) / 2, -1.5, (lo.y + hi.y) / 2)
	far.material_override = ground.material_override
	far.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(far)

func _mat(shader: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://game/shaders/%s.gdshader" % shader)
	for k: String in params:
		m.set_shader_parameter(k, params[k])
	return m

func _make_sky() -> void:
	var sky := Sky.new()
	sky.sky_material = _mat("sky", {"top": sky_top, "low": sky_low, "cloud": cloud})
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.shadow_enabled = true
	sun.shadow_opacity = 0.75
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 110.0
	add_child(sun)

# --- road ---------------------------------------------------------------------------------

func _make_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count + 1:
		var k := i % count
		for lat: float in [-half_width, 0.0, half_width]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(lat, i * step))
			st.add_vertex(pos[k] + rgt[k] * lat)
	for i in count:
		for q in 2:
			var a := i * 3 + q
			for v in [a, a + 3, a + 1, a + 1, a + 3, a + 4]:
				st.add_index(v)
	var m := MeshInstance3D.new()
	m.name = "RoadMesh"
	m.mesh = st.commit()
	m.material_override = _mat("road", {"road": road, "kerb_a": kerb_a, "kerb_b": kerb_b, "fog": sky_low, "half_width": half_width})
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)

func _drop(path: String, s: float, lat: float, yaw_off := 0.0, sc := 1.0, up := 0.0) -> Node3D:
	var n: Node3D = load("res://%s.tscn" % path).instantiate()
	if n is CrewDecor:
		n.draw_distance = 260.0
	var f := forward_at(s)
	n.position = point(s, lat) + Vector3.UP * up
	n.rotation.y = atan2(f.x, f.z) + yaw_off
	n.scale = Vector3.ONE * sc
	add_child(n)
	return n

func _make_props() -> void:
	for p in boost_pads:
		var pad := _drop("crew_items/track/tongue_boost_pad", p.x * length, p.y, 0, 1.0, 0.04)
		pad.rotation.x = -atan((point(p.x * length + 4.0).y - point(p.x * length - 4.0).y) / 8.0)
		pads.append(pad)
	for r in ramps:
		var mid := r.x * length + RAMP_LEN / 2
		var flop := _drop("crew_items/track/flipflop_ramp", mid, r.y, 0, 1.0, -0.45)
		flop.scale = Vector3(1.5, 1.25, 1.1)
		ramp_nodes.append(flop)
	for t in tunnels:
		# the box face looks along +Z, so turn it towards the karts
		_drop("crew_decor/landmarks/shoebox_tunnel", t * length, 0, PI, 1.12, -0.1).set("draw_distance", 0.0)
	_drop("crew_items/track/start_arch", 3, 0, PI, 1.45, 0.1)
	lights = _drop("crew_items/track/start_lights", 9, -half_width - 2.5, PI - 0.25, 1.5, -0.3)
	_drop("crew_items/track/finish_flag", 3, half_width + 5.5, PI, 1.6, -0.3)
	_drop("crew_decor/trackside/sock_bunting", 60, 0, PI, 3.0, -0.4)
	var out := half_width + SHOULDER + 5.0
	for k in 3:
		_drop(["crew_decor/trackside/grandstand", "crew_decor/trackside/grandstand_blue", "crew_decor/trackside/grandstand"][k], -8.0 - k * 13.0, -out, -PI / 2, 1.15, -0.4)
	_drop("crew_decor/trackside/grandstand_blue", 18, out, PI / 2, 1.15, -0.4)
	_drop("crew_decor/trackside/loud_speaker", 6, -out + 2, PI, 1.2, -0.4)
	_drop("crew_decor/trackside/loud_speaker", 6, out - 2, PI, 1.2, -0.4)
	_drop("crew_decor/trackside/tube_man", -52, -out + 3, PI, 1.4, -0.4)
	_drop("crew_decor/trackside/tube_man_blue", -52, out - 3, PI, 1.4, -0.4)
	_drop("crew_decor/trackside/balloon_bunch", 12, -out + 3, 0, 1.2, -0.4)
	# walls: ropes on straights, pillows in corners
	var used := -99.0
	var boards := ["crew_decor/trackside/billboard_wow", "crew_decor/trackside/billboard_peel_out", "crew_decor/trackside/billboard_cry_more"]
	var board_i := 0
	var last_board := 0.0
	var s := 22.0
	while s < length - 22.0:
		var c := curve_at(s)
		var sharp := absf(c)
		var side := signf(c) # bend left (+): the outside is on the right (+)
		var edge := wall_at(s) + 1.6
		var in_tunnel := wall_at(s) < half_width + SHOULDER - 0.5
		if in_tunnel:
			s += 6.0
			continue
		if sharp > 1.0 / 75.0:
			var b := _drop("crew_decor/trackside/pillow_bale", s, side * edge, PI / 2, 1.5, -0.35)
			bales.append({"s": s, "side": side, "node": b, "next": 0.0})
			if s - last_board > 85.0:
				last_board = s
				_drop(boards[board_i % 3], s, side * (edge + 7.0), PI + side * 0.5, 1.5, -0.4)
				board_i += 1
				# a pointing hand well before the corner
				var hand := "pointing_sign_left" if side > 0.0 else "pointing_sign"
				_drop("crew_items/track/" + hand, s - 24.0, side * (wall_at(s - 24.0) - 1.0), PI, 1.7, -0.35)
			s += 6.4
		else:
			if s - used > 34.0:
				used = s
				for sd: float in [-1.0, 1.0]:
					_drop("crew_decor/trackside/rope_fence", s, sd * edge, PI / 2, 1.0, -0.35)
					if fmod(s, 3.0) < 1.5:
						_drop("crew_items/track/tyre_stack", s + 17.0, sd * edge, randf() * TAU, 1.3, -0.35)
						_drop("crew_items/track/grumpy_cone", s + 20.0, sd * edge, PI, 1.5, -0.35)
						_drop("crew_decor/trackside/eye_lamp", s + 9.0, sd * edge, PI - sd * 0.6, 1.1, -0.35)
			s += 6.0

func squish_near(s: float, side: float) -> void:
	for b in bales:
		if b.side == side and absf(wrapf(b.s - s, -length * 0.5, length * 0.5)) < 5.0:
			var now := Time.get_ticks_msec() / 1000.0
			if now > b.next:
				b.next = now + 0.5
				b.node.play("Squish")

# --- plants and pebbles, placed by the crew_decor tools --------------------------------------

func _make_scenery() -> void:
	var mid := _origin + Vector2(_gw, _gd) * CELL / 2
	var size := Vector2(_gw, _gd) * CELL - Vector2.ONE * 90
	var clear_edge := half_width + SHOULDER + 5.0
	var trees := CrewScatter.new()
	trees.scenes = forest
	trees.count = forest_count
	trees.spacing = 9.0
	trees.scale_range = Vector2(1.1, 2.1)
	trees.road_clearance = clear_edge + 2.0
	var small := CrewScatter.new()
	small.scenes = small_decor
	small.count = small_count
	small.spacing = 6.0
	small.scale_range = Vector2(1.0, 1.9)
	small.road_clearance = clear_edge
	var grass := CrewMeadow.new()
	grass.count = meadow_count
	grass.scale_range = Vector2(1.0, 1.8)
	grass.road_clearance = half_width + 1.5
	for w: CrewScatter in [trees, small, grass]:
		w.random_seed = title.hash() % 1000
		w.road = $Road
		w.area = size
		w.position = Vector3(mid.x, 0, mid.y)
		add_child(w)
		w.child_entered_tree.connect(func(c: Node) -> void:
			if c is CrewDecor:
				c.draw_distance = 240.0 if w == trees else 130.0)
		await w.scatter()
		if not is_inside_tree():
			return
	_clear_landmarks([trees, small])

## Trees must not grow through houses and hills.
func _clear_landmarks(groups: Array) -> void:
	const FOOT := {"Cry": 17.0, "Bur": 10.0, "Tea": 8.0, "Sne": 5.0}
	for l: Node3D in $Landmarks.get_children():
		var key := String(l.name).left(3)
		if not FOOT.has(key) or String(l.name).begins_with("CryingCloud"):
			continue
		for g: Node in groups:
			for c: Node3D in g.get_children():
				if Vector2(c.global_position.x - l.position.x, c.global_position.z - l.position.z).length() < FOOT[key] * l.scale.x + 3.0:
					c.queue_free()
