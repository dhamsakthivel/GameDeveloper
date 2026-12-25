class_name FireView
extends Node3D
## Flames, sparks, smoke, light and sound for one burning fire.

var source: Dictionary
var _light := OmniLight3D.new()
var _bounce := OmniLight3D.new()
var _time := randf() * 10.0
var _flames := CPUParticles3D.new()


static func make(fire: Dictionary, at: Vector3, sound: AudioStream) -> FireView:
	var f := FireView.new()
	f.source = fire
	f.position = at
	f._build(sound)
	return f


func _build(sound: AudioStream) -> void:
	var log_mat := Shapes.grainy(Color("#2e241d"))
	for i in 4:
		Shapes.tube(self, 0.055, 0.04, 0.75, log_mat, Vector3(0, 0.12, 0), Vector3(72, i * 45, 0), 7)
	Shapes.ball(self, 0.2, Shapes.glowing(Color("#ff5a1c"), 2.2), Vector3(0, 0.03, 0), Vector3(1, 0.35, 1))
	_light.position = Vector3(0, 0.75, 0)
	_light.light_color = Color("#ff9a4d")
	_light.omni_range = 9.5
	_light.omni_attenuation = 1.1
	add_child(_light)
	# A dim light higher up stands in for the glow coming back off nearby walls.
	_bounce.position = Vector3(0, 2.7, 0)
	_bounce.light_color = Color("#ff8a45")
	_bounce.light_specular = 0.0
	_bounce.omni_range = 9.0
	add_child(_bounce)
	_particles(_flames, 34, 0.75, 0.34, Color(1.0, 0.45, 0.12, 0.55), true, 1.0)
	_particles(CPUParticles3D.new(), 12, 1.6, 0.03, Color(1.0, 0.7, 0.3, 1.0), true, 1.9)
	_particles(CPUParticles3D.new(), 12, 3.0, 0.8, Color(0.5, 0.5, 0.5, 0.05), false, 0.9)
	var crackle := AudioStreamPlayer3D.new()
	crackle.stream = sound
	crackle.unit_size = 3.0
	crackle.max_distance = 26.0
	crackle.autoplay = true
	add_child(crackle)


func _particles(p: CPUParticles3D, amount: int, life: float, size: float, color: Color, additive: bool, rise: float) -> void:
	p.amount = amount
	p.lifetime = life
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.direction = Vector3.UP
	p.spread = 12
	p.gravity = Vector3(0, 0.6, 0)
	p.initial_velocity_min = rise * 0.5
	p.initial_velocity_max = rise
	p.position.y = 0.15
	var shrink := Curve.new()
	shrink.add_point(Vector2(0, 0.7))
	shrink.add_point(Vector2(0.25, 1.0))
	shrink.add_point(Vector2(1, 0.1 if additive else 2.0))
	shrink.max_value = 2.0
	p.scale_amount_curve = shrink
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 0.6, 0.4, 0))
	p.color_ramp = fade
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	quad.material = Ambience.soft_dot(color, additive)
	p.mesh = quad
	add_child(p)


func _process(delta: float) -> void:
	_time += delta
	var strength := clampf(source.minutes / 40.0, 0.35, 1.0)
	_light.light_energy = (2.6 + sin(_time * 11.0) * 0.25 + sin(_time * 23.7) * 0.2) * strength
	_bounce.light_energy = 0.7 * strength
	_flames.scale = Vector3.ONE * lerpf(0.55, 1.0, strength)
