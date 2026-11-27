extends CharacterBody3D

const WALK_SPEED := 3.7
const RUN_SPEED := 7.4
const FLY_SPEED := 12.0
const FLY_BOOST := 32.0
const MAX_ALTITUDE := 175.0
const MOUSE_SENSITIVITY := 0.00215

var camera: Camera3D
var flying := false
var active := false
var boosting := false
var touch_actions: Dictionary = {}

func _ready() -> void:
	var body := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.29
	capsule.height = 1.71
	body.position.y = capsule.height / 2.0
	body.shape = capsule
	add_child(body)

	camera = Camera3D.new()
	camera.position.y = 1.62
	camera.near = 0.075
	camera.far = 620.0
	camera.fov = 72.0
	add_child(camera)
	camera.make_current()

	floor_snap_length = 0.33
	floor_constant_speed = true

func move_to(point: Vector3, direction: Vector3) -> void:
	set_flying(false)
	global_position = point
	camera.rotation.x = 0.0
	look_at(point + direction, Vector3.UP)

func set_flying(value: bool) -> void:
	flying = value
	motion_mode = MOTION_MODE_FLOATING if flying else MOTION_MODE_GROUNDED
	velocity = Vector3.ZERO

func turn(relative: Vector2, sensitivity := MOUSE_SENSITIVITY) -> void:
	rotate_y(-relative.x * sensitivity)
	camera.rotation.x = clampf(camera.rotation.x - relative.y * sensitivity, -1.49, 1.49)

func _unhandled_input(event: InputEvent) -> void:
	if active and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and event is InputEventMouseMotion:
		turn(event.relative)

func _held(action: StringName, key: Key, alternate: Key = KEY_NONE) -> bool:
	return active and (touch_actions.values().has(action) or Input.is_physical_key_pressed(key)
		or (alternate != KEY_NONE and Input.is_physical_key_pressed(alternate)))

func _physics_process(delta: float) -> void:
	var movement := Vector2(
		float(_held(&"right", KEY_D, KEY_RIGHT)) - float(_held(&"left", KEY_A, KEY_LEFT)),
		float(_held(&"back", KEY_S, KEY_DOWN)) - float(_held(&"forward", KEY_W, KEY_UP))
	)
	var climb := float(_held(&"up", KEY_E, KEY_SPACE)) - float(_held(&"down", KEY_Q))
	boosting = _held(&"boost", KEY_SHIFT)
	step_movement(movement, climb, boosting, delta)

func step_movement(movement: Vector2, climb: float, boost: bool, delta: float) -> void:
	var local_direction := Vector3(movement.x, climb if flying else 0.0, movement.y)
	var direction := basis * local_direction.limit_length()
	if flying:
		var speed := FLY_BOOST if boost else FLY_SPEED
		velocity = velocity.move_toward(direction * speed, delta * (85.0 if boost else 62.0))
		if is_zero_approx(climb):
			velocity.y = 0.0
		elif climb > 0.0:
			velocity.y = minf(velocity.y, maxf(0.0, (MAX_ALTITUDE - position.y) / delta))
	else:
		var speed := RUN_SPEED if boost else WALK_SPEED
		velocity.x = move_toward(velocity.x, direction.x * speed, delta * 28.0)
		velocity.z = move_toward(velocity.z, direction.z * speed, delta * 28.0)
		velocity.y = maxf(velocity.y - 20.0 * delta, -48.0)
	move_and_slide()
