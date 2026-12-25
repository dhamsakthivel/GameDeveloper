class_name Fires
extends RefCounted
## Fire rules: dry start, dry wood, and a wall from the wind.

signal changed

var burning: Array[Dictionary] = [] ## { x, z, minutes, sheltered, tended }
var _t: Dictionary


func _init(tuning: Dictionary) -> void:
	_t = tuning


## Tries to light a fire and uses up what a real attempt would use.
func attempt(bag: Bag, climate: Climate, at: Vector2, sheltered: bool) -> Dictionary:
	if bag.count_fire("tinder") == 0:
		return { "lit": false, "why": "no_tinder", "line": "You have wood but nothing dry to start it." if bag.wood_count() > 0 else "You have nothing to start a fire with." }
	if bag.wood_count() == 0:
		return { "lit": false, "why": "no_wood", "line": "The tinder would burn out in a minute. You need wood." }
	bag.take_fire("tinder")
	if bag.count_fire("dry") == 0:
		return { "lit": false, "why": "only_wet", "line": "The wet wood hisses and smokes. The tinder is gone." }
	if not sheltered and too_exposed(climate):
		return { "lit": false, "why": "exposed", "line": "The wind takes the flame before the wood catches." }
	bag.take_fire("dry")
	burning.append({ "x": at.x, "z": at.y, "minutes": float(_t.minutes_per_wood), "sheltered": sheltered, "tended": true })
	changed.emit()
	return { "lit": true, "why": "", "line": "It catches." }


func too_exposed(climate: Climate) -> bool:
	return climate.wind > _t.max_exposed_wind or climate.rain > _t.max_exposed_rain


func add_wood(fire: Dictionary, bag: Bag) -> bool:
	if not bag.take_fire("dry"):
		return false
	fire.minutes += _t.minutes_per_wood
	changed.emit()
	return true


func kindle(at: Vector2, minutes: float) -> void:
	burning.append({ "x": at.x, "z": at.y, "minutes": minutes, "sheltered": true, "tended": false })
	changed.emit()


## Returns the fires that the weather put out.
func step(minutes: float, climate: Climate) -> Array[Dictionary]:
	var killed: Array[Dictionary] = []
	var alive: Array[Dictionary] = []
	for fire in burning:
		fire.minutes -= minutes
		if not fire.sheltered and too_exposed(climate):
			killed.append(fire)
		elif fire.minutes > 0.0:
			alive.append(fire)
	if alive.size() != burning.size():
		burning = alive
		changed.emit()
	return killed


func nearest(at: Vector2, within: float) -> Dictionary:
	var best := {}
	var best_d := within
	for fire in burning:
		var d := at.distance_to(Vector2(fire.x, fire.z))
		if d < best_d:
			best_d = d
			best = fire
	return best


func heat_at(at: Vector2) -> float:
	var heat := 0.0
	for fire in burning:
		var strength := clampf(fire.minutes / 40.0, 0.35, 1.0)
		heat = maxf(heat, strength * (1.0 - smoothstep(3.5, 7.0, at.distance_to(Vector2(fire.x, fire.z)))))
	return heat


func from_list(list: Array) -> void:
	burning.assign(list)
	changed.emit()
