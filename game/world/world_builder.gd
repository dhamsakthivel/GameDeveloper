class_name WorldBuilder
extends Node3D
## Places structures, props and forest from the pack layout. Structure types are
## generic (vehicle, cave, camp, spring...) so another mountain can reuse them.

var data: PackData
var terrain: Terrain
var props: Dictionary = {} ## key -> Node3D
var vehicle: Dictionary = {}
var people: Dictionary = {}
var slide_rocks: Array[Node3D] = []
var hearth := Vector2.ZERO
var shelter_mouth := Vector3.ZERO ## Just outside the cave, where rain can fall.
var shelter_wall: StandardMaterial3D ## Glows faintly when a fire is lit inside.
var distant: Array[StandardMaterial3D] = [] ## Dimmed at night by the ambience.
var camp_fire := Vector2.ZERO
var trample_zones: Array[Dictionary] = [] ## { person, at: Vector2, radius }
var _rng := RandomNumberGenerator.new()
var _clear: Array[Vector3] = [] ## x, z, radius kept free of trees
var _bark := Shapes.grainy(Color("#4b3c31"))
var _rock := Shapes.grainy(Color("#70726c"), 0.8)


func build(pack: PackData, ground: Terrain) -> void:
	data = pack
	terrain = ground
	_rng.seed = int(data.layout.seed)
	_rock.vertex_color_use_as_albedo = false
	for s in data.layout.structures:
		var holder := Node3D.new()
		holder.position = on_ground(s.at[0], s.at[1])
		holder.rotation_degrees.y = s.get("yaw_deg", 0)
		add_child(holder)
		match s.type:
			"vehicle": _vehicle(holder, s)
			"landslide": _landslide(holder, s)
			"cave": _cave(holder, s)
			"camp": _camp(holder, s)
			"spring": _spring(holder, s)
			"vista": _vista(holder)
			"marker": _marker(holder)
			_: push_error("layout.json: unknown structure type '%s'" % s.type)
	for i in data.layout.props.size():
		_prop(data.layout.props[i], "prop_%d" % i)
	_forest()
	_ridges()


func on_ground(x: float, z: float) -> Vector3:
	return Vector3(x, terrain.height_at(x, z), z)


func remove_prop(key: String) -> void:
	if props.has(key):
		props[key].queue_free()
		props.erase(key)


# --- Structures --------------------------------------------------------------

