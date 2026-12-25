class_name GameUI
extends CanvasLayer
## Every screen, built in code from one theme. Emits choices; never changes the rules itself.

signal closed
signal act(action: String, value: Variant)

const INK := Color("#e9e6da")
const SOFT := Color("#a9b0a6")
const EMBER := Color("#f0a04b")
const COLD := Color("#8fb8cf")
const PANEL := Color(0.067, 0.09, 0.086, 0.95)
const LINE := Color(0.91, 0.9, 0.85, 0.16)

var session: Session
var settings: Settings
var screen := ""
var hud := Control.new()
var serif: Font = load("res://fonts/alegreya-latin-400-normal.woff2")
var serif_bold: Font = load("res://fonts/alegreya-latin-700-normal.woff2")
var sans: Font = load("res://fonts/alegreya-sans-latin-400-normal.woff2")
var sans_bold: Font = load("res://fonts/alegreya-sans-latin-700-normal.woff2")
var _root := Control.new()
var _modal: Control
var _prompt := Label.new()
var _said := Label.new()
var _state := Label.new()
var _clock := Label.new()
var _learned := Label.new()
var _meters: Dictionary = {}
var _meter_box := VBoxContainer.new()
var _frost := ColorRect.new()
var _black := ColorRect.new()
var _compass := Label.new()
var _said_queue: Array[String] = []
var _said_left := 0.0
var _learned_queue: Array[String] = []
var _learned_left := 0.0
var _journal_tab := "practices"
var _waiting_action := ""


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = _make_theme()
	add_child(_root)
	_build_overlay()
	_build_hud()


func _make_theme() -> Theme:
	var t := Theme.new()
	t.default_font = sans
	t.default_font_size = 20
	t.set_color("font_color", "Label", INK)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(1, 1, 1, 0.05)
	flat.set_corner_radius_all(4)
	flat.content_margin_left = 16
	flat.content_margin_right = 16
	flat.content_margin_top = 9
	flat.content_margin_bottom = 9
	var hover := flat.duplicate()
	hover.bg_color = Color(0.94, 0.63, 0.29, 0.2)
	var focus := flat.duplicate()
	focus.bg_color = Color.TRANSPARENT
	focus.border_color = EMBER
	focus.set_border_width_all(2)
	var off := flat.duplicate()
	off.bg_color = Color(1, 1, 1, 0.02)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		t.set_stylebox(state, "Button", { "normal": flat, "hover": hover, "pressed": hover, "focus": focus, "disabled": off }[state])
	t.set_color("font_color", "Button", INK)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_focus_color", "Button", INK)
	t.set_color("font_disabled_color", "Button", Color(SOFT, 0.5))
	return t


# --- Small builders ------------------------------------------------------------

func _label(text: String, size := 20, color := INK, font: Font = null, wrap := false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if font:
		l.add_theme_font_override("font", font)
	if wrap:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


func _button(text: String, action: String, value: Variant = null, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.pressed.connect(func(): act.emit(action, value))
	return b


func _rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size.y = 1
	return r


## Opens a centred panel and returns the column to fill.
func _open(name: String, width := 620.0, dim := 0.45) -> VBoxContainer:
	_clear_modal()
	screen = name
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_modal)
	var shade := ColorRect.new()
	shade.color = Color(0.02, 0.03, 0.03, dim)
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(shade)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal.add_child(centre)
	var panel := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = PANEL
	style.set_corner_radius_all(6)
	style.set_content_margin_all(32)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size.x = width
	centre.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	panel.add_child(col)
	_prompt.text = ""
	return col


func _clear_modal() -> void:
	if _modal:
		_modal.queue_free()
		_modal = null


func close() -> void:
	if screen == "":
		return
	_clear_modal()
	screen = ""
	closed.emit()


func _focus_first(col: Control) -> void:
	for b in col.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus.call_deferred()
			return


# --- HUD -----------------------------------------------------------------------

func _build_overlay() -> void:
	var shader := Shader.new()
	shader.code = """
shader_type canvas_item;
uniform float cold;
uniform float wet;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float edge = smoothstep(0.45, 1.45, length(p));
	vec3 tint = mix(vec3(0.02, 0.03, 0.04), vec3(0.62, 0.76, 0.86), cold);
	COLOR = vec4(tint, edge * (0.28 + cold * 0.55 + wet * 0.12));
}
"""
	var mat := ShaderMaterial.new()
	mat.shader = shader
	_frost.material = mat
	_frost.set_anchors_preset(Control.PRESET_FULL_RECT)
	_frost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_frost)


