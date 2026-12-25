extends SceneTree
## A scripted player that walks the whole slice with real input and physics:
## jeep, breakdown, trail, river, spring, keeper, cave, night, viewpoint.
##   godot --headless --fixed-fps 30 --script tests/playthrough.gd
## Add  -- --shots=<folder>  (without --headless) to save pictures along the way.

var main: Node3D
var shots := ""
var problems: Array[String] = []


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots = a.trim_prefix("--shots=")
	# Use a private save and leave the real one alone.
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	_run()


func wait(seconds: float) -> void:
	await create_timer(seconds).timeout


func shot(name: String) -> void:
	if shots == "":
		return
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/%s.jpg" % [shots, name], 0.9)


func expect(ok: bool, what: String) -> void:
	print("  ok   " if ok else "  FAIL ", what)
	if not ok:
		problems.append(what)


func log_state(where: String) -> void:
	var b: Body = main.session.body
	print("%-12s %s %-14s warmth %3.0f wet %3.0f breath %3.0f water %3.0f food %3.0f  %4.1f min played" % [where,
		main.session.climate.clock(), main.session.climate.state().name, b.warmth, b.wetness, b.stamina, b.water, b.food, main.session.played_seconds / 60.0])


func face(x: float, z: float, pitch := -0.05) -> void:
	var p: Player = main.player
	p.rotation.y = atan2(p.position.x - x, p.position.z - z)
	p.pitch = pitch
	p.camera.rotation.x = pitch


func walk_to(x: float, z: float, close := 1.6, limit := 90.0) -> bool:
	var p: Player = main.player
	var spent := 0.0
	var stuck := 0.0
	var last := p.position
	Input.action_press("forward")
	while Vector2(p.position.x - x, p.position.z - z).length() > close:
		face(x, z)
		await physics_frame
		spent += 1.0 / 60.0
		if int(spent * 60) % 60 == 0:
			stuck = stuck + 1.0 if last.distance_to(p.position) < 0.35 else 0.0
			last = p.position
			if stuck == 2.0: # Step around whatever is in the way, as a person would.
				Input.action_press("right")
				await wait(0.9)
				Input.action_release("right")
			if stuck > 7.0 or spent > limit:
				Input.action_release("forward")
				expect(false, "walk to (%d, %d), stopped at (%.1f, %.1f)" % [x, z, p.position.x, p.position.z])
				return false
	Input.action_release("forward")
	return true


func look_and_use(x: float, z: float, y_offset: float, kind: String) -> bool:
	var p: Player = main.player
	await wait(0.3)
	var target := Vector3(x, main.terrain.height_at(x, z) + y_offset, z)
	var eye := p.camera.global_position
	face(x, z, atan2(target.y - eye.y, Vector2(x - eye.x, z - eye.z).length()))
	for i in 4:
		await process_frame
	var seen: Interactable = main.looking_at
	expect(seen != null and seen.kind == kind, "can see and reach %s at (%d, %d), got %s from %s" % [kind, x, z, seen.kind if seen else "nothing", p.position])
	if seen == null or seen.kind != kind:
		return false
	main.interact()
	await process_frame
	return true


func prop_at(x: float, z: float) -> Array:
	for i in main.data.layout.props.size():
		var p: Dictionary = main.data.layout.props[i]
		if p.at[0] == x and p.at[1] == z:
			return [p.item, "prop_%d" % i]
	return []


func gather(x: float, z: float) -> void:
	var p := prop_at(x, z)
	if await walk_to(x, z, 1.9):
		if await look_and_use(x, z, 0.3, "item"):
			main._on_action("take", p[0])
			expect(not main.world.props.has(p[1]), "took %s" % p[0])


