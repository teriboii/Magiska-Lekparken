extends Node3D

const PlayerController = preload("res://scripts/player.gd")

var player: CharacterBody3D
var world_time := 0.0
var train_node: Node3D
var ride_nodes: Array[Node3D] = []
var interactables: Array[Dictionary] = []
var collectibles: Array[Node3D] = []
var coins := 0
var story_step := 0
var prompt_label: Label
var status_label: Label
var quest_label: Label
var sun_light: DirectionalLight3D

func _ready() -> void:
	_load_progress()
	_build_environment()
	_find_swedish_voice()
	_build_park()
	_build_extended_park()
	_create_golden_manor_key()
	_build_fairy_details()
	_build_player()
	_build_hud()
	player.set_physics_process(false)
	_create_collectibles()

func _process(delta: float) -> void:
	world_time += delta
	if is_instance_valid(train_node):
		var train_angle := world_time * 0.12
		train_node.position = Vector3(cos(train_angle) * 37.0, 0.45, sin(train_angle) * 31.0 - 4.0)
	for collectible in collectibles:
		if is_instance_valid(collectible):
			collectible.rotation.y += delta * 1.2
			collectible.position.y = 1.2 + sin(world_time * 2.2 + collectible.position.x) * 0.18
			if is_instance_valid(player) and player.global_position.distance_to(collectible.global_position) < 1.5:
				coins += 1
				collected_keys.append(str(collectible.name))
				collectible.queue_free()
				_save_progress()
				status_label.text = "Stjärna hittad! Du har %d stjärnor ✨" % coins
	var nearest: Dictionary = {}
	var nearest_distance := 999.0
	if is_instance_valid(player):
		for item in interactables:
			var target: Node3D = item.node
			if is_instance_valid(target):
				var distance := player.global_position.distance_to(target.global_position)
				if distance < nearest_distance:
					nearest_distance = distance
					nearest = item
		if nearest_distance < 5.0:
			prompt_label.text = "Tryck E / INTERAGERA: %s" % nearest.label
		else:
			prompt_label.text = "Utforska parken och leta stjärnor!"
		if Input.is_action_just_pressed("interact") and nearest_distance < 5.0 and not nearest.is_empty():
			_interact_with(nearest)
	_update_extended_world(delta)
	_update_ride(delta)
	for ride in ride_nodes:
		if is_instance_valid(ride):
			if ride.name == "Karusell":
				ride.rotation.y += delta * 0.55
			elif ride.name == "Pariserhjul":
				var wheel := ride.get_node_or_null("Wheel")
				if wheel:
					wheel.rotation.z += delta * 0.22

func _build_environment() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.12, 0.35, 0.72)
	sky_material.sky_horizon_color = Color(0.65, 0.82, 0.98)
	sky_material.ground_bottom_color = Color(0.12, 0.16, 0.12)
	sky_material.ground_horizon_color = Color(0.35, 0.43, 0.3)
	sky.sky_material = sky_material
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.79, 0.9)
	env.ambient_light_energy = 0.65
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_strength = 0.78
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.79, 0.88)
	env.fog_density = 0.0015
	environment.environment = env
	add_child(environment)

	sun_light = DirectionalLight3D.new()
	sun_light.name = "Sun"
	sun_light.rotation_degrees = Vector3(-48, -32, 0)
	sun_light.light_color = Color(1.0, 0.88, 0.7)
	sun_light.light_energy = 1.15
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 55.0
	add_child(sun_light)

func _build_park() -> void:
	_add_box("Grass", Vector3(0, -0.35, 0), Vector3(120, 0.6, 120), Color(0.22, 0.48, 0.24), true)
	_add_box("MainPath", Vector3(0, 0.01, 0), Vector3(7, 0.12, 92), Color(0.77, 0.66, 0.49), false)
	_add_box("CrossPath", Vector3(0, 0.02, -5), Vector3(76, 0.13, 6), Color(0.77, 0.66, 0.49), false)
	_add_box("WaterRide", Vector3(-18, 0.03, -13), Vector3(17, 0.2, 12), Color(0.1, 0.55, 0.82), false)
	_add_box("WaterRideEdge", Vector3(-18, 0.16, -13), Vector3(18, 0.12, 13), Color(0.86, 0.79, 0.58), false)

	for i in range(34):
		var side := -1.0 if i % 2 == 0 else 1.0
		var z := -43.0 + float(i) * 2.65
		if abs(z + 13.0) < 9.0:
			continue
		_create_tree(Vector3(side * (7.5 + float(i % 3)), 0, z), i)

	_create_carousel(Vector3(15, 0, -13))
	_create_ferris_wheel(Vector3(29, 0, -15))
	_create_haunted_manor(Vector3(-31, 0, -25))
	_create_main_kiosk(Vector3(12, 0, 9))
	_create_train_track()
	_create_sign(Vector3(0, 0, 16), "Välkommen till Magiska Lekparken!")

func _build_player() -> void:
	player = PlayerController.new()
	player.position = Vector3(0, 0.1, 13)
	add_child(player)

func _build_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "HUD"
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(18, 18)
	panel.custom_minimum_size = Vector2(300, 64)
	layer.add_child(panel)
	var label := Label.new()
	label.text = "MAGISKA LEKPARKEN  ✨\nWASD/pilar: gå • Mellanslag: hoppa"
	label.add_theme_font_size_override("font_size", 17)
	panel.add_child(label)
	status_label = Label.new()
	status_label.text = "Stjärnor/mynt: %d" % coins
	status_label.position = Vector2(18, 92)
	status_label.add_theme_font_size_override("font_size", 19)
	layer.add_child(status_label)
	quest_label = Label.new()
	quest_label.name = "QuestProgress"
	quest_label.position = Vector2(18, 124)
	quest_label.custom_minimum_size = Vector2(420, 66)
	quest_label.add_theme_font_size_override("font_size", 17)
	quest_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42))
	layer.add_child(quest_label)
	_update_quest_hud()
	prompt_label = Label.new()
	prompt_label.text = "Utforska parken och leta stjärnor!"
	prompt_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -260
	prompt_label.offset_right = 260
	prompt_label.offset_top = -76
	prompt_label.offset_bottom = -34
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 20)
	layer.add_child(prompt_label)

	var controls := GridContainer.new()
	controls.columns = 3
	controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 20
	controls.offset_top = -190
	controls.offset_bottom = -18
	controls.add_theme_constant_override("h_separation", 8)
	controls.add_theme_constant_override("v_separation", 8)
	layer.add_child(controls)
	_add_touch_button(controls, "", Vector2.ZERO)
	_add_touch_button(controls, "▲", Vector2(0, -1))
	_add_touch_button(controls, "", Vector2.ZERO)
	_add_touch_button(controls, "◀", Vector2(-1, 0))
	_add_touch_button(controls, "▼", Vector2(0, 1))
	_add_touch_button(controls, "▶", Vector2(1, 0))
	var sound_button := Button.new()
	sound_button.text = "🔊 LJUD PÅ"
	sound_button.custom_minimum_size = Vector2(145, 54)
	sound_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	sound_button.offset_left = -355
	sound_button.offset_top = 18
	sound_button.offset_right = -210
	sound_button.offset_bottom = 72
	sound_button.focus_mode = Control.FOCUS_NONE
	sound_button.pressed.connect(func():
		sound_enabled = not sound_enabled
		sound_button.text = "🔊 LJUD PÅ" if sound_enabled else "🔇 LJUD AV"
		if not sound_enabled:
			DisplayServer.tts_stop()
	)
	layer.add_child(sound_button)

	var view_button := Button.new()
	view_button.text = "👤 TREDJE PERSON"
	view_button.custom_minimum_size = Vector2(180, 54)
	view_button.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	view_button.offset_left = -200
	view_button.offset_top = 18
	view_button.offset_right = -18
	view_button.offset_bottom = 72
	view_button.focus_mode = Control.FOCUS_NONE
	view_button.pressed.connect(func():
		view_mode = "first" if view_mode == "third" else "third"
		if is_instance_valid(player):
			player.set_view_mode(view_mode)
		view_button.text = "👁️ FÖRSTA PERSON" if view_mode == "first" else "👤 TREDJE PERSON"
	)
	layer.add_child(view_button)

	var jump_button := Button.new()
	jump_button.text = "HOPPA"
	jump_button.custom_minimum_size = Vector2(110, 58)
	jump_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	jump_button.offset_left = -140
	jump_button.offset_top = -166
	jump_button.offset_right = -20
	jump_button.offset_bottom = -102
	jump_button.focus_mode = Control.FOCUS_NONE
	jump_button.pressed.connect(func(): player.request_jump())
	layer.add_child(jump_button)

	exit_ride_button = Button.new()
	exit_ride_button.text = "AVSLUTA ÅKTUR"
	exit_ride_button.custom_minimum_size = Vector2(170, 58)
	exit_ride_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	exit_ride_button.offset_left = -190
	exit_ride_button.offset_top = -166
	exit_ride_button.offset_right = -20
	exit_ride_button.offset_bottom = -102
	exit_ride_button.focus_mode = Control.FOCUS_NONE
	exit_ride_button.visible = false
	exit_ride_button.pressed.connect(_end_ride)
	layer.add_child(exit_ride_button)

	var interact_button := Button.new()
	interact_button.text = "INTERAGERA"
	interact_button.custom_minimum_size = Vector2(150, 62)
	interact_button.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	interact_button.offset_left = -174
	interact_button.offset_top = -88
	interact_button.offset_right = -20
	interact_button.offset_bottom = -20
	interact_button.add_theme_font_size_override("font_size", 16)
	interact_button.focus_mode = Control.FOCUS_NONE
	interact_button.pressed.connect(_trigger_interaction)
	layer.add_child(interact_button)
	_build_start_menu(layer)

func _add_touch_button(parent: GridContainer, caption: String, direction: Vector2) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size = Vector2(64, 58)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	if caption.is_empty():
		button.disabled = true
	else:
		button.button_down.connect(func(): player.set_touch_direction(direction))
		button.button_up.connect(func(): player.set_touch_direction(Vector2.ZERO))
	parent.add_child(button)

func _add_box(node_name: String, position: Vector3, size: Vector3, color: Color, collision: bool) -> Node3D:
	var root: Node3D = StaticBody3D.new() if collision else Node3D.new()
	root.name = node_name
	root.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.88
	if node_name == "Grass":
		material.albedo_texture = load("res://assets/textures/grass.svg") as Texture2D
		material.uv1_scale = Vector3(12, 12, 12)
	elif node_name.contains("Path") or node_name.contains("Step"):
		material.albedo_texture = load("res://assets/textures/path_stone.svg") as Texture2D
		material.uv1_scale = Vector3(4, 4, 4)
	mesh_instance.material_override = material
	root.add_child(mesh_instance)
	if collision:
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		root.add_child(shape_node)
	add_child(root)
	return root

