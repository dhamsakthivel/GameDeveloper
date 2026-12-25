extends Node3D
## Connects the rules (Session), the world and the screens. Which mountain is loaded
## comes from --pack=<id>, or from DEFAULT_PACK.

const DEFAULT_PACK := "anira"
const REACH := 3.0

var data: PackData
var session: Session
var settings: Settings
var terrain := Terrain.new()
var world := WorldBuilder.new()
var ambience := Ambience.new()
var player := Player.new()
var ui := GameUI.new()
var playing := false
var busy := false ## True during fades and staged moments.
var looking_at: Interactable
var _ray := RayCast3D.new()
var _inspecting: Interactable
var _inspect_id := ""
var _return_to_pack := ""
var _fires: Array[FireView] = []
var _cabin_seconds := 0.0
var _slide := -1.0
var _trampling := false
var _breath := 2.0
var _options_from := ""
var _seat_warned := false


func _ready() -> void:
	settings = Settings.open()
	ui.settings = settings
	add_child(ui)
	var pack_id := DEFAULT_PACK
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--pack="):
			pack_id = arg.trim_prefix("--pack=")
	data = PackData.open(pack_id)
	if not data.is_valid():
		for e in data.errors:
			push_error(e)
		ui.show_errors(data.errors)
		return
	session = Session.new(data)
	ui.session = session
	await get_tree().process_frame
	add_child(terrain)
	terrain.build(data.layout)
	add_child(world)
	world.build(data, terrain)
	player.session = session
	player.terrain = terrain
	player.settings = settings
	add_child(player)
	_ray.collision_mask = Interactable.LAYER
	_ray.target_position = Vector3(0, 0, -REACH)
	player.camera.add_child(_ray)
	add_child(ambience)
	ambience.setup(session, terrain, player)
	ambience.shelter_mouth = world.shelter_mouth
	ambience.distant = world.distant
	ambience.shelter_wall = world.shelter_wall
	for n in get_tree().get_nodes_in_group("spring"):
		var trickle: AudioStreamPlayer3D = n.get_node("Trickle")
		trickle.stream = ambience.bank.sounds.spring
		trickle.play()
	player.stepped.connect(ambience.footstep)
	ui.act.connect(_on_action)
	ui.closed.connect(_on_closed)
	_connect_session()
	_sync_world()
	_title()


func _connect_session() -> void:
	session.said.connect(ui.say)
	session.collapsed.connect(_on_collapsed)
	session.journal.learned.connect(_on_learned)
	session.fires.changed.connect(_refresh_fires)


# --- Starting and stopping -------------------------------------------------------

func _title() -> void:
	playing = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ui.show_title(FileAccess.file_exists(session.save_path()))
	player.seated = true
	# The title looks down the road, past the jeep.
	var spot := world.on_ground(-3.1, 9.0) + Vector3.UP * 0.4
	player.place_at(spot, deg_to_rad(-20))
	player.pitch = 0.02
	player.camera.rotation.x = player.pitch
	ui.fade(false, 1.6)


func _new_session() -> void:
	session = Session.new(data)
	for holder in [ui, player, ambience]:
		holder.session = session
	_connect_session()


func start(from_save: bool) -> void:
	busy = true
	await ui.fade(true, 0.5)
	_new_session()
	ui.clear_said()
	if from_save and not session.load_save():
		session = null
		_new_session()
		from_save = false
		ui.say("The old save could not be read, so this is a new walk.")
	_sync_world()
	if session.journal.has("left_vehicle") and session.place != data.pack.start.place:
		_stand_at(session.position, session.yaw)
	else:
		_sit_in_vehicle()
	ui.close()
	ui.hud.visible = true
	playing = true
	busy = false
	_seat_warned = false
	_grab_mouse()
	if not session.broken_down:
		for line in data.pack.arrival.opening:
			ui.say(line)
	if player.seated:
		ui.say("You are still in the jeep. Move the mouse to look. Walking starts after you get out.")
	await ui.fade(false, 1.4)