## A vehicle with a cabin the player can sit in. It faces -Z.
func _vehicle(n: Node3D, s: Dictionary) -> void:
	_clear.append(Vector3(s.at[0], s.at[1], 8))
	var paint := Shapes.plain(Color("#4d6653"), 0.42)
	var dark := Shapes.plain(Color("#23262a"), 0.7)
	var trim := Shapes.grainy(Color("#3a3530"), 0.9)
	var glass := Shapes.plain(Color(0.6, 0.72, 0.75, 0.13), 0.05)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Body: floor, bonnet, lower sides, rear, roof on pillars.
	Shapes.box(n, Vector3(1.7, 0.12, 3.9), dark, Vector3(0, 0.5, 0))
	Shapes.box(n, Vector3(1.5, 0.5, 1.25), paint, Vector3(0, 0.86, -1.6))
	Shapes.box(n, Vector3(1.34, 0.07, 1.15), paint, Vector3(0, 1.14, -1.62))
	Shapes.box(n, Vector3(1.62, 0.16, 0.14), dark, Vector3(0, 0.6, -2.3))
	for x: float in [-0.82, 0.82]:
		Shapes.box(n, Vector3(0.07, 0.58, 2.75), paint, Vector3(x, 0.82, 0.55))
		Shapes.box(n, Vector3(0.24, 0.1, 0.95), paint, Vector3(x * 1.02, 0.98, -1.55))
		for z: float in [-0.85, 0.45, 1.88]:
			var lean := 14.0 if z < 0 else 0.0
			Shapes.box(n, Vector3(0.06, 0.82, 0.06), paint, Vector3(x, 1.48, z + (0.1 if z < 0 else 0.0)), Vector3(lean, 0, 0))
		Shapes.box(n, Vector3(0.02, 0.7, 1.2), glass, Vector3(x, 1.46, -0.12))
		for z: float in [-1.5, 1.25]:
			Shapes.tube(n, 0.39, 0.39, 0.24, dark, Vector3(x * 0.98, 0.39, z), Vector3(0, 0, 90), 18)
			Shapes.tube(n, 0.18, 0.18, 0.26, Shapes.plain(Color("#8d8f8a"), 0.5, 0.4), Vector3(x * 0.98, 0.39, z), Vector3(0, 0, 90), 12)
	Shapes.box(n, Vector3(1.68, 0.07, 2.85), paint, Vector3(0, 1.9, 0.6))
	Shapes.box(n, Vector3(1.6, 0.04, 2.7), trim, Vector3(0, 1.85, 0.6))
	Shapes.box(n, Vector3(1.64, 0.6, 0.07), paint, Vector3(0, 0.82, 1.9))
	Shapes.box(n, Vector3(1.55, 0.72, 0.02), glass, Vector3(0, 1.47, -0.75), Vector3(14, 0, 0))
	Shapes.tube(n, 0.33, 0.33, 0.2, dark, Vector3(0, 1.0, 2.05), Vector3(90, 0, 0), 18)
	# Cabin.
	Shapes.box(n, Vector3(1.56, 0.26, 0.34), trim, Vector3(0, 1.04, -0.72))
	Shapes.box(n, Vector3(0.46, 0.18, 0.02), Shapes.grainy(Color("#5a4c3e"), 0.8), Vector3(0.45, 1.03, -0.54))
	Shapes.box(n, Vector3(0.08, 0.02, 0.03), Shapes.plain(Color("#b9b5a5"), 0.4, 0.6), Vector3(0.45, 1.09, -0.53))
	for x: float in [-0.4, 0.4]:
		Shapes.box(n, Vector3(0.55, 0.14, 0.55), trim, Vector3(x, 0.78, 0.12))
		Shapes.box(n, Vector3(0.55, 0.62, 0.12), trim, Vector3(x, 1.08, 0.42), Vector3(-10, 0, 0))
	var wheel := TorusMesh.new()
	wheel.inner_radius = 0.17
	wheel.outer_radius = 0.2
	Shapes.add(n, wheel, dark, Vector3(-0.4, 1.12, -0.42), Vector3(65, 0, 0))
	var dial := Shapes.glowing(Color("#7d5a26"), 0.7)
	Shapes.box(n, Vector3(0.24, 0.07, 0.02), dial, Vector3(0.02, 1.08, -0.54))
	Shapes.box(n, Vector3(0.2, 0.08, 0.02), dial, Vector3(-0.4, 1.12, -0.54))
	# Phone in a holder, map frozen.
	var phone := Shapes.glowing(Color("#5c7f8c"), 0.5)
	Shapes.box(n, Vector3(0.09, 0.16, 0.015), dark, Vector3(0.19, 1.25, -0.6), Vector3(-15, 0, 0))
	Shapes.box(n, Vector3(0.078, 0.14, 0.004), phone, Vector3(0.19, 1.25, -0.59), Vector3(-15, 0, 0))
	# Kit in the back.
	Shapes.box(n, Vector3(0.6, 0.32, 0.4), Shapes.grainy(Color("#8a3b2c"), 0.6), Vector3(-0.35, 0.74, 1.4))
	Shapes.box(n, Vector3(0.5, 0.28, 0.4), Shapes.plain(Color("#9fc0cc"), 0.3), Vector3(0.4, 0.72, 1.4))
	var lamps: Array[Light3D] = []
	var lamp_mat := Shapes.glowing(Color("#fff0c8"), 3.0)
	for x: float in [-0.5, 0.5]:
		Shapes.tube(n, 0.11, 0.11, 0.05, lamp_mat, Vector3(x, 0.92, -2.24), Vector3(90, 0, 0), 14)
		var beam := SpotLight3D.new()
		beam.position = Vector3(x, 0.92, -2.35)
		beam.rotation_degrees.x = -5
		beam.spot_range = 34
		beam.spot_angle = 27
		beam.light_energy = 5.0
		beam.light_color = Color("#ffe9bd")
		n.add_child(beam)
		lamps.append(beam)
	var cabin := OmniLight3D.new()
	cabin.position = Vector3(0, 1.6, -0.2)
	cabin.omni_range = 2.2
	cabin.light_energy = 0.35
	cabin.light_color = Color("#ffcf8f")
	n.add_child(cabin)
	lamps.append(cabin)
	_solid(n, Vector3(1.9, 2.0, 4.4), Vector3(0, 1.0, -0.1))
	Interactable.make(n, "glovebox", "", "Open the glovebox", Vector3(0.5, 0.24, 0.12), Vector3(0.45, 1.04, -0.5))
	Interactable.make(n, "radio", "", "Try the radio", Vector3(0.28, 0.13, 0.12), Vector3(0.02, 1.08, -0.5))
	Interactable.make(n, "phone", "", "Check the phone", Vector3(0.12, 0.2, 0.1), Vector3(0.19, 1.27, -0.55))
	Interactable.make(n, "door", s.place, "Get out", Vector3(0.1, 0.8, 1.2), Vector3(-0.84, 1.15, -0.1))
	Interactable.make(n, "vehicle", s.place, "The " + data.places[s.place].name.trim_prefix("The "), Vector3(2.1, 2.0, 4.4), Vector3(0, 1.0, -0.1))
	vehicle = { "node": n, "seat": n.to_global(Vector3(-0.4, 1.42, 0.12)), "lamps": lamps, "glow": [lamp_mat, dial, phone] }