func _create_tree(pos: Vector3, seed_value: int) -> void:
	var tree := Node3D.new()
	tree.name = "Tree_%02d" % seed_value
	tree.position = pos
	add_child(tree)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.22
	trunk_mesh.bottom_radius = 0.32
	trunk_mesh.height = 2.4
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.2
	trunk.material_override = _material(Color(0.35, 0.2, 0.1))
	tree.add_child(trunk)
	var trunk_body := StaticBody3D.new()
	trunk_body.name = "TrunkCollision"
	tree.add_child(trunk_body)
	var trunk_collision := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.32
	trunk_shape.height = 2.4
	trunk_collision.shape = trunk_shape
	trunk_collision.position.y = 1.2
	trunk_body.add_child(trunk_collision)
	for tier in 3:
		var crown := MeshInstance3D.new()
		var crown_mesh := SphereMesh.new()
		crown_mesh.radius = 1.35 - tier * 0.22
		crown_mesh.height = 2.0 - tier * 0.25
		crown.mesh = crown_mesh
		crown.position = Vector3(0, 2.35 + tier * 0.72, 0)
		crown.material_override = _material(Color(0.12 + tier * 0.025, 0.34 + tier * 0.035, 0.15))
		tree.add_child(crown)

func _create_carousel(pos: Vector3) -> void:
	var ride := Node3D.new()
	ride.name = "Karusell"
	ride.position = pos
	add_child(ride)
	interactables.append({"node": ride, "label": "Karusellen", "kind": "carousel"})
	_add_local_cylinder(ride, "Base", 3.2, 0.35, Vector3(0, 0.25, 0), Color(0.86, 0.26, 0.35))
	_add_local_cylinder(ride, "Canopy", 3.0, 0.3, Vector3(0, 3.4, 0), Color(1.0, 0.72, 0.22))
	_add_local_cylinder(ride, "CenterPole", 0.18, 3.0, Vector3(0, 1.8, 0), Color(0.93, 0.82, 0.56))
	for i in 8:
		var angle := TAU * float(i) / 8.0
		var horse := MeshInstance3D.new()
		var horse_mesh := CapsuleMesh.new()
		horse_mesh.radius = 0.28
		horse_mesh.height = 1.2
		horse.mesh = horse_mesh
		horse.position = Vector3(cos(angle) * 2.15, 1.75, sin(angle) * 2.15)
		horse.material_override = _material([Color(0.95, 0.3, 0.28), Color(0.22, 0.62, 0.95), Color(1, 0.78, 0.2), Color(0.58, 0.32, 0.82)][i % 4])
		horse.rotation.y = -angle
		horse.rotation.z = PI / 2.0
		ride.add_child(horse)
		var horse_head := MeshInstance3D.new()
		var head_mesh := SphereMesh.new()
		head_mesh.radius = 0.17
		head_mesh.height = 0.32
		horse_head.mesh = head_mesh
		horse_head.position = Vector3(cos(angle) * 2.43, 2.05, sin(angle) * 2.43)
		horse_head.material_override = _material([Color(0.95, 0.3, 0.28), Color(0.22, 0.62, 0.95), Color(1, 0.78, 0.2), Color(0.58, 0.32, 0.82)][i % 4])
		ride.add_child(horse_head)
	for i in 16:
		var angle := TAU * float(i) / 16.0
		var bulb := MeshInstance3D.new()
		var bulb_mesh := SphereMesh.new()
		bulb_mesh.radius = 0.075
		bulb_mesh.height = 0.15
		bulb.mesh = bulb_mesh
		bulb.position = Vector3(cos(angle) * 2.68, 3.61, sin(angle) * 2.68)
		var bulb_mat := StandardMaterial3D.new()
		bulb_mat.albedo_color = Color(1.0, 0.85, 0.48) if i % 2 == 0 else Color(0.55, 0.9, 1.0)
		bulb_mat.emission_enabled = true
		bulb_mat.emission = bulb_mat.albedo_color
		bulb_mat.emission_energy_multiplier = 1.15
		bulb.material_override = bulb_mat
		ride.add_child(bulb)
	ride_nodes.append(ride)

func _create_ferris_wheel(pos: Vector3) -> void:
	var ride := Node3D.new()
	ride.name = "Pariserhjul"
	ride.position = pos
	add_child(ride)
	interactables.append({"node": ride, "label": "Pariserhjulet", "kind": "ferris"})
	_add_local_box(ride, "LeftSupport", Vector3(-1.3, 2.5, 0), Vector3(0.35, 5.2, 0.45), Color(0.3, 0.42, 0.72))
	_add_local_box(ride, "RightSupport", Vector3(1.3, 2.5, 0), Vector3(0.35, 5.2, 0.45), Color(0.3, 0.42, 0.72))
	var wheel := Node3D.new()
	wheel.name = "Wheel"
	wheel.position = Vector3(0, 5.1, 0)
	ride.add_child(wheel)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.6
	torus.outer_radius = 2.82
	ring.mesh = torus
	ring.rotation.x = PI / 2.0
	ring.material_override = _material(Color(0.98, 0.68, 0.2))
	wheel.add_child(ring)
	for i in 10:
		var angle := TAU * float(i) / 10.0
		var spoke := _add_local_box(wheel, "Spoke_%02d" % i, Vector3(cos(angle) * 1.35, sin(angle) * 1.35, 0), Vector3(0.12, 5.4, 0.12), Color(0.96, 0.84, 0.57))
		spoke.rotation.z = -angle
		var gondola := _add_local_box(wheel, "Gondola_%02d" % i, Vector3(cos(angle) * 2.7, sin(angle) * 2.7, 0), Vector3(0.7, 0.65, 0.6), [Color(0.95, 0.25, 0.3), Color(0.22, 0.6, 0.9), Color(0.98, 0.78, 0.2)][i % 3])
		gondola.rotation.z = -angle
		var lamp := MeshInstance3D.new()
		var lamp_mesh := SphereMesh.new()
		lamp_mesh.radius = 0.085
		lamp_mesh.height = 0.17
		lamp.mesh = lamp_mesh
		lamp.position = Vector3(cos(angle) * 2.82, sin(angle) * 2.82, 0)
		var lamp_mat := StandardMaterial3D.new()
		lamp_mat.albedo_color = [Color(1.0, 0.43, 0.58), Color(0.45, 0.88, 1.0), Color(1.0, 0.84, 0.38)][i % 3]
		lamp_mat.emission_enabled = true
		lamp_mat.emission = lamp_mat.albedo_color
		lamp_mat.emission_energy_multiplier = 1.25
		lamp.material_override = lamp_mat
		wheel.add_child(lamp)
	ride_nodes.append(ride)

func _create_haunted_manor(pos: Vector3) -> void:
	var house := Node3D.new()
	house.name = "Spökherrgård"
	house.position = pos
	add_child(house)
	interactables.append({"node": house, "label": "Spökherrgårdens hemlighet", "kind": "manor"})
	_add_local_box(house, "MainHouse", Vector3(0, 2.3, 0), Vector3(8, 4.6, 5.4), Color(0.28, 0.3, 0.38))
	_add_local_box(house, "Roof", Vector3(0, 5.1, 0), Vector3(8.8, 0.45, 6.1), Color(0.15, 0.16, 0.23))
	_add_local_box(house, "FrontDoor", Vector3(0, 1.35, -2.76), Vector3(1.25, 2.7, 0.16), Color(0.25, 0.12, 0.1))
	_add_local_box(house, "Porch", Vector3(0, 0.3, -3.4), Vector3(2.6, 0.35, 1.2), Color(0.48, 0.38, 0.28))
	for side in [-1.0, 1.0]:
		for level in 2:
			_add_local_box(house, "Window", Vector3(side * 2.4, 1.6 + level * 1.5, -2.81), Vector3(0.9, 1.05, 0.12), Color(0.95, 0.78, 0.42))
		_add_local_cylinder(house, "Turret", 0.8, 5.5, Vector3(side * 3.25, 2.75, 0.6), Color(0.34, 0.32, 0.42))
		_add_local_cone(house, "TurretRoof", 1.0, 1.5, Vector3(side * 3.25, 6.15, 0.6), Color(0.35, 0.16, 0.22))
	var sign_label := Label3D.new()
	sign_label.text = "SPÖKHERRGÅRDEN"
	sign_label.font_size = 30
	sign_label.position = Vector3(0, 3.0, -2.92)
	sign_label.pixel_size = 0.008
	house.add_child(sign_label)

func _create_golden_manor_key() -> void:
	if collected_keys.has("Nyckel_Spokherrgarden"):
		return
	var key_root := Node3D.new()
	key_root.name = "GylleneNyckeln"
	key_root.position = Vector3(-23.5, 0.9, -25.0)
	add_child(key_root)
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.22
	ring_mesh.outer_radius = 0.32
	ring.mesh = ring_mesh
	ring.rotation.x = PI / 2.0
	ring.material_override = _material(Color(1.0, 0.75, 0.12))
	key_root.add_child(ring)
	var shaft := _add_local_box(key_root, "KeyShaft", Vector3(0.35, 0, 0), Vector3(0.65, 0.12, 0.12), Color(1.0, 0.75, 0.12))
	var tooth := _add_local_box(key_root, "KeyTooth", Vector3(0.58, -0.08, 0), Vector3(0.12, 0.2, 0.12), Color(1.0, 0.75, 0.12))
	var sparkle := OmniLight3D.new()
	sparkle.light_color = Color(1.0, 0.72, 0.18)
	sparkle.light_energy = 0.8
	sparkle.omni_range = 4.0
	key_root.add_child(sparkle)
	_register_interactable(key_root, "Den gyllene nyckeln", "manor_key")

func _create_main_kiosk(pos: Vector3) -> void:
	var kiosk := Node3D.new()
	kiosk.name = "Godiskiosk"
	kiosk.position = pos
	add_child(kiosk)
	interactables.append({"node": kiosk, "label": "Godiskiosken", "kind": "kiosk"})
	_add_local_box(kiosk, "KioskBody", Vector3(0, 1.3, 0), Vector3(3.2, 2.6, 2.4), Color(0.88, 0.35, 0.25))
	_add_local_box(kiosk, "Counter", Vector3(0, 1.0, -1.28), Vector3(3.0, 0.22, 0.15), Color(0.96, 0.78, 0.43))
	_add_local_box(kiosk, "Roof", Vector3(0, 2.8, 0), Vector3(3.6, 0.3, 2.8), Color(0.96, 0.78, 0.2))
	var label := Label3D.new()
	label.text = "GODIS"
	label.font_size = 48
	label.position = Vector3(0, 2.0, -1.25)
	label.pixel_size = 0.01
	kiosk.add_child(label)