func _build_hud() -> void:
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(hud)
	var dot := ColorRect.new()
	dot.color = Color(INK, 0.55)
	dot.size = Vector2(4, 4)
	dot.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(dot)
	_shadowed(_prompt, 21, INK, sans_bold)
	_place(_prompt, 0.5, 0.5, 46)
	_shadowed(_said, 25, INK, serif)
	_place(_said, 0.5, 1.0, -120)
	_said.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_shadowed(_state, 20, COLD, sans_bold)
	_place(_state, 0.5, 1.0, -52)
	_shadowed(_learned, 21, EMBER, sans_bold)
	_place(_learned, 0.5, 0.0, 34)
	_shadowed(_compass, 22, INK, sans_bold)
	_place(_compass, 0.5, 0.0, 76)
	_clock.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_shadowed(_clock, 19, SOFT, sans)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock.anchor_left = 1.0
	_clock.offset_left = -330
	_clock.offset_right = -28
	_clock.offset_top = 24
	_meter_box.anchor_top = 1.0
	_meter_box.anchor_bottom = 1.0
	_meter_box.offset_left = 28
	_meter_box.offset_right = 210
	_meter_box.offset_top = -190
	_meter_box.offset_bottom = -26
	_meter_box.alignment = BoxContainer.ALIGNMENT_END
	_meter_box.add_theme_constant_override("separation", 7)
	_meter_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(_meter_box)
	for m in [["warmth", "Warmth", EMBER], ["wetness", "Wet", COLD], ["stamina", "Breath", Color("#c9d3a3")], ["water", "Water", Color("#7fb3b0")], ["food", "Food", Color("#c98c7a")]]:
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var name_label := _label(m[1], 16, INK)
		name_label.custom_minimum_size.x = 62
		name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
		row.add_child(name_label)
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(110, 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var back := StyleBoxFlat.new()
		back.bg_color = Color(0, 0, 0, 0.45)
		back.set_corner_radius_all(3)
		var fill := StyleBoxFlat.new()
		fill.bg_color = m[2]
		fill.set_corner_radius_all(3)
		bar.add_theme_stylebox_override("background", back)
		bar.add_theme_stylebox_override("fill", fill)
		row.add_child(bar)
		_meter_box.add_child(row)
		_meters[m[0]] = [row, bar]
	_black.color = Color(0.02, 0.025, 0.025, 1)
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_black)