func vehicle_power(on: bool) -> void:
	for lamp in vehicle.lamps:
		lamp.visible = on
	for mat in vehicle.glow:
		mat.emission_enabled = on


func _landslide(n: Node3D, s: Dictionary) -> void:
	_clear.append(Vector3(s.at[0], s.at[1], s.radius + 3))
	var mud := Shapes.grainy(Color("#5b4a39"), 0.7)
	for i in 34:
		var a := _rng.randf() * TAU
		var r: float = sqrt(_rng.randf()) * s.radius
		var size: float = _rng.randf_range(0.5, 2.1) * (1.25 - r / (s.radius * 1.6))
		var x: float = s.at[0] + cos(a) * r
		var z: float = s.at[1] + sin(a) * r * 0.6
		var m := Shapes.add(self, Shapes.rock(i, 9), mud if i % 3 else _rock, on_ground(x, z) + Vector3.UP * size * 0.3, Vector3(_rng.randf() * 90, _rng.randf() * 360, 0), Vector3(size, size * 0.8, size))
		slide_rocks.append(m)
	for i in 3: # Fallen trees in the slide.
		var trunk := Shapes.tube(self, 0.28, 0.14, 9, _bark, on_ground(s.at[0] - 4 + i * 4, s.at[1] - 1 + i) + Vector3.UP * (1.2 + i * 0.3), Vector3(78, 40 + i * 55, 0))
		slide_rocks.append(trunk)
	_solid(n, Vector3(s.radius * 1.9, 5, s.radius * 1.1), Vector3(0, 2, 0))


## Hides the slide until the road breaks. `amount` runs 0 to 1.
func slide_to(amount: float) -> void:
	for i in slide_rocks.size():
		var rock := slide_rocks[i]
		if not rock.has_meta("rest"):
			rock.set_meta("rest", rock.position)
		var t := clampf(amount * 1.7 - (i % 9) * 0.08, 0.0, 1.0)
		rock.visible = t > 0.0
		rock.position = rock.get_meta("rest") + Vector3(-13, 15, 0) * (1.0 - t * t)