func _sync_world() -> void:
	# Rebuild anything taken in an earlier walk by reloading the props that are missing.
	for i in data.layout.props.size():
		var key := "prop_%d" % i
		if session.taken.has(key):
			world.remove_prop(key)
		elif not world.props.has(key):
			world._prop(data.layout.props[i], key)
	world.vehicle_power(not session.broken_down)
	world.slide_to(1.0 if session.broken_down else 0.0)
	_slide = -1.0
	_cabin_seconds = 0.0
	_refresh_fires()


func _sit_in_vehicle() -> void:
	player.seated = true
	player.place_at(world.vehicle.seat - Vector3.UP * 1.65, deg_to_rad(data.layout.spawn.yaw_deg))
	player.camera.position.y = 1.65
	player.pitch = -0.06
	player.camera.rotation.x = player.pitch
	session.place = data.pack.start.place


func _stand_at(at: Vector2, facing: float) -> void:
	player.seated = false
	player.place_at(world.on_ground(at.x, at.y) + Vector3.UP * 0.15, facing)


func _grab_mouse() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# --- Every frame -----------------------------------------------------------------

func _process(delta: float) -> void:
	if session == null or not playing:
		return
	for f in _fires:
		f.visible = f.source.minutes > 0.0
	if busy or ui.screen != "":
		return
	_read_surroundings()
	session.tick(delta, player.effort, player.slope)
	_cabin(delta)
	_places()
	_manners()
	_look()
	_warn_if_seated()
	_compass()
	_listen()
	_breath -= delta * (1.0 + player.effort * 0.6)
	if _breath < 0.0:
		_breath = 3.4
		if session.climate.air() + session.climate.daylight() * 3.0 < 6.0 and not player.seated:
			player.breath.restart()


func _read_surroundings() -> void:
	session.position = Vector2(player.position.x, player.position.z)
	session.yaw = player.rotation.y
	session.river_distance = terrain.river_distance(player.position.x, player.position.z)
	session.in_river = session.river_distance < data.layout.water.half_width * 0.8 and not player.seated
	session.sheltered = player.seated or _inside_shelter()


func _inside_shelter() -> bool:
	for id in data.places:
		if data.places[id].save and id != data.pack.start.place and _is_in(id):
			return true
	return false


func _is_in(id: String) -> bool:
	var p: Dictionary = data.layout.places[id]
	return session.position.distance_to(Vector2(p.at[0], p.at[1])) < p.radius


func _cabin(delta: float) -> void:
	if not session.broken_down:
		_cabin_seconds += delta
		if _slide < 0.0 and _cabin_seconds > data.pack.arrival.seconds_until_break:
			start_slide()
	if _slide >= 0.0 and _slide < 1.0:
		_slide = minf(1.0, _slide + delta / 2.6)
		world.slide_to(_slide)
		if _slide >= 0.55 and not session.broken_down:
			ambience.play("stall", -4)
			world.vehicle_power(false)
			session.break_down()
			for line in data.pack.arrival["break"]:
				ui.say(line)


func start_slide() -> void:
	if _slide >= 0.0 or session.broken_down:
		return
	_slide = 0.0
	ui.clear_said()
	ambience.play("slide", 2)
	player.shake(1.1)


func _places() -> void:
	if player.seated:
		return
	var here := ""
	var best := INF
	for id in data.layout.places:
		var p: Dictionary = data.layout.places[id]
		if _is_in(id) and p.radius < best:
			best = p.radius
			here = id
	if here == session.place:
		return
	if here == "":
		session.place = ""
		return
	if session.arrive(here):
		ui.say(data.places[here].thought)
		if here == data.pack.ending.place and not session.ended:
			session.ended = true
			_open_ending()


func _open_ending() -> void:
	busy = true
	await get_tree().create_timer(4.0).timeout
	busy = false
	_release()
	ui.show_ending()


