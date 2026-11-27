extends Node3D

const PlayerScript = preload("res://player.gd")
const TouchControls = preload("res://touch_controls.gd")
const CampusModel = preload("res://assets/campus.glb")
const CampusCollision = preload("res://assets/collision.glb")
const ChineseFont = preload("res://assets/CampusUI.ttf")
const PLACES = [
	["东门内广场", Vector3(134, 0.09, -19.745), Vector3.LEFT],
	["校门外", Vector3(157.5, 0.09, -19.75), Vector3.LEFT],
	["行政楼前", Vector3(112.0, 0.09, -19.745), Vector3.LEFT],
	["大操场", Vector3(-63, 0.24, -11.5), Vector3(-1, 0, -0.18)],
	["北区木亭", Vector3(6.7, 0.16, -132.6), Vector3.LEFT],
]

var player: CharacterBody3D
var menu: Control
var hud: Control
var current_place := 0
var browser := JavaScriptBridge.get_interface("document") if OS.has_feature("web") else null
var pointer_poll := 0.0
var touch_device := false
var touch_ui: Control
var hud_label: Label


func _ready() -> void:
	if OS.has_feature("web"):
		touch_device = bool(JavaScriptBridge.eval("window.matchMedia('(pointer: coarse)').matches || (navigator.maxTouchPoints > 0 && innerWidth <= 880)", true))
	if touch_device:
		get_window().content_scale_size = Vector2i(600, 460)
	add_child(CampusModel.instantiate())
	var collision := CampusCollision.instantiate()
	add_child(collision)
	for node in collision.find_children("*", "CollisionShape3D", true, false):
		if node.shape is ConcavePolygonShape3D:
			node.shape.backface_collision = true
	_add_box(Vector3(0, -0.485, 0), Vector3(420, 1.0, 448))
	_add_admin_stairs()
	_add_box(Vector3(142.63, .85, -3.78), Vector3(.64, 1.65, 20.5))
	_add_box(Vector3(142.63, .85, -34.67), Vector3(.64, 1.65, 22.5))

	player = PlayerScript.new()
	player.name = "Walker"
	add_child(player)
	_visit(0)
	_build_interface()
	if not OS.has_feature("web"):
		DisplayServer.window_set_min_size(Vector2i(620, 400))