## An overhang of boulders, open on its local -Z side.
func _cave(n: Node3D, s: Dictionary) -> void:
	_clear.append(Vector3(s.at[0], s.at[1], 12))
	var inside := Shapes.grainy(Color("#5d5c57"), 0.85)
	inside.emission_enabled = true
	inside.emission = Color("#c4622a")
	inside.emission_energy_multiplier = 0.0
	shelter_wall = inside
	for i in 11:
		var a := lerpf(-0.18, PI + 0.18, i / 10.0)
		var at := Vector3(cos(a) * 5.2, 1.2 + _rng.randf() * 0.5, sin(a) * 4.8)
		var size := Vector3(_rng.randf_range(1.7, 2.3), _rng.randf_range(2.5, 3.2), _rng.randf_range(1.6, 2.1))
		_boulder(n, 40 + i, at, size, inside)
	# A second, offset row outside closes the gaps between the first.
	for i in 10:
		var a := lerpf(-0.05, PI + 0.05, i / 9.0)
		_boulder(n, 140 + i, Vector3(cos(a) * 6.9, 1.9, sin(a) * 6.5), Vector3(2.5, 4.2, 2.3), inside)
	shelter_mouth = n.to_global(Vector3(0, 8.5, -14.5))
	# Three overlapping roof slabs and a brow over the mouth.
	_boulder(n, 60, Vector3(0, 4.7, 1.0), Vector3(6.6, 1.5, 5.6), inside)
	_boulder(n, 61, Vector3(-3.6, 5.5, 2.2), Vector3(4.2, 2.2, 4.4), inside)
	_boulder(n, 62, Vector3(3.8, 5.3, 2.6), Vector3(4.0, 2.0, 4.0), inside)
	_boulder(n, 63, Vector3(0.6, 7.0, 3.4), Vector3(5.0, 2.4, 4.0), inside)
	var ring := Vector3(0.6, 0.0, 1.9)
	for i in 8:
		var a := TAU * i / 8.0
		Shapes.add(n, Shapes.rock(70 + i, 7), _rock, ring + Vector3(cos(a) * 0.55, 0.08, sin(a) * 0.55), Vector3(0, i * 50, 0), Vector3.ONE * 0.17)
	Shapes.tube(n, 0.42, 0.42, 0.03, Shapes.plain(Color("#1b1917")), ring + Vector3.UP * 0.03)
	var bed := Shapes.grainy(Color("#6d6440"))
	Shapes.box(n, Vector3(0.95, 0.12, 2.0), bed, Vector3(-2.2, 0.08, 1.5), Vector3(0, 12, 0))
	Interactable.make(n, "hearth", s.place, "The hearth", Vector3(1.3, 0.7, 1.3), ring + Vector3.UP * 0.3)
	Interactable.make(n, "shelter", s.place, "Rest here", Vector3(1.1, 0.5, 2.1), Vector3(-2.2, 0.2, 1.5))
	var at_world := n.to_global(ring)
	hearth = Vector2(at_world.x, at_world.z)


func _camp(n: Node3D, s: Dictionary) -> void:
	_clear.append(Vector3(s.at[0], s.at[1], 8))
	var person: Dictionary = data.people[s.person]
	# A dry-stone wall, a lean-to, bedding and a ring of stones.
	for i in 16:
		var layer := i / 8
		Shapes.add(n, Shapes.rock(90 + i, 8), _rock, Vector3(-2.1 + (i % 8) * 0.6 + layer * 0.2, 0.22 + layer * 0.4, 2.1), Vector3(0, i * 37, 0), Vector3(0.42, 0.28, 0.34))
	_solid(n, Vector3(5.0, 1.0, 0.8), Vector3(0, 0.5, 2.1))
	var cloth := Shapes.grainy(Color("#7c6a4c"))
	cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
	Shapes.box(n, Vector3(3.0, 0.04, 2.3), cloth, Vector3(1.9, 1.35, 1.4), Vector3(-24, 0, 0))
	for x: float in [0.5, 3.3]:
		Shapes.tube(n, 0.05, 0.04, 1.8, _bark, Vector3(x, 0.9, 0.45))
	Shapes.box(n, Vector3(0.95, 0.14, 1.9), Shapes.grainy(Color(person.get("wrap", "#a9762f"))), Vector3(2.2, 0.1, 1.0), Vector3(0, 80, 0))
	var ring := Vector3(-0.4, 0, 0.9)
	for i in 8:
		var a := TAU * i / 8.0
		Shapes.add(n, Shapes.rock(120 + i, 7), _rock, ring + Vector3(cos(a) * 0.5, 0.06, sin(a) * 0.5), Vector3(0, i * 40, 0), Vector3.ONE * 0.15)
	var ring_world := n.to_global(ring)
	camp_fire = Vector2(ring_world.x, ring_world.z)
	var bed_world := n.to_global(Vector3(2.2, 0, 1.0))
	trample_zones.append({ "person": s.person, "at": Vector2(bed_world.x, bed_world.z), "radius": 0.95 })
	trample_zones.append({ "person": s.person, "at": camp_fire, "radius": 0.5 })
	var who := Node3D.new()
	who.position = Vector3(-1.7, 0, 0.7)
	n.add_child(who)
	_figure(who, person)
	Interactable.make(who, "person", s.person, person.name, Vector3(0.8, 1.8, 0.8), Vector3(0, 0.9, 0))
	_solid(who, Vector3(0.5, 1.7, 0.5), Vector3(0, 0.85, 0))
	people[s.person] = who