func _manners() -> void:
	var on := false
	for zone in world.trample_zones:
		if session.position.distance_to(zone.at) < zone.radius:
			on = true
			if not _trampling:
				session.journal.note("trampled:" + zone.person)
				ui.say("Your boot leaves mud where someone sleeps." if zone == world.trample_zones[0] else "Ash and stones scatter under your boot.")
	_trampling = on


func _look() -> void:
	# Standing in the shallows counts as reaching the water.
	_ray.hit_from_inside = not player.seated
	_ray.force_raycast_update()
	looking_at = _ray.get_collider() as Interactable
	# From inside, the cabin itself is not a thing to look at.
	if looking_at and looking_at.kind == "vehicle" and player.seated:
		looking_at = null
	elif looking_at and player.seated and looking_at.kind == "door" and not session.broken_down:
		looking_at = null
	elif looking_at and not player.seated and looking_at.kind in ["glovebox", "radio", "phone", "door"]:
		looking_at = null
	if looking_at:
		ui.set_prompt("[%s]  %s" % [settings.key_name("interact"), looking_at.prompt])
	elif player.seated and session.broken_down:
		ui.set_prompt("[%s]  Get out and choose what to carry" % settings.key_name("interact"))
	elif player.seated:
		ui.set_prompt("Look around the cabin. The road ahead is about to shut.")
	else:
		ui.set_prompt("")
	for id in world.people:
		var who: Node3D = world.people[id]
		var to := player.position - who.global_position
		if to.length() < 9.0:
			who.global_rotation.y = lerp_angle(who.global_rotation.y, atan2(-to.x, -to.z), 0.04)


func _compass() -> void:
	if not Input.is_action_pressed("compass") or session.bag.worn("compass") == 0.0:
		ui.set_compass("")
		return
	var turn := player.rotation.y
	var foggy := session.climate.is_foggy()
	if foggy:
		var t := Time.get_ticks_msec() / 1000.0
		turn += sin(t * 0.9) * 1.8 + sin(t * 2.3) * 0.9
		if not session.journal.has("compass_in_fog"):
			session.journal.note("compass_in_fog")
			ui.say("The arrow will not settle. You can still hear the river.")
	var names := ["N", "NW", "W", "SW", "S", "SE", "E", "NE"]
	var heading: String = names[int(roundf(fposmod(turn, TAU) / (TAU / 8.0))) % 8]
	var jeep := Vector2(data.layout.spawn.vehicle[0], data.layout.spawn.vehicle[1])
	ui.set_compass("Facing %s?  The arrow swings." % heading if foggy else "Facing %s.  %s is %d m back." % [heading, data.places[data.pack.start.place].name, int(session.position.distance_to(jeep))])


func _warn_if_seated() -> void:
	if _seat_warned or not player.seated or busy or ui.screen != "":
		return
	if Input.get_vector("left", "right", "forward", "back") == Vector2.ZERO:
		return
	_seat_warned = true
	if session.broken_down:
		ui.say("You cannot walk from the seat. Press %s to get out, then choose what to carry." % settings.key_name("interact"))
	else:
		ui.say("The jeep is still your seat. Wait for the road to shut, then press %s to get out." % settings.key_name("interact"))


func _listen() -> void:
	var on := Input.is_action_pressed("listen") and not player.seated
	session.listening = on
	ambience.listening = on
	if on and session.climate.is_foggy() and not session.journal.has("listened_hint"):
		session.journal.note("listened_hint")
		ui.say("Stand still. The river is the path now.")


# --- Input -----------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not playing or busy or ui.screen != "":
		return
	if event is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or OS.has_feature("web")):
		settings.using_pad = false
		player.look(event.relative)
	elif event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		settings.using_pad = false
		_grab_mouse()
	elif event is InputEventJoypadButton and event.pressed:
		settings.using_pad = true
	elif event is InputEventJoypadMotion and absf(event.axis_value) > 0.4:
		settings.using_pad = true


