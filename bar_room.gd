extends Node3D

const WinterWindow = preload("res://winter_window.gdshader")
const BottleSilhouette = preload("res://bottle_silhouette.gdshader")
const DEFAULT_POSITION := Vector3(-0.36, 1.64, 1.99)
const COUNTER_VIEW := Vector3(-0.08, 1.55, 0.72)
const SEAT_VIEW := Vector3(3.38, 1.23, 1.30)
const EXIT_DOOR := Vector3(-4.65, 0, 1.88)
const WALK_SPEED := 2.35
const CAMERA_LIMITS := Rect2(-4.27, -0.05, 8.54, 3.38)
const STOOL_BLOCK := Rect2(3.10, 0.94, 0.72, 0.69)
const BAR_STOOLS := [-2.58, -1.32, 0.04, 1.42]
const BAR_STOOL_Z := 0.37
const LAMP_COLORS := [Color("#cf5945"), Color("#f4bc68"), Color("#aabf83")]

var keys := {"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"turn_l":KEY_LEFT,"turn_r":KEY_RIGHT}
var access := false
var upstairs := false
var climbing := false
var gallery = preload("res://gallery.gd").new()
var camera: Camera3D
var bartender: Sprite3D
var mode := "walk"
var walking := DEFAULT_POSITION
var yaw := 0.0
var pitch := -0.14
var time := 0.0
var stride := 0.0
var arriving := true
var wood: StandardMaterial3D
var wall: StandardMaterial3D
var brick: StandardMaterial3D
var floorboards: StandardMaterial3D
var metal: StandardMaterial3D
var trim: StandardMaterial3D
var glass_frame: StandardMaterial3D
var bottle_material: ShaderMaterial
var festive: Array[OmniLight3D] = []
var windows: Array[MeshInstance3D] = []
var door_handle: Node3D
var door_pull := 0.0
var mats: Dictionary = {}

func setup(character: Texture2D) -> void:
	_build_materials()
	_build_shell()
	_build_counter()
	_build_details()
	_build_lighting()
	gallery.build(self)
	bartender = Sprite3D.new()
	bartender.name = "BartenderBillboard"
	bartender.texture = character
	bartender.pixel_size = 0.0026
	bartender.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	bartender.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	bartender.alpha_scissor_threshold = 0.13
	bartender.shaded = false
	bartender.position = Vector3(-0.36, 1.61, -1.35)
	add_child(bartender)
	camera = Camera3D.new()
	camera.name = "VisitorCamera"
	camera.fov = 66.0
	camera.near = 0.05
	camera.position = DEFAULT_POSITION
	add_child(camera)
	camera.current = true


func look(relative: Vector2) -> void:
	if mode != "walk":
		return
	yaw -= relative.x * 0.00235
	pitch = clampf(pitch - relative.y * 0.00235, -1.12, 0.98)

func context() -> String:
	if mode == "seat":
		return "seat"
	if mode == "service":
		return "service"
	if climbing:
		return "climb"
	if upstairs:
		if Vector2(walking.x,walking.z).distance_to(Vector2(3.5,-5.43))<2.35:
			return "vendor"
		return "arcade"
	if not access and walking.x < -2.52 and walking.z >= 2.34 and (walking.z >= 2.72 or walking.x > -3.55):
		return "stairs"
	if absf(walking.x - 2.41) < 0.81 and walking.z < 1.12:
		return "record"
	if at_exit():
		return "exit"
	if Vector2(walking.x, walking.z).distance_to(Vector2(SEAT_VIEW.x, SEAT_VIEW.z)) < 1.42:
		return "seat"
	if absf(walking.x + 0.25) < 3.05 and walking.z < 2.75:
		return "service"
	return ""

func at_exit() -> bool:
	return walking.x < -3.45 and absf(walking.z - EXIT_DOOR.z) < 0.84

func pull_exit_handle() -> void:
	door_pull = 0.46

func set_mode(next: String) -> void:
	mode = next
	arriving = true

func step(delta: float, controls: bool, scoped := false) -> void:
	time += delta
	gallery.tick(time)
	for i in range(festive.size()):
		festive[i].light_energy = 0.61 + sin(time * 1.57 + i * 1.6) * 0.06
	if door_pull > 0.0:
		door_pull = maxf(door_pull - delta, 0.0)
		door_handle.rotation.z = -sin(door_pull * PI / 0.46) * 0.24
	var camera_goal := walking
	var turn := yaw
	var tilt := pitch
	var desired_fov := 66.0
	match mode:
		"walk":
			if scoped:
				desired_fov=18.0
			elif controls:
				_move(delta)
			camera_goal = walking + Vector3(0, sin(stride) * 0.023, 0)
		"service":
			camera_goal = COUNTER_VIEW
			turn = 0.081
			tilt = 0.045
			desired_fov = 47.0
		"seat":
			camera_goal = SEAT_VIEW
			turn = -1.69
			tilt = 0.27
			desired_fov = 66.0
	var smoothing := 1.0 - exp(-delta * (7.4 if arriving else 19.0))
	camera.position = camera.position.lerp(camera_goal, smoothing)
	camera.rotation = Vector3(lerp_angle(camera.rotation.x, tilt, smoothing),
		lerp_angle(camera.rotation.y, turn, smoothing), 0)
	camera.fov = lerpf(camera.fov, desired_fov, smoothing)
	for pane in windows:
		var local_view := pane.to_local(camera.position)
		var parallax := Vector2(local_view.x, -local_view.y) / (1.5 + absf(local_view.z))
		var outdoors := pane.material_override as ShaderMaterial
		outdoors.set_shader_parameter("parallax", parallax.clamp(Vector2(-1, -0.65), Vector2(1, 0.65)))
	if camera.position.distance_to(camera_goal) < 0.055:
		arriving = false

func window_proximity() -> float:
	var distance := Vector2(camera.position.x, camera.position.z).distance_to(Vector2(4.5, 1.30))
	var entrance := Vector2(camera.position.x, camera.position.z).distance_to(Vector2(EXIT_DOOR.x, EXIT_DOOR.z))
	return maxf(1.0 - smoothstep(0.8, 6.4, distance), (1.0 - smoothstep(0.6, 3.3, entrance)) * 0.64)

func project_puppet_point(point: Vector2) -> Vector2:
	var right := camera.global_basis.x
	right.y = 0.0
	var size := bartender.texture.get_size()
	var offset := point - size * 0.5
	var world := bartender.global_position + right.normalized() * offset.x * bartender.pixel_size
	world.y -= offset.y * bartender.pixel_size
	return camera.unproject_position(world)

func _move(delta: float) -> void:
	var x := float(Input.is_physical_key_pressed(keys["right"])) - float(Input.is_physical_key_pressed(keys["left"]))
	var z := float(Input.is_physical_key_pressed(keys["back"])) - float(Input.is_physical_key_pressed(keys["forward"]))
	var rotation := float(Input.is_physical_key_pressed(keys["turn_l"])) - float(Input.is_physical_key_pressed(keys["turn_r"]))
	yaw += rotation * delta * 1.65
	var direction := Vector3(x, 0, z).normalized().rotated(Vector3.UP, yaw)
	var running := Input.is_physical_key_pressed(keys.get("run",KEY_SHIFT))
	var movement := direction * delta * WALK_SPEED * (1.75 if running else 1.0)
	_travel(movement)
	stride = stride + delta * (15.8 if running else 10.6) if direction.length_squared() > 0 else lerpf(stride, roundf(stride / TAU) * TAU, minf(delta * 10.0, 1.0))

func _travel(motion: Vector3) -> void:
	var steps := maxi(1, ceili(motion.length()/0.08))
	for i in steps:
		_slide(Vector2(motion.x/steps,0))
		_slide(Vector2(0,motion.z/steps))

func _slide(offset: Vector2) -> void:
	var p := Vector2(walking.x,walking.z) + offset
	if absf(p.x)>4.24 or p.y>3.44:
		return
	if climbing:
		if p.y<2.77:return
		if absf(p.x)>=2.8:
			upstairs=p.x>0
			climbing=false
	elif p.y>=2.77 and absf(p.x)<2.8:
		if not access:return
		climbing=true
	elif upstairs:
		if p.x>2.42 and p.y< -4.85:return
		if p.y < -5.12 or (p.y>2.18 and p.x<2.8):return
		if absf(p.x)>2.98 and (absf(p.y+2.66)<0.89 or absf(p.y-0.43)<0.89):return
	elif p.y < CAMERA_LIMITS.position.y or not _can_walk(p):
		return
	walking.x=p.x
	walking.z=p.y
	var fraction := (p.x+2.8)/5.6 if climbing else float(upstairs)
	walking.y=1.64 + 3.64*fraction

func _can_walk(position: Vector2) -> bool:
	if position.y > 2.3 and position.x > -2.8:
		return false
	if STOOL_BLOCK.has_point(position) or position.distance_to(Vector2(4.18, 1.96)) < 0.49:
		return false
	for x in BAR_STOOLS:
		if position.distance_to(Vector2(x, BAR_STOOL_Z)) < 0.36:
			return false
	return true

func _build_materials() -> void:
	wood = _material("#846c60", _texture("room_wood"), Vector3(0.75, 0.75, 0.75))
	wall = _material("#405470", _texture("room_wall"), Vector3(0.48, 0.48, 0.48))
	brick = _material("#907f7c", _texture("room_brick"), Vector3(0.62, 0.62, 0.62))
	floorboards = _material("#746765", _texture("room_floor"), Vector3(0.57, 0.57, 0.57))
	metal = _material("#514d40")
	metal.metallic = 0.47
	trim = _material("#30211a")
	glass_frame = _material("#755842", _texture("room_wood"), Vector3(1.0, 1.0, 1.0))
	bottle_material = ShaderMaterial.new()
	bottle_material.shader = BottleSilhouette
	bottle_material.set_shader_parameter("bottles", _texture("bottles"))
	mats["leather"] = _material("#4e2424")
	mats["stool"] = _material("#61514a")
	mats["tree"] = _material("#1d3c28")
	mats["red"] = _material("#8a3428")
	mats["gold"] = _material("#b4834a")
	mats["mantle"] = _material("#775846")
	mats["soot"] = _material("#151a19")

func _build_shell() -> void:
	_box(Vector3(0, -0.09, -0.6), Vector3(9.6, 0.18, 9.1), floorboards)
	_box(Vector3(0, 3.55, -1.335), Vector3(9.6, 0.18, 7.67), wood)
	for side in [-1,1]:
		_box(Vector3(3.8*side, 3.55, 3.22), Vector3(2, 0.18, 1.44), wood)
	_box(Vector3(-4.79, 1.75, -0.56), Vector3(0.17, 3.5, 8.9), wall)
	_box(Vector3(0, 1.75, 3.86), Vector3(9.6, 3.5, 0.16), wall)
	_box(Vector3(-1.48, 1.75, -4.83), Vector3(6.6, 3.5, 0.17), brick)
	_box(Vector3(3.29, 0.59, -4.83), Vector3(3.08, 1.18, 0.17), brick)
	_box(Vector3(3.29, 3.18, -4.83), Vector3(3.08, 0.70, 0.17), brick)
	_window(Vector3(3.28, 1.99, -4.91), Vector2(3.05, 1.68), 0.0)
	_box(Vector3(4.79, 1.75, -2.72), Vector3(0.17, 3.5, 4.27), wall)
	_box(Vector3(4.79, 1.75, 3.45), Vector3(0.17, 3.5, 0.82), wall)
	_box(Vector3(4.79, 0.56, 1.02), Vector3(0.17, 1.12, 4.13), wall)
	_box(Vector3(4.79, 3.19, 1.02), Vector3(0.17, 0.70, 4.13), wall)
	_window(Vector3(4.87, 1.99, 1.02), Vector2(4.14, 1.76), -PI / 2.0)
	for z in [-4.3, -2.63, -0.9, 0.85, 2.36]:
		_box(Vector3(0, 3.41, z), Vector3(9.55, 0.16, 0.16), trim)
	_box(Vector3(-4.68, 0.1, -0.5), Vector3(0.14, 0.2, 8.7), trim)
	_box(Vector3(4.68, 0.1, -0.5), Vector3(0.14, 0.2, 8.7), trim)

func _window(at: Vector3, dimensions: Vector2, angle: float) -> void:
	var window := Node3D.new()
	window.position = at
	window.rotation.y = angle
	add_child(window)
	_outside_pane(window, Vector3.ZERO, dimensions + Vector2(0.13, 0.13))
	for x in [-dimensions.x * 0.5, -dimensions.x / 6.0, dimensions.x / 6.0, dimensions.x * 0.5]:
		_box(Vector3(x, 0, 0.095), Vector3(0.074, dimensions.y + 0.19, 0.135), glass_frame, window)
	for y in [-dimensions.y * 0.5, -0.04, dimensions.y * 0.5]:
		_box(Vector3(0, y, 0.095), Vector3(dimensions.x + 0.18, 0.083, 0.135), glass_frame, window)
	_box(Vector3(0, -dimensions.y * 0.5 - 0.08, 0.20), Vector3(dimensions.x + 0.25, 0.10, 0.38), wood, window)

func _outside_pane(parent: Node3D, at: Vector3, dimensions: Vector2, closeup := false) -> void:
	var scene := QuadMesh.new()
	scene.size = dimensions
	var outside := ShaderMaterial.new()
	outside.shader = WinterWindow
	outside.set_shader_parameter("courtyard", _texture("snowyard"))
	outside.set_shader_parameter("narrow_pane", closeup)
	windows.append(_mesh(scene, outside, at, parent))

func _build_exit() -> void:
	var exit := Node3D.new()
	exit.name = "StreetDoor"
	exit.position = EXIT_DOOR
	exit.rotation.y = PI / 2.0
	add_child(exit)
	_box(Vector3(0, 1.16, 0), Vector3(1.26, 2.32, 0.09), trim, exit)
	_box(Vector3(0, 1.14, 0.061), Vector3(1.09, 2.23, 0.08), wood, exit)
	for x in [-0.60, 0.60]:
		_box(Vector3(x, 1.17, 0.095), Vector3(0.092, 2.35, 0.14), glass_frame, exit)
	for y in [0.072, 2.29]:
		_box(Vector3(0, y, 0.10), Vector3(1.29, 0.082, 0.15), glass_frame, exit)
	_box(Vector3(0, 0.53, 0.108), Vector3(0.73, 0.70, 0.035), glass_frame, exit)
	_box(Vector3(0, 0.53, 0.130), Vector3(0.58, 0.54, 0.025), wood, exit)
	_box(Vector3(0, 1.66, 0.111), Vector3(0.78, 0.73, 0.044), trim, exit)
	_outside_pane(exit, Vector3(0, 1.66, 0.139), Vector2(0.69, 0.64), true)
	_box(Vector3(0, 1.65, 0.157), Vector3(0.70, 0.040, 0.037), glass_frame, exit)
	_box(Vector3(0, 1.65, 0.158), Vector3(0.036, 0.67, 0.036), glass_frame, exit)
	_box(Vector3(0, 2.50, 0.076), Vector3(0.73, 0.22, 0.051), trim, exit)
	var sign := Label3D.new()
	sign.text = "ВЫХОД"
	sign.position = Vector3(0, 2.50, 0.108)
	sign.pixel_size = 0.0034
	sign.font_size = 33
	sign.outline_size = 1
	sign.modulate = Color("#dcb880")
	exit.add_child(sign)
	_box(Vector3(0.41, 1.06, 0.121), Vector3(0.082, 0.17, 0.040), metal, exit)
	door_handle = Node3D.new()
	door_handle.position = Vector3(0.41, 1.07, 0.155)
	exit.add_child(door_handle)
	_box(Vector3(0, 0, 0.036), Vector3(0.044, 0.042, 0.087), mats["gold"], door_handle)
	_box(Vector3(-0.066, 0, 0.072), Vector3(0.16, 0.037, 0.040), mats["gold"], door_handle)
	_lamp(EXIT_DOOR + Vector3(0.64, 2.18, 0.02), Color("#eaa871"), 0.86, 2.8)

func _build_counter() -> void:
	_box(Vector3(-0.38, 0.53, -0.92), Vector3(6.9, 1.06, 0.70), wood)
	_box(Vector3(-0.38, 1.07, -0.91), Vector3(7.05, 0.14, 0.92), wood)
	_box(Vector3(-0.38, 0.98, -0.44), Vector3(7.0, 0.055, 0.07), mats["mantle"])
	for x in [-3.69, -2.4, -1.09, 0.23, 1.55, 2.85]:
		_box(Vector3(x, 0.53, -0.553), Vector3(0.07, 0.89, 0.036), trim)
	_box(Vector3(-0.38, 0.22, -0.44), Vector3(6.72, 0.061, 0.06), metal)
	_box(Vector3(-1.49, 0.49, -4.16), Vector3(5.77, 0.96, 0.76), wood)
	_box(Vector3(-1.49, 0.99, -4.16), Vector3(5.9, 0.11, 0.85), wood)
	for y in [1.46, 2.08, 2.69]:
		_box(Vector3(-1.53, y, -4.56), Vector3(5.65, 0.10, 0.48), wood)
		_bottles(Vector3(-2.87, y + 0.22, -4.45), false)
		_bottles(Vector3(-0.17, y + 0.22, -4.45), true)
	_box(Vector3(3.79, 1.05, -3.48), Vector3(1.05, 2.10, 0.92), metal)
	_box(Vector3(3.79, 1.12, -3.00), Vector3(0.90, 1.63, 0.044), mats["soot"])
	for y in [0.71, 1.13, 1.55]:
		_box(Vector3(3.79, y, -2.962), Vector3(0.86, 0.027, 0.045), mats["mantle"])
		var chilled: Sprite3D = _bottles(Vector3(3.79, y + 0.14, -2.93), false)
		chilled.pixel_size *= 0.30
	_box(Vector3(3.40, 1.14, -2.91), Vector3(0.033, 0.46, 0.031), trim)

func _bottles(at: Vector3, flipped: bool) -> Sprite3D:
	var art := Sprite3D.new()
	art.name = "ShelfBottles"
	art.texture = _texture("bottles")
	art.position = at
	art.material_override = bottle_material
	art.rotation.y = PI if flipped else 0.0
	art.pixel_size = 2.72 / maxf(art.texture.get_width(), 1) if art.texture else 0.001
	art.scale.y = 0.72
	add_child(art)
	return art

func _build_details() -> void:
	var tree := Vector3(-3.77, 0, -2.72)
	_cylinder(tree + Vector3(0, 0.22, 0), 0.18, 0.21, 0.44, trim)
	for i in range(5):
		var radius := 0.72 - i * 0.125
		var y := 0.62 + i * 0.36
		_cylinder(tree + Vector3(0, y, 0), 0.045, radius, 0.81 - i * 0.055, mats["tree"], 11)
		for j in range(6):
			var angle := j * TAU / 6.0 + i * 1.15
			var point := tree + Vector3(sin(angle) * radius * 0.78, y - 0.09 + sin(angle * 2.0) * 0.12, cos(angle) * radius * 0.78)
			_cylinder(point - Vector3(0, 0.07, 0), 0.02, radius * 0.29, 0.24, mats["tree"], 7)
			_sphere(point, 0.045, _emissive(LAMP_COLORS[(i + j) % LAMP_COLORS.size()], 0.73))
	_sphere(tree + Vector3(0, 2.51, 0), 0.095, _emissive(LAMP_COLORS[1], 1.35))
	_gift(tree + Vector3(0.65, 0.13, 0.58), Vector3(0.40, 0.26, 0.31), mats["red"])
	_gift(tree + Vector3(0.77, 0.11, -0.40), Vector3(0.36, 0.22, 0.35), mats["tree"])
	_stool(Vector3(3.49, 0, 1.31), true)
	for x in BAR_STOOLS:
		_stool(Vector3(x, 0, BAR_STOOL_Z), false)
	_build_exit()
	var side_table := Vector3(4.18, 0, 1.96)
	_cylinder(side_table + Vector3(0, 0.70, 0), 0.45, 0.45, 0.10, wood)
	_cylinder(side_table + Vector3(0, 0.34, 0), 0.075, 0.11, 0.68, metal)
	_candle(side_table + Vector3(0, 0.75, 0), 0.36)
	_candle(Vector3(1.81, 1.15, -1.1), 0.25)
	_candle(Vector3(-2.81, 1.15, -0.87), 0.21)
	for i in range(17):
		var x := -4.46 + i * 0.55
		var y := 3.19 - sin(float(i) / 16.0 * PI) * 0.29
		_sphere(Vector3(x, y, -4.58), 0.041, _emissive(LAMP_COLORS[i % LAMP_COLORS.size()], 0.89))

func _stool(at: Vector3, chair: bool) -> void:
	var height := 0.54 if chair else 0.69
	_cylinder(at + Vector3(0, height - 0.055, 0), 0.275, 0.25, 0.065, trim, 32)
	_cylinder(at + Vector3(0, height, 0), 0.286, 0.28, 0.079, mats["leather"], 32)
	_cylinder(at + Vector3(0, height + 0.041, 0), 0.288, 0.288, 0.009, mats["gold"], 32)
	_cylinder(at + Vector3(0, height + 0.061, 0), 0.246, 0.286, 0.033, mats["leather"], 32)
	for x in [-0.16, 0.16]:
		for z in [-0.15, 0.15]:
			_box(at + Vector3(x, height / 2.0, z), Vector3(0.055, height, 0.055), trim)
			_box(at + Vector3(x, 0.034, z), Vector3(0.059, 0.068, 0.059), metal)
	if chair:
		_box(at + Vector3(-0.25, 0.72, 0), Vector3(0.075, 0.43, 0.52), trim)
		_box(at + Vector3(-0.29, 0.90, 0), Vector3(0.12, 0.31, 0.55), mats["leather"])
	else:
		for side in [-0.15, 0.15]:
			_box(at + Vector3(0, 0.24, side), Vector3(0.36, 0.032, 0.038), metal)
			_box(at + Vector3(side, 0.24, 0), Vector3(0.037, 0.032, 0.35), metal)

func _gift(at: Vector3, dimensions: Vector3, material: Material) -> void:
	_box(at, dimensions, material)
	_box(at, Vector3(0.068, dimensions.y + 0.011, dimensions.z + 0.011), mats["gold"])
	_box(at, Vector3(dimensions.x + 0.011, dimensions.y + 0.012, 0.064), mats["gold"])

func _candle(at: Vector3, height: float) -> void:
	_cylinder(at + Vector3(0, height * 0.5, 0), 0.048, 0.048, height, mats["gold"])
	_sphere(at + Vector3(0, height + 0.034, 0), 0.031, _emissive(Color("#efad52"), 1.65))
	var light := _lamp(at + Vector3(0, height + 0.087, 0), Color("#ffc784"), 0.61, 2.6)
	festive.append(light)

func _build_lighting() -> void:
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("#afc3e5")
	world.environment.ambient_light_energy = 0.57
	add_child(world)
	for x in [-2.76, 1.21]:
		_cylinder(Vector3(x, 3.17, -1.04), 0.025, 0.025, 0.59, trim)
		_cylinder(Vector3(x, 2.79, -1.04), 0.12, 0.40, 0.24, metal)
		_cylinder(Vector3(x, 2.666, -1.04), 0.33, 0.33, 0.012, _emissive(Color("#e8a654"), 1.14))
		_lamp(Vector3(x, 2.59, -1.04), Color("#ffdaa8"), 2.35, 4.65, true)
	_lamp(Vector3(-2.03, 2.4, -3.68), Color("#ffd199"), 1.35, 4.3)
	_lamp(Vector3(4.29, 2.03, 0.68), Color("#98bdfa"), 0.86, 4.2)
	_lamp(Vector3(2.75, 2.01, -4.22), Color("#9fc5fc"), 0.67, 3.1)
	_lamp(Vector3(-3.5, 1.85, -2.6), Color("#eaa865"), 1.0, 3.4)

func _lamp(at: Vector3, color: Color, energy: float, distance: float, shadow := false) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.position = at
	lamp.light_color = color
	lamp.light_energy = energy
	lamp.omni_range = distance
	lamp.shadow_enabled = shadow
	add_child(lamp)
	return lamp

func _emissive(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	return mat

func _material(color: String, texture: Texture2D = null, tiling := Vector3.ONE) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = 0.83
	if texture:
		mat.albedo_texture = texture
		mat.uv1_scale = tiling
		mat.uv1_triplanar = true
		mat.uv1_world_triplanar = true
	return mat

func _texture(name: String) -> Texture2D:
	var path := "res://assets/" + name + ".png"
	return load(path) as Texture2D if ResourceLoader.exists(path) else null

func _box(at: Vector3, size: Vector3, material: Material, parent: Node3D = null) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	return _mesh(mesh, material, at, parent)

func _cylinder(at: Vector3, top: float, bottom: float, size: float, material: Material, sides := 16) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = top
	mesh.bottom_radius = bottom
	mesh.height = size
	mesh.radial_segments = sides
	mesh.rings = 1
	_mesh(mesh, material, at)

func _sphere(at: Vector3, radius: float, material: Material) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 8
	mesh.rings = 4
	_mesh(mesh, material, at)

func _mesh(mesh: Mesh, material: Material, at: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = at
	(parent if parent else self).add_child(instance)
	return instance
