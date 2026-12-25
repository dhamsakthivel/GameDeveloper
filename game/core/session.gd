class_name Session
extends RefCounted
## One playthrough. Holds every rule and no nodes, so it can be tested and saved as data.

signal said(line: String)
signal collapsed

const SAVE_VERSION := 1

var data: PackData
var body: Body
var bag: Bag
var storage: Bag
var journal: Journal
var climate: Climate
var fires: Fires
var taken: Dictionary = {}
var last_shelter: String
var place := ""
var position := Vector2.ZERO
var yaw := 0.0
var sheltered := false
var in_river := false
var river_distance := 999.0
var broken_down := false
var ended := false
var played_seconds := 0.0
var listening := false
var _fog_walk := 0.0
var _listen := 0.0
var _drying := 0.0


func _init(pack_data: PackData) -> void:
	data = pack_data
	var start: Dictionary = data.pack.start
	body = Body.new(data.pack.body, start.body)
	bag = Bag.new(data.items, data.pack.carry, start.bag)
	storage = Bag.new(data.items, data.pack.carry, data.pack.storage)
	journal = Journal.new(data)
	climate = Climate.new(data.weather, start.clock)
	fires = Fires.new(data.pack.fire)
	last_shelter = start.place
	place = start.place
	climate.weather_changed.connect(func(e): if e.get("line", "") != "": said.emit(e.line))


func environment(exertion := 0.0, asleep := false) -> Dictionary:
	return {
		"air": climate.air(), "wind": climate.wind, "rain": climate.rain,
		"shelter": sheltered, "fire": fires.heat_at(position), "in_river": in_river,
		"fog": climate.fog, "exertion": exertion, "asleep": asleep, "insulation": bag.worn("insulation"),
		"rain_block": bag.worn("rain_block"), "wind_block": bag.worn("wind_block"),
	}


## Called every frame with real seconds.
func tick(seconds: float, effort: int, slope: float) -> void:
	played_seconds += seconds
	var minutes: float = seconds * data.weather.minutes_per_second
	body.step_stamina(seconds, effort, slope, bag.load_ratio(), bag.worn("grip"))
	_pass(minutes, minf(1.0, effort * 0.7), false)
	if effort > 0 and climate.is_foggy() and river_distance < 45.0:
		_fog_walk += seconds
		if _fog_walk > 20.0 and not journal.has("followed_water_in_fog"):
			journal.note("followed_water_in_fog")
	if listening and climate.is_foggy():
		_listen += seconds
		if _listen > 1.6 and not journal.has("listened_in_fog"):
			journal.note("listened_in_fog")
			said.emit("The river is still there, under the quiet. Keep it on one side.")
	elif not listening:
		_listen = 0.0
	if body.is_collapsed():
		collapsed.emit()


func _pass(minutes: float, exertion: float, asleep: bool) -> void:
	climate.advance(minutes)
	for fire in fires.step(minutes, climate):
		if fire.tended:
			journal.note("fire_failed")
			said.emit("The storm puts your fire out.")
	body.step(minutes, environment(exertion, asleep))
	_dry_wood(minutes)


func _dry_wood(minutes: float) -> void:
	if fires.heat_at(position) < 0.5 or bag.count_fire("wet") == 0:
		_drying = 0.0
		return
	_drying += minutes
	if _drying >= data.pack.fire.dry_wet_wood_minutes:
		_drying = 0.0
		for id in bag.contents.keys():
			if data.items[id].has("dries_into"):
				bag.remove(id)
				bag.add(data.items[id].dries_into)
				said.emit("A piece of wood has dried by the fire.")
				return


# --- Learning by doing -------------------------------------------------------

func inspect(id: String) -> void:
	journal.know_item(id)
	journal.note("inspect:" + id)


func take(id: String, key := "") -> String:
	var why := bag.refusal(id)
	if why != "":
		return why
	bag.add(id)
	if key != "":
		taken[key] = true
	journal.know_item(id)
	journal.note("gather:" + id)
	return ""


func use(id: String) -> void:
	var item: Dictionary = data.items[id]
	if not item.has("effects"):
		return
	if not item.get("source", false) and not bag.remove(id):
		return
	body.apply(item.effects)
	journal.know_item(id)
	journal.note("use:" + id)
	if item.has("after_use"):
		said.emit(item.after_use)


func carve(id: String) -> bool:
	var item: Dictionary = data.items[id]
	if not item.has("carve_into") or bag.worn("carve") == 0.0 or not bag.remove(id):
		return false
	bag.add(item.carve_into, 2)
	journal.know_item(item.carve_into)
	return true