func _create_train_track() -> void:
	for i in 42:
		var angle := TAU * float(i) / 42.0
		var p := Vector3(cos(angle) * 37.0, 0.08, sin(angle) * 31.0 - 4.0)
		var rail := _add_box("TrainTrack_%02d" % i, p, Vector3(0.55, 0.16, 1.5), Color(0.32, 0.28, 0.25), false)
		rail.rotation.y = -angle
	train_node = Node3D.new()
	train_node.name = "ParkTrain"
	train_node.position = Vector3(37, 0.45, -4)
	add_child(train_node)
	_add_local_box(train_node, "Engine", Vector3.ZERO, Vector3(1.4, 0.8, 1.7), Color(0.8, 0.18, 0.18))
	_add_local_cylinder(train_node, "Stack", 0.18, 0.55, Vector3(0, 0.6, -0.35), Color(0.16, 0.16, 0.17))
	_add_local_box(train_node, "Carriage", Vector3(0, 0.0, 1.7), Vector3(1.35, 0.7, 1.7), Color(0.98, 0.72, 0.18))
	_register_interactable(train_node, "Magiska tåget", "train")

func _create_collectibles() -> void:
	var positions := [Vector3(-10, 1.2, 8), Vector3(8, 1.2, -2), Vector3(22, 1.2, -7), Vector3(-24, 1.2, -17), Vector3(4, 1.2, -28), Vector3(31, 1.2, 8), Vector3(-6, 1.2, 30), Vector3(18, 1.2, 28)]
	for i in positions.size():
		var star := Node3D.new()
		star.name = "MagiskStjarna_%02d" % i
		star.position = positions[i]
		if collected_keys.has(str(star.name)):
			continue
		add_child(star)
		var orb := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.42
		mesh.height = 0.84
		orb.mesh = mesh
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(1.0, 0.78, 0.18)
		material.emission_enabled = true
		material.emission = Color(1.0, 0.48, 0.06)
		material.emission_energy_multiplier = 1.5
		orb.material_override = material
		star.add_child(orb)
		var sparkle := OmniLight3D.new()
		sparkle.light_color = Color(1.0, 0.72, 0.22)
		sparkle.light_energy = 0.45
		sparkle.omni_range = 3.0
		star.add_child(sparkle)
		collectibles.append(star)

