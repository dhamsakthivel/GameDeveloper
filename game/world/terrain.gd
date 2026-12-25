class_name Terrain
extends Node3D
## Builds walkable ground from the pack's layout: paths set the height, water carves it.

var min_x: float
var min_z: float
var cell: float
var cols: int
var rows: int
var heights := PackedFloat32Array()
var ground_material: StandardMaterial3D
var _layout: Dictionary
var _paths: Array = [] ## { surface, half_width, points: PackedVector3Array }
var _river := PackedVector3Array()
var _anchors := PackedVector3Array()
var _noise := FastNoiseLite.new()


func build(layout: Dictionary) -> void:
	_layout = layout
	var b: Dictionary = layout.bounds
	min_x = b.min_x; min_z = b.min_z; cell = b.cell
	cols = int((b.max_x - b.min_x) / cell) + 1
	rows = int((b.max_z - b.min_z) / cell) + 1
	_noise.seed = int(layout.seed)
	_noise.frequency = 0.012
	_noise.fractal_octaves = 4
	for p in layout.paths:
		_paths.append({ "surface": p.surface, "half_width": p.half_width, "points": to_points(p.points) })
	_river = to_points(layout.water.points)
	for path in _paths:
		_anchors.append_array(_resample(path.points, 45.0))
	_anchors.append_array(_resample(_river, 60.0))
	_compute_heights()
	_build_mesh()


