class_name Bag
extends RefCounted
## What the player carries. Worn effects (insulation, rain_block...) are item data.

var contents: Dictionary = {}
var _items: Dictionary
var _carry: Dictionary


func _init(items: Dictionary, carry: Dictionary, start: Dictionary) -> void:
	_items = items
	_carry = carry
	for id in start:
		contents[id] = int(start[id])


func count(id: String) -> int:
	return contents.get(id, 0)


func weight() -> float:
	var kg := 0.0
	for id in contents:
		kg += _items[id].kg * contents[id]
	return kg


## 0 while comfortable, 1 at the maximum.
func load_ratio() -> float:
	return clampf(inverse_lerp(_carry.comfortable_kg, _carry.max_kg, weight()), 0.0, 1.0)


func speed_factor() -> float:
	return lerpf(1.0, _carry.slowest, load_ratio())


func worn(effect: String) -> float:
	var best := 0.0
	for id in contents:
		best = maxf(best, _items[id].get("worn", {}).get(effect, 0.0))
	return best


func wood_limit() -> int:
	return maxi(int(_carry.wood_without_cord), int(worn("wood_limit")))


func wood_count() -> int:
	return count_fire("dry") + count_fire("wet")


## Empty string when the item fits, otherwise the reason it does not.
func refusal(id: String) -> String:
	if _items[id].get("fire", "") in ["dry", "wet"] and wood_count() >= wood_limit():
		return "Your arms are full of wood." + ("" if worn("wood_limit") > 0 else " A cord would hold more.")
	if weight() + _items[id].kg > _carry.max_kg:
		return "You cannot carry any more."
	return ""


func add(id: String, n := 1) -> void:
	contents[id] = count(id) + n


func remove(id: String, n := 1) -> bool:
	if count(id) < n:
		return false
	contents[id] -= n
	if contents[id] <= 0:
		contents.erase(id)
	return true


func count_fire(kind: String) -> int:
	var n := 0
	for id in contents:
		if _items[id].get("fire", "") == kind:
			n += contents[id]
	return n


func take_fire(kind: String) -> bool:
	for id in contents.keys():
		if _items[id].get("fire", "") == kind:
			return remove(id)
	return false


func from_dict(d: Dictionary) -> void:
	contents.clear()
	for id in d:
		if _items.has(id):
			contents[id] = int(d[id])
