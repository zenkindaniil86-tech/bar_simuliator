extends Node2D

const CharacterFrames = preload("res://bartender_performance.gd")
const COUPE = preload("res://assets/coupe.png")
const TUMBLER = preload("res://assets/tumbler.png")
const SHAKER = preload("res://assets/shaker.png")
const COUPE_LIQUID = [Vector2(-43, -116), Vector2(43, -116), Vector2(41, -105), Vector2(35, -98),
	Vector2(24, -93), Vector2(12, -89), Vector2(-12, -89), Vector2(-24, -93),
	Vector2(-35, -98), Vector2(-41, -105)]
const TUMBLER_LIQUID = [Vector2(-37, -81), Vector2(37, -81), Vector2(33, -29), Vector2(27, -21),
	Vector2(20, -19), Vector2(-20, -19), Vector2(-27, -21), Vector2(-33, -29)]
const GLASS_LIGHT := Color(0.82, 0.75, 0.62, 0.72)
const PASS_FRAME := 0.31

var action := ""
var progress := 0.0
var liquid := Color("#ebac61")
var filled := false
var effect := 0
var bad_taste := false
var glass_kind := 0
var performance := CharacterFrames.new()
var visitor: Texture2D
var hand: Sprite2D
var far_fingers: Sprite2D

func _ready() -> void:
	if not foreground_only:
		return
	hand = Sprite2D.new()
	hand.texture = visitor
	hand.centered = false
	hand.region_enabled = true
	hand.region_rect = Rect2(0,0,1580,1760)
	hand.offset = -visitor.get_size()*Vector2(0.31,0.18)
	var fabric := ShaderMaterial.new()
	fabric.shader = preload("res://sleeve.gdshader")
	hand.material = fabric
	hand.hide()
	add_child(hand)
	far_fingers=hand.duplicate() as Sprite2D
	far_fingers.material=fabric.duplicate()
	far_fingers.material.set_shader_parameter("rear",true)
	far_fingers.show_behind_parent=true
	add_child(far_fingers)
var foreground_only := false
var handoff_origin := Vector2(400, 490)
var handoff_zoom := 0.52

func advance(phase: float) -> void:
	progress = phase
	if not foreground_only:
		performance.update(action, phase, effect, bad_taste)
	queue_redraw()

func _draw() -> void:
	if foreground_only:
		hand.hide()
		far_fingers.hide()
		if action == "case_sip":
			_draw_visitor()
		elif action == "serve" and progress > 0.19:
			_draw_visitor()
		return
	if action == "shake" or action == "heat" or action == "stir":
		_draw_mixing()
	elif action == "serve" or action == "taste":
		_draw_drinking()
	elif filled:
		_glass(performance.rest_at(self), 0.49, 0.0, 0.85)

func _draw_mixing() -> void:
	var rest := performance.rest_at(self)
	var motion := sin(progress * TAU * 4.0)
	if action == "shake":
		if performance.pose >= 0:
			var angle := -0.56 + motion * 0.16
			var center := performance.grip(self) - Vector2(-14, 11).rotated(angle)
			draw_set_transform(center, angle, Vector2.ONE * 0.82)
			_shaker()
			draw_set_transform(Vector2.ZERO)
		return
	_glass(rest, 0.54, 0.0, 0.76)
	if action == "stir" and performance.pose == CharacterFrames.MID:
		var grip := performance.grip(self)
		var bottom := rest + Vector2(6.0 * motion, -54 if glass_kind == 0 else -38)
		var top := grip + (grip - bottom).normalized() * 14.0
		draw_line(bottom, top, Color("#6a614c"), 3, true)
		draw_line(bottom + Vector2(-1, 0), top + Vector2(-1, 0), Color("#d0c098"), 1, true)
	elif action == "heat":
		for i in range(4):
			var drift := fposmod(progress * 2.4 + i * 0.25, 1.0)
			var origin := rest + Vector2(-23 + i * 14, -61 - drift * 80)
			draw_arc(origin, 8.0 + drift * 13.0, 3.2, 5.9, 12, Color(0.9, 0.76, 0.55, (1.0 - drift) * 0.66), 2.0, true)

func _shaker() -> void:
	draw_texture_rect(SHAKER, Rect2(-31, -72, 62, 132), false, Color("#bfb5a4"))

func _draw_drinking() -> void:
	var tip := smoothstep(0.43, 0.56, progress) * (1.0 - smoothstep(0.68, 0.78, progress))
	var level := 0.86 * (1.0 - smoothstep(0.53, 0.70, progress))
	if action == "serve":
		_draw_handoff(tip, level)
		return
	var rest := performance.rest_at(self)
	if performance.pose < 0:
		if progress < 0.12:
			_glass(rest, 0.49, 0.0, level)
		return
	var zoom := 0.56
	var angle := 0.07
	var hold := _bartender_grip()
	var grip := performance.grip(self)
	if performance.pose == CharacterFrames.SIP:
		hold.y = -69.0 if glass_kind == 0 else -49.0
		var rim := Vector2(18, -118 if glass_kind == 0 else -86) - hold
		var mouth := performance.mouth(self) - grip
		angle = rim.angle_to(mouth) - 0.16 * (1.0 - tip)
		zoom = clampf(mouth.length() / rim.length(), 0.37, 0.65)
	var origin := grip - hold.rotated(angle) * zoom
	_glass(origin, zoom, angle, level)

