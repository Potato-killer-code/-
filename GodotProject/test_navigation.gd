extends SceneTree

var player: CharacterBody3D

func _initialize() -> void:
	call_deferred("_verify")

func _move(forward: Vector2, climb: float, boost: bool, count: int) -> void:
	for i in range(count):
		await physics_frame
		player.step_movement(forward, climb, boost, 1.0 / 60.0)

func _verify() -> void:
	var script = load("res://player.gd")
	player = script.new()
	root.add_child(player)
	player.set_physics_process(false)
	player.position = Vector3(0.0, 6.0, 0.0)
	player.set_flying(true)
	await _move(Vector2.ZERO, 1.0, false, 35)
	if player.position.y < 8.0:
		push_error("Flight does not ascend")
		quit(1)
		return
	var slow_begin := player.position
	await _move(Vector2(0, -1), 0.0, false, 60)
	var slow_distance := player.position.distance_to(slow_begin)
	var fast_begin := player.position
	await _move(Vector2(0, -1), 0.0, true, 60)
	if player.position.distance_to(fast_begin) <= slow_distance * 1.5:
		push_error("Flight boost does not accelerate")
		quit(1)
		return
	var hover_height := player.position.y
	await _move(Vector2.ZERO, 0, false, 45)
	if absf(player.position.y - hover_height) > 0.02:
		push_error("Flight does not hover")
		quit(1)
		return
	await _move(Vector2.ZERO, -1.0, false, 25)
	if player.position.y > hover_height - 2.0:
		push_error("Flight does not descend")
		quit(1)
		return
	player.set_flying(false)
	hover_height = player.position.y
	await _move(Vector2.ZERO, 0, false, 35)
	if player.position.y > hover_height - 1.5:
		push_error("Walking mode must restore gravity")
		quit(1)
		return
	print("flight ascent, boost, hover, descent, and gravity passed")
	quit()
