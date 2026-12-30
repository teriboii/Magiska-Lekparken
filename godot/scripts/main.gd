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
var sun_light: DirectionalLight3D

func _ready() -> void:
	_build_environment()
	_build_park()
	_build_player()
	_build_hud()
	_create_collectibles()

func _process(delta: float) -> void:
	world_time += delta
	if is_instance_valid(train_node):
		var train_angle := world_time * 0.12
		train_node.position = Vector3(cos(train_angle) * 37.0, 0.45, sin(train_angle) * 31.0 - 4.0)
	if is_instance_valid(sun_light):
		var daylight := 0.72 + 0.28 * sin(world_time * 0.035)
		sun_light.light_energy = maxf(0.35, daylight * 1.15)
	for collectible in collectibles:
		if is_instance_valid(collectible):
			collectible.rotation.y += delta * 1.2
			collectible.position.y = 1.2 + sin(world_time * 2.2 + collectible.position.x) * 0.18
			if is_instance_valid(player) and player.global_position.distance_to(collectible.global_position) < 1.5:
				coins += 1
				collectible.queue_free()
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
	_create_kiosk(Vector3(12, 0, 9))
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
	status_label.text = "Stjärnor: 0"
	status_label.position = Vector2(18, 92)
	status_label.add_theme_font_size_override("font_size", 19)
	layer.add_child(status_label)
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
		ride.add_child(horse)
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

func _create_kiosk(pos: Vector3) -> void:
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

func _create_collectibles() -> void:
	var positions := [Vector3(-10, 1.2, 8), Vector3(8, 1.2, -2), Vector3(22, 1.2, -7), Vector3(-24, 1.2, -17), Vector3(4, 1.2, -28), Vector3(31, 1.2, 8), Vector3(-6, 1.2, 30), Vector3(18, 1.2, 28)]
	for i in positions.size():
		var star := Node3D.new()
		star.name = "MagiskStjarna_%02d" % i
		star.position = positions[i]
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
			var stories := [
				"Det knarrar! Kan du hitta den gyllene nyckeln?",
				"Du lyser upp vägen. Leta efter en magisk stjärna!",
				"Kistan öppnas! Du hittade en vänlig liten spökkompis!",
				"Du klarade spökherrgårdens äventyr. Du är en snäll hjälte! ⭐"
			]
			status_label.text = stories[mini(story_step, stories.size() - 1)]
			story_step = (story_step + 1) % stories.size()
			coins += 1
		"kiosk":
			status_label.text = "Välkommen till godiskiosken! Du har %d stjärnor. 🍭" % coins
	status_label.text += "  •  Stjärnor: %d" % coins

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
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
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