func _input(event: InputEvent) -> void:
	if session == null:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		settings.using_pad = false
		if ui.is_waiting_for_key():
			ui.take_key(event.physical_keycode if event.physical_keycode else event.keycode, _options_from)
			get_viewport().set_input_as_handled()
			return
	elif event is InputEventJoypadButton and event.pressed:
		settings.using_pad = true
	else:
		return
	if not playing or busy:
		return
	var escape: bool = event.is_action("pause") or (event is InputEventKey and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE))
	if ui.screen != "":
		var same_key := (ui.screen == "pack" and event.is_action("pack")) or (ui.screen == "journal" and event.is_action("journal"))
		if (escape or same_key) and ui.screen != "ending":
			if ui.screen == "options":
				_on_action("options_done", _options_from)
			else:
				_on_action("close", null)
			get_viewport().set_input_as_handled()
		return
	if escape:
		_open_pause()
	elif event.is_action("interact"):
		interact()
	elif event.is_action("fire"):
		try_fire()
	elif event.is_action("journal"):
		_release()
		ambience.play("page", -14)
		ui.show_journal()
	elif event.is_action("pack"):
		open_pack()
	else:
		return
	get_viewport().set_input_as_handled()


func _release() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.frozen = true


func _on_closed() -> void:
	player.frozen = false
	_inspecting = null
	_return_to_pack = ""
	if playing:
		_grab_mouse()


func _open_pause() -> void:
	_release()
	ui.show_menu("Paused", [session.journal.guidance()], [
		["Back to the walk", "close"], ["Journal", "journal"], ["Options", "options", "pause"],
		["Leave to the title. You keep your last rest.", "to_title"]], "pause")


func open_pack() -> void:
	_release()
	ambience.play("page", -16, 0.7)
	var at_store: bool = session.place == data.pack.start.place or player.seated
	ui.show_pack(at_store, "Your pack")


# --- Doing things ----------------------------------------------------------------

func interact(target: Interactable = null) -> void:
	var it := target if target else looking_at
	if it == null:
		if player.seated and session.broken_down:
			_release()
			ui.show_pack(true, "What will you carry?", true)
			ui.say(data.pack.arrival.leave_prompt if not session.journal.has("left_vehicle") else "")
		elif player.seated:
			ui.say("Stay seated until the road shuts. Then press %s to get out." % settings.key_name("interact"))
		return
	match it.kind:
		"item":
			_inspecting = it
			_inspect_id = it.id
			session.inspect(it.id)
			_release()
			_show_inspect()
		"glovebox":
			_release()
			session.journal.note("read_note")
			var a: Dictionary = data.pack.arrival
			ambience.play("page", -12)
			ui.show_note(a.note_title, a.note, a.note_sign)
		"radio":
			ui.say("Dead." if session.broken_down else "Static, half a song, then static.")
		"phone":
			ui.say("No signal. The map is a blank square." if session.broken_down else "One bar. The map still thinks there is a road.")
		"door":
			_release()
			ui.show_pack(true, "What will you carry?", true)
			ui.say(data.pack.arrival.leave_prompt if not session.journal.has("left_vehicle") else "")
		"vehicle":
			_release()
			ui.show_menu(data.places[it.id].name, [data.places[it.id].note], [
				["Get in out of the weather", "enter"], ["Open the store", "store_open"], ["Leave it", "close"]])
		"hearth":
			_release()
			_show_hearth()
		"shelter":
			_release()
			_show_rest()
		"person":
			_talk(it.id)
		"fire":
			_release()
			_show_hearth()


func _show_inspect(message := "") -> void:
	var item: Dictionary = data.items[_inspect_id]
	var options := []
	if _inspecting:
		if item.get("source", false):
			if item.has("effects"):
				options.append([item.verb, "use", _inspect_id])
			if item.has("cut_gives") and session.bag.worn("carve") > 0.0:
				options.append(["Cut a branch", "cut", _inspect_id])
		else:
			options.append(["Take it", "take", _inspect_id])
			if item.has("effects"):
				options.append([item.verb, "use_here", _inspect_id])
		options.append(["Leave it", "close"])
	else:
		if item.has("effects") and session.bag.count(_inspect_id) > 0:
			options.append([item.verb, "use", _inspect_id])
		if item.has("carve_into") and session.bag.count(_inspect_id) > 0:
			options.append(["Shave it into tinder", "carve", _inspect_id, session.bag.worn("carve") > 0.0])
		options.append(["Back", "back_to_pack"])
	ui.show_inspect(item, options, message)