## A modest wrapped figure facing -Z.
func _figure(n: Node3D, person: Dictionary) -> void:
	var coat := Shapes.grainy(Color(person.get("coat", "#5b3a32")))
	var wrap := Shapes.grainy(Color(person.get("wrap", "#a9762f")))
	var skin := Shapes.plain(Color("#8f6248"), 0.75)
	var dark := Shapes.plain(Color("#2a2320"))
	Shapes.tube(n, 0.36, 0.2, 1.15, coat, Vector3(0, 0.68, 0), Vector3.ZERO, 12)
	Shapes.tube(n, 0.3, 0.13, 0.42, wrap, Vector3(0, 1.26, 0), Vector3.ZERO, 12)
	Shapes.tube(n, 0.2, 0.2, 0.09, wrap, Vector3(0, 1.44, 0), Vector3(6, 0, 4), 12)
	Shapes.ball(n, 0.125, skin, Vector3(0, 1.58, -0.01), Vector3(0.92, 1.12, 1.0))
	Shapes.ball(n, 0.028, skin, Vector3(0, 1.565, -0.135))
	for x: float in [-0.045, 0.045]:
		Shapes.ball(n, 0.013, dark, Vector3(x, 1.6, -0.118))
		Shapes.box(n, Vector3(0.13, 0.1, 0.26), dark, Vector3(x * 2.4, 0.06, -0.06))
	Shapes.tube(n, 0.15, 0.12, 0.13, Shapes.grainy(Color("#6b675c")), Vector3(0, 1.7, 0.012), Vector3(5, 0, 0), 12)
	for x: float in [-1.0, 1.0]:
		Shapes.tube(n, 0.075, 0.09, 0.6, coat, Vector3(x * 0.25, 1.05, -0.08), Vector3(22, 0, x * 14), 8)
		Shapes.ball(n, 0.05, skin, Vector3(x * 0.3, 0.76, -0.2))


func _spring(n: Node3D, s: Dictionary) -> void:
	_clear.append(Vector3(s.at[0], s.at[1], 6))
	var moss := Shapes.grainy(Color("#56663f"))
	_boulder(n, 200, Vector3(0, 0.9, 1.6), Vector3(2.4, 2.0, 1.3), _rock)
	_boulder(n, 201, Vector3(-1.9, 0.4, 1.0), Vector3(1.2, 1.1, 1.2), moss)
	_boulder(n, 202, Vector3(1.9, 0.3, 0.9), Vector3(1.1, 0.9, 1.1), moss)
	Shapes.tube(n, 1.0, 1.05, 0.12, Shapes.water(Vector2(0.03, 0.05), Color("#6f9a96"), Color("#dbe8e3")), Vector3(0, 0.12, 0.1), Vector3.ZERO, 20)
	Shapes.box(n, Vector3(0.16, 0.95, 0.05), Shapes.water(Vector2(0, -0.8), Color("#a9c9c6"), Color("#f1f7f4")), Vector3(0, 0.6, 0.52), Vector3(-12, 0, 0))
	for i in 11:
		var a := lerpf(PI * 0.95, TAU * 1.03, i / 10.0)
		Shapes.add(n, Shapes.rock(210 + i, 7), moss if i % 2 else _rock, Vector3(cos(a) * 1.15, 0.1, 0.1 + sin(a) * 1.15), Vector3(0, i * 60, 0), Vector3.ONE * _rng.randf_range(0.2, 0.32))
	Interactable.make(n, "item", s.item, data.items[s.item].name, Vector3(2.4, 1.0, 2.2), Vector3(0, 0.4, 0.1))
	var trickle := AudioStreamPlayer3D.new()
	trickle.name = "Trickle"
	trickle.unit_size = 4.0
	trickle.max_distance = 30.0
	n.add_child(trickle)
	n.add_to_group("spring")


func _marker(n: Node3D) -> void:
	for i in 5: # A small cairn: the trail's own signpost.
		var size := 0.36 - i * 0.06
		Shapes.add(n, Shapes.rock(300 + i, 8), _rock, Vector3(0.02 * i, 0.12 + i * 0.2, 0), Vector3(0, i * 70, 0), Vector3(size, size * 0.5, size))


