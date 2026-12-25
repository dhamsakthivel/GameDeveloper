class_name Settings
extends RefCounted
## Player preferences and key bindings, kept apart from the save.

const PATH := "user://settings.json"
const ACTIONS := {
	"forward": [KEY_W, "Walk forward"], "back": [KEY_S, "Walk back"],
	"left": [KEY_A, "Step left"], "right": [KEY_D, "Step right"],
	"hurry": [KEY_SHIFT, "Hurry"], "crouch": [KEY_CTRL, "Crouch"],
	"interact": [KEY_E, "Look closer, use"], "fire": [KEY_F, "Build a fire"],
	"compass": [KEY_C, "Hold the compass"], "listen": [KEY_Q, "Hold to listen"],
	"pack": [KEY_TAB, "Pack"], "journal": [KEY_J, "Journal"], "pause": [KEY_ESCAPE, "Pause"],
}
const PAD := {
	"forward": [JOY_AXIS_LEFT_Y, -1.0], "back": [JOY_AXIS_LEFT_Y, 1.0],
	"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
	"hurry": [JOY_BUTTON_LEFT_STICK, 0.0], "crouch": [JOY_BUTTON_B, 0.0],
	"interact": [JOY_BUTTON_A, 0.0], "fire": [JOY_BUTTON_X, 0.0],
	"compass": [JOY_BUTTON_RIGHT_SHOULDER, 0.0], "listen": [JOY_BUTTON_LEFT_SHOULDER, 0.0],
	"pack": [JOY_BUTTON_BACK, 0.0], "journal": [JOY_BUTTON_Y, 0.0], "pause": [JOY_BUTTON_START, 0.0],
}
const LOOK := {
	"look_left": [JOY_AXIS_RIGHT_X, -1.0], "look_right": [JOY_AXIS_RIGHT_X, 1.0],
	"look_up": [JOY_AXIS_RIGHT_Y, -1.0], "look_down": [JOY_AXIS_RIGHT_Y, 1.0],
}

var sensitivity := 1.0
var volume := 0.8
var hud_always := false
var hurry_toggle := false
var pad_look := 1.0
var using_pad := false
var keys: Dictionary = {}


static func open() -> Settings:
	var s := Settings.new()
	if FileAccess.file_exists(PATH):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if d is Dictionary:
			s.sensitivity = d.get("sensitivity", 1.0)
			s.volume = d.get("volume", 0.8)
			s.hud_always = d.get("hud_always", false)
			s.hurry_toggle = d.get("hurry_toggle", false)
			s.pad_look = d.get("pad_look", 1.0)
			s.keys = d.get("keys", {})
	s.apply()
	return s


func key_for(action: String) -> int:
	return int(keys.get(action, ACTIONS[action][0]))


func key_name(action: String) -> String:
	if using_pad and PAD.has(action):
		return _pad_name(action)
	return OS.get_keycode_string(key_for(action))


func _pad_name(action: String) -> String:
	var bind: Array = PAD[action]
	if bind[0] in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y, JOY_AXIS_RIGHT_X, JOY_AXIS_RIGHT_Y]:
		return "Stick"
	return {
		JOY_BUTTON_A: "A", JOY_BUTTON_B: "B", JOY_BUTTON_X: "X", JOY_BUTTON_Y: "Y",
		JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
		JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_BACK: "Back", JOY_BUTTON_START: "Start",
	}.get(bind[0], "Pad")


## Binds a key, swapping with whichever action already held it.
func rebind(action: String, key: int) -> void:
	for other in ACTIONS:
		if other != action and key_for(other) == key:
			keys[other] = key_for(action)
	keys[action] = key
	apply()


func apply() -> void:
	for action in ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		InputMap.action_erase_events(action)
		var event := InputEventKey.new()
		event.physical_keycode = key_for(action) as Key
		InputMap.action_add_event(action, event)
		_add_pad(action)
	for action in LOOK:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		InputMap.action_erase_events(action)
		var motion := InputEventJoypadMotion.new()
		motion.axis = LOOK[action][0]
		motion.axis_value = LOOK[action][1]
		InputMap.action_add_event(action, motion)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))


func _add_pad(action: String) -> void:
	if not PAD.has(action):
		return
	var bind: Array = PAD[action]
	if bind[0] in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]:
		var motion := InputEventJoypadMotion.new()
		motion.axis = bind[0]
		motion.axis_value = bind[1]
		InputMap.action_add_event(action, motion)
	else:
		var button := InputEventJoypadButton.new()
		button.button_index = bind[0]
		InputMap.action_add_event(action, button)


func save() -> void:
	var file := FileAccess.open(PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify({ "sensitivity": sensitivity, "volume": volume,
			"hud_always": hud_always, "hurry_toggle": hurry_toggle, "pad_look": pad_look, "keys": keys }))