func try_fire() -> void:
	if player.seated:
		ui.say("Not in here.")
		return
	if not session.fires.nearest(session.position, 3.0).is_empty():
		_release()
		_show_hearth()
		return
	var at := session.position
	if session.sheltered:
		at = world.hearth
	else:
		var ahead := -player.global_basis.z * 1.5
		at += Vector2(ahead.x, ahead.z)
	var before := session.position
	session.position = at
	var result := session.light_fire()
	session.position = before
	ambience.play("wood", -8)
	ui.say(result.line)


func _show_hearth() -> void:
	var fire := session.fires.nearest(session.position, 5.0)
	var lines: Array = []
	var options := []
	if fire.is_empty():
		var bag := session.bag
		lines = ["Cold ash. The wall behind it is black with old smoke.",
			"You have %d dry, %d wet, and tinder for %d." % [bag.count_fire("dry"), bag.count_fire("wet"), bag.count_fire("tinder")]]
		options = [["Build a fire", "light"], ["Leave it", "close"]]
	else:
		var hours: float = fire.minutes / 60.0
		lines = ["It will burn for about %s more." % ("half an hour" if hours < 0.75 else ("an hour" if hours < 1.5 else "%d hours" % roundi(hours)))]
		options = [["Add dead wood  (%d left)" % session.bag.count_fire("dry"), "feed", null, session.bag.count_fire("dry") > 0], ["Sit and warm up for half an hour", "warm"], ["Leave it", "close"]]
	ui.show_menu("The hearth" if session.sheltered else "The fire", lines, options)


func _show_rest(message := "") -> void:
	var fire := session.fires.nearest(session.position, 7.0)
	var lines := [message]
	if session.climate.daylight() < 0.75 or session.climate.minutes < session.climate.next_sunrise() - 900.0:
		lines.append("There is a fire." if not fire.is_empty() else "There is no fire. The cold will wake you.")
	ui.show_menu("Rest", lines, [
		["Rest one hour", "rest", 60.0],
		["Rest until first light", "rest", session.climate.next_sunrise() - session.climate.minutes],
		["Get up", "stand" if player.seated else "close"]])


func rest(minutes: float) -> void:
	busy = true
	await ui.fade(true)
	var result := session.rest(minutes)
	_refresh_fires()
	var saved := session.save()
	await get_tree().create_timer(0.8).timeout
	ui.fade(false)
	busy = false
	var line := "First light. The storm has gone through." if session.climate.daylight() > 0.15 and result.slept > 180.0 else "You rest."
	if result.cold:
		line = "The cold wakes you after %d hours." % maxi(1, roundi(result.slept / 60.0)) if result.slept > 40 else "You are too cold to sleep."
	ui.close()
	ui.say(line)
	ui.celebrate("Your walk is saved" if saved else "This walk could not be saved")


func _talk(id: String) -> void:
	var said := session.talk(id)
	if said.is_empty():
		return
	ui.clear_said()
	for line in said.lines:
		ui.say("%s:  “%s”" % [data.people[id].name, line])
	if said.get("demonstrates", "") == "fire":
		session.fires.kindle(world.camp_fire, 70.0)
		ambience.play("wood", -6)


