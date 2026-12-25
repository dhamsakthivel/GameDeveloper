class_name Ambience
extends Node3D
## Turns the climate into light, sky, fog, rain and sound around the player.

var session: Session
var terrain: Terrain
var player: Player
var bank := SoundBank.new()
var env := Environment.new()
var sun := DirectionalLight3D.new()
var rain_fall := CPUParticles3D.new()
var _sky := ShaderMaterial.new()
var _loops: Dictionary = {}
var _river := AudioStreamPlayer3D.new()
var _shots: Array[AudioStreamPlayer] = []
var _next_shot := 0
var shelter_mouth := Vector3.ZERO
var shelter_wall: StandardMaterial3D
var distant: Array[StandardMaterial3D] = []
var _bird_wait := 12.0
var listening := false


## A round, soft-edged billboard, used for smoke, breath, rain mist and sparks.
static func soft_dot(color: Color, additive := false) -> StandardMaterial3D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = tex
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if additive else BaseMaterial3D.BLEND_MODE_MIX
	return m


func setup(s: Session, t: Terrain, p: Player) -> void:
	session = s
	terrain = t
	player = p
	bank.build(s.data.root)
	_setup_sky()
	_setup_rain()
	for name in ["rain", "roof", "wind", "radio", "engine"]:
		var a := AudioStreamPlayer.new()
		a.stream = bank.sounds[name]
		a.volume_db = -80
		add_child(a)
		a.play()
		_loops[name] = a
	_river.stream = bank.sounds.river
	_river.unit_size = 14.0
	_river.max_distance = 190.0
	_river.volume_db = 5.0
	add_child(_river)
	_river.play()
	for i in 6:
		var shot := AudioStreamPlayer.new()
		add_child(shot)
		_shots.append(shot)


func play(name: String, db := 0.0, pitch := 1.0) -> void:
	var shot := _shots[_next_shot]
	_next_shot = (_next_shot + 1) % _shots.size()
	shot.stream = bank.sounds[name]
	shot.volume_db = db
	shot.pitch_scale = pitch
	shot.play()


func footstep(surface: String) -> void:
	play("step_" + surface, -9.0, randf_range(0.88, 1.12))


