class_name Player
extends CharacterBody3D
## First-person walking. Slope, weight, cold and tiredness all slow the player down.

signal stepped(surface: String)

const WALK := 2.5
const HURRY := 4.3
const CROUCH := 1.2

var session: Session
var terrain: Terrain
var settings: Settings
var seated := false
var frozen := false
var pitch := 0.0
var effort := 0
var slope := 0.0
var camera := Camera3D.new()
var breath := CPUParticles3D.new()
var _shape := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _stride := 0.0
var _hurrying := false
var _height := 1.65
var _shake := 0.0


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	floor_max_angle = deg_to_rad(50)
	floor_snap_length = 0.5
	_capsule.radius = 0.32
	_capsule.height = 1.7
	_shape.shape = _capsule
	_shape.position.y = 0.85
	add_child(_shape)
	camera.position.y = _height
	camera.fov = 72
	camera.near = 0.06
	camera.far = 2600
	add_child(camera)
	breath.amount = 10
	breath.lifetime = 1.3
	breath.explosiveness = 0.8
	breath.emitting = false
	breath.one_shot = true
	breath.position = Vector3(0, -0.16, -0.35)
	breath.direction = Vector3(0, 0.1, -1)
	breath.spread = 14
	breath.gravity = Vector3(0, 0.12, 0)
	breath.initial_velocity_min = 0.25
	breath.initial_velocity_max = 0.5
	var puff := QuadMesh.new()
	puff.size = Vector2(0.16, 0.16)
	puff.material = Ambience.soft_dot(Color(0.85, 0.9, 0.95, 0.07))
	breath.mesh = puff
	camera.add_child(breath)


func look(relative: Vector2) -> void:
	rotate_y(-relative.x * 0.0022 * settings.sensitivity)
	pitch = clampf(pitch - relative.y * 0.0022 * settings.sensitivity, -1.45, 1.45)
	camera.rotation.x = pitch


func look_stick(delta: float) -> void:
	var stick := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if stick.length() < 0.18:
		return
	settings.using_pad = true
	look(stick * 920.0 * settings.pad_look * delta)


func shake(amount: float) -> void:
	_shake = amount


func place_at(at: Vector3, facing: float) -> void:
	position = at
	velocity = Vector3.ZERO
	rotation.y = facing


func _physics_process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * 0.25)
	camera.h_offset = randf_range(-1, 1) * _shake * 0.06
	camera.v_offset = randf_range(-1, 1) * _shake * 0.06
	effort = 0
	slope = 0.0
	if seated:
		return
	look_stick(delta)
	var wish := Vector2.ZERO
	var crouching := false
	if not frozen and not session.listening:
		wish = Input.get_vector("left", "right", "forward", "back")
		crouching = Input.is_action_pressed("crouch")
		if settings.hurry_toggle:
			if Input.is_action_just_pressed("hurry"): _hurrying = not _hurrying
		else:
			_hurrying = Input.is_action_pressed("hurry")
	if wish == Vector2.ZERO and settings.hurry_toggle:
		_hurrying = false
	var target := 1.05 if crouching else 1.65
	_height = move_toward(_height, target, delta * 3.0)
	_capsule.height = _height + 0.05
	_shape.position.y = _capsule.height * 0.5

	var direction := (global_basis * Vector3(wish.x, 0, wish.y))
	var flat := Vector3(direction.x, 0, direction.z)
	if flat.length() > 0.05:
		var ahead := position + flat.normalized()
		slope = terrain.height_at(ahead.x, ahead.z) - terrain.height_at(position.x, position.z)
		var hurry := _hurrying and session.body.stamina > 4.0 and not crouching
		effort = 2 if hurry else 1
		flat *= _speed(hurry, crouching)
	var grip := 9.0 if is_on_floor() else 1.5
	velocity.x = lerpf(velocity.x, flat.x, 1.0 - exp(-grip * delta))
	velocity.z = lerpf(velocity.z, flat.z, 1.0 - exp(-grip * delta))
	velocity.y -= 14.0 * delta
	move_and_slide()
	_keep_inside()
	_walk_cycle(delta)


func _speed(hurry: bool, crouching: bool) -> float:
	var speed := CROUCH if crouching else (HURRY if hurry else WALK)
	speed *= session.bag.speed_factor()
	speed *= 1.0 - clampf(slope, 0.0, 0.8) * lerpf(0.9, 0.5, session.bag.worn("grip"))
	if session.body.stamina < 10.0: speed *= 0.7
	if session.body.warmth < 25.0: speed *= 0.8
	match terrain.surface_at(position.x, position.z):
		"water": speed *= 0.45
		"forest": speed *= 0.82
		"mud": speed *= lerpf(1.0, 0.88, session.climate.rain)
	return speed


func _keep_inside() -> void:
	var b: Dictionary = session.data.layout.bounds
	position.x = clampf(position.x, b.min_x + 6, b.max_x - 6)
	position.z = clampf(position.z, session.data.layout.edge_drop.z - 6, b.max_z - 6)
	# A safety net: nobody should ever fall through the world.
	var ground := terrain.height_at(position.x, position.z)
	if position.y < ground - 3.0:
		position.y = ground + 0.2
		velocity = Vector3.ZERO


func _walk_cycle(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and speed > 0.4:
		_stride += speed * delta
	var bob := sin(_stride * PI / 0.78) * 0.022 * clampf(speed / WALK, 0, 1.3)
	camera.position.y = _height + bob
	if _stride > 1.56:
		_stride -= 1.56
	if _stride > 0.78 and not get_meta("left_foot", false):
		set_meta("left_foot", true)
		stepped.emit(terrain.surface_at(position.x, position.z))
	elif _stride < 0.78 and get_meta("left_foot", false):
		set_meta("left_foot", false)
		stepped.emit(terrain.surface_at(position.x, position.z))
