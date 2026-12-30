extends CharacterBody3D

@export var walk_speed: float = 5.2
@export var acceleration: float = 18.0
@export var gravity: float = 20.0
@export var jump_velocity: float = 7.0

var touch_direction := Vector2.ZERO
var camera_pivot: Node3D
var camera: Camera3D
var body_visual: MeshInstance3D
var first_person := false
var jump_requested := false
var look_sensitivity := 0.006

func _ready() -> void:
	name = "Player"
	var body_mesh := CapsuleMesh.new()
	body_mesh.radius = 0.38
	body_mesh.height = 1.65
	var body := MeshInstance3D.new()
	body_visual = body
	body.name = "CharacterBodyVisual"
	body.mesh = body_mesh
	body.position.y = 0.92
	var body_material := StandardMaterial3D.new()
	body_material.albedo_color = Color(0.22, 0.48, 0.92)
	body_material.roughness = 0.78
	body.material_override = body_material
	add_child(body)

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	collision.shape = capsule
	collision.position.y = 0.88
	add_child(collision)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.45, 0)
	camera_pivot.rotation_degrees.x = -12.0
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0, 1.0, 5.8)
	camera.current = true
	camera.fov = 70.0
	camera_pivot.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		camera_pivot.rotation.y -= event.relative.x * look_sensitivity
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * look_sensitivity, deg_to_rad(-55), deg_to_rad(20))
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_pivot.rotation.y -= event.relative.x * look_sensitivity
		camera_pivot.rotation.x = clampf(camera_pivot.rotation.x - event.relative.y * look_sensitivity, deg_to_rad(-55), deg_to_rad(20))

func set_view_mode(mode: String) -> void:
	first_person = mode == "first"
	if first_person:
		camera_pivot.position = Vector3(0, 1.55, 0)
		camera.position = Vector3(0, 0.05, -0.18)
	else:
		camera_pivot.position = Vector3(0, 1.45, 0)
		camera.position = Vector3(0, 1.0, 5.8)
	if is_instance_valid(body_visual):
		body_visual.visible = not first_person

func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_direction.length() > 0.1:
		input_vector = touch_direction.normalized()
	var camera_basis := camera_pivot.global_transform.basis
	var direction := (camera_basis.x * input_vector.x + camera_basis.z * input_vector.y)
	direction.y = 0.0
	direction = direction.normalized()
	velocity.x = move_toward(velocity.x, direction.x * walk_speed, acceleration * delta)
	velocity.z = move_toward(velocity.z, direction.z * walk_speed, acceleration * delta)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.15
		if Input.is_action_just_pressed("jump") or jump_requested:
			velocity.y = jump_velocity
			jump_requested = false
	if direction.length() > 0.1:
		rotation.y = lerp_angle(rotation.y, atan2(direction.x, direction.z), delta * 8.0)
	move_and_slide()

func set_touch_direction(direction: Vector2) -> void:
	touch_direction = direction

func request_jump() -> void:
	jump_requested = true