func _setup_sky() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type sky;
uniform vec3 top : source_color;
uniform vec3 horizon : source_color;
uniform float stars;
uniform float cloud;
void sky() {
	float h = clamp(EYEDIR.y, 0.0, 1.0);
	vec3 c = mix(horizon, top, pow(h, 0.55));
	vec2 p = EYEDIR.xz / max(EYEDIR.y, 0.05);
	float wave = sin(p.x * 1.7 + sin(p.y * 1.1)) * sin(p.y * 1.9 + sin(p.x * 0.7)) * 0.5 + 0.5;
	c = mix(c, horizon * 0.9, wave * cloud * smoothstep(0.02, 0.35, h));
	vec3 cell = floor(EYEDIR * 170.0);
	float r = fract(sin(dot(cell, vec3(12.98, 78.23, 37.71))) * 43758.5);
	c += vec3(0.8, 0.88, 1.0) * step(0.9975, r) * stars * smoothstep(0.05, 0.4, h);
	COLOR = c;
}
"""
	_sky.shader = shader
	var sky := Sky.new()
	sky.sky_material = _sky
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_sky_affect = 0.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)


func _setup_rain() -> void:
	var streak := QuadMesh.new()
	streak.size = Vector2(0.012, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.72, 0.8, 0.84, 0.3)
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	streak.material = mat
	rain_fall.mesh = streak
	rain_fall.amount = 900
	rain_fall.lifetime = 0.9
	rain_fall.preprocess = 1.0
	rain_fall.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	rain_fall.emission_ring_axis = Vector3.UP
	rain_fall.emission_ring_height = 3.0
	rain_fall.emission_ring_radius = 13.0
	rain_fall.emission_ring_inner_radius = 0.0
	rain_fall.direction = Vector3.DOWN
	rain_fall.spread = 1.0
	rain_fall.gravity = Vector3(0, -6, 0)
	rain_fall.initial_velocity_min = 12.0
	rain_fall.initial_velocity_max = 15.0
	rain_fall.local_coords = false
	add_child(rain_fall)


func _process(delta: float) -> void:
	if session == null:
		return
	var c := session.climate
	var day := c.daylight()
	var dusk := smoothstep(0.0, 0.45, day) * (1.0 - smoothstep(0.45, 0.95, day))
	var overcast := clampf(c.rain * 1.2 + c.fog * 14.0, 0.0, 1.0)
	_light(day, dusk, overcast)
	_weather(delta, c)
	_sounds(delta, c, day)


func _light(day: float, dusk: float, overcast: float) -> void:
	var grey := Color("#0d131b").lerp(Color("#9aa7a9"), day)
	var clear := Color("#101a2b").lerp(Color("#a9bfcc"), day).lerp(Color("#c08a68"), dusk * 0.75)
	var horizon := clear.lerp(grey, overcast)
	var top := Color("#060a14").lerp(Color("#5f7f9c"), day).lerp(grey, overcast * 0.8)
	_sky.set_shader_parameter("horizon", horizon)
	_sky.set_shader_parameter("top", top)
	_sky.set_shader_parameter("stars", (1.0 - smoothstep(0.0, 0.25, day)) * (1.0 - overcast))
	_sky.set_shader_parameter("cloud", 0.35 + overcast * 0.4)
	env.fog_light_color = horizon
	env.fog_density = session.climate.fog
	env.fog_aerial_perspective = 0.0
	env.ambient_light_color = Color("#6f8bb8").lerp(Color("#b9c6c6"), day)
	env.ambient_light_energy = lerpf(0.22, 0.78, day)
	# Far mountains are unlit, so their colour follows the sky and fades into thick air.
	var far := Color("#1a2333").lerp(Color.WHITE, day).lerp(Color("#d09a86"), dusk * 0.5)
	for mat in distant:
		mat.albedo_color = Color("#39483c") * far if not mat.vertex_color_use_as_albedo else far
	for mat in distant:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if overcast > 0.05 else BaseMaterial3D.TRANSPARENCY_DISABLED
		mat.albedo_color.a = 1.0 - overcast
	var now := fposmod(session.climate.minutes, 1440.0) / 1440.0
	if day > 0.12:
		var arc := (now - 0.25) / 0.5
		sun.rotation_degrees = Vector3(-clampf(sin(clampf(arc, 0.04, 0.96) * PI) * 58.0, 9.0, 58.0), lerpf(-100.0, 100.0, arc) + 25.0, 0)
		sun.light_color = Color("#fff1dc").lerp(Color("#ff9c62"), dusk)
	else:
		sun.rotation_degrees = Vector3(-48, 40, 0)
		sun.light_color = Color("#9fb8e6")
	sun.light_energy = maxf(day * lerpf(1.25, 0.28, overcast), lerpf(0.2, 0.07, overcast))


func _weather(delta: float, c: Climate) -> void:
	var damp := maxf(c.rain, 0.35 if c.fog > 0.03 else 0.0)
	terrain.ground_material.roughness = lerpf(terrain.ground_material.roughness, lerpf(0.95, 0.5, damp), delta * 0.3)
	if shelter_wall:
		var glow := 0.09 * session.fires.heat_at(session.position) if session.sheltered else 0.0
		shelter_wall.emission_energy_multiplier = move_toward(shelter_wall.emission_energy_multiplier, glow, delta * 0.2)
	rain_fall.emitting = c.rain > 0.06
	rain_fall.global_position = player.global_position + Vector3(0, 8.5, 0)
	if session.sheltered and not player.seated:
		rain_fall.global_position = shelter_mouth
	rain_fall.emission_ring_radius = 10.0 if session.sheltered and not player.seated else 13.0
	rain_fall.emission_ring_inner_radius = 2.2 if player.seated else 0.0
	rain_fall.direction = Vector3(c.wind * 0.35, -1, c.wind * 0.12)
	(rain_fall.mesh.surface_get_material(0) as StandardMaterial3D).albedo_color.a = 0.10 + 0.24 * c.rain


func _sounds(delta: float, c: Climate, day: float) -> void:
	var hush := 0.35 if listening else 1.0
	_fade("rain", hush * (0.35 if session.sheltered else 0.9) * c.rain, delta)
	_fade("roof", 0.7 * c.rain if player.seated else 0.0, delta)
	_fade("wind", hush * (0.3 if session.sheltered else 1.0) * (0.15 + c.wind), delta)
	_fade("radio", 0.55 if player.seated and not session.broken_down else 0.0, delta * 3.0)
	_fade("engine", 0.7 if player.seated and not session.broken_down else 0.0, delta * 3.0)
	_river.global_position = terrain.river_point(player.position.x, player.position.z)
	_river.volume_db = move_toward(_river.volume_db, 11.0 if listening else 5.0, delta * 18.0)
	# Birds go quiet in fog, rain and the dark. The silence is a sign too.
	_bird_wait -= delta
	if _bird_wait <= 0.0:
		_bird_wait = randf_range(9.0, 26.0)
		if day > 0.35 and c.rain < 0.2 and not c.is_foggy():
			play("bird", randf_range(-22, -14), randf_range(0.8, 1.25))


func _fade(name: String, level: float, delta: float) -> void:
	var a: AudioStreamPlayer = _loops[name]
	var now := db_to_linear(a.volume_db)
	a.volume_db = linear_to_db(maxf(0.0001, lerpf(now, level, 1.0 - exp(-2.5 * delta))))
