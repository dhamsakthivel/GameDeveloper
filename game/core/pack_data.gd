class_name PackData
extends RefCounted
## Loads one mountain pack and refuses to run if anything required is missing.
## The core never knows a pack's names: it only reads what the pack provides.

const REQUIRED_PACK := ["id", "display_name", "title", "fantasy_line", "start", "storage", "carry",
	"arrival", "body", "fire", "recovery", "guidance", "ending", "learning_outcomes"]
const REQUIRED_BODY := ["comfort_temp", "warmth_rate", "base_insulation", "wet_chill", "wind_chill",
	"exertion_heat", "shelter_heat", "fire_heat", "rain_wetting", "mist_wetting", "river_wetting", "fire_drying",
	"shelter_drying", "air_drying", "food_drain", "water_drain", "sleep_drain", "wake_below_warmth"]
const REQUIRED_LAYOUT := ["seed", "bounds", "spawn", "paths", "water", "edge_drop", "pads", "places",
	"structures", "props"]
const REQUIRED_WEATHER := ["sunrise", "sunset", "minutes_per_second", "states", "schedule", "air_by_clock"]

var root: String
var pack: Dictionary = {}
var places: Dictionary = {}
var items: Dictionary = {}
var practices: Dictionary = {}
var people: Dictionary = {}
var weather: Dictionary = {}
var layout: Dictionary = {}
var dialogue: Dictionary = {}
var errors: PackedStringArray = []


static func open(pack_id: String, base := "res://packs") -> PackData:
	var data := PackData.new()
	data.root = "%s/%s" % [base, pack_id]
	data._load_all()
	return data


func is_valid() -> bool:
	return errors.is_empty()


func journal_items() -> Array:
	return items.values().filter(func(i): return i.get("journal", true))


static func clock_to_minutes(clock: String) -> int:
	var parts := clock.split(":")
	return int(parts[0]) * 60 + int(parts[1])


func _load_all() -> void:
	pack = _read("pack.json", {})
	places = _index(_read("places.json", []), "places.json", ["name", "save", "note", "practical", "thought"])
	items = _index(_read("items.json", []), "items.json", ["name", "category", "look", "use", "do_not"])
	practices = _index(_read("practices.json", []), "practices.json", ["name", "text", "limit", "watch", "try", "test"])
	people = _index(_read("people.json", []), "people.json", ["name", "place", "dialogue"])
	weather = _read("weather.json", {})
	layout = _read("layout.json", {})
	for person in people.values():
		dialogue[person.id] = _read("dialogue/%s.json" % person.get("dialogue", ""), [])
	_require(pack, REQUIRED_PACK, "pack.json")
	_require(pack.get("body", {}), REQUIRED_BODY, "pack.json body")
	_require(layout, REQUIRED_LAYOUT, "layout.json")
	_require(weather, REQUIRED_WEATHER, "weather.json")
	if errors.is_empty():
		_check_references()


func _check_references() -> void:
	for bag in [pack.start.get("bag", {}), pack.storage]:
		for id in bag:
			_known(items, id, "pack.json")
	for item in items.values():
		if not item.get("source", false) and not item.has("kg"):
			errors.append("items.json: '%s' can be carried but has no kg" % item.id)
		for link in ["dries_into", "carve_into", "cut_gives"]:
			if item.has(link):
				_known(items, item[link], "items.json '%s'" % item.id)
	for prop in layout.props:
		_known(items, prop.get("item", ""), "layout.json props")
	for id in places:
		_known(layout.places, id, "layout.json places")
	_known(places, pack.start.get("place", ""), "pack.json start")
	_known(places, pack.ending.get("place", ""), "pack.json ending")
	for structure in layout.structures:
		if structure.has("place"):
			_known(places, structure.place, "layout.json structures")
		if structure.has("person"):
			_known(people, structure.person, "layout.json structures")
	for entry in weather.schedule:
		_known(weather.states, entry.get("state", ""), "weather.json schedule")
	var savers := places.values().filter(func(p): return p.save)
	if savers.is_empty():
		errors.append("places.json: a pack needs at least one place with save = true")


func _known(table: Dictionary, id: String, where: String) -> void:
	if not table.has(id):
		errors.append("%s: refers to unknown id '%s'" % [where, id])


func _require(table: Dictionary, keys: Array, where: String) -> void:
	for key in keys:
		if not table.has(key):
			errors.append("%s: missing required field '%s'" % [where, key])


func _index(rows: Array, file: String, required: Array) -> Dictionary:
	var out := {}
	for row in rows:
		if not row.has("id"):
			errors.append("%s: an entry has no id" % file)
			continue
		if out.has(row.id):
			errors.append("%s: duplicate id '%s'" % [file, row.id])
		_require(row, required, "%s '%s'" % [file, row.id])
		out[row.id] = row
	return out


func _read(file: String, fallback: Variant) -> Variant:
	var path := "%s/%s" % [root, file]
	if not FileAccess.file_exists(path):
		errors.append("%s: file not found" % path)
		return fallback
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK:
		errors.append("%s line %d: %s" % [path, json.get_error_line(), json.get_error_message()])
		return fallback
	if typeof(json.data) != typeof(fallback):
		errors.append("%s: expected %s at the top level" % [path, type_string(typeof(fallback))])
		return fallback
	return json.data