func cut_living(id: String, key: String) -> String:
	var gives: String = data.items[id].cut_gives
	var why := bag.refusal(gives)
	if why != "":
		return why
	bag.add(gives)
	taken[key] = true
	journal.note("cut_living")
	return ""


func break_down() -> void:
	broken_down = true
	journal.note("breakdown")


func leave_vehicle() -> void:
	if journal.has("left_vehicle"):
		return
	journal.note("left_vehicle")
	if bag.load_ratio() == 0.0:
		journal.note("left_light")


func light_fire() -> Dictionary:
	var result := fires.attempt(bag, climate, position, sheltered)
	if result.lit:
		journal.note("fire_lit")
		if sheltered:
			journal.note("fire_lit_sheltered")
	elif result.why in ["only_wet", "exposed"]:
		journal.note("fire_failed")
	return result


func arrive(id: String) -> bool:
	place = id
	climate.reached_place(id)
	if data.places[id].save:
		last_shelter = id
	if climate.is_foggy():
		journal.note("reached_in_fog:" + id)
	var fade: String = data.places[id].get("fade_in_fog", "")
	if fade != "" and (climate.is_foggy() or climate.state().fog > 0.03) and not journal.has("path_faded"):
		journal.note("path_faded")
		said.emit(fade)
	if climate.daylight() > 0.15:
		journal.note("reached_before_dark:" + id)
	var first := not journal.has("reached:" + id)
	journal.note("reached:" + id)
	journal.know_place(id)
	return first


## Picks what a person says now, applies it, and returns the dialogue entry.
func talk(person_id: String) -> Dictionary:
	for line in data.dialogue[person_id]:
		if journal.matches(line):
			for flag in line.get("clears", []):
				journal.clear(flag)
			for flag in line.get("emits", []):
				journal.note(flag)
			return line
	return {}


# --- Rest, recovery, save ----------------------------------------------------

## Sleeps up to max_minutes in short steps. Cold wakes the player early.
func rest(max_minutes: float) -> Dictionary:
	var slept := 0.0
	var fire_minutes := 0.0
	var night := false
	while slept < max_minutes:
		var step := minf(5.0, max_minutes - slept)
		if fires.heat_at(position) > 0.0:
			fire_minutes += step
		_pass(step, 0.0, true)
		body.stamina = minf(body.stamina_cap(), body.stamina + step * 0.8)
		slept += step
		night = night or climate.is_night()
		if body.warmth < data.pack.body.wake_below_warmth:
			return { "slept": slept, "cold": true }
	if night and climate.daylight() > 0.15:
		journal.note("rested_night")
		if fire_minutes >= 60.0:
			journal.note("rested_by_fire")
		if body.water > 10.0:
			journal.note("rested_watered")
	return { "slept": slept, "cold": false }


func recover() -> void:
	var r: Dictionary = data.pack.recovery
	climate.advance(r.hours_lost * 60.0)
	fires.step(r.hours_lost * 60.0, climate)
	body.warmth = r.warmth
	body.wetness = minf(body.wetness, r.wetness)
	body.sick_minutes = 0.0
	body.stamina = r.stamina
	place = last_shelter


func to_dict() -> Dictionary:
	return {
		"version": SAVE_VERSION, "pack": data.pack.id, "body": body.to_dict(), "bag": bag.contents,
		"storage": storage.contents, "journal": journal.to_dict(), "climate": climate.to_dict(),
		"fires": fires.burning, "taken": taken.keys(), "last_shelter": last_shelter, "place": place,
		"x": position.x, "z": position.y, "yaw": yaw, "broken_down": broken_down, "ended": ended,
		"played_seconds": played_seconds,
	}


func from_dict(d: Dictionary) -> bool:
	if d.get("version", 0) != SAVE_VERSION or d.get("pack", "") != data.pack.id:
		return false
	body.from_dict(d.body)
	bag.from_dict(d.bag)
	storage.from_dict(d.storage)
	journal.from_dict(d.journal)
	climate.from_dict(d.climate)
	fires.from_list(d.fires)
	taken.clear()
	for key in d.taken:
		taken[key] = true
	last_shelter = d.last_shelter
	place = d.place
	position = Vector2(d.x, d.z)
	yaw = d.yaw
	broken_down = d.broken_down
	ended = d.ended
	played_seconds = d.played_seconds
	return true


func save_path() -> String:
	return "user://%s.save.json" % data.pack.id


## Writes to a temporary file first, so a crash mid-save cannot destroy the old one.
func save() -> bool:
	var temp := save_path() + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(to_dict()))
	file.close()
	return DirAccess.rename_absolute(temp, save_path()) == OK


func load_save() -> bool:
	if not FileAccess.file_exists(save_path()):
		return false
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(save_path())) != OK:
		return false
	return json.data is Dictionary and from_dict(json.data)