## Village lights and a valley floor, far below the trail's end.
func _vista(n: Node3D) -> void:
	_clear.append(Vector3(n.position.x, n.position.z - 8, 24))
	_boulder(n, 320, Vector3(-3.4, 0.2, -2.5), Vector3(1.6, 0.8, 1.2), _rock)
	var ground := Shapes.plain(Color("#39483c"), 1.0)
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(2600, 1500)
	ground.disable_fog = true
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	distant.append(ground)
	Shapes.add(n, floor_mesh, ground, Vector3(0, -150, -760))
	var woods: Array[Transform3D] = []
	for i in 1500:
		var at := n.position + Vector3(_rng.randf_range(-520, 560), -151, _rng.randf_range(-900, -230))
		if Vector2(at.x - n.position.x - 30, (at.z - n.position.z + 420) * 0.8).length() > 85.0:
			woods.append(Transform3D(Basis.from_scale(Vector3.ONE * _rng.randf_range(1.3, 2.6)), at))
	var valley_trees := _foliage()
	valley_trees.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	valley_trees.disable_fog = true
	distant.append(valley_trees)
	_scatter(Shapes.cedar(77, 5, 3), valley_trees, woods, false, 0.0, 0.0, 260.0)
	var warm := Shapes.glowing(Color("#ff9f45"), 1.3)
	warm.disable_fog = true
	var wall := Shapes.plain(Color("#8a8478"), 1.0)
	wall.disable_fog = true
	for i in 26:
		var at := Vector3(_rng.randfn(30, 30), -148, _rng.randfn(-420, 40))
		Shapes.box(n, Vector3(6, 5, 5), wall, at, Vector3(0, _rng.randf() * 90, 0))
		if i % 2 == 0:
			Shapes.box(n, Vector3(2.6, 2.4, 1.2), warm, at + Vector3(0, 1.0, 4.2))


func _boulder(n: Node3D, seed_value: int, at: Vector3, size: Vector3, mat: Material) -> void:
	var mesh := Shapes.rock(seed_value, 12)
	Shapes.add(n, mesh, mat, at, Vector3.ZERO, size)
	var points := mesh.create_convex_shape().points
	for i in points.size():
		points[i] = points[i] * size
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	var body := StaticBody3D.new()
	var holder := CollisionShape3D.new()
	holder.shape = shape
	body.position = at
	body.add_child(holder)
	n.add_child(body)


