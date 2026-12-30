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
var hero_visual: Node3D
var hero_kind := "girl"
var look_sensitivity := 0.0025
var camera_yaw := 0.0
var camera_pitch := deg_to_rad(-22.0)

func _ready() -> void:
	name = "Player"
	_build_hero_visual()

	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.7
	collision.shape = capsule
	collision.position.y = 0.88
	add_child(collision)

	camera_pivot = Node3D.new()
	camera_pivot.name = "CameraPivot"
	camera_pivot.position = Vector3(0, 1.5, 0)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)
	add_child(camera_pivot)
	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.position = Vector3(0, 1.1, 4.2)
	camera.current = true
	camera.fov = 82.0
	camera.far = 500.0
	camera_pivot.add_child(camera)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		camera_yaw -= event.relative.x * look_sensitivity
		camera_pitch = clampf(camera_pitch - event.relative.y * look_sensitivity, deg_to_rad(-55), deg_to_rad(15))
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_yaw -= event.relative.x * look_sensitivity
		camera_pitch = clampf(camera_pitch - event.relative.y * look_sensitivity, deg_to_rad(-55), deg_to_rad(15))

func set_view_mode(mode: String) -> void:
	first_person = mode == "first"
	if first_person:
		camera_pivot.position = Vector3(0, 1.55, 0)
		camera.position = Vector3(0, 0.05, -0.18)
	else:
		camera_pivot.position = Vector3(0, 1.5, 0)
		camera.position = Vector3(0, 1.1, 4.2)
	if is_instance_valid(hero_visual):
		hero_visual.visible = not first_person

func _physics_process(delta: float) -> void:
	var input_vector := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if touch_direction.length() > 0.1:
		input_vector = touch_direction.normalized()
	# Pivot follows player position only. The physics root never rotates, so camera yaw cannot oscillate.
	camera_pivot.position = Vector3(0, 1.55 if first_person else 1.5, 0)
	camera_pivot.rotation = Vector3(camera_pitch, camera_yaw, 0)
	# Godot cameras look along local -Z; movement follows the visible camera direction.
	var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
	var right := Vector3(cos(camera_yaw), 0.0, -sin(camera_yaw) * -1.0)
	# Input.get_vector returns negative Y for the forward action; invert it to match camera forward (-Z).
	var direction := (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_x := direction.x * walk_speed
	var target_z := direction.z * walk_speed
	var blend := clampf(acceleration * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, target_x, blend)
	velocity.z = lerpf(velocity.z, target_z, blend)
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = -0.15
		if Input.is_action_just_pressed("jump") or jump_requested:
			velocity.y = jump_velocity
			jump_requested = false
	if direction.length() > 0.1:
		# Rotate only the visible character, never the camera-following physics root.
		var target_rotation := atan2(direction.x, direction.z)
		if is_instance_valid(hero_visual):
			hero_visual.rotation.y = lerp_angle(hero_visual.rotation.y, target_rotation, clampf(delta * 5.0, 0.0, 1.0))
	move_and_slide()

func set_touch_direction(direction: Vector2) -> void:
	touch_direction = direction

func request_jump() -> void:
	jump_requested = true


func set_hero(kind: String) -> void:
	hero_kind = kind
	if is_instance_valid(hero_visual):
		hero_visual.queue_free()
	_build_hero_visual()

func _build_hero_visual() -> void:
	hero_visual = Node3D.new()
	hero_visual.name = "HeroVisual"
	add_child(hero_visual)
	var skin := Color(0.91, 0.68, 0.49)
	var shirt := Color(0.86, 0.24, 0.52) if hero_kind == "girl" else Color(0.2, 0.48, 0.82)
	var hair := Color(0.82, 0.58, 0.22) if hero_kind == "girl" else Color(0.25, 0.15, 0.1)
	var pants := Color(0.34, 0.27, 0.62) if hero_kind == "girl" else Color(0.16, 0.28, 0.48)
	_add_hero_capsule("Torso", Vector3(0, 0.98, 0), 0.27, 0.68, shirt)
	_add_hero_sphere("Head", Vector3(0, 1.58, 0), 0.25, skin)
	_add_hero_sphere("Hair", Vector3(0, 1.75, -0.035), 0.265, hair)
	if hero_kind == "girl":
		_add_hero_sphere("HairLeft", Vector3(-0.2, 1.52, -0.015), 0.13, hair)
		_add_hero_sphere("HairRight", Vector3(0.2, 1.52, -0.015), 0.13, hair)
	else:
		_add_hero_sphere("HairTuft", Vector3(0, 1.82, 0.02), 0.12, hair)
	for side in [-1.0, 1.0]:
		_add_hero_sphere("Eye", Vector3(side * 0.085, 1.6, 0.225), 0.028, Color(0.08,0.06,0.1))
		_add_hero_capsule("Arm", Vector3(side * 0.34, 0.98, 0), 0.075, 0.52, skin)
		_add_hero_capsule("Leg", Vector3(side * 0.12, 0.39, 0), 0.09, 0.55, pants)
		_add_hero_box("Shoe", Vector3(side * 0.12, 0.1, 0.06), Vector3(0.18,0.12,0.28), Color(0.92,0.84,0.67))

func _add_hero_sphere(node_name: String, pos: Vector3, radius: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _hero_material(color)
	hero_visual.add_child(mesh_instance)

func _add_hero_capsule(node_name: String, pos: Vector3, radius: float, height: float, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _hero_material(color)
	hero_visual.add_child(mesh_instance)

func _add_hero_box(node_name: String, pos: Vector3, size: Vector3, color: Color) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _hero_material(color)
	hero_visual.add_child(mesh_instance)

func _hero_material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.8
	return material