static func to_points(rows_in: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for r in rows_in:
		out.append(Vector3(r[0], r[1], r[2]))
	return out


static func _resample(points: PackedVector3Array, spacing: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in points.size() - 1:
		var n := maxi(1, int(points[i].distance_to(points[i + 1]) / spacing))
		for k in n:
			out.append(points[i].lerp(points[i + 1], k / float(n)))
	out.append(points[-1])
	return out


## Nearest point on a polyline: x = flat distance, y = height of the line there.
static func nearest_on(points: PackedVector3Array, x: float, z: float) -> Vector2:
	var best := INF
	var height := 0.0
	for i in points.size() - 1:
		var a := points[i]
		var b := points[i + 1]
		var dx := b.x - a.x
		var dz := b.z - a.z
		var t := clampf(((x - a.x) * dx + (z - a.z) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
		var ex := a.x + dx * t - x
		var ez := a.z + dz * t - z
		var d := ex * ex + ez * ez
		if d < best:
			best = d
			height = lerpf(a.y, b.y, t)
	return Vector2(sqrt(best), height)


func river_point(x: float, z: float) -> Vector3:
	var best := INF
	var out := Vector3.ZERO
	for i in _river.size() - 1:
		var p := Geometry3D.get_closest_point_to_segment(Vector3(x, 0, z), Vector3(_river[i].x, 0, _river[i].z), Vector3(_river[i + 1].x, 0, _river[i + 1].z))
		var d := Vector2(p.x - x, p.z - z).length()
		if d < best:
			best = d
			out = p
			var span := Vector2(_river[i + 1].x - _river[i].x, _river[i + 1].z - _river[i].z).length()
			out.y = lerpf(_river[i].y, _river[i + 1].y, Vector2(p.x - _river[i].x, p.z - _river[i].z).length() / span)
	return out


func river_distance(x: float, z: float) -> float:
	return nearest_on(_river, x, z).x


func path_distance(x: float, z: float) -> float:
	var best := INF
	for path in _paths:
		best = minf(best, nearest_on(path.points, x, z).x - path.half_width)
	return best


func path_points(id: String) -> PackedVector3Array:
	for i in _layout.paths.size():
		if _layout.paths[i].id == id:
			return _paths[i].points
	return PackedVector3Array()


func surface_at(x: float, z: float) -> String:
	if river_distance(x, z) < _layout.water.half_width:
		return "water"
	for path in _paths:
		if nearest_on(path.points, x, z).x < path.half_width + 0.3:
			return path.surface
	return "rock" if river_distance(x, z) < _layout.water.half_width + 5.0 else "forest"


func height_at(x: float, z: float) -> float:
	var fx := clampf((x - min_x) / cell, 0.0, cols - 1.001)
	var fz := clampf((z - min_z) / cell, 0.0, rows - 1.001)
	var i := int(fx)
	var j := int(fz)
	var u := fx - i
	var v := fz - j
	var a := heights[j * cols + i]
	var b := heights[j * cols + i + 1]
	var c := heights[(j + 1) * cols + i]
	var d := heights[(j + 1) * cols + i + 1]
	# Same diagonal as the mesh triangles below.
	if u + v < 1.0:
		return a + (b - a) * u + (c - a) * v
	return d + (c - d) * (1.0 - u) + (b - d) * (1.0 - v)


func normal_at(x: float, z: float) -> Vector3:
	return Vector3(height_at(x - 1, z) - height_at(x + 1, z), 2.0, height_at(x, z - 1) - height_at(x, z + 1)).normalized()


func _compute_heights() -> void:
	heights.resize(cols * rows)
	var water: Dictionary = _layout.water
	var drop: Dictionary = _layout.edge_drop
	for j in rows:
		var z := min_z + j * cell
		for i in cols:
			var x := min_x + i * cell
			# Broad valley shape: a smooth blend of every known height.
			var total := 0.0
			var weight := 0.0
			for p in _anchors:
				var dx := p.x - x
				var dz := p.z - z
				var d2 := dx * dx + dz * dz + 60.0
				var w := 1.0 / (d2 * sqrt(d2))
				total += p.y * w
				weight += w
			var h := total / weight
			var path_d := INF
			var path_h := 0.0
			for path in _paths:
				var near := nearest_on(path.points, x, z)
				if near.x - path.half_width < path_d:
					path_d = near.x - path.half_width
					path_h = near.y
			var river := nearest_on(_river, x, z)
			var away := smoothstep(4.0, 45.0, path_d) * smoothstep(8.0, 40.0, river.x)
			h += _noise.get_noise_2d(x, z) * 13.0 * away
			h += _noise.get_noise_2d(x * 5.0, z * 5.0) * 0.9 * smoothstep(1.0, 8.0, path_d)
			# The valley walls rise away from the trail, which keeps the slice a bowl.
			h += pow(maxf(0.0, minf(path_d, river.x) - 38.0), 1.3) * 0.32
			h = lerpf(path_h, h, smoothstep(0.3, 11.0, path_d))
			h = lerpf(river.y - water.depth, h, smoothstep(water.half_width * 0.55, water.half_width + 7.0, river.x))
			if z < drop.z:
				h -= (drop.z - z) * drop.slope
			for pad in _layout.pads:
				var d := Vector2(x - pad.at[0], z - pad.at[1]).length()
				h = lerpf(pad.y, h, smoothstep(pad.radius * 0.75, pad.radius * 1.7, d))
			heights[j * cols + i] = h


func _build_mesh() -> void:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for j in rows:
		for i in cols:
			var x := min_x + i * cell
			var z := min_z + j * cell
			verts.append(Vector3(x, heights[j * cols + i], z))
			var n := normal_at(x, z)
			normals.append(n)
			uvs.append(Vector2(x, z) * 0.22)
			colors.append(_ground_color(x, z, n))
	for j in rows - 1:
		for i in cols - 1:
			var a := j * cols + i
			indices.append_array(PackedInt32Array([a, a + 1, a + cols, a + 1, a + cols + 1, a + cols]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	ground_material = Shapes.grainy(Color.WHITE, 0.9)
	ground_material.vertex_color_use_as_albedo = true
	ground_material.uv1_triplanar = false
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.material_override = ground_material
	add_child(ground)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	solid.add_child(shape)
	add_child(solid)
	for path in _paths:
		_add_path_ribbon(path)
	_add_water()


func _ground_color(x: float, z: float, n: Vector3) -> Color:
	var patch := _noise.get_noise_2d(x * 3.0, z * 3.0)
	var c := Color("#3c4630").lerp(Color("#4d4a33"), clampf(patch * 1.6 + 0.4, 0, 1))
	c = c.lerp(Color("#5a5a55"), smoothstep(0.86, 0.66, n.y))
	c = c.lerp(Color("#6a6a62"), 1.0 - smoothstep(6.0, 13.0, river_distance(x, z)))
	return c


## A draped strip, so paths have a clean edge that the coarse ground grid cannot give.
func _add_path_ribbon(path: Dictionary) -> void:
	var line := _resample(path.points, 1.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var across := 6
	var base := Color("#4a4a49") if path.surface == "road" else Color("#5e4c38")
	for i in line.size():
		var ahead := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector3(-ahead.z, 0, ahead.x).normalized()
		for k in across + 1:
			var t := k / float(across) * 2.0 - 1.0
			var wobble := _noise.get_noise_2d(line[i].x * 9.0 + t * 40.0, line[i].z * 9.0) * 0.5 * absf(t)
			var p: Vector3 = line[i] + side * (t * path.half_width + wobble)
			p.y = height_at(p.x, p.z) + 0.05 - absf(t) * absf(t) * 0.045
			var shade := 1.0 + _noise.get_noise_2d(p.x * 14.0, p.z * 14.0) * 0.35
			st.set_color(Color(base.r * shade, base.g * shade, base.b * shade, 1.0 - smoothstep(0.72, 1.0, absf(t))))
			st.set_uv(Vector2(p.x, p.z) * 0.3)
			st.add_vertex(p)
	for i in line.size() - 1:
		for k in across:
			var a := i * (across + 1) + k
			for idx in [a, a + across + 1, a + 1, a + 1, a + across + 1, a + across + 2]:
				st.add_index(idx)
	st.generate_normals()
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	var mat := Shapes.grainy(Color.WHITE, 0.75)
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.material_override = mat
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)


func _add_water() -> void:
	var line := _resample(_river, 4.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var along := 0.0
	var half: float = _layout.water.half_width + 2.5
	for i in line.size():
		var ahead := line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]
		var side := Vector3(-ahead.z, 0, ahead.x).normalized()
		if i > 0:
			along += line[i].distance_to(line[i - 1])
		for s: float in [-1.0, 1.0]:
			st.set_uv(Vector2(s * 0.5 + 0.5, along / 9.0))
			st.set_normal(Vector3.UP)
			st.add_vertex(line[i] + side * half * s - Vector3.UP * 0.55)
	for i in line.size() - 1:
		var a := i * 2
		for idx in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			st.add_index(idx)
	var m := MeshInstance3D.new()
	m.mesh = st.commit()
	m.material_override = Shapes.water(Vector2(0.0, -0.35), Color("#4d5a52"), Color("#c9d2cb"))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