func _trigger_interaction() -> void:
	if not is_instance_valid(player):
		return
	var nearest: Dictionary = {}
	var nearest_distance := 5.0
	for item in interactables:
		var target: Node3D = item.node
		if is_instance_valid(target):
			var distance := player.global_position.distance_to(target.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = item
	if not nearest.is_empty():
		_interact_with(nearest)
	else:
		status_label.text = "Gå närmare en attraktion för att interagera!"

func _interact_with(item: Dictionary) -> void:
	match str(item.kind):
		"carousel":
			status_label.text = "Karusellen snurrar! Håll i dig och ha kul! 🎠"
			var ride: Node3D = item.node
			ride.rotation.y += PI * 0.5
			coins += 1
		"ferris":
			status_label.text = "Vilken utsikt från pariserhjulet! 🎡"
			coins += 1
		"manor":
			if not collected_keys.has("Nyckel_Spokherrgarden"):
				status_label.text = "Dörren är låst! Leta efter den gyllene nyckeln som glimmar nära herrgården. 🗝️"
			elif not collected_keys.has("Spokvan_Hjalpt"):
				status_label.text = "Nyckeln passar! Du tröstar det lilla spöket och blir dess vän. Du får 3 vänskapsmynt! 👻💜"
				_speak_swedish("Du tröstade spöket och blev dess vän. Du får tre vänskapsmynt!")
				coins += 3
				collected_keys.append("Spokvan_Hjalpt")
				_save_progress()
				_update_quest_hud()
			else:
				status_label.text = "Spöket vinkar glatt åt sin vän! Ditt vänskapsuppdrag är redan klart. 👻⭐"
				_speak_swedish("Hej min vän! Tack för att du var snäll.")
				_update_quest_hud()
		"manor_key":
			if collected_keys.has("Nyckel_Spokherrgarden"):
				status_label.text = "Du har redan hittat nyckeln! Den finns säkert i din ficka. Gå till spökherrgården. 🗝️"
			else:
				collected_keys.append("Nyckel_Spokherrgarden")
				coins += 2
				status_label.text = "Du hittade den gyllene nyckeln! +2 mynt. Gå till spökherrgården och hjälp spöket. 🗝️✨"
				_speak_swedish("Du hittade den gyllene nyckeln. Gå till spökherrgården och hjälp spöket.")
				var key_node := get_node_or_null("GylleneNyckeln")
				if key_node:
					key_node.queue_free()
				_save_progress()
				_update_quest_hud()
		"kiosk":
			status_label.text = "Välkommen till kiosken! Du har %d mynt. Välj något färgglatt! 🍭" % coins
		"slide":
			status_label.text = "Swooosh! Du susar nerför den magiska rutschkanan! 🛝"
			coins += 1
		"trampoline":
			status_label.text = "Boing! Hoppa högt som ett moln! ☁️"
			coins += 1
		"swing":
			status_label.text = "Fram och tillbaka – vilken härlig gungtur! 🌈"
			coins += 1
		"garden":
			status_label.text = "Du vattnade blomman. Den växer när vi tar hand om den! 🌷"
			coins += 1
		"castle":
			status_label.text = "Slottets dörrar glittrar. Hjälp draken Aurora hitta den magiska kristallen! 🏰"
			story_step += 1
		"train":
			status_label.text = "Tuut tuut! Hoppa ombord på det magiska tåget! 🚂"
			coins += 1
		"coaster":
			status_label.text = "Tuut! Berg-och-dalbanan susar runt de färgglada backarna! 🎢"
			coins += 1
		"water":
			status_label.text = "Plask! Båten åker genom det glittrande vattenäventyret! 🛶"
			coins += 1
		"tower":
			status_label.text = "Vi åker sakta upp och glider mjukt ner igen! ✨"
			coins += 1
		"teacups":
			status_label.text = "Snurra försiktigt i den färgglada tekoppen! ☕"
			coins += 1
		"haunted":
			status_label.text = "Det vänliga spöket vinkar! Leta efter den gyllene nyckeln och hjälp en vän. 👻"
			story_step += 1
		"bumper":
			status_label.text = "Bip bip! Radiobilarna blinkar och kör runt banan! 🚗"
			coins += 1
		"fountain":
			status_label.text = "Du kastar ett önskemynt i fontänen. Önska något snällt! ⛲"
			if coins > 0:
				coins -= 1
		"animals":
			status_label.text = "De små djuren blir glada när du hälsar försiktigt. Var snäll mot alla! 🐑"
			coins += 1
	status_label.text += "  •  Mynt: %d" % coins
	if str(item.kind) in ["slide", "swing", "carousel", "trampoline", "ferris", "train", "coaster", "water", "tower", "teacups", "bumper"]:
		_start_ride(item)
	_speak_swedish(status_label.text)
	_save_progress()

func _create_sign(pos: Vector3, words: String) -> void:
	var sign := Node3D.new()
	sign.position = pos
	add_child(sign)
	_add_local_box(sign, "Board", Vector3(0, 2.0, 0), Vector3(5.5, 1.5, 0.25), Color(0.2, 0.35, 0.68))
	_add_local_box(sign, "Post", Vector3(0, 0.9, 0), Vector3(0.25, 1.8, 0.25), Color(0.42, 0.25, 0.12))
	var label := Label3D.new()
	label.text = words
	label.font_size = 42
	label.position = Vector3(0, 2.0, -0.16)
	label.pixel_size = 0.012
	sign.add_child(label)

func _add_local_box(parent: Node3D, node_name: String, pos: Vector3, size: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	var material := _material(color)
	var parent_name := str(parent.name).to_lower()
	var part_name := node_name.to_lower()
	if parent_name.contains("castle") or parent_name.contains("slott") or parent_name.contains("spok") or part_name.contains("mainhouse") or part_name.contains("stone"):
		material.albedo_texture = load("res://assets/textures/castle_stone.svg") as Texture2D
		material.uv1_scale = Vector3(1.6, 1.6, 1.6)
	elif part_name.contains("wood") or part_name.contains("door") or part_name.contains("chest") or part_name.contains("post") or part_name.contains("beam") or part_name.contains("fence") or part_name.contains("seat") or part_name.contains("ladder"):
		material.albedo_texture = load("res://assets/textures/wood.svg") as Texture2D
		material.uv1_scale = Vector3(1.4, 1.4, 1.4)
	mesh_instance.material_override = material
	parent.add_child(mesh_instance)

	# Solid collision for the actual building shells and fence rails. Decorative
	# trim stays non-solid, so children can approach doors and attractions.
	var solid_part := part_name.contains("mainhouse") or part_name.contains("housebody") or part_name.contains("mainhall") or part_name.contains("kioskbody") or part_name.contains("fencepost") or part_name.contains("fencerail") or part_name.contains("wallsegment")
	if solid_part:
		var body := StaticBody3D.new()
		body.name = "Collision_" + node_name
		parent.add_child(body)
		var collision := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		collision.shape = shape
		collision.position = pos
		collision.rotation = mesh_instance.rotation
		body.add_child(collision)
	return mesh_instance

func _add_local_cylinder(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	return mesh_instance

func _add_local_cone(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, color: Color) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	return mesh_instance

func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.78
	return material


# Expanded Godot port of the Three.js park: attractions, story spaces, animals,
# collectables, a welcome gate and a slow day/night cycle are all built in-engine.
var extended_time := 0.0
var extended_animated: Array[Node3D] = []
var extended_lights: Array[OmniLight3D] = []
var extended_animals: Array[Node3D] = []
var extended_treasures: Array[Node3D] = []
var extended_letters: Array[Node3D] = []
var parents_group: Node3D
var night_stars: Array[MeshInstance3D] = []
var moon_light: DirectionalLight3D
var view_mode := "third"
var collected_keys: Array[String] = []
var save_config := ConfigFile.new()
var game_started := false
var start_menu: Control
var selected_hero := "Emilia"
var sound_enabled := true
var swedish_voice_id := ""
var active_ride := ""
var bumper_car: Node3D
var ride_elapsed := 0.0
var ride_duration := 0.0
var ride_origin := Vector3.ZERO
var ride_return_position := Vector3.ZERO
var ride_return_rotation := Vector3.ZERO
var exit_ride_button: Button
var sky_material_ref: ProceduralSkyMaterial

func _build_extended_park() -> void:
	# Continue the long festival promenade found in the browser version.
	_add_box("FestivalPath", Vector3(0, 0.04, -39), Vector3(34, 0.14, 3.2), Color(0.82, 0.68, 0.5), false)
	_add_box("FestivalCrossPath", Vector3(0, 0.04, -45), Vector3(3.2, 0.14, 15), Color(0.82, 0.68, 0.5), false)
	_create_swing(Vector3(-7, 0, -8))
	_create_slide(Vector3(-9, 0, -16))
	_create_trampoline(Vector3(8, 0, -19))
	_create_flower_garden(Vector3(-8, 0, -25))
	_create_castle(Vector3(0, 0, -32))
	_create_roller_coaster(Vector3(-12, 0, -40))
	_create_log_flume(Vector3(0, 0, -40))
	_create_drop_tower(Vector3(12, 0, -40))
	_create_teacups(Vector3(-12, 0, -49))
	_create_haunted_house(Vector3(0, 0, -51))
	_create_bumper_cars(Vector3(12, 0, -49))
	_create_fountain(Vector3(-14, 0, -8))
	_create_kiosk(Vector3(14, 0, -10), "Glasskiosken", Color(1.0, 0.45, 0.7), "kiosk")
	_create_kiosk(Vector3(-14, 0, -18), "Godisståndet", Color(0.62, 0.42, 0.92), "kiosk")
	_create_kiosk(Vector3(14, 0, -31), "Sagodrycker", Color(0.28, 0.78, 0.9), "kiosk")
	_create_petting_garden(Vector3(15, 0, -22))
	_create_welcome_gate()
	_create_extended_animals()
	_create_treasures_and_letters()
	_create_parents()
	_create_night_sky()


func _build_fairy_details() -> void:
	# Hand-built storybook details: tiled paths, warm lanterns, flower beds and drifting fairy lights.
	# Keep geometry simple so the scene remains usable on Android tablets.
	for side in [-1.0, 1.0]:
		for i in 28:
			var z := -43.0 + float(i) * 2.25
			_add_box("PathStone_%d_%d" % [int(side), i], Vector3(side * 3.72, 0.13, z), Vector3(0.18, 0.16, 1.55), Color(0.78, 0.69, 0.57), false)
	for i in 18:
		var x := -32.0 + float(i) * 3.75
		_add_box("FestivalPathStone_%d" % i, Vector3(x, 0.13, -40.75), Vector3(2.0, 0.16, 0.16), Color(0.78, 0.69, 0.57), false)

	var lamp_positions := [
		Vector3(-5.0, 0, 13), Vector3(5.0, 0, 13),
		Vector3(-5.0, 0, 4), Vector3(5.0, 0, 4),
		Vector3(-5.0, 0, -5), Vector3(5.0, 0, -5),
		Vector3(-5.0, 0, -14), Vector3(5.0, 0, -14),
		Vector3(-5.0, 0, -23), Vector3(5.0, 0, -23),
		Vector3(-5.0, 0, -32), Vector3(5.0, 0, -32)
	]
	for i in lamp_positions.size():
		_create_fairy_lantern(lamp_positions[i], i)

	_create_flower_patch(Vector3(-12, 0, 3), 7, 11)
	_create_flower_patch(Vector3(11, 0, 1), 7, 23)
	_create_flower_patch(Vector3(-22, 0, -31), 8, 37)
	_create_flower_patch(Vector3(22, 0, -30), 8, 49)
	_create_flower_patch(Vector3(-22, 0, -44), 7, 61)
	_create_flower_patch(Vector3(22, 0, -44), 7, 73)
	_create_flower_patch(Vector3(-18, 0, 10), 6, 89)
	_create_flower_patch(Vector3(19, 0, 9), 6, 101)

	# Gold edging, crystal finials and colourful banners make the castle a clear focal point.
	var castle := get_node_or_null("Fantasislott")
	if castle:
		for side in [-1.0, 1.0]:
			for level in [1.8, 3.0]:
				var frame_material := _material(Color(1.0, 0.78, 0.32))
				frame_material.emission_enabled = true
				frame_material.emission = Color(0.95, 0.55, 0.12)
				frame_material.emission_energy_multiplier = 0.22
				var window_x: float = float(side) * 1.6
				for trim in [
					Vector3(window_x, level + 0.45, -2.51), Vector3(window_x, level - 0.45, -2.51),
					Vector3(window_x - 0.36, level, -2.51), Vector3(window_x + 0.36, level, -2.51)
				]:
					var frame := _add_local_box(castle, "CastleWindowFrame", trim, Vector3(0.1, 0.1, 0.12), Color(1.0, 0.78, 0.32))
					frame.material_override = frame_material
			for i in 4:
				_add_local_box(castle, "CastleCrenellation", Vector3(side * (2.1 + float(i) * 0.45), 4.9, -0.1), Vector3(0.32, 0.55, 0.38), Color(0.67, 0.5, 0.82))
		for i in 5:
			var banner := _add_local_box(castle, "RainbowBanner", Vector3(-2.0 + float(i), 3.9, -2.58), Vector3(0.16, 0.9, 0.08), [Color(1.0, 0.3, 0.52), Color(1.0, 0.7, 0.2), Color(0.35, 0.85, 1.0), Color(0.62, 0.42, 0.95), Color(0.4, 0.9, 0.55)][i])
			banner.rotation.z = 0.08 if i % 2 == 0 else -0.08

	# Emissive motes are cheaper than dozens of real-time lights on mobile GPUs.
	for i in 22:
		var mote := Node3D.new()
		mote.name = "FairyMote_%02d" % i
		var phase := float(i) * 0.71
		mote.position = Vector3(-24.0 + float((i * 13) % 49), 1.8, -43.0 + float((i * 17) % 74))
		mote.set_meta("phase", phase)
		var orb := MeshInstance3D.new()
		var orb_mesh := SphereMesh.new()
		orb_mesh.radius = 0.075 if i % 3 == 0 else 0.055
		orb_mesh.height = orb_mesh.radius * 2.0
		orb.mesh = orb_mesh
		var glow := StandardMaterial3D.new()
		glow.albedo_color = [Color(1.0, 0.82, 0.35), Color(0.55, 0.9, 1.0), Color(0.95, 0.58, 1.0)][i % 3]
		glow.emission_enabled = true
		glow.emission = glow.albedo_color
		glow.emission_energy_multiplier = 1.4
		orb.material_override = glow
		mote.add_child(orb)
		add_child(mote)
		extended_animated.append(mote)

func _create_fairy_lantern(pos: Vector3, index: int) -> void:
	var lamp := Node3D.new()
	lamp.name = "FairyLantern_%02d" % index
	lamp.position = pos
	add_child(lamp)
	_add_local_cylinder(lamp, "LanternPost", 0.09, 2.3, Vector3(0, 1.15, 0), Color(0.22, 0.16, 0.32))
	_add_local_cylinder(lamp, "LanternBase", 0.24, 0.16, Vector3(0, 0.12, 0), Color(0.72, 0.53, 0.26))
	_add_local_cylinder(lamp, "LanternCap", 0.28, 0.13, Vector3(0, 2.35, 0), Color(0.82, 0.61, 0.28))
	var glass := MeshInstance3D.new()
	var glass_mesh := SphereMesh.new()
	glass_mesh.radius = 0.2
	glass_mesh.height = 0.42
	glass.mesh = glass_mesh
	glass.position.y = 2.08
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(1.0, 0.78, 0.35)
	glass_mat.emission_enabled = true
	glass_mat.emission = Color(1.0, 0.56, 0.16)
	glass_mat.emission_energy_multiplier = 1.0
	glass.material_override = glass_mat
	lamp.add_child(glass)
	var light := OmniLight3D.new()
	light.name = "WarmGlow"
	light.position.y = 2.05
	light.light_color = Color(1.0, 0.69, 0.32)
	light.light_energy = 0.38
	light.omni_range = 4.0
	lamp.add_child(light)

func _create_flower_patch(center: Vector3, flower_count: int, seed_value: int) -> void:
	var bed := Node3D.new()
	bed.name = "StorybookFlowerBed_%d" % seed_value
	bed.position = center
	add_child(bed)
	_add_local_cylinder(bed, "FlowerBedRim", 1.55, 0.18, Vector3(0, 0.09, 0), Color(0.48, 0.29, 0.2))
	_add_local_cylinder(bed, "FlowerBedSoil", 1.42, 0.12, Vector3(0, 0.19, 0), Color(0.25, 0.19, 0.12))
	var flower_colors := [Color(1.0, 0.35, 0.55), Color(1.0, 0.77, 0.22), Color(0.56, 0.73, 1.0), Color(0.95, 0.86, 1.0), Color(0.98, 0.48, 0.2)]
	var petal_positions: Array = [[], [], [], [], []]
	var center_positions: Array[Vector3] = []
	var stem_positions: Array[Vector3] = []
	for i in flower_count:
		var angle := float(i) * 2.399 + float(seed_value) * 0.1
		var radius := 0.35 + float((i * 7 + seed_value) % 10) * 0.095
		var p := Vector3(cos(angle) * radius, 0.32 + float(i % 3) * 0.04, sin(angle) * radius)
		stem_positions.append(p + Vector3(0, -0.08, 0))
		var color_index := (i + seed_value) % flower_colors.size()
		for petal in 5:
			var petal_angle := TAU * float(petal) / 5.0
			petal_positions[color_index].append(p + Vector3(cos(petal_angle) * 0.105, 0.04, sin(petal_angle) * 0.105))
		center_positions.append(p + Vector3(0, 0.06, 0))

	# MultiMesh keeps the many tiny petals detailed without creating hundreds of separate draw calls.
	var stem_mesh := CylinderMesh.new()
	stem_mesh.top_radius = 0.025
	stem_mesh.bottom_radius = 0.025
	stem_mesh.height = 0.34
	var stems := MultiMesh.new()
	stems.transform_format = MultiMesh.TRANSFORM_3D
	stems.mesh = stem_mesh
	stems.instance_count = stem_positions.size()
	for i in stem_positions.size():
		stems.set_instance_transform(i, Transform3D(Basis.IDENTITY, stem_positions[i]))
	var stem_instance := MultiMeshInstance3D.new()
	stem_instance.name = "FlowerStems"
	stem_instance.multimesh = stems
	stem_instance.material_override = _material(Color(0.18, 0.45, 0.2))
	bed.add_child(stem_instance)

	var petal_mesh := SphereMesh.new()
	petal_mesh.radius = 0.09
	petal_mesh.height = 0.12
	for color_index in flower_colors.size():
		if petal_positions[color_index].is_empty():
			continue
		var petals := MultiMesh.new()
		petals.transform_format = MultiMesh.TRANSFORM_3D
		petals.mesh = petal_mesh
		petals.instance_count = petal_positions[color_index].size()
		for i in petal_positions[color_index].size():
			petals.set_instance_transform(i, Transform3D(Basis.IDENTITY, petal_positions[color_index][i]))
		var petal_instance := MultiMeshInstance3D.new()
		petal_instance.name = "FlowerPetals_%d" % color_index
		petal_instance.multimesh = petals
		petal_instance.material_override = _material(flower_colors[color_index])
		bed.add_child(petal_instance)

	var center_mesh := SphereMesh.new()
	center_mesh.radius = 0.055
	center_mesh.height = 0.08
	var centers := MultiMesh.new()
	centers.transform_format = MultiMesh.TRANSFORM_3D
	centers.mesh = center_mesh
	centers.instance_count = center_positions.size()
	for i in center_positions.size():
		centers.set_instance_transform(i, Transform3D(Basis.IDENTITY, center_positions[i]))
	var center_instance := MultiMeshInstance3D.new()
	center_instance.name = "FlowerCenters"
	center_instance.multimesh = centers
	center_instance.material_override = _material(Color(1.0, 0.88, 0.43))
	bed.add_child(center_instance)

func _register_interactable(node: Node3D, label: String, kind: String) -> void:
	interactables.append({"node": node, "label": label, "kind": kind})

func _create_swing(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Gungor"
	g.position = pos
	add_child(g)
	_add_local_box(g, "LeftPost", Vector3(-0.9, 1.25, 0), Vector3(0.16, 2.5, 0.16), Color(0.48, 0.27, 0.13))
	_add_local_box(g, "RightPost", Vector3(0.9, 1.25, 0), Vector3(0.16, 2.5, 0.16), Color(0.48, 0.27, 0.13))
	_add_local_box(g, "TopBeam", Vector3(0, 2.48, 0), Vector3(2.2, 0.18, 0.2), Color(0.9, 0.72, 0.37))
	for side in [-1.0, 1.0]:
		var rope := _add_local_box(g, "Rope", Vector3(side * 0.38, 1.55, 0), Vector3(0.045, 1.55, 0.045), Color(0.9, 0.84, 0.67))
		rope.position.x = side * 0.38
	_add_local_box(g, "Seat", Vector3(0, 0.75, 0), Vector3(0.9, 0.12, 0.42), Color(0.95, 0.35, 0.5))
	_register_interactable(g, "Gungorna", "swing")
	extended_animated.append(g)

func _create_slide(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Rutschkana"
	g.position = pos
	add_child(g)
	_add_local_box(g, "Platform", Vector3(-0.9, 2.15, 0), Vector3(1.25, 0.18, 1.2), Color(0.98, 0.69, 0.22))
	_add_local_box(g, "Ladder", Vector3(-1.35, 1.1, 0), Vector3(0.12, 2.1, 0.12), Color(0.38, 0.65, 0.9))
	for i in 5:
		_add_local_box(g, "LadderStep", Vector3(-1.35, 0.25 + i * 0.38, 0.25), Vector3(0.55, 0.07, 0.08), Color(0.98, 0.83, 0.4))
	var chute := _add_local_box(g, "SlideChute", Vector3(0.35, 1.05, 0.0), Vector3(2.65, 0.14, 0.8), Color(0.98, 0.28, 0.66))
	chute.rotation.z = -0.38
	for side in [-1.0, 1.0]:
		var rail := _add_local_box(g, "SlideRail", Vector3(0.35, 1.25, side * 0.38), Vector3(2.6, 0.12, 0.09), Color(0.6, 0.88, 1.0))
		rail.rotation.z = -0.38
	_register_interactable(g, "Rutschkanan", "slide")
	extended_animated.append(g)

func _create_trampoline(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Molntrampolinen"
	g.position = pos
	add_child(g)
	_add_local_cylinder(g, "Base", 1.2, 0.3, Vector3(0, 0.35, 0), Color(0.4, 0.28, 0.75))
	_add_local_cylinder(g, "Mat", 1.04, 0.08, Vector3(0, 0.53, 0), Color(0.22, 0.75, 0.94))
	for i in 12:
		var a := TAU * float(i) / 12.0
		var post := _add_local_cylinder(g, "SafetyPost", 0.045, 0.9, Vector3(cos(a), 0.95, sin(a)), Color(0.98, 0.8, 0.35))
		post.rotation.z = 0.05
	_register_interactable(g, "Molntrampolinen", "trampoline")
	extended_animated.append(g)

func _create_flower_garden(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Blomstertradgarden"
	g.position = pos
	add_child(g)
	_add_local_box(g, "GardenBed", Vector3(0, 0.12, 0), Vector3(5.2, 0.22, 3.2), Color(0.36, 0.24, 0.14))
	for i in 28:
		var x := -2.25 + float(i % 7) * 0.75
		var z := -1.0 + float(i / 7) * 0.65
		_add_local_cylinder(g, "Stem", 0.035, 0.48, Vector3(x, 0.43, z), Color(0.15, 0.55, 0.24))
		var flower := _add_local_cylinder(g, "Flower", 0.16, 0.07, Vector3(x, 0.7, z), [Color(1,0.42,0.66), Color(1,0.82,0.25), Color(0.64,0.45,0.94), Color(0.95,0.9,0.98)][i % 4])
		flower.rotation.x = PI / 2.0
	_register_interactable(g, "Blomsterträdgården", "garden")

func _create_castle(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Fantasislott"
	g.position = pos
	add_child(g)
	_add_local_box(g, "MainHall", Vector3(0, 2.2, 0), Vector3(7.5, 4.4, 4.8), Color(0.55, 0.4, 0.72))
	_add_local_box(g, "Roof", Vector3(0, 4.55, 0), Vector3(8.2, 0.35, 5.3), Color(0.3, 0.2, 0.48))
	for side in [-1.0, 1.0]:
		_add_local_cylinder(g, "Tower", 0.78, 5.8, Vector3(side * 3.0, 2.9, 0.2), Color(0.72, 0.55, 0.86))
		_add_local_cone(g, "TowerRoof", 1.0, 1.7, Vector3(side * 3.0, 6.65, 0.2), Color(0.95, 0.45, 0.7))
		for y in [2.0, 3.2]:
			_add_local_box(g, "MagicWindow", Vector3(side * 1.6, y, -2.43), Vector3(0.62, 0.78, 0.1), Color(0.45, 0.9, 1.0))
	var door := _add_local_box(g, "DoubleDoor", Vector3(0, 1.35, -2.48), Vector3(1.8, 2.7, 0.16), Color(0.36, 0.18, 0.42))
	_add_local_box(g, "DoorFrame", Vector3(0, 2.75, -2.5), Vector3(2.2, 0.18, 0.25), Color(1.0, 0.78, 0.34))
	_add_local_box(g, "Rainbow", Vector3(0, 3.5, -2.5), Vector3(2.7, 0.16, 0.15), Color(0.98, 0.6, 0.82))
	_add_local_box(g, "WelcomeStep", Vector3(0, 0.2, -3.0), Vector3(3.0, 0.35, 1.0), Color(0.82, 0.7, 0.58))
	var crystal := _add_local_box(g, "MagicCrystal", Vector3(0, 5.3, 0), Vector3(0.45, 0.75, 0.45), Color(0.38, 0.92, 1.0))
	crystal.rotation_degrees = Vector3(0, 45, 45)
	_register_interactable(g, "Fantasislottet", "castle")
	extended_animated.append(g)

func _create_roller_coaster(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "BergOchDalbana"
	g.position = pos
	add_child(g)
	for i in 30:
		var a := TAU * float(i) / 30.0
		var x := cos(a) * 4.2
		var z := sin(a) * 2.6
		_add_local_box(g, "TrackSupport", Vector3(x, 0.65, z), Vector3(0.18, 1.3, 0.18), Color(0.48, 0.3, 0.2))
		var rail := _add_local_box(g, "TrackRail", Vector3(x, 1.35 + sin(a * 3.0) * 0.42, z), Vector3(0.22, 0.12, 0.55), Color(0.95, 0.65, 0.25))
		rail.rotation.y = -a
	var train := Node3D.new()
	train.name = "CoasterTrain"
	g.add_child(train)
	for i in 3:
		_add_local_box(train, "Car_%d" % i, Vector3(0, 0.2, float(i) * 0.65), Vector3(0.75, 0.48, 0.8), [Color(0.95,0.25,0.55), Color(0.98,0.75,0.2), Color(0.28,0.8,0.9)][i])
	_register_interactable(g, "Berg-och-dalbanan", "coaster")
	extended_animated.append(train)

func _create_log_flume(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Vattenaventyr"
	g.position = pos
	add_child(g)
	for i in 24:
		var a := TAU * float(i) / 24.0
		var p := Vector3(cos(a) * 3.0, 0.16, sin(a) * 2.2)
		var water := _add_local_cylinder(g, "WaterSegment", 0.42, 0.12, p, Color(0.2, 0.82, 0.94))
		water.rotation.x = PI / 2.0
		var log := _add_local_box(g, "WoodenSupport", Vector3(p.x, 0.0, p.z), Vector3(0.55, 0.32, 0.55), Color(0.42, 0.26, 0.14))
		log.rotation.y = -a
	var boat := _add_local_box(g, "Boat", Vector3(0, 0.5, 0), Vector3(0.85, 0.42, 1.35), Color(0.95, 0.35, 0.24))
	_register_interactable(g, "Vattenäventyret", "water")
	extended_animated.append(g)

func _create_drop_tower(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Stjarnfallet"
	g.position = pos
	add_child(g)
	_add_local_cylinder(g, "Tower", 0.22, 6.5, Vector3(0, 3.25, 0), Color(0.38, 0.48, 0.72))
	_add_local_cylinder(g, "Base", 1.1, 0.32, Vector3(0, 0.18, 0), Color(0.92, 0.35, 0.62))
	for i in 8:
		var a := TAU * float(i) / 8.0
		_add_local_box(g, "Support", Vector3(cos(a) * 0.75, 2.5, sin(a) * 0.75), Vector3(0.12, 5.0, 0.12), Color(0.98, 0.72, 0.27))
	_add_local_box(g, "PassengerRing", Vector3(0, 4.8, 0), Vector3(1.5, 0.48, 1.5), Color(0.28, 0.76, 0.92))
	_register_interactable(g, "Stjärnfallet", "tower")
	extended_animated.append(g)

func _create_teacups(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Tekoppar"
	g.position = pos
	add_child(g)
	_add_local_cylinder(g, "Platform", 3.2, 0.25, Vector3(0, 0.18, 0), Color(0.48, 0.3, 0.72))
	_add_local_cylinder(g, "Center", 0.38, 2.6, Vector3(0, 1.4, 0), Color(0.95, 0.75, 0.28))
	for i in 6:
		var a := TAU * float(i) / 6.0
		var cup := _add_local_cylinder(g, "Cup", 0.68, 0.48, Vector3(cos(a) * 1.9, 0.62, sin(a) * 1.9), [Color(0.95,0.35,0.58), Color(0.3,0.76,0.92), Color(0.65,0.48,0.92)][i % 3])
		cup.rotation.x = PI / 2.0
	_register_interactable(g, "Snurrande tekoppar", "teacups")
	extended_animated.append(g)

func _create_haunted_house(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Spokhuset"
	g.position = pos
	add_child(g)
	_add_local_box(g, "HouseBody", Vector3(0, 2.1, 0), Vector3(6.5, 4.2, 4.2), Color(0.22, 0.22, 0.34))
	_add_local_box(g, "Roof", Vector3(0, 4.35, 0), Vector3(7.0, 0.35, 4.8), Color(0.16, 0.12, 0.25))
	for side in [-1.0, 1.0]:
		_add_local_box(g, "Window", Vector3(side * 1.9, 2.4, -2.15), Vector3(0.8, 1.05, 0.12), Color(0.65, 0.9, 1.0))
	var door := _add_local_box(g, "Door", Vector3(0, 1.2, -2.18), Vector3(1.2, 2.4, 0.16), Color(0.42, 0.25, 0.16))
	var ghost := MeshInstance3D.new()
	var ghost_mesh := SphereMesh.new()
	ghost_mesh.radius = 0.55
	ghost_mesh.height = 1.1
	ghost.mesh = ghost_mesh
	ghost.position = Vector3(1.5, 1.25, -2.8)
	ghost.material_override = _material(Color(0.82, 0.96, 1.0))
	g.add_child(ghost)
	var bat := _add_local_cone(g, "Bat", 0.25, 0.28, Vector3(-1.5, 3.4, -2.5), Color(0.2, 0.15, 0.28))
	bat.rotation.z = PI
	_register_interactable(g, "Spökhuset", "haunted")
	extended_animated.append(g)

func _create_bumper_cars(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Radiobilar"
	g.position = pos
	add_child(g)
	_add_local_box(g, "ArenaFloor", Vector3(0, 0.12, 0), Vector3(9.0, 0.24, 5.5), Color(0.3, 0.32, 0.52))
	for x in [-4.5, 4.5]:
		_add_local_box(g, "Rail", Vector3(x, 0.48, 0), Vector3(0.18, 0.7, 5.7), Color(0.98, 0.72, 0.25))
	for z in [-2.75, 2.75]:
		_add_local_box(g, "Rail", Vector3(0, 0.48, z), Vector3(9.0, 0.7, 0.18), Color(0.98, 0.72, 0.25))
	for i in 5:
		var car := _add_local_box(g, "Car_%d" % i, Vector3(-3.2 + i * 1.55, 0.52, sin(i * 2.0) * 1.1), Vector3(0.9, 0.48, 0.75), [Color(0.95,0.25,0.42), Color(0.22,0.76,0.9), Color(0.95,0.78,0.2)][i % 3])
		car.rotation.y = i * 0.4
		# Visible cockpit and four rubber wheels, attached to the car so they steer with it.
		_add_local_box(car, "Seat", Vector3(0, 0.28, 0.04), Vector3(0.46, 0.22, 0.42), Color(0.16, 0.14, 0.24))
		_add_local_box(car, "Dashboard", Vector3(0, 0.23, -0.22), Vector3(0.52, 0.12, 0.12), Color(0.98, 0.84, 0.42))
		_add_local_cylinder(car, "SteeringWheel", 0.12, 0.045, Vector3(0, 0.34, -0.23), Color(0.12, 0.12, 0.16))
		for wheel_x in [-0.38, 0.38]:
			for wheel_z in [-0.25, 0.25]:
				var tire := _add_local_cylinder(car, "Tire", 0.16, 0.12, Vector3(wheel_x, -0.12, wheel_z), Color(0.08, 0.08, 0.12))
				tire.rotation.z = PI / 2.0
	_register_interactable(g, "Radiobilarna", "bumper")
	extended_animated.append(g)

func _create_fountain(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "Onskefontan"
	g.position = pos
	add_child(g)
	_add_local_cylinder(g, "Basin", 1.4, 0.32, Vector3(0, 0.2, 0), Color(0.53, 0.42, 0.78))
	_add_local_cylinder(g, "Water", 1.1, 0.08, Vector3(0, 0.42, 0), Color(0.35, 0.86, 0.96))
	_add_local_cylinder(g, "Pillar", 0.24, 1.2, Vector3(0, 0.98, 0), Color(0.76, 0.6, 0.94))
	for i in 7:
		var drop := MeshInstance3D.new()
		drop.name = "FountainDrop_%d" % i
		var mesh := SphereMesh.new()
		mesh.radius = 0.1
		drop.mesh = mesh
		drop.position = Vector3(cos(float(i)) * 0.5, 1.55, sin(float(i)) * 0.5)
		drop.set_meta("phase", float(i) * 0.8)
		drop.material_override = _material(Color(0.65, 0.94, 1.0))
		g.add_child(drop)
		extended_animated.append(drop)
	var crystal := _add_local_box(g, "Crystal", Vector3(0, 1.75, 0), Vector3(0.32, 0.42, 0.32), Color(1.0, 0.85, 0.36))
	crystal.rotation_degrees = Vector3(0, 45, 45)
	_register_interactable(g, "Önskefontänen", "fountain")

func _create_kiosk(pos: Vector3, kiosk_name: String, color: Color, kind: String) -> void:
	var g := Node3D.new()
	g.name = kiosk_name
	g.position = pos
	add_child(g)
	_add_local_box(g, "Counter", Vector3(0, 0.9, 0), Vector3(2.3, 1.4, 1.0), Color(0.55, 0.3, 0.22))
	_add_local_box(g, "Roof", Vector3(0, 1.8, 0), Vector3(2.8, 0.24, 1.35), color)
	for i in 7:
		_add_local_box(g, "CanopyStripe", Vector3(-1.2 + i * 0.4, 1.68, 0.03), Vector3(0.18, 0.09, 1.38), Color(0.98, 0.9, 0.76))
	for i in 5:
		_add_local_cylinder(g, "CandyJar", 0.12, 0.28, Vector3(-0.72 + i * 0.36, 1.08, -0.56), [Color(1,0.35,0.62), Color(1,0.82,0.25), Color(0.3,0.8,0.95)][i % 3])
	var label := Label3D.new()
	label.text = kiosk_name.to_upper()
	label.font_size = 26
	label.position = Vector3(0, 2.15, -0.72)
	label.pixel_size = 0.012
	g.add_child(label)
	_register_interactable(g, kiosk_name, kind)

func _create_petting_garden(pos: Vector3) -> void:
	var g := Node3D.new()
	g.name = "DjurensSagohage"
	g.position = pos
	add_child(g)
	for i in 5:
		for z in [-1.1, 1.1]:
			_add_local_box(g, "FencePost", Vector3(-1.8 + i * 0.9, 0.4, z), Vector3(0.12, 0.8, 0.12), Color(0.84, 0.69, 0.43))
	for z in [-1.1, 1.1]:
		_add_local_box(g, "FenceRail", Vector3(0, 0.58, z), Vector3(4.0, 0.12, 0.12), Color(0.84, 0.69, 0.43))
	_create_animal(Vector3(-0.75, 0, 0), "Lamm", Color(0.95, 0.9, 0.78), g)
	_create_animal(Vector3(0.75, 0, 0.1), "Kanin", Color(0.9, 0.86, 0.98), g)
	_register_interactable(g, "Djurens sagohage", "animals")

func _create_extended_animals() -> void:
	var data := [
		[Vector3(-7,0,-12), "Rådjur", Color(0.62,0.42,0.24)],
		[Vector3(5,0,-5), "Räv", Color(0.88,0.35,0.12)],
		[Vector3(-3,0,-14), "Igelkott", Color(0.46,0.32,0.22)],
		[Vector3(9,0,-23), "Uggla", Color(0.48,0.34,0.7)],
		[Vector3(8,0,-31), "Anka", Color(1.0,0.78,0.16)],
		[Vector3(5,0,-30), "Groda", Color(0.25,0.72,0.34)],
		[Vector3(-9,0,-8), "Ekorre", Color(0.72,0.4,0.18)],
		[Vector3(10,0,-33), "Sköldpadda", Color(0.24,0.48,0.3)],
		[Vector3(-5,0,-28), "Tvättbjörn", Color(0.52,0.54,0.62)]
	]
	for item in data:
		_create_animal(item[0], item[1], item[2], self)

func _create_animal(pos: Vector3, animal_name: String, fur: Color, parent: Node3D) -> void:
	var g := Node3D.new()
	g.name = animal_name
	g.position = pos
	parent.add_child(g)
	var body := MeshInstance3D.new()
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.42
	body_mesh.height = 0.72
	body.mesh = body_mesh
	body.position.y = 0.45
	body.scale = Vector3(1.25, 0.85, 1.0)
	body.material_override = _material(fur)
	g.add_child(body)
	var head := MeshInstance3D.new()
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.27
	head.mesh = head_mesh
	head.position = Vector3(0, 0.82, -0.28)
	head.material_override = _material(fur.lightened(0.12))
	g.add_child(head)
	for side in [-1.0, 1.0]:
		var eye := MeshInstance3D.new()
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.045
		eye.mesh = eye_mesh
		eye.position = Vector3(side * 0.1, 0.86, -0.5)
		eye.material_override = _material(Color(0.08, 0.06, 0.12))
		g.add_child(eye)
	for i in 4:
		var leg := _add_local_cylinder(g, "Leg", 0.07, 0.35, Vector3(-0.22 + (i % 2) * 0.44, 0.18, -0.22 + (i / 2) * 0.4), fur.darkened(0.15))
		leg.rotation.z = PI / 2.0
	extended_animals.append(g)

func _create_treasures_and_letters() -> void:
	var treasure_positions := [Vector3(4,0,-3), Vector3(-11,0,-15), Vector3(11,0,-21), Vector3(-3,0,-31), Vector3(17,0,-12), Vector3(-17,0,-24)]
	for i in treasure_positions.size():
		var chest := Node3D.new()
		chest.name = "Skattkista_%02d" % i
		chest.position = treasure_positions[i]
		if collected_keys.has(str(chest.name)):
			continue
		add_child(chest)
		_add_local_box(chest, "WoodChest", Vector3(0, 0.4, 0), Vector3(0.8, 0.55, 0.6), Color(0.48, 0.25, 0.13))
		_add_local_box(chest, "GoldTrim", Vector3(0, 0.42, -0.31), Vector3(0.82, 0.1, 0.04), Color(1.0, 0.78, 0.22))
		var gem := _add_local_box(chest, "Gem", Vector3(0, 0.85, 0), Vector3(0.22, 0.22, 0.22), Color(1.0, 0.88, 0.32))
		gem.rotation_degrees = Vector3(45, 45, 0)
		extended_treasures.append(chest)
	var letters := ["A", "B", "C", "D", "E", "F"]
	var words := ["apa", "boll", "cirkel", "drake", "ekorre", "fisk"]
	for i in letters.size():
		var badge := Node3D.new()
		badge.name = "Bokstav_" + letters[i]
		if collected_keys.has(str(badge.name)):
			continue
		badge.position = [Vector3(-1.2,0.3,3.8), Vector3(2.2,0.3,1.5), Vector3(-3.4,0.3,-2.2), Vector3(3.5,0.3,-4.8), Vector3(-2.8,0.3,-7.2), Vector3(2.8,0.3,-10.8)][i]
		add_child(badge)
		var plate := _add_local_cylinder(badge, "LetterPlate", 0.48, 0.12, Vector3.ZERO, Color(0.45,0.28,0.78))
		var label := Label3D.new()
		label.text = letters[i]
		label.font_size = 72
		label.position.y = 0.08
		label.pixel_size = 0.012
		badge.add_child(label)
		extended_letters.append(badge)
		badge.set_meta("letter", letters[i])
		badge.set_meta("word", words[i])

func _create_welcome_gate() -> void:
	var gate := Node3D.new()
	gate.name = "WelcomeGate"
	gate.position = Vector3(0, 0, 18)
	add_child(gate)
	for x in [-2.15, 2.15]:
		_add_local_box(gate, "GatePillar", Vector3(x, 1.52, 0), Vector3(0.42, 3.05, 0.48), Color(0.3, 0.19, 0.5))
		_add_local_box(gate, "GoldCap", Vector3(x, 3.05, 0), Vector3(0.56, 0.18, 0.58), Color(0.92, 0.72, 0.25))
	_add_local_box(gate, "GateTop", Vector3(0, 3.18, 0), Vector3(4.7, 0.42, 0.52), Color(0.3, 0.19, 0.5))
	var sign := Label3D.new()
	sign.text = "VÄLKOMMEN TILL MAGISKA LEKPARKEN!"
	sign.font_size = 28
	sign.position = Vector3(0, 3.65, -0.3)
	sign.pixel_size = 0.009
	gate.add_child(sign)

func _create_parents() -> void:
	parents_group = Node3D.new()
	parents_group.name = "MammaOchPappa"
	parents_group.position = Vector3(0, 0, 16)
	add_child(parents_group)
	for i in 2:
		var p := Node3D.new()
		p.name = "Förälder"
		p.position.x = -0.7 if i == 0 else 0.7
		parents_group.add_child(p)
		_add_local_cylinder(p, "Body", 0.28, 0.9, Vector3(0, 0.95, 0), Color(0.86,0.4,0.58) if i == 0 else Color(0.25,0.48,0.82))
		var head := MeshInstance3D.new()
		var hm := SphereMesh.new()
		hm.radius = 0.25
		head.mesh = hm
		head.position.y = 1.6
		head.material_override = _material(Color(0.92,0.72,0.55))
		p.add_child(head)
	parents_group.visible = false

func _create_night_sky() -> void:
	var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world and world.environment and world.environment.sky:
		sky_material_ref = world.environment.sky.sky_material as ProceduralSkyMaterial
	moon_light = DirectionalLight3D.new()
	moon_light.name = "MoonLight"
	moon_light.rotation_degrees = Vector3(-35, 145, 0)
	moon_light.light_color = Color(0.52, 0.6, 1.0)
	moon_light.light_energy = 0.0
	add_child(moon_light)
	for i in 45:
		var star := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 0.08
		star.mesh = mesh
		star.position = Vector3(-35 + (i * 17 % 70), 12 + (i * 7 % 14), -40 + (i * 11 % 80))
		star.material_override = _material(Color(1.0, 0.94, 0.66))
		add_child(star)
		night_stars.append(star)
		star.visible = false

func _update_extended_world(delta: float) -> void:
	extended_time += delta
	var night_amount := (sin(extended_time * TAU / 420.0 - PI / 2.0) + 1.0) * 0.5
	# Keep the park readable all night: never turn off the daylight or ambient fill.
	# Earlier lighting updates competed with this cycle and could make the whole scene look black.
	if is_instance_valid(sun_light):
		sun_light.light_energy = lerpf(1.15, 0.72, night_amount)
	if is_instance_valid(moon_light):
		moon_light.light_energy = lerpf(0.0, 0.42, night_amount)
	var world := get_node_or_null("WorldEnvironment") as WorldEnvironment
	if world and world.environment:
		world.environment.ambient_light_energy = lerpf(0.72, 0.58, night_amount)
		if sky_material_ref:
			sky_material_ref.sky_top_color = Color(0.12, 0.35, 0.72).lerp(Color(0.025, 0.045, 0.16), night_amount)
			sky_material_ref.sky_horizon_color = Color(0.65, 0.82, 0.98).lerp(Color(0.12, 0.16, 0.32), night_amount)
			world.environment.fog_light_color = Color(0.68, 0.79, 0.88).lerp(Color(0.12, 0.16, 0.28), night_amount)
	for star in night_stars:
		star.visible = night_amount > 0.58
	if parents_group:
		parents_group.visible = extended_time > 360.0 and extended_time < 390.0
	if extended_time > 420.0:
		extended_time = 0.0
	for i in extended_animated.size():
		var n := extended_animated[i]
		if not is_instance_valid(n):
			continue
		if n.name == "CoasterTrain":
			n.position = Vector3(cos(extended_time * 0.75) * 3.7, 1.4 + sin(extended_time * 2.0) * 0.28, sin(extended_time * 0.75) * 2.2)
		elif n.name == "Stjarnfallet":
			var ring := n.get_node_or_null("PassengerRing")
			if ring:
				ring.position.y = 3.0 + absf(sin(extended_time * 0.8)) * 2.5
		elif n.name == "Spokhuset":
			var ghost := n.get_node_or_null("MeshInstance3D")
			if ghost:
				ghost.position.x = 1.5 + sin(extended_time * 0.9) * 0.4
				ghost.position.y = 1.25 + sin(extended_time * 2.0) * 0.15
		elif n.name == "Onskefontan":
			n.rotation.y += delta * 0.3
		elif n.name == "Gungor":
			var seat := n.get_node_or_null("Seat")
			if seat:
				seat.position.z = sin(extended_time * 2.0) * 0.38
		elif n.name == "Molntrampolinen":
			var mat := n.get_node_or_null("Mat")
			if mat:
				mat.scale.y = 1.0 + absf(sin(extended_time * 3.0)) * 0.12
		elif n.name == "BergOchDalbana":
			var train := n.get_node_or_null("CoasterTrain")
			if train:
				train.position = Vector3(cos(extended_time * 0.7) * 4.0, 1.35 + sin(extended_time * 2.1) * 0.32, sin(extended_time * 0.7) * 2.4)
		elif n.name == "Tekoppar":
			n.rotation.y += delta * 0.42
		elif n.name == "Vattenaventyr":
			var boat := n.get_node_or_null("Boat") as Node3D
			if boat:
				boat.position = Vector3(cos(extended_time * 0.8) * 2.45, 0.48 + sin(extended_time * 1.7) * 0.08, sin(extended_time * 0.8) * 1.75)
				boat.rotation.y = -extended_time * 0.8
		elif n.name == "Radiobilar":
			for car_index in 5:
				var car := n.get_node_or_null("Car_%d" % car_index) as Node3D
				if car:
					var car_phase := extended_time * (0.75 + float(car_index) * 0.07) + float(car_index) * 1.3
					car.position = Vector3(sin(car_phase) * 3.4, 0.52, cos(car_phase * 0.73) * 1.8)
					car.rotation.y = -car_phase * 0.7
		elif n.name.begins_with("FountainDrop_"):
			var drop_phase := float(n.get_meta("phase", 0.0))
			n.position = Vector3(cos(drop_phase + extended_time * 0.65) * 0.5, 1.35 + absf(sin(extended_time * 2.0 + drop_phase)) * 0.75, sin(drop_phase + extended_time * 0.65) * 0.5)
		elif n.name.begins_with("FairyMote_"):
			n.position.y = 1.8 + sin(extended_time * 1.6 + float(n.get_meta("phase", 0.0))) * 0.65
			n.rotation.y += delta * 0.7
	for animal in extended_animals:
		if is_instance_valid(animal):
			animal.position.y = absf(sin(extended_time * 2.0 + animal.position.x)) * 0.08
	for chest in extended_treasures:
		if not is_instance_valid(chest):
			continue
		chest.rotation.y += delta * 0.22
		if is_instance_valid(player) and player.global_position.distance_to(chest.global_position) < 1.5:
			coins += 4
			collected_keys.append(str(chest.name))
			chest.queue_free()
			_save_progress()
			status_label.text = "Skattkista hittad! +4 mynt och en stjärna! ✨"
	for badge in extended_letters:
		if not is_instance_valid(badge):
			continue
		badge.rotation.y += delta * 0.45
		if is_instance_valid(player) and player.global_position.distance_to(badge.global_position) < 1.25:
			var letter := str(badge.get_meta("letter"))
			var word := str(badge.get_meta("word"))
			coins += 1
			collected_keys.append(str(badge.name))
			badge.queue_free()
			_save_progress()
			status_label.text = "Bokstaven %s – %s som i %s! 🔤" % [letter, letter, word]
			_speak_swedish("Bokstaven %s. %s som i %s. Du hittade en bokstav!" % [letter, letter, word])
			_update_quest_hud()
			if _count_collected_letters() >= 6 and not collected_keys.has("Uppdrag_Bokstavsjakten_beloning"):
				coins += 5
				collected_keys.append("Uppdrag_Bokstavsjakten_beloning")
				status_label.text = "Fantastiskt! Du hittade alla sex bokstäver och får 5 bonusmynt! 🌟"
				_speak_swedish("Fantastiskt! Du hittade alla sex bokstäver. Du får fem bonusmynt!")
				_save_progress()
				_update_quest_hud()



func _load_progress() -> void:
	var err := save_config.load("user://magiska_lekparken.cfg")
	if err == OK:
		coins = int(save_config.get_value("progress", "coins", 0))
		var saved: Variant = save_config.get_value("progress", "collected", [])
		if saved is Array:
			for item in saved:
				collected_keys.append(str(item))

func _save_progress() -> void:
	save_config.set_value("progress", "coins", coins)
	save_config.set_value("progress", "collected", collected_keys)
	save_config.save("user://magiska_lekparken.cfg")


func _build_start_menu(layer: CanvasLayer) -> void:
	var dim := ColorRect.new()
	dim.name = "StartDim"
	dim.color = Color(0.06, 0.04, 0.14, 0.78)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(dim)
	start_menu = PanelContainer.new()
	start_menu.name = "StartMenu"
	start_menu.set_anchors_preset(Control.PRESET_CENTER)
	start_menu.offset_left = -260
	start_menu.offset_top = -230
	start_menu.offset_right = 260
	start_menu.offset_bottom = 230
	start_menu.custom_minimum_size = Vector2(520, 460)
	dim.add_child(start_menu)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	start_menu.add_child(column)
	var title := Label.new()
	title.text = "✨ MAGISKA LEKPARKEN ✨"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	column.add_child(title)
	var intro := Label.new()
	intro.text = "Välkommen, lilla äventyrare! Välj din figur och upptäck den magiska parken."
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	intro.add_theme_font_size_override("font_size", 17)
	column.add_child(intro)
	var emilia := Button.new()
	emilia.text = "👧 Emilia – den modiga upptäckaren"
	emilia.custom_minimum_size = Vector2(0, 54)
	emilia.pressed.connect(func():
		selected_hero = "Emilia"
		player.set_hero("girl")
	)
	column.add_child(emilia)
	var aleksi := Button.new()
	aleksi.text = "👦 Aleksi – den nyfikna äventyraren"
	aleksi.custom_minimum_size = Vector2(0, 54)
	aleksi.pressed.connect(func():
		selected_hero = "Aleksi"
		player.set_hero("boy")
	)
	column.add_child(aleksi)
	var start := Button.new()
	start.text = "BÖRJA ÄVENTYRET!"
	start.custom_minimum_size = Vector2(0, 64)
	start.add_theme_font_size_override("font_size", 22)
	start.pressed.connect(func():
		game_started = true
		player.set_physics_process(true)
		dim.queue_free()
		status_label.text = "Du spelar som %s. Leta efter stjärnor och skattkistor! ✨" % selected_hero
	)
	column.add_child(start)
	var hint := Label.new()
	hint.text = "Dra på skärmen för att titta runt • Gå nära saker och tryck INTERAGERA"
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 14)
	column.add_child(hint)


func _find_swedish_voice() -> void:
	for voice in DisplayServer.tts_get_voices():
		var language := str(voice.get("language", "")).to_lower()
		if language.begins_with("sv"):
			swedish_voice_id = str(voice.get("id", ""))
			return

func _speak_swedish(message: String) -> void:
	if not sound_enabled or swedish_voice_id.is_empty():
		return
	DisplayServer.tts_speak(message, swedish_voice_id, 0.9, 1.12, 0.88)


func _start_ride(item: Dictionary) -> void:
	if not is_instance_valid(player) or not game_started:
		return
	_end_ride()
	var target: Node3D = item.node
	active_ride = str(item.kind)
	ride_elapsed = 0.0
	ride_duration = 7.0
	if active_ride == "slide" or active_ride == "trampoline" or active_ride == "tower":
		ride_duration = 3.8
	elif active_ride == "carousel" or active_ride == "ferris" or active_ride == "swing":
		ride_duration = 8.0
	elif active_ride == "train":
		ride_duration = 12.0
	ride_origin = target.global_position
	ride_return_position = player.global_position
	ride_return_rotation = player.rotation
	bumper_car = null
	if active_ride == "bumper":
		# Put the avatar's body down into the cockpit; the player root is aligned
		# with the car chassis, not placed on top of the seat.
		bumper_car = target.get_node_or_null("Car_0") as Node3D
		if is_instance_valid(bumper_car):
			bumper_car.position = Vector3(0, 0.52, 0)
			bumper_car.rotation.y = 0.0
			bumper_car.set_meta("drive_speed", 0.0)
			player.global_position = bumper_car.global_position
			player.global_rotation = bumper_car.global_rotation
			var hero := player.get_node_or_null("HeroVisual") as Node3D
			if is_instance_valid(hero):
				hero.position.y = -0.65
				# Arms and legs are lowered into a seated pose instead of hanging
				# above the cockpit like a standing character.
				for part_name in ["Arm", "Leg", "Shoe"]:
					for part in hero.find_children(part_name, "MeshInstance3D", true, false):
						part.position.y -= 0.24
	elif active_ride == "carousel":
		# Seat the child on one of the carousel horses rather than orbiting outside the ride.
		player.global_position = target.to_global(Vector3(2.15, 0.78, 0))
	elif active_ride == "ferris":
		# Start inside the lowest gondola, then follow that gondola's circular path.
		player.global_position = target.to_global(Vector3(2.7, 2.9, 0))
	elif active_ride == "train":
		player.global_position = target.to_global(Vector3(0, 0.9, 0))
	else:
		player.global_position = target.global_position + Vector3(0, 0.9, 0)
	player.set_physics_process(false)
	exit_ride_button.visible = true
	status_label.text = "Nu åker vi! Tryck AVSLUTA ÅKTUR om du vill gå av. ✨"
	if active_ride == "bumper":
		status_label.text = "Radiobil: W/S eller ↑/↓ kör, A/D eller ←/→ styr. Tryck AVSLUTA ÅKTUR för att kliva av."

func _update_ride(delta: float) -> void:
	if active_ride.is_empty() or not is_instance_valid(player):
		return
	ride_elapsed += delta
	var t := ride_elapsed
	var progress := clampf(t / maxf(ride_duration, 0.1), 0.0, 1.0)
	var pos := ride_origin + Vector3(0, 0.9, 0)
	match active_ride:
		"slide":
			pos = ride_origin + Vector3(0.7 * progress, 2.6 * (1.0 - progress) + 0.2, 0.0)
		"trampoline":
			pos = ride_origin + Vector3(0, 1.0 + absf(sin(t * 4.0)) * 2.0, 0)
		"swing":
			pos = ride_origin + Vector3(sin(t * 2.5) * 1.5, 1.3 + absf(sin(t * 2.5)) * 0.45, 0)
		"carousel":
			var carousel_angle := t * 1.6
			pos = ride_origin + Vector3(cos(carousel_angle) * 2.15, 0.78 + sin(t * 3.0) * 0.08, sin(carousel_angle) * 2.15)
		"ferris":
			var wheel := get_node_or_null("Pariserhjul/Wheel") as Node3D
			if is_instance_valid(wheel):
				var angle := -t * 0.22
				pos = wheel.global_position + Vector3(cos(angle) * 2.7, sin(angle) * 2.7 - 0.15, 0.0)
			else:
				pos = ride_origin + Vector3(2.7, 2.9, 0)
		"train":
			if is_instance_valid(train_node):
				pos = train_node.global_position + Vector3(0, 0.9, 0)
		"coaster":
			pos = ride_origin + Vector3(cos(t * 1.8) * 3.5, 1.8 + absf(sin(t * 2.4)) * 1.4, sin(t * 1.8) * 2.2)
		"water":
			pos = ride_origin + Vector3(cos(t * 0.9) * 2.2, 0.8 + sin(t * 2.0) * 0.1, sin(t * 0.9) * 1.8)
		"tower":
			pos = ride_origin + Vector3(0, 1.0 + absf(sin(t * 1.1)) * 4.5, 1.2)
		"teacups":
			pos = ride_origin + Vector3(cos(t * 2.0) * 1.0, 0.72, sin(t * 2.0) * 1.0)
		"bumper":
			if is_instance_valid(bumper_car):
				# Read keyboard actions directly and also support the existing on-screen
				# arrows. Up/W drives forward, Down/S reverses, Left/Right steers.
				var steer := Input.get_axis("move_left", "move_right")
				var throttle := Input.get_axis("move_back", "move_forward")
				if absf(steer) < 0.01:
					steer = float(Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT))
				if absf(throttle) < 0.01:
					throttle = float(Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN))
				var touch := player.touch_direction
				if touch.length() > 0.1:
					steer = touch.x
					throttle = -touch.y
				var speed := float(bumper_car.get_meta("drive_speed", 0.0))
				speed += throttle * 7.0 * delta
				speed *= pow(0.985, delta * 60.0)
				speed = clampf(speed, -2.5, 5.5)
				bumper_car.set_meta("drive_speed", speed)
				if absf(speed) > 0.05:
					bumper_car.rotation.y += steer * delta * (1.15 + minf(1.0, absf(speed) * 0.15)) * signf(speed)
				var forward := Vector3(sin(bumper_car.rotation.y), 0.0, cos(bumper_car.rotation.y))
				bumper_car.position.x = clampf(bumper_car.position.x + forward.x * speed * delta, -3.85, 3.85)
				bumper_car.position.z = clampf(bumper_car.position.z + forward.z * speed * delta, -2.05, 2.05)
				pos = bumper_car.global_position
				player.global_rotation.y = bumper_car.global_rotation.y
			else:
				pos = ride_origin + Vector3(0, 0.9, 0)
	player.global_position = pos
	var camera_pivot := player.get_node_or_null("CameraPivot") as Node3D
	if camera_pivot:
		if active_ride == "bumper":
			camera_pivot.rotation.y = 0.0
			camera_pivot.rotation.x = deg_to_rad(-8.0)
		else:
			camera_pivot.rotation.y = -t * 0.12
			camera_pivot.rotation.x = deg_to_rad(-8.0) - sin(t * 1.8) * 0.04
	if active_ride != "bumper" and ride_elapsed >= ride_duration:
		_end_ride()

func _end_ride() -> void:
	if active_ride.is_empty():
		return
	active_ride = ""
	if is_instance_valid(player):
		player.global_position = ride_return_position
		player.rotation = ride_return_rotation
		player.set_physics_process(game_started)
		var hero := player.get_node_or_null("HeroVisual") as Node3D
		if is_instance_valid(hero):
			hero.position.y = 0.0
			for part_name in ["Arm", "Leg", "Shoe"]:
				for part in hero.find_children(part_name, "MeshInstance3D", true, false):
					part.position.y += 0.24
		var camera_pivot := player.get_node_or_null("CameraPivot") as Node3D
		if camera_pivot:
			camera_pivot.rotation = Vector3(deg_to_rad(-12.0), 0, 0)
	if is_instance_valid(exit_ride_button):
		exit_ride_button.visible = false


func _count_collected_letters() -> int:
	var count := 0
	for letter in ["A", "B", "C", "D", "E", "F"]:
		if collected_keys.has("Bokstav_" + letter):
			count += 1
	return count

func _update_quest_hud() -> void:
	if not is_instance_valid(quest_label):
		return
	var count := _count_collected_letters()
	var letters_status := "✅ Bokstavsjakten klar! Alla 6 bokstäver hittade" if count >= 6 else "🔤 Bokstavsjakten: A–F (%d/6)" % count
	var manor_status := ""
	if collected_keys.has("Spokvan_Hjalpt"):
		manor_status = "👻 Spökherrgården: spöket har fått en vän!"
	elif collected_keys.has("Nyckel_Spokherrgarden"):
		manor_status = "🗝️ Spökherrgården: gå till herrgården och hjälp spöket"
	else:
		manor_status = "🗝️ Uppdrag: hitta den gyllene nyckeln"
	quest_label.text = letters_status + "\n" + manor_status
