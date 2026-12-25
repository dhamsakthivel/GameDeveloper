class_name Journal
extends RefCounted
## Everything the player has seen, tried and kept. Learning is driven by plain
## event names ("gather:dead_cedar"), so packs can define practices without code.

signal learned(kind: String, id: String, stage: int)

enum Stage { UNKNOWN, WATCHED, TRIED, KEPT }
const STAGE_NAMES := ["Not yet seen", "Seen", "Tried", "Kept"]

var flags: Dictionary = {}
var items: Dictionary = {}
var places: Dictionary = {}
var practices: Dictionary = {}
var _data: PackData


func _init(data: PackData) -> void:
	_data = data
	for item in data.items.values():
		if item.get("known_at_start", false):
			items[item.id] = true


func note(event: String) -> void:
	flags[event] = true
	for practice in _data.practices.values():
		var stage: int = practices.get(practice.id, Stage.UNKNOWN)
		var reached := stage
		if event in practice.watch:
			reached = maxi(reached, Stage.WATCHED)
		if event in practice.try:
			reached = maxi(reached, Stage.TRIED)
		# A test only counts once the player has done the thing themselves.
		if event in practice.test and reached >= Stage.TRIED:
			reached = Stage.KEPT
		if reached > stage:
			practices[practice.id] = reached
			learned.emit("practice", practice.id, reached)


func clear(event: String) -> void:
	flags.erase(event)


func has(event: String) -> bool:
	return flags.has(event)


func know_item(id: String) -> void:
	if items.has(id) or not _data.items[id].get("journal", true):
		return
	items[id] = true
	learned.emit("item", id, 1)


func know_place(id: String) -> void:
	if places.has(id):
		return
	places[id] = true
	learned.emit("place", id, 1)


func matches(entry: Dictionary) -> bool:
	for flag in entry.get("needs", []):
		if not has(flag):
			return false
	for flag in entry.get("without", []):
		if has(flag):
			return false
	return true


func guidance() -> String:
	for entry in _data.pack.guidance:
		if matches(entry):
			return entry.text
	return ""


func kept_count() -> int:
	return practices.values().filter(func(s): return s >= Stage.TRIED).size()


func to_dict() -> Dictionary:
	return { "flags": flags.keys(), "items": items.keys(), "places": places.keys(), "practices": practices }


func from_dict(d: Dictionary) -> void:
	flags.clear(); items.clear(); places.clear(); practices.clear()
	for f in d.flags: flags[f] = true
	for i in d.items: items[i] = true
	for p in d.places: places[p] = true
	for p in d.practices: practices[p] = int(d.practices[p])
