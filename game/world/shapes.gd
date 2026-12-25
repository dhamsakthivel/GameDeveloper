class_name Shapes
extends RefCounted
## Small procedural mesh and material helpers, so the prototype ships without art files.

static var _grain: ImageTexture


static func grain() -> ImageTexture:
	if _grain == null:
		var n := FastNoiseLite.new()
		n.seed = 5
		n.frequency = 0.035
		n.fractal_octaves = 5
		var img := n.get_seamless_image(256, 256)
		img.convert(Image.FORMAT_RGB8)
		# Lift the noise so it only shades the colour underneath.
		for y in 256:
			for x in 256:
				var v := 0.68 + img.get_pixel(x, y).r * 0.5
				img.set_pixel(x, y, Color(minf(v, 1), minf(v, 1), minf(v, 1)))
		img.generate_mipmaps()
		_grain = ImageTexture.create_from_image(img)
	return _grain


static func grainy(color: Color, roughness := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = grain()
	m.roughness = roughness
	return m


static func plain(color: Color, roughness := 0.8, metallic := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m


static func glowing(color: Color, energy := 2.0) -> StandardMaterial3D:
	var m := plain(color)
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m


static func water(flow: Vector2, deep: Color, foam: Color) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec2 flow;
uniform vec4 deep : source_color;
uniform vec4 foam : source_color;
void fragment() {
	float a = texture(grain, UV * vec2(1.4, 0.7) + flow * TIME).r;
	float b = texture(grain, UV * vec2(3.1, 1.3) + flow * TIME * 1.6 + 0.37).r;
	float ridge = smoothstep(1.62, 1.86, a + b);
	float edge = smoothstep(0.62, 1.0, abs(UV.x * 2.0 - 1.0)) * 0.35;
	ALBEDO = mix(deep.rgb * (0.6 + 0.5 * a), foam.rgb, clamp(ridge * 0.7 + edge * b, 0.0, 1.0));
	ROUGHNESS = 0.18 + ridge * 0.5;
	SPECULAR = 0.5;
	ALPHA = 0.93;
}
"""
	var m := ShaderMaterial.new()
	m.shader = shader
	m.set_shader_parameter("grain", grain())
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("deep", deep)
	m.set_shader_parameter("foam", foam)
	return m


static func add(parent: Node3D, mesh: Mesh, material: Material, at := Vector3.ZERO, turn := Vector3.ZERO, scaled := Vector3.ONE) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = material
	m.position = at
	m.rotation_degrees = turn
	m.scale = scaled
	parent.add_child(m)
	return m


static func box(parent: Node3D, size: Vector3, material: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return add(parent, b, material, at, turn)


static func tube(parent: Node3D, bottom: float, top: float, height: float, material: Material, at := Vector3.ZERO, turn := Vector3.ZERO, sides := 9) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = bottom
	c.top_radius = top
	c.height = height
	c.radial_segments = sides
	c.rings = 1
	return add(parent, c, material, at, turn)


static func ball(parent: Node3D, radius: float, material: Material, at := Vector3.ZERO, scaled := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = radius
	s.height = radius * 2.0
	s.radial_segments = 14
	s.rings = 8
	return add(parent, s, material, at, Vector3.ZERO, scaled)


## A lumpy, flat-shaded rock.
static func rock(seed_value: int, detail := 10) -> ArrayMesh:
	var n := FastNoiseLite.new()
	n.seed = seed_value
	n.frequency = 0.75
	var sphere := SphereMesh.new()
	sphere.radius = 1.0
	sphere.height = 2.0
	sphere.radial_segments = detail
	sphere.rings = int(detail / 2.0)
	var src := sphere.get_mesh_arrays()
	var pts: PackedVector3Array = src[Mesh.ARRAY_VERTEX]
	var idx: PackedInt32Array = src[Mesh.ARRAY_INDEX]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for i in idx:
		var p := pts[i]
		var moved := p * (1.0 + n.get_noise_3dv(p * 1.3) * 0.75)
		st.set_uv(Vector2(moved.x + moved.y * 0.5, moved.z + moved.y * 0.5) * 0.6)
		st.add_vertex(moved)
	st.generate_normals()
	return st.commit()


## A cedar: trunk plus drooping tiers, in one mesh with vertex colours for cheap instancing.
static func cedar(seed_value: int, sides := 9, tiers := 7) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	_ring_cone(st, rng, sides, 0.34, 0.05, 0.0 - 0.8, 11.0, Color("#3f3127"), 0.0)
	for t in tiers:
		var f := t / float(tiers - 1)
		var y := lerpf(3.4, 10.2, f)
		var radius := lerpf(2.9, 0.65, pow(f, 0.85)) * rng.randf_range(0.88, 1.1)
		var green := Color("#22362a").lerp(Color("#3d5538"), f * 0.7 + rng.randf() * 0.2)
		_ring_cone(st, rng, sides + 2, radius, 0.04, y, lerpf(2.5, 1.7, f) * 7.0 / tiers, green, 0.32, sides > 6)
	st.generate_normals()
	return st.commit()


static func _ring_cone(st: SurfaceTool, rng: RandomNumberGenerator, sides: int, r0: float, r1: float, y: float, h: float, color: Color, ragged: float, underside := false) -> void:
	var low: Array[Vector3] = []
	var high: Array[Vector3] = []
	var spin := rng.randf() * TAU
	for s in sides:
		var a := spin + TAU * s / sides
		var r := r0 * (1.0 + rng.randf_range(-ragged, ragged))
		low.append(Vector3(cos(a) * r, y - rng.randf() * ragged * 1.6, sin(a) * r))
		high.append(Vector3(cos(a) * r1, y + h, sin(a) * r1))
	var centre := Vector3(0, y + h * 0.22, 0)
	for s in sides:
		var e := (s + 1) % sides
		var tone := color * rng.randf_range(0.82, 1.15)
		tone.a = 1.0
		for v: Vector3 in [low[s], high[s], low[e], low[e], high[s], high[e]]:
			st.set_color(tone if v.y < y + h * 0.5 else tone.lightened(0.05))
			st.add_vertex(v)
		if underside: # Underside, so the tiers are solid from below.
			for v: Vector3 in [low[e], centre, low[s]]:
				st.set_color(color.darkened(0.45))
				st.add_vertex(v)


static func fern(seed_value: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := TAU * k / 7.0 + rng.randf() * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x) * 0.09
		var reach := rng.randf_range(0.45, 0.8)
		var mid := out * reach * 0.55 + Vector3.UP * rng.randf_range(0.3, 0.5)
		var tip := out * reach + Vector3.UP * rng.randf_range(0.08, 0.25)
		var green := Color("#48603a").lerp(Color("#6d6b3c"), rng.randf() * 0.6)
		for v: Vector3 in [Vector3.ZERO, mid - side, mid + side, mid - side, tip, mid + side]:
			st.set_color(green.darkened(0.35) if v == Vector3.ZERO else green)
			st.set_normal((Vector3.UP + out * 0.3).normalized())
			st.add_vertex(v)
	return st.commit()
