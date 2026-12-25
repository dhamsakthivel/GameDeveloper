class_name Body
extends RefCounted
## Warmth, wetness, stamina, food and water. All tuning comes from the pack.
## Everything except stamina moves in game minutes; stamina moves in real seconds.

var warmth := 80.0
var wetness := 0.0
var stamina := 100.0
var food := 60.0
var water := 60.0
var sick_minutes := 0.0
var _t: Dictionary


func _init(tuning: Dictionary, start: Dictionary) -> void:
	_t = tuning
	warmth = start.warmth
	wetness = start.wetness
	stamina = start.stamina
	food = start.food
	water = start.water


## env: air, wind, rain, fog, shelter, fire, in_river, exertion, insulation, rain_block, wind_block, asleep
func felt_temperature(env: Dictionary) -> float:
	var wet := wetness / 100.0
	var wind: float = 0.0 if env.shelter else env.wind * (1.0 - env.wind_block)
	var felt: float = env.air + _t.base_insulation
	felt += env.insulation * (1.0 - 0.6 * wet)
	felt += _t.exertion_heat * env.exertion
	felt += _t.shelter_heat if env.shelter else 0.0
	felt += _t.fire_heat * env.fire
	felt -= _t.wet_chill * wet + _t.wind_chill * wind
	return felt


func step(minutes: float, env: Dictionary) -> void:
	var drain: float = _t.sleep_drain if env.asleep else 1.0
	food = clampf(food - _t.food_drain * drain * minutes, 0, 100)
	water = clampf(water - _t.water_drain * drain * minutes, 0, 100)
	sick_minutes = maxf(0.0, sick_minutes - minutes)

	var wetting := 0.0
	if not env.shelter:
		wetting += _t.rain_wetting * env.rain * (1.0 - env.rain_block)
		wetting += _t.mist_wetting * clampf(env.fog * 18.0, 0.0, 1.0) * (1.0 - env.rain_block * 0.5)
	if env.in_river:
		wetting += _t.river_wetting
	if wetting == 0.0:
		wetting -= _t.air_drying
	if env.shelter:
		wetting -= _t.shelter_drying
	wetting -= _t.fire_drying * env.fire
	wetness = clampf(wetness + wetting * minutes, 0, 100)

	var change: float = (felt_temperature(env) - _t.comfort_temp) * _t.warmth_rate
	if food <= 0.0 and change < 0.0:
		change *= 1.4
	warmth = clampf(warmth + clampf(change, -1.2, 0.8) * minutes, 0, 100)


func stamina_cap() -> float:
	var cap := 100.0
	if sick_minutes > 0.0: cap = 45.0
	if water <= 0.0: cap = minf(cap, 55.0)
	if warmth < 20.0: cap = minf(cap, 60.0)
	return cap


## effort: 0 standing, 1 walking, 2 hurrying. slope: rise over run in the walking direction.
func step_stamina(seconds: float, effort: int, slope: float, load_ratio: float, grip: float) -> void:
	var rate := 9.0
	if effort > 0:
		var climb := maxf(0.0, slope) * 22.0 * (1.0 - grip * 0.5)
		rate = 3.0 - climb - load_ratio * 3.0
		if effort == 2:
			rate -= 9.0
	stamina = clampf(stamina + rate * seconds, 0.0, stamina_cap())


func apply(effects: Dictionary) -> void:
	for key in ["warmth", "wetness", "stamina", "food", "water"]:
		if effects.has(key):
			set(key, clampf(get(key) + effects[key], 0, 100))
	sick_minutes += effects.get("sick_minutes", 0)


func is_collapsed() -> bool:
	return warmth <= 0.0 or (stamina <= 0.0 and warmth < 15.0)


## Plain words for the state that matters most, so the player can read it without bars.
func describe() -> String:
	if warmth < 25: return "You are shaking"
	if sick_minutes > 0: return "Your stomach is turning"
	if wetness > 65: return "Your clothes are soaked"
	if warmth < 45: return "You are cold"
	if water < 15: return "You are thirsty"
	if food < 10: return "You are hungry"
	if stamina < 15: return "You need to stop a moment"
	return ""


func to_dict() -> Dictionary:
	return { "warmth": warmth, "wetness": wetness, "stamina": stamina, "food": food, "water": water, "sick_minutes": sick_minutes }


func from_dict(d: Dictionary) -> void:
	for key in d:
		set(key, float(d[key]))