func _draw_handoff(tip: float, level: float) -> void:
	if progress < PASS_FRAME:
		_glass(handoff_point(), 0.49, tip * 0.07, level)

func handoff_point() -> Vector2:
	if performance.pose != CharacterFrames.REACH:
		return performance.rest_at(self)
	return performance.grip(self) - _bartender_grip() * 0.49

func _draw_visitor() -> void:
	var from_case := action == "case_sip"
	var take := smoothstep(PASS_FRAME, 0.50, progress)
	var leave := smoothstep(0.77, 1.0, progress)
	var tip := smoothstep(0.45, 0.59, progress) * (1.0 - smoothstep(0.71, 0.82, progress))
	var level := 0.86 * (1.0 - smoothstep(0.54, 0.71, progress))
	var center := handoff_origin.lerp(Vector2(666, 514), take) + Vector2(-124, -35) * tip + Vector2(78, 286) * leave
	var zoom := lerpf(handoff_zoom, 1.95, take)
	var angle := -0.67 * tip
	var area := (get_parent() as Control).size
	if from_case:
		take = smoothstep(0.0,0.42,progress)
		var factor := area.y/570.0
		center = Vector2(area.x*0.5, area.y+16) + factor*(Vector2(157,-86) + Vector2(-124,-60)*tip + Vector2(90,365)*(1.0-take+leave))
		zoom = factor*lerpf(1.3,1.95,take)
	draw_rect(Rect2(Vector2.ZERO,area+Vector2(0,16)), Color(0.025, 0.014, 0.011, (take - leave) * 0.22))
	if from_case or progress >= PASS_FRAME:
		_glass(center, zoom, angle, level)
	if visitor:
		var arrive := 1.0 if from_case else smoothstep(0.19, 0.36, progress)
		var at := center + _grip().rotated(angle) * zoom + Vector2(104, 158) * (1.0 - arrive)
		var width := zoom*(136.0 if glass_kind==0 else 158.0)
		var size := Vector2(width, width * visitor.get_height() / visitor.get_width())
		hand.position = at
		hand.rotation = angle
		hand.scale = size / visitor.get_size()
		hand.visible = true
		far_fingers.transform=hand.transform
		far_fingers.visible=true

func _grip() -> Vector2:
	return Vector2(10, -63) if glass_kind == 0 else Vector2(4, -48)

func _bartender_grip() -> Vector2:
	return Vector2(-5, -40) if glass_kind == 0 else Vector2(-26, -42)

func _glass(at: Vector2, zoom: float, angle: float, level: float) -> void:
	var tall := glass_kind == 0
	var bounds := Rect2(-48, -125, 96, 125) if tall else Rect2(-44, -91, 88, 91)
	var art := COUPE if tall else TUMBLER
	draw_set_transform(at, angle, Vector2.ONE * zoom)
	draw_texture_rect(art, bounds, false, GLASS_LIGHT)
	if level > 0.018:
		_pour(COUPE_LIQUID if tall else TUMBLER_LIQUID, angle, level)
		draw_texture_rect(art, bounds, false, Color(0.85, 0.75, 0.63, 0.22))
	draw_set_transform(Vector2.ZERO)

func _pour(interior: Array, angle: float, level: float) -> void:
	var down := Vector2(sin(angle), cos(angle))
	var top := INF
	var bottom := -INF
	for point: Vector2 in interior:
		var height := point.dot(down)
		top = minf(top, height)
		bottom = maxf(bottom, height)
	var surface := lerpf(bottom, top, level * 0.85)
	var polygon := PackedVector2Array()
	var intersections := PackedVector2Array()
	for i in range(interior.size()):
		var here: Vector2 = interior[i]
		var next: Vector2 = interior[(i + 1) % interior.size()]
		var depth := here.dot(down) - surface
		var next_depth := next.dot(down) - surface
		if depth >= 0.0:
			polygon.append(here)
		if (depth >= 0.0) != (next_depth >= 0.0):
			var edge := here.lerp(next, depth / (depth - next_depth))
			polygon.append(edge)
			intersections.append(edge)
	if polygon.size() < 3:
		return
	var colors := PackedColorArray()
	for point in polygon:
		var depth := inverse_lerp(surface, bottom, point.dot(down))
		colors.append(Color(liquid.darkened(lerpf(0.12, 0.43, depth)), lerpf(0.68, 0.88, depth)))
	draw_polygon(polygon, colors)
	if intersections.size() == 2:
		draw_line(intersections[0], intersections[1], Color(liquid.lightened(0.22), 0.66), 1.05, true)
