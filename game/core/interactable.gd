class_name Interactable
extends StaticBody3D
## Something the player can look at. The main scene decides what each kind does.

const LAYER := 2

var kind := ""
var id := ""
var key := ""
var prompt := ""


static func make(parent: Node3D, kind_name: String, thing_id: String, prompt_text: String, size: Vector3, at := Vector3.ZERO) -> Interactable:
	var it := Interactable.new()
	it.kind = kind_name
	it.id = thing_id
	it.prompt = prompt_text
	it.collision_layer = LAYER
	it.collision_mask = 0
	it.position = at
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	it.add_child(shape)
	parent.add_child(it)
	return it
