class_name Climate
extends RefCounted
## The clock and the weather. A schedule entry starts when its clock time arrives,
## or earlier if the player reaches its "or_place" first.

signal weather_changed(entry: Dictionary)

var minutes := 0.0 ## Minutes since midnight of day 0.
var index := 0
var rain := 0.0
var wind := 0.0
var fog := 0.0
var _w: Dictionary


func _init(weather: Dictionary, start_clock: String) -> void:
	_w = weather
	minutes = PackData.clock_to_minutes(start_clock)
	_settle(1.0)


func entry() -> Dictionary:
	return _w.schedule[index]


func state_id() -> String:
	return entry().state


func state() -> Dictionary:
	return _w.states[entry().state]


func advance(delta_minutes: float) -> void:
	minutes += delta_minutes
	while index + 1 < _w.schedule.size() and minutes >= _entry_minutes(_w.schedule[index + 1]):
		_start(index + 1)
	_settle(1.0 - exp(-delta_minutes / 6.0))


func reached_place(id: String) -> void:
	if index + 1 < _w.schedule.size() and _w.schedule[index + 1].get("or_place", "") == id:
		_start(index + 1)


func _start(i: int) -> void:
	index = i
	weather_changed.emit(entry())


func _entry_minutes(e: Dictionary) -> float:
	return PackData.clock_to_minutes(e.clock) + 1440.0 * e.get("day", 0)


func _settle(amount: float) -> void:
	var s := state()
	rain = lerpf(rain, minf(1.0, s.rain * entry().get("strength", 1.0)), amount)
	wind = lerpf(wind, entry().get("wind", s.wind), amount)
	fog = lerpf(fog, s.fog, amount)


func is_foggy() -> bool:
	return fog > 0.03


func air() -> float:
	var now := fposmod(minutes, 1440.0)
	var keys: Array = _w.air_by_clock
	for i in keys.size():
		var a: Array = keys[i]
		var b: Array = keys[(i + 1) % keys.size()]
		var from := PackData.clock_to_minutes(a[0])
		var to := PackData.clock_to_minutes(b[0])
		if to <= from: to += 1440
		if now >= from and now < to:
			return lerpf(a[1], b[1], (now - from) / float(to - from)) + state().air
	return keys[0][1]


## 1 in full day, 0 at night, with about 80 minutes of dusk and dawn.
func daylight() -> float:
	var now := fposmod(minutes, 1440.0)
	var up := smoothstep(PackData.clock_to_minutes(_w.sunrise) - 45.0, PackData.clock_to_minutes(_w.sunrise) + 45.0, now)
	var down := smoothstep(PackData.clock_to_minutes(_w.sunset) - 45.0, PackData.clock_to_minutes(_w.sunset) + 45.0, now)
	return up * (1.0 - down)


func is_night() -> bool:
	return daylight() < 0.15


func next_sunrise() -> float:
	var rise := PackData.clock_to_minutes(_w.sunrise) + 20.0
	var day := floorf(minutes / 1440.0)
	var at := day * 1440.0 + rise
	return at if at > minutes else at + 1440.0


func clock() -> String:
	var now := int(fposmod(minutes, 1440.0))
	return "%02d:%02d" % [now / 60, now % 60]


func part_of_day() -> String:
	var now := fposmod(minutes, 1440.0)
	var light := daylight()
	if light < 0.05: return "Night"
	if light < 0.75: return "First light" if now < 720 else "Dusk"
	return "Morning" if now < 720 else "Afternoon"


func to_dict() -> Dictionary:
	return { "minutes": minutes, "index": index, "rain": rain, "wind": wind, "fog": fog }


func from_dict(d: Dictionary) -> void:
	minutes = d.minutes
	index = int(d.index)
	rain = d.rain
	wind = d.wind
	fog = d.fog