func _add_box(center: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = center
	var node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	node.shape = shape
	body.add_child(node)
	add_child(body)


func _add_admin_stairs() -> void:
	# Collision slopes follow the two visible flights and their level landing.
	var profile := [
		Vector2(98.0, .015), Vector2(93.72, 1.80), Vector2(92.62, 1.80),
		Vector2(88.60, 3.60), Vector2(83.12, 3.60),
	]
	var faces := PackedVector3Array()
	for i in range(profile.size() - 1):
		var a := Vector3(profile[i].x, profile[i].y, -34.72)
		var b := Vector3(profile[i].x, profile[i].y, -4.77)
		var c := Vector3(profile[i + 1].x, profile[i + 1].y, -4.77)
		var d := Vector3(profile[i + 1].x, profile[i + 1].y, -34.72)
		faces.append_array(PackedVector3Array([a, b, c, a, c, d]))
	var ramp := ConcavePolygonShape3D.new()
	ramp.set_faces(faces)
	ramp.backface_collision = true
	var node := CollisionShape3D.new()
	node.shape = ramp
	var support := StaticBody3D.new()
	support.add_child(node)
	add_child(support)


func _visit(index: int) -> void:
	current_place = index
	var place: Array = PLACES[index]
	player.move_to(place[1], place[2])


func _enter() -> void:
	player.active = true
	if not touch_device:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	menu.hide()
	hud.show()
	_send_to_page({ "type": "campus-playing" })

func _pause() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	player.active = false
	player.velocity = Vector3.ZERO
	if touch_ui != null:
		touch_ui.reset()
	menu.show()
	hud.hide()
	_report_viewpoint()

func _report_viewpoint() -> void:
	if not OS.has_feature("web") or not is_instance_valid(player):
		return
	var p := player.position
	_send_to_page({ "type": "campus-location", "point": [roundi(p.x), roundi(p.y), roundi(p.z)] })

func _send_to_page(event: Dictionary) -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("if(window.parent!==window){window.parent.postMessage(" + JSON.stringify(event) + ",window.location.origin);}", true)

func _input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo or menu == null:
		return
	match event.physical_keycode:
		KEY_ESCAPE, KEY_M:
			if not menu.visible:
				_pause()
				get_viewport().set_input_as_handled()
		KEY_R:
			_visit(current_place)
		KEY_F:
			if player.active:
				player.set_flying(not player.flying)
				get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_instance_valid(menu) and not menu.visible:
		_pause()


func _process(delta: float) -> void:
	if player == null:
		return
	var point := player.position
	if point.y < -5 or absf(point.x) > 202 or absf(point.z) > 215:
		_visit(current_place)
	if hud_label != null:
		var mode := "飞行" if player.flying else "行走"
		var speed := " · 加速" if player.boosting else ""
		hud_label.text = "  " + mode + speed + "  "
	if touch_ui != null:
		touch_ui.sync_state()
	if browser != null and not touch_device and is_instance_valid(menu) and not menu.visible:
		pointer_poll += delta
		if pointer_poll > .45 and (browser.pointerLockElement == null or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED):
			pointer_poll = 0
			_pause()
		elif pointer_poll > .45:
			pointer_poll = 0
	else:
		pointer_poll = 0


func _style(fill: Color, border: Color, radius: int) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(radius)
	box.set_border_width_all(1)
	box.border_color = border
	return box


func _label(words: String, size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = words
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _button(words: String, main: bool) -> Button:
	var button := Button.new()
	button.text = words
	button.custom_minimum_size.y = 70 if touch_device else 44
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var base := Color("#b8ddbb") if main else Color("#233a3b")
	var active := Color("#d5f0d7") if main else Color("#365455")
	var edge := Color("#b8ddbb") if main else Color("#456362")
	var focus := _style(Color(0, 0, 0, 0), Color("#e2b975"), 7)
	if touch_device:
		button.add_theme_font_size_override("font_size", 24)
	button.add_theme_stylebox_override("normal", _style(base, edge, 7))
	button.add_theme_stylebox_override("hover", _style(active, edge, 7))
	button.add_theme_stylebox_override("pressed", _style(active, edge, 7))
	button.add_theme_stylebox_override("focus", focus)
	for key in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		button.add_theme_color_override(key, Color("#132b25") if main else Color("#ecf3ef"))
	return button


func _build_interface() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var fonts := Theme.new()
	fonts.default_font = ChineseFont
	fonts.default_font_size = 15

	menu = Control.new()
	menu.theme = fonts
	layer.add_child(menu)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var shade := ColorRect.new()
	shade.color = Color(0.025, 0.07, 0.085, .31)
	menu.add_child(shade)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _style(Color("#14292c"), Color("#456362"), 12))
	menu.add_child(panel)
	if touch_device:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
		panel.offset_left = -240
		panel.offset_right = 240
		panel.offset_top = -242
		panel.offset_bottom = 242
	else:
		panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
		panel.offset_left = 32
		panel.offset_right = 416
		panel.offset_top = -228
		panel.offset_bottom = 228
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20 if touch_device else 24)
	panel.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 8 if touch_device else 12)
	margin.add_child(column)
	column.add_child(_label("滨河学校", 37, Color("#f0f5ec")))
	if not touch_device:
		column.add_child(_label("校园漫游", 21, Color("#b8ddbb")))
	var instructions := "拖动空白处转向 · 按住方向键移动" if touch_device else "WASD 移动 · F 切换飞行 · Shift 加速"
	column.add_child(_label(instructions, 23 if touch_device else 15, Color("#bacbc7")))
	if not touch_device:
		column.add_child(_label("飞行时 E / 空格 上升，Q 下降", 15, Color("#bacbc7")))
	var enter := _button("进入漫游 / 继续", true)
	enter.pressed.connect(_enter)
	column.add_child(enter)
	column.add_child(_label("前往", 15, Color("#bacbc7")))
	var places := GridContainer.new()
	places.columns = 2
	places.add_theme_constant_override("h_separation", 8)
	places.add_theme_constant_override("v_separation", 8)
	column.add_child(places)
	for i in range(PLACES.size()):
		var button := _button(PLACES[i][0], false)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.pressed.connect(func():
			_visit(i)
			_enter()
		)
		places.add_child(button)

	hud = Control.new()
	hud.theme = fonts
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var controls := PanelContainer.new()
	controls.mouse_filter = Control.MOUSE_FILTER_IGNORE
	controls.add_theme_stylebox_override("panel", _style(Color(0.05, .12, .13, .81), Color("#456362"), 8))
	hud.add_child(controls)
	controls.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	controls.offset_left = 20
	controls.offset_top = 20
	controls.offset_bottom = 64
	hud_label = _label("  行走  ", 23 if touch_device else 18, Color("#edf4ee"))
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	controls.add_child(hud_label)
	if touch_device:
		touch_ui = TouchControls.new()
		touch_ui.theme = fonts
		hud.add_child(touch_ui)
		touch_ui.configure(player, _pause)
	else:
		var bar := PanelContainer.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.add_theme_stylebox_override("panel", _style(Color(0.05, .12, .13, .86), Color("#456362"), 6))
		hud.add_child(bar)
		bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
		bar.position += Vector2(19, -42)
		var hint := _label("  WASD 移动  ·  F 飞行  ·  E / Q 升降  ·  Shift 加速  ·  M 菜单  ·  R 重置  ", 14, Color("#edf4ee"))
		hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hint.custom_minimum_size.y = 30
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		bar.add_child(hint)
	_pause()