func _solid(n: Node3D, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.position = at
	body.add_child(shape)
	n.add_child(body)


# --- Items lying in the world -------------------------------------------------

func _prop(p: Dictionary, key: String) -> void:
	var item: Dictionary = data.items[p.item]
	var n := Node3D.new()
	n.position = on_ground(p.at[0], p.at[1])
	n.rotation_degrees.y = _rng.randf() * 360.0
	add_child(n)
	props[key] = n
	var label: String = item.get("world_name", item.name)
	var size := Vector3(1.3, 0.7, 1.3)
	match item.category:
		"fire":
			if item.fire == "tinder":
				Shapes.add(n, Shapes.rock(5, 8), Shapes.grainy(Color("#a8793f")), Vector3(0, 0.1, 0), Vector3.ZERO, Vector3(0.2, 0.12, 0.16))
				for i in 6:
					Shapes.box(n, Vector3(0.03, 0.02, 0.4), Shapes.grainy(Color("#c19a5d")), Vector3(0, 0.14 + i * 0.012, 0), Vector3(8, i * 31, 0))
				size = Vector3(0.8, 0.6, 0.8)
			else:
				var dry: bool = item.fire == "dry"
				var wood := Shapes.grainy(Color("#a39e92") if dry else Color("#3a2d24"), 0.95 if dry else 0.35)
				Shapes.tube(n, 0.11, 0.07, 1.9, wood, Vector3(0, 0.14, 0), Vector3(90, 0, 0), 8)
				Shapes.tube(n, 0.07, 0.04, 1.2, wood, Vector3(0.24, 0.12, 0.1), Vector3(90, 24, 0), 7)
				Shapes.tube(n, 0.035, 0.01, 0.6, wood, Vector3(-0.1, 0.36, -0.3), Vector3(25, 0, 30), 6)
				size = Vector3(1.2, 0.8, 2.0)
		"food", "danger":
			_berry_bush(n, item.category == "danger")
			size = Vector3(1.4, 1.3, 1.4)
		"scenery":
			_clear.append(Vector3(p.at[0], p.at[1], 2.4))
			var tree := Shapes.add(n, Shapes.cedar(8, 11), _foliage())
			tree.scale = Vector3(1.05, 1.05, 1.05)
			_solid(n, Vector3(0.6, 4, 0.6), Vector3(0, 2, 0))
			# One low branch within reach, so the choice to cut it is real.
			Shapes.tube(n, 0.05, 0.02, 1.5, _bark, Vector3(0.6, 1.35, 0), Vector3(0, 0, -72), 6)
			Shapes.add(n, Shapes.fern(3), _foliage(), Vector3(1.2, 1.25, 0), Vector3(0, 0, -30), Vector3.ONE * 1.1)
			size = Vector3(1.6, 2.4, 1.6)
		"trail craft":
			Shapes.tube(n, 0.025, 0.03, 1.5, Shapes.grainy(Color("#b08a5b")), Vector3(0, 0.62, 0), Vector3(0, 0, 32), 8)
			Shapes.add(n, Shapes.rock(9, 9), _rock, Vector3(0.35, 0.15, 0), Vector3.ZERO, Vector3(0.45, 0.4, 0.4))
			size = Vector3(1.2, 1.4, 0.9)
		"water":
			size = Vector3(9.5, 5.6, 9.5)
		_:
			Shapes.box(n, Vector3(0.3, 0.2, 0.3), _rock, Vector3(0, 0.1, 0))
	var it := Interactable.make(n, "item", p.item, label, size, Vector3(0, size.y * 0.5, 0))
	it.key = key


func _berry_bush(n: Node3D, lookalike: bool) -> void:
	var leaf := Shapes.plain(Color("#2f5a3c") if lookalike else Color("#58683a"), 0.25 if lookalike else 0.95)
	leaf.cull_mode = BaseMaterial3D.CULL_DISABLED
	var berry := Shapes.plain(Color("#d3202a") if lookalike else Color("#7c1f2b"), 0.12 if lookalike else 0.8)
	for i in 46:
		var a := _rng.randf() * TAU
		var r := _rng.randf_range(0.1, 0.62)
		var y := _rng.randf_range(0.2, 1.05) * (1.15 - r * 0.6)
		Shapes.box(n, Vector3(0.26, 0.012, 0.14), leaf, Vector3(cos(a) * r, y, sin(a) * r), Vector3(_rng.randf_range(-35, 35), rad_to_deg(-a), _rng.randf_range(-35, 15)))
	for i in 9:
		var a := TAU * i / 9.0
		var at := Vector3(cos(a) * 0.62, _rng.randf_range(0.45, 0.95), sin(a) * 0.62)
		for k in (1 if lookalike else 5): # Single stalks against loose bunches.
			Shapes.ball(n, 0.045 if lookalike else 0.03, berry, at + Vector3(_rng.randf(), _rng.randf(), _rng.randf()) * (0.0 if lookalike else 0.11))


# --- Forest and horizon --------------------------------------------------------

func _foliage() -> StandardMaterial3D:
	var m := Shapes.plain(Color.WHITE, 0.95)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _is_clear(x: float, z: float) -> bool:
	for c in _clear:
		if Vector2(x - c.x, z - c.y).length_squared() < c.z * c.z:
			return false
	return true


func _forest() -> void:
	var b: Dictionary = data.layout.bounds
	var trees: Array[Transform3D] = []
	var ferns: Array[Transform3D] = []
	var stones: Array[Transform3D] = []
	var trunks := StaticBody3D.new()
	add_child(trunks)
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.38
	trunk_shape.height = 5.0
	var spacing := 5.2
	var z: float = b.min_z + 40.0
	while z < b.max_z:
		var x: float = b.min_x
		while x < b.max_x:
			var px := x + _rng.randf_range(-2.3, 2.3)
			var pz := z + _rng.randf_range(-2.3, 2.3)
			x += spacing
			var path := terrain.path_distance(px, pz)
			if path < 1.6 or not _is_clear(px, pz) or pz < data.layout.edge_drop.z + 4.0:
				continue
			var river := terrain.river_distance(px, pz)
			if river < data.layout.water.half_width + 5.0:
				continue
			# Thin the far hillsides: they only need to read as forest.
			if path > 90.0 and _rng.randf() < 0.45:
				continue
			var at := on_ground(px, pz)
			var s := _rng.randf_range(0.8, 1.75)
			trees.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * _rng.randf_range(0.95, 1.3), s)), at))
			if path < 30.0:
				var c := CollisionShape3D.new()
				c.shape = trunk_shape
				c.position = at + Vector3.UP * 2.0
				trunks.add_child(c)
		z += spacing
	for path_id in data.layout.paths:
		var line := Terrain._resample(terrain.path_points(path_id.id), 1.1)
		for p in line:
			for k in 3:
				var off := _rng.randf_range(1.6, 13.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
				var fx := p.x + off
				var fz := p.z + _rng.randf_range(-2, 2)
				if terrain.path_distance(fx, fz) < 0.35 or terrain.river_distance(fx, fz) < 9.0 or not _is_clear(fx, fz):
					continue
				var s := _rng.randf_range(0.6, 1.5)
				ferns.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3.ONE * s), on_ground(fx, fz)))
	for p in Terrain._resample(terrain._river, 2.0):
		for side: float in [-1.0, 1.0]:
			for k in 2:
				var rx: float = p.x + side * _rng.randf_range(4.5, 11.0)
				var rz := p.z + _rng.randf_range(-2, 2)
				var s := _rng.randf_range(0.2, 1.0)
				if terrain.path_distance(rx, rz) > 1.5:
					stones.append(Transform3D(Basis(Vector3.UP, _rng.randf() * TAU).scaled(Vector3(s, s * 0.65, s)), on_ground(rx, rz)))
	var foliage := _foliage()
	for v in 3:
		var part: Array[Transform3D] = []
		for i in range(v, trees.size(), 3):
			part.append(trees[i])
		# Full trees nearby, a much simpler shape beyond them.
		_scatter(Shapes.cedar(20 + v), foliage, part, true, 0.0, 70.0)
		_scatter(Shapes.cedar(20 + v, 5, 4), foliage, part, false, 70.0, 700.0)
	_scatter(Shapes.fern(1), foliage, ferns, false, 0.0, 55.0)
	_scatter(Shapes.rock(500, 9), _rock, stones, false, 0.0, 160.0)


