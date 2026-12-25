extends SceneTree
## Drives the running game with key presses: screens, the timed breakdown, collapse,
## rest in the jeep, key binding, and starting again.
##   godot --headless --fixed-fps 30 --script tests/scene_test.gd

var main: Node3D
var failed := 0


func _initialize() -> void:
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run()


func expect(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		failed += 1


func press(key: Key) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = key
		e.keycode = key
		e.pressed = down
		Input.parse_input_event(e)
		await process_frame
	await process_frame


func click(text: String) -> void:
	for b in main.ui.find_children("*", "Button", true, false):
		if b.text.begins_with(text) and not b.is_queued_for_deletion():
			b.pressed.emit()
			await process_frame
			return
	expect(false, "button '%s' is on screen" % text)


func ready_to_play() -> void:
	await process_frame
	while main.busy or main.ui.screen != "":
		await process_frame


func _run() -> void:
	await process_frame
	while main.session == null or main.ui.screen != "title":
		await process_frame
	main.data.pack.id = "scene_test"
	var original_keys: Dictionary = main.settings.keys.duplicate()
	await click("Start")
	await ready_to_play()
	expect(main.player.seated and not main.session.broken_down, "Start puts the player in a running jeep")
	await press(KEY_J)
	expect(main.ui.screen == "journal", "J opens the journal")
	await click("Places")
	await click("Items")
	await press(KEY_J)
	expect(main.ui.screen == "", "J closes it")
	await press(KEY_TAB)
	expect(main.ui.screen == "pack", "Tab opens the pack")
	await click("Take")
	expect(main.session.bag.count("wool_layer") == 1, "an item moves from the jeep to the pack")
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	expect(main.ui.screen == "pause", "Escape pauses")
	var before: float = main.session.climate.minutes
	await create_timer(2).timeout
	expect(main.session.climate.minutes == before, "time stops while paused")
	await click("Options")
	main.ui.wait_for_key("journal", "pause")
	await press(KEY_K)
	expect(main.settings.key_name("journal") == "K", "a key can be changed")
	main.settings.keys = original_keys
	main.settings.apply()
	await press(KEY_ESCAPE)
	await press(KEY_ESCAPE)
	await create_timer(56).timeout
	expect(main.session.broken_down, "the road breaks by itself if the player waits")
	main._leave_vehicle()
	await create_timer(1).timeout
	var start: Vector3 = main.player.position
	Input.action_press("back")
	await create_timer(2).timeout
	Input.action_release("back")
	expect(start.distance_to(main.player.position) > 2.0, "the player can walk away from the jeep")
	main.session.bag.add("car_kit")
	main.session.body.wetness = 100.0
	main.session.body.warmth = 0.0
	main.session.climate.wind = 1.0
	main.session.collapsed.emit()
	await process_frame
	await ready_to_play()
	expect(main.player.seated and main.session.body.warmth > 20, "a collapse wakes the player in the jeep")
	expect(main.session.journal.places.has("broken_road"), "and keeps the journal")
	main._show_rest()
	await click("Rest one hour")
	await ready_to_play()
	expect(FileAccess.file_exists(main.session.save_path()), "resting in the jeep saves")
	await press(KEY_ESCAPE)
	await click("Leave to the title")
	expect(main.ui.screen == "title", "back to the title")
	await click("Continue")
	await ready_to_play()
	expect(main.player.seated and main.session.bag.count("car_kit") == 1, "Continue restores the walk")
	main._title()
	await click("Start again")
	await ready_to_play()
	expect(main.session.bag.count("car_kit") == 0 and not main.session.broken_down, "Start again is a clean walk")
	DirAccess.remove_absolute(main.session.save_path())
	print("SCENE TEST: %s" % ("passed" if failed == 0 else "%d problems" % failed))
	quit(1 if failed else 0)