func _shadowed(l: Label, size: int, color: Color, font: Font) -> void:
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_font_override("font", font)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_y", 1)
	l.add_theme_constant_override("shadow_outline_size", 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(l)


func _place(l: Label, x: float, y: float, offset: float) -> void:
	l.anchor_left = x
	l.anchor_right = x
	l.anchor_top = y
	l.anchor_bottom = y
	l.offset_left = -400
	l.offset_right = 400
	l.offset_top = offset
	l.offset_bottom = offset + 30


func set_prompt(text: String) -> void:
	_prompt.text = text


func set_compass(text: String) -> void:
	_compass.text = text


func say(line: String) -> void:
	if line != "":
		_said_queue.append(line)


func clear_said() -> void:
	_said_queue.clear()
	_said_left = 0.0


func celebrate(line: String) -> void:
	_learned_queue.append(line)


func fade(to_black: bool, seconds := 0.8) -> void:
	var tween := create_tween()
	tween.tween_property(_black, "color:a", 1.0 if to_black else 0.0, seconds)
	await tween.finished


func _process(delta: float) -> void:
	# Lines and notices wait while a screen is open, so none are missed behind it.
	hud.modulate.a = 1.0 if screen == "" else 0.0
	if screen != "":
		return
	_said_left -= delta
	if _said_left <= 0.0:
		_said.text = "" if _said_queue.is_empty() else _said_queue.pop_front()
		_said_left = 0.2 if _said.text == "" else 2.2 + _said.text.length() * 0.05
	_learned_left -= delta
	if _learned_left <= 0.0:
		_learned.text = "" if _learned_queue.is_empty() else _learned_queue.pop_front()
		_learned_left = 0.2 if _learned.text == "" else 2.8
	if session == null:
		return
	var b := session.body
	_state.text = b.describe()
	_clock.text = "%s, %s" % [session.climate.part_of_day(), session.climate.state().name.to_lower()]
	_frost.material.set_shader_parameter("cold", clampf((45.0 - b.warmth) / 45.0, 0, 1))
	_frost.material.set_shader_parameter("wet", b.wetness / 100.0)
	# A meter shows itself only when it has something to say, unless pinned in options.
	var shown := {
		"warmth": b.warmth < 65, "wetness": b.wetness > 30, "stamina": b.stamina < 85,
		"water": b.water < 35, "food": b.food < 30,
	}
	for key in _meters:
		var row: Control = _meters[key][0]
		row.modulate.a = move_toward(row.modulate.a, 1.0 if shown[key] or settings.hud_always else 0.0, delta * 1.5)
		_meters[key][1].value = b.get(key)


# --- Screens -------------------------------------------------------------------

func show_title(has_save: bool) -> void:
	hud.visible = false
	_clear_modal()
	screen = "title"
	_modal = Control.new()
	_modal.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_modal)
	var col := VBoxContainer.new()
	col.anchor_top = 0.5
	col.anchor_bottom = 0.5
	col.offset_left = 88
	col.offset_right = 640
	col.offset_top = -190
	col.add_theme_constant_override("separation", 12)
	_modal.add_child(col)
	var heading := _label(session.data.pack.title, 74, INK, serif_bold)
	heading.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.5))
	heading.add_theme_constant_override("shadow_outline_size", 10)
	col.add_child(heading)
	var line := _label(session.data.pack.fantasy_line, 25, INK, serif, true)
	line.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	line.add_theme_constant_override("shadow_outline_size", 8)
	col.add_child(line)
	var gap := Control.new()
	gap.custom_minimum_size.y = 18
	col.add_child(gap)
	var buttons := VBoxContainer.new()
	buttons.custom_minimum_size.x = 240
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	buttons.add_theme_constant_override("separation", 8)
	col.add_child(buttons)
	if has_save:
		buttons.add_child(_button("Continue", "continue"))
	buttons.add_child(_button("Start again" if has_save else "Start", "start"))
	buttons.add_child(_button("Options", "options", "title"))
	if not OS.has_feature("web"):
		buttons.add_child(_button("Quit", "quit"))
	var help := _label("Click Start. Then move the mouse to look around. You begin seated, so walking comes after you get out.", 18, SOFT, sans, true)
	help.custom_minimum_size.x = 420
	col.add_child(help)
	for b in buttons.get_children():
		var s := StyleBoxFlat.new()
		s.bg_color = Color(0.05, 0.07, 0.07, 0.62)
		s.set_corner_radius_all(4)
		s.set_content_margin_all(10)
		s.content_margin_left = 18
		b.add_theme_stylebox_override("normal", s)
	_focus_first(buttons)


func show_note(title: String, text: String, sign_off: String) -> void:
	var col := _open("note", 560)
	col.add_child(_label(title, 19, SOFT))
	col.add_child(_label(text, 25, INK, serif, true))
	col.add_child(_label(sign_off, 21, EMBER, serif))
	col.add_child(_button("Fold it away", "close"))
	_focus_first(col)


func show_inspect(item: Dictionary, options: Array, message := "") -> void:
	var col := _open("inspect", 580, 0.3)
	col.add_child(_label(item.name, 36, INK, serif_bold))
	col.add_child(_label(item.look, 24, INK, serif, true))
	col.add_child(_rule())
	for pair in [["Use", item.use, INK], ["Do not", item.do_not, EMBER]]:
		var row := HBoxContainer.new()
		var tag := _label(pair[0], 19, SOFT)
		tag.custom_minimum_size.x = 82
		tag.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		row.add_child(tag)
		row.add_child(_label(pair[1], 20, pair[2], null, true))
		col.add_child(row)
	if message != "":
		col.add_child(_label(message, 20, COLD, null, true))
	_choices(col, options)