## Instances are split into chunks so off-screen forest is not drawn.
func _scatter(mesh: Mesh, mat: Material, at: Array[Transform3D], shadows: bool, from: float, to: float, chunk := 32.0) -> void:
	var chunks := {}
	for t in at:
		var id := Vector2i(floori(t.origin.x / chunk), floori(t.origin.z / chunk))
		if not chunks.has(id):
			chunks[id] = []
		chunks[id].append(t)
	for id in chunks:
		var list: Array = chunks[id]
		var origin := Vector3(id.x * chunk + chunk * 0.5, 0, id.y * chunk + chunk * 0.5)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.instance_count = list.size()
		for i in list.size():
			var t: Transform3D = list[i]
			t.origin -= origin
			mm.set_instance_transform(i, t)
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = mat
		node.position = origin
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.visibility_range_begin = from
		node.visibility_range_end = to
		add_child(node)


## Two layers of distant mountains, always slightly lost in the air.
func _ridges() -> void:
	var noise := FastNoiseLite.new()
	noise.seed = int(data.layout.seed) + 1
	noise.frequency = 0.9
	noise.fractal_octaves = 5
	for layer in 2:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var radius := 1150.0 + layer * 700.0
		var steps := 220
		for i in steps + 1:
			var a := TAU * i / steps
			var out := Vector3(cos(a), 0, sin(a))
			var peak := 60.0 + layer * 250.0 + noise.get_noise_2d(out.x * 3.0 + layer * 9.0, out.z * 3.0) * (330.0 + layer * 240.0)
			var snow := smoothstep(330.0, 470.0, peak) * 0.8
			st.set_color(Color("#33453f").lerp(Color("#5b6b75"), layer * 0.8))
			st.add_vertex(out * radius - Vector3.UP * 300.0)
			st.set_color(Color("#4a5a57").lerp(Color("#7d8d99"), layer * 0.8).lerp(Color("#dfe6ea"), snow))
			st.add_vertex(out * (radius + 160.0) + Vector3.UP * maxf(peak, 25.0))
		for i in steps:
			var v := i * 2
			for idx in [v, v + 1, v + 2, v + 2, v + 1, v + 3]:
				st.add_index(idx)
		var m := MeshInstance3D.new()
		m.mesh = st.commit()
		var mat := _foliage()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.disable_fog = true
		m.material_override = mat
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.position = Vector3(0, 0, -340)
		distant.append(mat)
		add_child(m)