func _run() -> void:
	await process_frame
	if main.get_script() == null or not main.get_script().can_instantiate():
		printerr("PLAYTHROUGH: main.gd did not load")
		quit(1)
		return
	while main.session == null or not main.is_inside_tree() or main.ui.screen != "title":
		await process_frame
	main.data.pack.id = "playthrough_test"
	await wait(2.5)
	await shot("01_title")
	main.start(false)
	await wait(3.0)
	await shot("02_jeep")
	expect(main.player.seated, "starts in the jeep")
	face(main.player.position.x + 0.85, main.player.position.z - 0.6, -0.45)
	for i in 3: await process_frame
	expect(main.looking_at != null and main.looking_at.kind == "glovebox", "glovebox can be reached from the seat")
	for thing in main.world.vehicle.node.get_children():
		if thing is Interactable and thing.kind == "glovebox":
			main.interact(thing)
	await shot("03_note")
	main.ui.close()
	face(main.player.position.x, main.player.position.z - 5, -0.02)
	main.start_slide()
	await wait(1.2)
	await shot("04_slide")
	await wait(3.0)
	expect(main.session.broken_down, "the road breaks")
	await shot("05_after_slide")
	face(main.player.position.x - 5, main.player.position.z - 0.5, -0.2)
	for i in 3: await process_frame
	expect(main.looking_at != null and main.looking_at.kind == "door", "door can be reached from the seat")
	if main.looking_at: main.interact()
	for id in ["wool_layer", "rain_shell", "tinder", "tinder", "cord", "blade"]:
		main._on_action("fetch", id)
	await shot("06_pack")
	main._on_action("leave", null)
	await wait(0.5)
	expect(not main.player.seated, "gets out")
	log_state("road")

	await walk_to(-2.8, -4.2)
	face(16, -20)
	await shot("07_road")
	var trail: PackedVector3Array = main.terrain.path_points("trail")
	var up: PackedVector3Array = main.terrain.path_points("trail_up")
	await walk_to(5, -5)
	await walk_to(trail[1].x, trail[1].z)
	await gather(38.5, -58)
	await walk_to(trail[2].x, trail[2].z)
	log_state("cedar path")
	expect(main.session.climate.state_id() == "fog", "fog meets the player in the forest")
	expect(main.session.journal.has("path_faded"), "the forest warns that the path will fade")
	await gather(37, -92)
	await shot("08_fog")
	if await walk_to(34, -116, 2.1):
		await look_and_use(34, -116, 0.6, "item")
		await shot("09_berries")
		main._on_action("use_here", "berry_edible")
	await gather(29, -134)
	await walk_to(trail[4].x, trail[4].z)
	# The used path ends here. A person follows the river; the script walks the wash.
	Input.action_press("listen")
	await wait(2.0)
	Input.action_release("listen")
	expect(main.session.journal.has("listened_in_fog"), "listening in fog finds the river")
	await walk_to(8, -168, 2.4, 120.0)
	await walk_to(-12, -198, 2.4, 120.0)
	await walk_to(up[0].x, up[0].z, 2.2, 120.0)
	await walk_to(up[1].x, up[1].z)
	log_state("river")
	expect(main.session.journal.places.has("river_anira"), "reaches the river")
	face(-52, -262, -0.12)
	await shot("10_river")
	await walk_to(-42.5, -242, 2.0)
	if await look_and_use(-47, -240, 0.6, "item"):
		main.ui.close()
	await walk_to(up[1].x, up[1].z)
	await walk_to(up[2].x, up[2].z)
	await walk_to(up[3].x, up[3].z)
	await walk_to(up[4].x, up[4].z)
	log_state("spring")
	expect(main.session.journal.places.has("high_spring"), "reaches the spring")
	expect(main.session.journal.practices.get("fog_river", 0) >= 2, "learned to follow the river in fog")
	await walk_to(51, -416.5, 0.8)
	face(54, -418, -0.35)
	await shot("11_spring")
	if await look_and_use(54, -418, 0.4, "item"):
		main._on_action("use", "spring_water")
	await walk_to(up[4].x, up[4].z)
	await gather(47, -446)
	await walk_to(up[5].x, up[5].z)
	await gather(26, -494)
	await walk_to(up[6].x, up[6].z)
	log_state("camp")
	var keeper: Vector3 = main.world.people.keeper.global_position
	var toward := Vector3(-keeper.x, 0, -510 - keeper.z).normalized()
	var from := keeper + toward * 2.3
	await walk_to(from.x, from.z, 0.5)
	for i in 4:
		await look_and_use(keeper.x, keeper.z, 1.2, "person")
		await wait(0.6)
		if i == 2:
			await wait(3)
			await shot("12_keeper")
	expect(main.session.journal.has("taught:fire"), "the keeper teaches fire")
	expect(main.session.journal.practices.get("arrive_well", 0) == 3, "arrived well")
	await walk_to(0, -510)
	await walk_to(up[7].x, up[7].z)
	await walk_to(-29, -533)
	face(-37, -536, 0.02)
	await shot("13_cave_mouth")
	await walk_to(-36.6, -535, 0.8)
	log_state("cave")
	expect(main.session.sheltered, "the cave is shelter")
	if await look_and_use(main.world.hearth.x, main.world.hearth.y, 0.3, "hearth"):
		main._on_action("light", null)
	expect(main.session.fires.burning.any(func(f): return f.tended), "lights the hearth")
	await process_frame
	main._show_hearth()
	while main.session.bag.count_fire("dry") > 0:
		main._on_action("feed", null)
	main.ui.close()
	await wait(2.0)
	face(main.world.hearth.x, main.world.hearth.y, -0.3)
	await shot("14_cave_fire")
	await wait(1.0)
	main.rest(main.session.climate.next_sunrise() - main.session.climate.minutes)
	while main.busy:
		await process_frame
	await wait(1.5)
	log_state("morning")
	expect(main.session.journal.has("rested_night"), "sleeps to first light by the fire")
	expect(FileAccess.file_exists(main.session.save_path()), "resting saves")
	face(-20, -528, 0.0)
	await shot("15_morning")
	await walk_to(-28, -532)
	await walk_to(up[7].x, up[7].z)
	for i in range(8, up.size()):
		if i == up.size() - 1:
			face(up[i].x, up[i].z - 100, 0.0)
		await walk_to(up[i].x, up[i].z, 1.5)
	face(85, -1100, -0.1)
	log_state("edge")
	await shot("16_vista")
	await wait(5.5)
	expect(main.ui.screen == "ending", "the ending shows")
	await shot("17_ending")
	main._on_action("journal", null)
	await shot("18_journal")
	var kept: int = main.session.journal.practices.values().filter(func(s): return s == 3).size()
	expect(kept >= 5, "%d of 6 practices kept" % kept)
	main.ui.close()
	main.start(true)
	await wait(3.0)
	expect(main.session.place == "rest_cave" and not main.player.seated, "Continue returns to the cave")
	DirAccess.remove_absolute(main.session.save_path())
	print("PLAYTHROUGH: %s" % ("passed" if problems.is_empty() else "%d problems" % problems.size()))
	quit(0 if problems.is_empty() else 1)
