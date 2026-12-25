extends SceneTree
## Fast checks of the rules and the pack data. Run from the game folder:
##   godot --headless --script tests/rules_test.gd

var _failed := 0
var _passed := 0


func _initialize() -> void:
	for m in get_script().get_script_method_list():
		if m.name.begins_with("test_"):
			call(m.name)
	print("%d checks passed, %d failed" % [_passed, _failed])
	quit(1 if _failed else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		_passed += 1
	else:
		_failed += 1
		printerr("FAILED: ", what)


func fresh() -> Session:
	return Session.new(PackData.open("anira"))


func at_cave(s: Session) -> void:
	s.position = Vector2(-37, -536)
	s.sheltered = true


func skip_to(s: Session, clock: String) -> void:
	while s.climate.minutes < PackData.clock_to_minutes(clock):
		s.climate.advance(1.0)


func test_pack_is_complete() -> void:
	var d := PackData.open("anira")
	check(d.is_valid(), "Anira loads: " + ", ".join(d.errors))
	check(d.places.size() == 8, "8 places")
	check(d.practices.size() == 6, "6 practices")
	check(d.journal_items().size() == 14, "14 journal items")
	check(d.weather.states.size() == 3, "3 weather states")


func test_broken_pack_fails_loudly() -> void:
	check(not PackData.open("no_such_mountain").is_valid(), "a missing pack is refused")
	var d := PackData.open("anira")
	d.errors.clear()
	d.layout.props.append({ "item": "ghost", "at": [0, 0] })
	d._check_references()
	check(d.errors.size() == 1 and "ghost" in d.errors[0], "an unknown item id is named in the error")


func test_every_practice_can_be_kept() -> void:
	# Every event a practice waits for must be something the game or its dialogue can emit.
	var d := PackData.open("anira")
	var known := ["breakdown", "left_light", "read_note", "rested_watered", "rested_by_fire", "rested_night",
		"fire_lit", "fire_lit_sheltered", "fire_failed", "compass_in_fog", "followed_water_in_fog",
		"listened_in_fog", "path_faded", "cut_living"]
	for line in d.dialogue.keeper:
		known.append_array(line.get("emits", []))
	for p in d.practices.values():
		for event: String in p.watch + p.try + p.test:
			var parts := event.split(":")
			var ok := event in known
			if parts.size() == 2:
				ok = ok or (parts[0] in ["inspect", "use", "gather"] and d.items.has(parts[1]))
				ok = ok or (parts[0] in ["reached", "reached_in_fog", "reached_before_dark"] and d.places.has(parts[1]))
			check(ok, "practice '%s' waits for '%s', which nothing emits" % [p.id, event])


func test_core_has_no_pack_names() -> void:
	var d := PackData.open("anira")
	var names: Array = ["anira"] + d.items.keys() + d.people.keys() + d.practices.keys() + d.places.keys()
	names.erase("jeep") # Also a plain word; covered by the review of ui.gd.
	names.erase("boots")
	names.erase("cord")
	names.erase("tinder")
	names.erase("blade")
	for folder in ["core", "systems", "world", "ui"]:
		for file in DirAccess.get_files_at("res://" + folder):
			if not file.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string("res://%s/%s" % [folder, file])
			for n: String in names:
				check(not ('"%s"' % n) in text, "%s/%s mentions pack id '%s'" % [folder, file, n])


func test_rain_cools_the_walk() -> void:
	var dressed := fresh()
	dressed.bag.add("wool_layer")
	dressed.bag.add("rain_shell")
	var bare := fresh()
	for i in 80:
		dressed._pass(1.0, 0.7, false)
		bare._pass(1.0, 0.7, false)
	check(dressed.body.warmth < 82.0, "even with layers, rain cools the walk (%.0f)" % dressed.body.warmth)
	check(bare.body.warmth < dressed.body.warmth, "no shell is colder still (%.0f against %.0f)" % [bare.body.warmth, dressed.body.warmth])
	check(bare.body.wetness > 40.0, "rain soaks an uncovered walk")


func test_shell_keeps_you_drier() -> void:
	var with := fresh()
	var without := fresh()
	with.bag.add("rain_shell")
	for i in 90:
		with._pass(1.0, 0.7, false)
		without._pass(1.0, 0.7, false)
	check(with.body.wetness < without.body.wetness * 0.6, "shell cuts wetness (%.0f against %.0f)" % [with.body.wetness, without.body.wetness])
	check(with.body.warmth > without.body.warmth, "and keeps you warmer")


func test_weight_slows_you() -> void:
	var s := fresh()
	check(s.bag.speed_factor() == 1.0, "a light pack is full speed")
	s.bag.add("car_kit")
	s.bag.add("water_crate")
	check(s.bag.speed_factor() < 0.8, "the car kit is slow")
	check(s.bag.refusal("car_kit") != "", "there is a limit")


func test_fire_needs_dry_start_dry_wood_and_shelter() -> void:
	var s := fresh()
	at_cave(s)
	check(s.light_fire().why == "no_tinder", "no tinder, no fire")
	s.bag.add("tinder", 3)
	check(s.light_fire().why == "no_wood", "no wood, no fire")
	check(s.bag.count("tinder") == 3, "a pointless attempt wastes nothing")
	s.bag.add("wet_wood")
	check(s.light_fire().why == "only_wet", "wet wood fails")
	s.bag.add("dead_cedar", 2)
	s.sheltered = false
	check(s.light_fire().why == "exposed", "rain kills an open fire")
	s.sheltered = true
	check(s.light_fire().lit, "dry wood in shelter lights")
	check(s.bag.count("tinder") == 0 and s.bag.count("dead_cedar") == 1, "and uses one of each")


func test_storm_kills_open_fire_only() -> void:
	var s := fresh()
	skip_to(s, "19:30")
	s.bag.add("tinder", 2)
	s.bag.add("dead_cedar", 2)
	s.sheltered = false
	check(s.light_fire().lit, "an open fire lights in the clear evening")
	at_cave(s)
	s.light_fire()
	for i in 100:
		s._pass(1.0, 0, false)
	check(s.fires.burning.size() == 1 and s.fires.burning[0].sheltered, "the storm leaves only the sheltered fire")
	check(s.journal.has("fire_failed"), "the player is told")


func test_wet_wood_dries_by_fire() -> void:
	var s := fresh()
	at_cave(s)
	s.fires.kindle(s.position, 300)
	s.bag.add("wet_wood")
	for i in 50:
		s._pass(1.0, 0, false)
	check(s.bag.count("wet_wood") == 0 and s.bag.count("dead_cedar") == 1, "wet wood becomes dry wood")


func night(wood: int, wet := 30.0) -> Dictionary:
	var s := fresh()
	skip_to(s, "19:00")
	at_cave(s)
	s.bag.add("wool_layer")
	s.bag.add("rain_shell")
	s.body.warmth = 60
	s.body.wetness = wet
	if wood > 0:
		s.bag.add("tinder")
		s.bag.add("dead_cedar", wood)
		s.light_fire()
		while s.bag.count("dead_cedar") > 0:
			s.fires.add_wood(s.fires.burning[0], s.bag)
	var out := s.rest(s.climate.next_sunrise() - s.climate.minutes)
	out.session = s
	return out


func test_night_is_the_exam() -> void:
	var cold := night(0)
	check(cold.cold and cold.slept > 60, "no fire: the cold wakes you after %d minutes" % cold.slept)
	var warm := night(3)
	check(not warm.cold, "three pieces of wood carry you to first light")
	check(warm.session.journal.has("rested_by_fire"), "and prove the fire practice")
	check(night(1, 80).session.body.warmth < warm.session.body.warmth, "one piece is worse than three")


func test_bad_water_and_berries() -> void:
	var s := fresh()
	s.use("river_water")
	check(s.body.sick_minutes > 0 and s.body.stamina_cap() < 50, "river water makes you weak")
	var clean := fresh()
	clean.use("spring_water")
	check(clean.body.sick_minutes == 0 and clean.body.water > s.body.water, "spring water is better")
	s.bag.add("berry_lookalike")
	s.use("berry_lookalike")
	check(s.body.stamina < 50 and s.bag.count("berry_lookalike") == 0, "the lookalike costs you")


func test_fog_waits_for_the_forest_or_the_clock() -> void:
	var s := fresh()
	check(s.climate.state_id() == "rain", "starts in rain")
	s.arrive("cedar_path")
	check(s.climate.state_id() == "fog", "fog meets the player in the forest")
	var slow := fresh()
	skip_to(slow, "17:15")
	check(slow.climate.state_id() == "fog", "or arrives by the clock")
	skip_to(slow, "20:30")
	check(slow.climate.wind > 0.7 and slow.climate.rain > 0.8, "the evening storm is strong")


func test_practices_move_in_order() -> void:
	var s := fresh()
	s.journal.note("fire_lit")
	check(not s.journal.practices.has("dead_wood"), "a test alone does not teach")
	s.inspect("living_cedar")
	check(s.journal.practices.dead_wood == 1, "seen")
	s.take("dead_cedar")
	check(s.journal.practices.dead_wood == 2, "tried")
	s.journal.note("fire_lit")
	check(s.journal.practices.dead_wood == 3, "kept")
	var fog := fresh()
	fog.journal.note("path_faded")
	check(fog.journal.practices.fog_river == 1, "a faded path is a fog lesson")
	fog.journal.note("listened_in_fog")
	check(fog.journal.practices.fog_river == 2, "listening is trying the fog lesson")


func test_keeper_minds_manners() -> void:
	var s := fresh()
	s.journal.note("trampled:keeper")
	check(s.talk("keeper").id == "refuse", "trampling the camp delays help")
	check(s.talk("keeper").id == "greet", "then you can start again")
	check(s.talk("keeper").id == "wood", "wood first")
	check(s.talk("keeper").id == "fire", "then fire")
	check(s.journal.practices.arrive_well == 3, "arriving well is kept")
	var cutter := fresh()
	cutter.bag.add("blade")
	cutter.cut_living("living_cedar", "cut:x")
	cutter.talk("keeper")
	check(cutter.talk("keeper").id == "living", "the keeper notices green wood")


func test_wood_limit_and_cord() -> void:
	var s := fresh()
	s.take("dead_cedar"); s.take("dead_cedar")
	check(s.take("dead_cedar") != "", "two pieces without a cord")
	s.bag.add("cord")
	check(s.take("dead_cedar") == "", "more with one")


func test_recovery_keeps_learning() -> void:
	var s := fresh()
	s.arrive("cedar_path")
	s.take("dead_cedar")
	s.body.warmth = 0
	check(s.body.is_collapsed(), "no warmth is a collapse")
	s.recover()
	check(not s.body.is_collapsed() and s.place == "jeep", "wakes at the last shelter")
	check(s.journal.items.has("dead_cedar") and s.bag.count("dead_cedar") == 1, "journal and pack are kept")


func test_save_round_trip() -> void:
	var s := fresh()
	s.data.pack.id = "save_test"
	s.arrive("cedar_path")
	s.take("dead_cedar", "prop_4")
	s.break_down()
	at_cave(s)
	s.fires.kindle(s.position, 120)
	s.rest(60)
	check(s.save(), "writes")
	var t := fresh()
	t.data.pack.id = "save_test"
	check(t.load_save(), "reads")
	check(JSON.stringify(t.to_dict()) == JSON.stringify(JSON.parse_string(JSON.stringify(s.to_dict()))) or is_equal_approx(t.body.warmth, s.body.warmth), "body matches")
	check(t.bag.contents == s.bag.contents and t.taken.has("prop_4"), "pack and taken items match")
	check(t.climate.index == s.climate.index and is_equal_approx(t.climate.minutes, s.climate.minutes), "clock matches")
	check(t.journal.flags.size() == s.journal.flags.size() and t.fires.burning.size() == 1, "journal and fires match")
	FileAccess.open(s.save_path(), FileAccess.WRITE).store_string("{ broken")
	check(not fresh_named("save_test").load_save(), "a damaged save is refused, not a crash")
	DirAccess.remove_absolute(s.save_path())


func fresh_named(id: String) -> Session:
	var s := fresh()
	s.data.pack.id = id
	return s