func _on_action(action: String, value: Variant) -> void:
	match action:
		"start": start(false)
		"continue": start(true)
		"quit": get_tree().quit()
		"options":
			_options_from = value
			ui.show_options(value)
		"options_done":
			settings.save()
			if value == "title": ui.show_title(FileAccess.file_exists(session.save_path()))
			else: _open_pause()
		"rebind": ui.wait_for_key(value, _options_from)
		"close": ui.close()
		"journal": ui.show_journal()
		"tab": ui.set_journal_tab(value)
		"to_title", "finish":
			if action == "finish":
				session.save()
			ui.close()
			_title()
		"take":
			var why := session.take(value, _inspecting.key)
			if why != "":
				_show_inspect(why)
				return
			world.remove_prop(_inspecting.key)
			ambience.play("wood", -12, 1.3)
			ui.close()
		"use", "use_here":
			if action == "use_here":
				session.take(value, _inspecting.key)
				world.remove_prop(_inspecting.key)
			ambience.play("drink", -10)
			session.use(value)
			ui.close()
		"cut":
			var why := session.cut_living(value, "cut:" + _inspecting.key)
			if why != "":
				_show_inspect(why)
				return
			ambience.play("wood", -4)
			ui.close()
			ui.say("It bends, then tears. The wood is green and wet.")
		"carve":
			session.carve(value)
			ambience.play("wood", -10, 1.5)
			open_pack()
		"look":
			_inspecting = null
			_inspect_id = value
			session.inspect(value)
			_return_to_pack = ui.screen
			_show_inspect()
		"back_to_pack":
			open_pack()
		"store", "fetch": _move_item(value, action == "store")
		"leave": _leave_vehicle()
		"enter":
			ui.close()
			_sit_in_vehicle()
			session.arrive(data.pack.start.place)
			_release()
			_show_rest()
		"stand":
			ui.close()
			_leave_vehicle()
		"store_open":
			ui.show_pack(true, data.places[data.pack.start.place].name)
		"light":
			ui.close()
			try_fire()
		"feed":
			session.fires.add_wood(session.fires.nearest(session.position, 5.0), session.bag)
			ambience.play("wood", -6)
			_show_hearth()
		"warm":
			busy = true
			await ui.fade(true, 0.5)
			session.rest(30.0)
			_refresh_fires()
			busy = false
			ui.close()
			ui.fade(false, 0.5)
		"rest": rest(value)


func _move_item(id: String, to_store: bool) -> void:
	var from := session.bag if to_store else session.storage
	var to := session.storage if to_store else session.bag
	var why := "" if to_store else session.bag.refusal(id)
	if why == "" and from.remove(id):
		to.add(id)
	ui.show_pack(true, "What will you carry?" if player.seated else "Your pack", player.seated, why)


func _leave_vehicle() -> void:
	ui.close()
	session.leave_vehicle()
	var exit: Array = data.layout.spawn.vehicle_exit
	_stand_at(Vector2(exit[0], exit[1]), deg_to_rad(data.layout.spawn.yaw_deg))


# --- Reactions -------------------------------------------------------------------

func _on_learned(kind: String, id: String, stage: int) -> void:
	if not playing:
		return
	match kind:
		"item": ui.celebrate("Journal: " + data.items[id].name)
		"place": ui.celebrate(data.places[id].name)
		"practice":
			if stage >= Journal.Stage.TRIED:
				ambience.play("learn", -12)
			ui.celebrate("%s: %s" % [Journal.STAGE_NAMES[stage], data.practices[id].name])


func _on_collapsed() -> void:
	if busy:
		return
	busy = true
	player.frozen = true
	await ui.fade(true, 1.4)
	session.recover()
	if session.last_shelter == data.pack.start.place:
		_sit_in_vehicle()
	else:
		var p: Dictionary = data.layout.places[session.last_shelter]
		_stand_at(Vector2(p.at[0], p.at[1]), player.rotation.y)
	_refresh_fires()
	player.frozen = false
	busy = false
	ui.clear_said()
	ui.say(data.pack.recovery.line)
	ui.fade(false, 1.6)


func _refresh_fires() -> void:
	for f in _fires:
		f.queue_free()
	_fires.clear()
	for fire in session.fires.burning:
		var view := FireView.make(fire, world.on_ground(fire.x, fire.z), ambience.bank.sounds.fire)
		if fire.tended:
			Interactable.make(view, "fire", "", "Tend the fire", Vector3(1.4, 1.0, 1.4), Vector3(0, 0.4, 0))
		add_child(view)
		_fires.append(view)