func show_menu(title: String, lines: Array, options: Array, name := "menu") -> void:
	var col := _open(name, 560)
	col.add_child(_label(title, 36, INK, serif_bold))
	for line in lines:
		if line != "":
			col.add_child(_label(line, 23, INK, serif, true))
	_choices(col, options)


func _choices(col: VBoxContainer, options: Array) -> void:
	var gap := Control.new()
	gap.custom_minimum_size.y = 4
	col.add_child(gap)
	for o in options:
		col.add_child(_button(o[0], o[1], o[2] if o.size() > 2 else null, o[3] if o.size() > 3 else true))
	_focus_first(col)


## The pack. With `storage` open, items can move between the player and the shelter store.
func show_pack(with_storage: bool, heading: String, leaving := false, message := "") -> void:
	var col := _open("pack", 900 if with_storage else 620)
	col.add_child(_label(heading, 36, INK, serif_bold))
	var load := session.bag.load_ratio()
	var weight := "%.1f kg. " % session.bag.weight()
	weight += "Light enough to walk well." if load == 0.0 else ("You will feel this on every slope." if load < 0.5 else "This will halve your pace.")
	col.add_child(_label(weight, 20, SOFT if load == 0.0 else EMBER))
	if message != "":
		col.add_child(_label(message, 20, COLD))
	var sides := HBoxContainer.new()
	sides.add_theme_constant_override("separation", 28)
	col.add_child(sides)
	sides.add_child(_pack_column("You carry", session.bag, with_storage, "store"))
	if with_storage:
		sides.add_child(_pack_column("Left behind" if leaving else "Stored here", session.storage, true, "fetch"))
	col.add_child(_rule())
	if leaving:
		col.add_child(_button("Get out and walk", "leave"))
	col.add_child(_button("Close", "close"))


func _pack_column(title: String, bag: Bag, moving: bool, action: String) -> Control:
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	col.add_child(_label(title, 19, SOFT))
	for id in bag.contents:
		var item: Dictionary = session.data.items[id]
		var row := HBoxContainer.new()
		var n: int = bag.contents[id]
		var look := _button(item.name + ("  ×%d" % n if n > 1 else ""), "look", id)
		look.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(look)
		if moving and not item.get("fixed", false):
			row.add_child(_button("Leave" if action == "store" else "Take", action, id))
		col.add_child(row)
	if bag.contents.is_empty():
		col.add_child(_label("Nothing", 19, SOFT))
	return col


func show_journal() -> void:
	var col := _open("journal", 940)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 8)
	var title := _label("Journal", 36, INK, serif_bold)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	for tab in [["items", "Items"], ["practices", "Practices"], ["places", "Places"]]:
		var b := _button(tab[1], "tab", tab[0])
		if tab[0] == _journal_tab:
			b.add_theme_color_override("font_color", EMBER)
		head.add_child(b)
	col.add_child(head)
	col.add_child(_label(session.journal.guidance(), 22, EMBER, serif, true))
	col.add_child(_rule())
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(876, 400)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 14)
	scroll.add_child(list)
	var j := session.journal
	match _journal_tab:
		"items":
			for item in session.data.journal_items():
				if j.items.has(item.id):
					_entry(list, item.name, item.category, [item.look, item.use], "Do not: " + item.do_not[0].to_lower() + item.do_not.substr(1))
				else:
					_entry(list, "?", item.category, [], "")
		"practices":
			for p in session.data.practices.values():
				var stage: int = j.practices.get(p.id, 0)
				if stage > 0:
					_entry(list, p.name, Journal.STAGE_NAMES[stage], [p.text], p.limit)
				else:
					_entry(list, "?", Journal.STAGE_NAMES[0], [], "")
		"places":
			for p in session.data.places.values():
				if j.places.has(p.id):
					_entry(list, p.name, "You can rest here" if p.save else "", [p.note], p.practical)
				else:
					_entry(list, "?", "", [], "")
	col.add_child(_button("Close", "close"))


