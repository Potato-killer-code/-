extends Control

var player: CharacterBody3D
var pause_callback: Callable
var look_finger := -1
var actions: Dictionary = {}
var flight_controls: Array[Control] = []
var mode_label: Label

func configure(actor: CharacterBody3D, on_pause: Callable) -> void:
	player = actor
	pause_callback = on_pause
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var left := _grid(PRESET_BOTTOM_LEFT, Vector2(20, -224), 3)
	for entry in [[&"", ""], [&"forward", "前"], [&"", ""],
			[&"left", "左"], [&"back", "后"], [&"right", "右"]]:
		_key(left, entry[0], entry[1])

	var right := _grid(PRESET_BOTTOM_RIGHT, Vector2(-245, -224), 2)
	flight_controls.append(_key(right, &"up", "上升"))
	flight_controls.append(_key(right, &"down", "下降"))
	_key(right, &"boost", "加速")
	mode_label = _key(right, &"mode", "飞行").get_child(0)

	var top := _grid(PRESET_TOP_RIGHT, Vector2(-132, 20), 1)
	_key(top, &"pause", "菜单")

func _grid(preset: int, origin: Vector2, cols: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = cols
	grid.mouse_filter = MOUSE_FILTER_IGNORE
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	add_child(grid)
	grid.set_anchors_and_offsets_preset(preset)
	grid.offset_left = origin.x
	grid.offset_top = origin.y
	return grid

func _key(grid: GridContainer, action: StringName, words: String) -> Control:
	var cell := PanelContainer.new()
	cell.custom_minimum_size = Vector2(104, 89)
	cell.mouse_filter = MOUSE_FILTER_IGNORE
	grid.add_child(cell)
	var background := StyleBoxFlat.new()
	background.bg_color = Color(0.04, 0.13, 0.15, 0.82) if action else Color.TRANSPARENT
	background.border_color = Color(0.70, 0.82, 0.75, 0.47) if action else Color.TRANSPARENT
	background.set_border_width_all(1)
	background.set_corner_radius_all(12)
	cell.add_theme_stylebox_override("panel", background)
	var text := Label.new()
	text.text = words
	text.mouse_filter = MOUSE_FILTER_IGNORE
	text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.add_theme_font_size_override("font_size", 30)
	cell.add_child(text)
	if action:
		actions[cell] = action
	return cell

func sync_state() -> void:
	mode_label.text = "行走" if player.flying else "飞行"
	for cell in flight_controls:
		cell.modulate.a = 1.0 if player.flying else 0.36

func reset() -> void:
	look_finger = -1
	if is_instance_valid(player):
		player.touch_actions.clear()

func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not player.active:
		return
	if event is InputEventScreenTouch:
		if not event.pressed:
			player.touch_actions.erase(event.index)
			if look_finger == event.index:
				look_finger = -1
			return
		for cell: Control in actions:
			if not cell.get_global_rect().has_point(event.position):
				continue
			var action: StringName = actions[cell]
			match action:
				&"mode":
					player.set_flying(not player.flying)
				&"pause":
					pause_callback.call()
				_:
					player.touch_actions[event.index] = action
			get_viewport().set_input_as_handled()
			return
		if look_finger < 0:
			look_finger = event.index
	elif event is InputEventScreenDrag and look_finger == event.index:
		player.turn(event.relative, 0.004)
		get_viewport().set_input_as_handled()