func set_journal_tab(tab: String) -> void:
	_journal_tab = tab
	show_journal()


func _entry(list: VBoxContainer, name: String, tag: String, lines: Array, limit: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 20)
	var left := VBoxContainer.new()
	left.custom_minimum_size.x = 230
	left.add_child(_label(name, 24, INK if name != "?" else Color(SOFT, 0.5), serif_bold))
	if tag != "":
		left.add_child(_label(tag.capitalize() if tag == tag.to_lower() else tag, 17, SOFT))
	row.add_child(left)
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	if not lines.is_empty():
		right.add_child(_label(" ".join(lines), 20, INK, null, true))
	if limit != "":
		right.add_child(_label(limit, 19, EMBER, null, true))
	row.add_child(right)
	list.add_child(row)


func show_options(back_to: String) -> void:
	var col := _open("options", 700, 0.6)
	col.set_meta("back", back_to)
	col.add_child(_label("Options", 36, INK, serif_bold))
	for s in [["sensitivity", "Look speed", 0.2, 3.0], ["pad_look", "Controller look", 0.2, 3.0], ["volume", "Volume", 0.0, 1.0]]:
		var row := HBoxContainer.new()
		var l := _label(s[1], 20)
		l.custom_minimum_size.x = 260
		row.add_child(l)
		var slider := HSlider.new()
		slider.min_value = s[2]
		slider.max_value = s[3]
		slider.step = 0.05
		slider.value = settings.get(s[0])
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		slider.value_changed.connect(func(v): settings.set(s[0], v); settings.apply())
		row.add_child(slider)
		col.add_child(row)
	for s in [["hud_always", "Always show body meters"], ["hurry_toggle", "Press once to hurry, instead of holding"]]:
		var check := CheckButton.new()
		check.text = s[1]
		check.button_pressed = settings.get(s[0])
		check.toggled.connect(func(on): settings.set(s[0], on))
		col.add_child(check)
	col.add_child(_rule())
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 6)
	col.add_child(grid)
	for action in Settings.ACTIONS:
		grid.add_child(_label(Settings.ACTIONS[action][1], 18, SOFT))
		var b := _button("Press a key" if _waiting_action == action else settings.key_name(action), "rebind", action)
		b.custom_minimum_size.x = 130
		grid.add_child(b)
	col.add_child(_button("Done", "options_done", back_to))


func wait_for_key(action: String, back_to: String) -> void:
	_waiting_action = action
	show_options(back_to)


func take_key(key: int, back_to: String) -> void:
	if key != KEY_ESCAPE:
		settings.rebind(_waiting_action, key)
	_waiting_action = ""
	show_options(back_to)


func is_waiting_for_key() -> bool:
	return _waiting_action != ""


func show_ending() -> void:
	var e: Dictionary = session.data.pack.ending
	var col := _open("ending", 720, 0.25)
	col.add_child(_label(e.title, 44, INK, serif_bold))
	for line in e.lines:
		col.add_child(_label(line, 24, INK, serif, true))
	col.add_child(_label(e.after_night if session.journal.has("rested_night") else e.without_night, 24, EMBER, serif, true))
	col.add_child(_rule())
	var j := session.journal
	col.add_child(_label("%d of %d items, %d of %d practices, %d of %d places in your journal" % [
		j.items.size(), session.data.journal_items().size(), j.kept_count(), session.data.practices.size(),
		j.places.size(), session.data.places.size()], 20, SOFT))
	col.add_child(_button("Open the journal", "journal"))
	col.add_child(_button("Stay a while", "close"))
	col.add_child(_button("Rest here and return to the title", "finish"))


func show_errors(errors: PackedStringArray) -> void:
	_black.color.a = 0.0
	hud.visible = false
	var col := _open("errors", 900, 1.0)
	col.add_child(_label("This pack cannot be loaded", 34, INK, serif_bold))
	for e in errors.slice(0, 14):
		col.add_child(_label(e, 18, EMBER, null, true))
