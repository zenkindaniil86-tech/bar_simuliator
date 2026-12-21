extends RefCounted

var hall
var ducks := []
var demos := []
var vendor: Sprite3D
var prompt: Label3D
var record: Node3D
var playing := true

func sign_at(text: String, p: Vector3, color: Color, scale: float, backwards := false):
	var label := Label3D.new()
	label.text = text
	label.font_size = 64
	label.outline_size = 6
	label.modulate = color
	label.pixel_size = scale
	label.position = p
	label.rotation.y = PI if backwards else 0.0
	hall.add_child(label)

func neon(hex: String):
	return hall._emissive(Color(hex), 1.65)

func build(room):
	hall = room
	gramophone()
	var black = hall._material("#0d1729")
	var violet = hall._material("#192e52",hall._texture("room_wall"),Vector3.ONE*0.52)
	var indigo = hall._emissive(Color("#395884"),0.6)
	var pink = neon("#ff3579")
	var blue = neon("#26cdff")
	var yellow = neon("#ffc244")
	for i in 20:
		var step := Vector3(-2.66 + 0.28*i, (i+1)*0.182, 3.14)
		hall._box(step-Vector3(0,0.094,0),Vector3(0.285,0.188,1.26),hall.wood)
		hall._box(step-Vector3(0.124,0.008,0),Vector3(0.036,0.02,1.23),hall.mats.gold)
		if i%2==0:
			hall._box(step+Vector3(0,0.39,-0.61),Vector3(0.055,0.86,0.055),hall.trim)
	for z in [2.53,3.71]:
		hall._box(Vector3(0,2.77,z),Vector3(6.76,0.086,0.08),hall.mats.mantle).rotation.z=atan(0.65)
	hall._box(Vector3(0,3.56,3.85),Vector3(9.6,0.25,0.16),hall.wall)
	hall._box(Vector3(-3.15,2.31,3.69),Vector3(2.42,0.54,0.09),black)
	sign_at("АРКАДЫ   •   2 ЭТАЖ",Vector3(-3.15,2.31,3.62),Color("#ffb76a"),0.0032,true)
	hall._lamp(Vector3(-3,2.13,3.02),Color("#ffab62"),1.15,3.1)
	hall._box(Vector3(0,5.4,-18.68),Vector3(9.6,3.65,0.19),violet)
	hall._box(Vector3(0,3.55,-11.89),Vector3(9.6,0.18,13.44),hall.floorboards)
	hall._box(Vector3(0,5.4,3.86),Vector3(9.6,3.65,0.16),violet)
	hall._box(Vector3(0,7.19,-7.4),Vector3(9.6,0.19,22.7),black)
	for side in [-1,1]:
		hall._box(Vector3(4.79*side,5.4,-7.4),Vector3(0.18,3.65,22.7),violet)
		for y in [3.83,6.83]:
			hall._box(Vector3(4.67*side,y,-0.59),Vector3(0.04,0.045,8.75),indigo)
		hall._lamp(Vector3(3.43*side,5.7,-2.61),Color("#4964c6" if side<0 else "#457acd"),1.55,4.7)
		hall._box(Vector3(4.66*side,4.15,-1.14),Vector3(.1,1.02,9.7),hall.wood)
		hall._box(Vector3(4.61*side,4.69,-1.14),Vector3(.16,.09,9.7),hall.trim)
		festoon(Vector3(4.49*side,6.81,-5.4),Vector3(0,0,8.7),3)
	for i in 9:
		hall._box(Vector3(-3.88+i*0.78,4.11,2.47),Vector3(0.045,0.93,0.04),black)
	hall._box(Vector3(-0.88,4.58,2.47),Vector3(7.43,0.07,0.07),indigo)
	for z in [-4.6,-2.4,-0.2,2.0]:
		hall._box(Vector3(0,7.01,z),Vector3(9.48,0.15,0.12),hall.trim)
	festoon(Vector3(-4.54,6.91,-2.36),Vector3(9.08,0,0),3)
	festoon(Vector3(-4.54,6.91,2.05),Vector3(9.08,0,0),3)
	festoon(Vector3(-4.4,3.20,-4.18),Vector3(8.8,0,0),3)
	for i in 4:
		var cabinet := Node3D.new()
		hall.add_child(cabinet)
		var first: int = hall.get_child_count()
		var accent = [pink,blue,yellow,pink][i]
		var base := Vector3.ZERO
		hall._box(base+Vector3(0,1.17,0),Vector3(1.13,2.34,1.0),black)
		for side in [-1,1]:
			hall._box(base+Vector3(0.546*side,1.17,0.18),Vector3(0.058,2.34,1.07),hall._material(accent.albedo_color.darkened(0.52).to_html(false)))
			hall._box(base+Vector3(0.546*side,1.17,0.725),Vector3(0.033,2.34,0.027),accent)
			hall._box(base+Vector3(0.546*side,0.2,0.18),Vector3(0.066,0.03,1.07),accent)
		hall._box(base+Vector3(0,1.08,0.59),Vector3(1.1,0.15,0.56),violet)
		hall._box(base+Vector3(0,0.54,0.514),Vector3(0.83,0.78,0.04),hall.metal)
		hall._box(base+Vector3(0,0.67,0.55),Vector3(0.18,0.055,0.04),accent)
		hall._box(base+Vector3(0,2.17,0.56),Vector3(1.12,0.36,0.26),black)
		sign_at(["DUCK DASH","MAZE RUN","TURBO FOX","CRATE RUSH"][i],base+Vector3(0,2.17,0.71),accent.albedo_color,0.00238)
		var crt := ShaderMaterial.new()
		crt.shader = preload("res://arcade.gdshader")
		var screen := SubViewport.new()
		screen.size=Vector2i(160,120)
		screen.disable_3d=true
		screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
		cabinet.add_child(screen)
		var demo := preload("res://attract.gd").new()
		demo.game=i
		screen.add_child(demo)
		demos.append(demo)
		crt.set_shader_parameter("picture",screen.get_texture())
		var quad := QuadMesh.new()
		quad.size=Vector2(0.91,0.7)
		hall._mesh(quad,crt,base+Vector3(0,1.62,0.522))
		hall._cylinder(base+Vector3(-0.27,1.23,0.71),0.018,0.018,0.17,hall.metal)
		hall._sphere(base+Vector3(-0.27,1.32,0.71),0.061,accent)
		for j in 3:
			hall._cylinder(base+Vector3(0.06+j*0.14,1.17,0.73),0.049,0.05,0.04,accent)
		while hall.get_child_count()>first:
			hall.get_child(first).reparent(cabinet,false)
		cabinet.position=Vector3(-4.12 if i<2 else 4.12,3.64,0.43 if i%2==0 else -2.66)
		cabinet.rotation.y=PI/2 if i<2 else -PI/2
	# The counter spans 6.4 m. The right alcove stays open for the attendant.
	var ivory = hall._material("#fff0be")
	var wine = hall._material("#a71939")
	var center := -0.68
	for x in [-3.88,2.52]:
		hall._box(Vector3(x,5.35,-12.1),Vector3(0.14,3.5,12.9),black)
		for y in [4.25,6.37]:
			hall._box(Vector3(x, y,-12.1),Vector3(0.18,0.048,12.9),blue)
		for j in 10:
			hall._box(Vector3(x,3.8+j*0.27,-5.79),Vector3(0.22,0.26,0.3),ivory if j%2 else wine)
	hall._box(Vector3(3.66,5.4,-6.69),Vector3(2.15,3.6,0.19),hall.brick)
	hall._box(Vector3(-4.35,5.4,-5.83),Vector3(0.86,3.6,0.15),violet)
	hall._box(Vector3(center,6.61,-5.86),Vector3(6.6,0.9,0.4),black)
	for y in [6.23,6.97]:
		hall._box(Vector3(center,y,-5.62),Vector3(6.6,0.038,0.05),pink)
	for i in 23:
		hall._sphere(Vector3(center+(i-11)*0.28,6.88,-5.59),0.036,yellow)
		hall._box(Vector3(center+(i-11)*0.28,6.11,-5.77),Vector3(0.28,0.16,0.33),wine if i%2 else ivory)
	sign_at("П Р И З О В О Й    Т И Р",Vector3(center,6.54,-5.59),Color("#ffcc55"),0.0058)
	hall._box(Vector3(center,4.10,-5.84),Vector3(6.4,0.94,0.45),hall.wood)
	hall._box(Vector3(center,4.61,-5.84),Vector3(6.45,0.10,0.61),hall.trim)
	for i in range(-2,3):
		hall._box(Vector3(center+i*1.24,4.11,-5.60),Vector3(1.19,0.76,0.05),violet)
		sign_at("★",Vector3(center+i*1.24,4.12,-5.55),Color("#ffca4c"),0.005)
	hall._box(Vector3(center,4.5,-5.55),Vector3(6.4,0.035,0.05),blue)
	sign_at("КАССА",Vector3(3.78,6.27,-6.56),Color("#ffb878"),0.004)
	hall._box(Vector3(3.58,4.10,-5.43),Vector3(2.16,.94,.46),hall.wood)
	hall._box(Vector3(3.58,4.61,-5.43),Vector3(2.22,.10,.65),hall.trim)
	hall._box(Vector3(2.56,4.61,-5.68),Vector3(.18,.10,.75),hall.trim)
	hall._box(Vector3(3.58,4.12,-5.18),Vector3(1.86,.68,.04),violet)
	festoon(Vector3(2.57,4.56,-5.08),Vector3(1.99,0,0),1)
	festoon(Vector3(2.57,6.83,-5.72),Vector3(2.03,0,0),1)
	hall._candle(Vector3(4.25,4.68,-5.41),.25)
	hall._lamp(Vector3(4,5.64,-5.1),Color("#ffc087"),.94,2.15)
	vendor=Sprite3D.new()
	vendor.texture=preload("res://assets/vendor.png")
	vendor.pixel_size=2.04/vendor.texture.get_height()
	vendor.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	vendor.position=Vector3(3.55,4.64,-6.08)
	vendor.modulate=Color("#ece2db")
	vendor.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	vendor.alpha_scissor_threshold=0.28
	hall.add_child(vendor)
	prompt=Label3D.new()
	prompt.position=Vector3(3.56,4.12,-5.11)
	prompt.font_size=42
	prompt.pixel_size=0.0023
	prompt.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	prompt.modulate=Color("#ffdb84")
	hall.add_child(prompt)
	for z in [-8,-11,-14,-17]:
		hall._box(Vector3(center,6.95,z),Vector3(6.2,0.04,0.12),blue)
	hall._lamp(Vector3(center,5.8,-16.3),Color("#ffbc78"),2.6,5.8)
	hall._lamp(Vector3(center,6.1,-4.28),Color("#ffba7d"),1.7,4.5)
	for row in 2:
		var y := 4.49+row*1.05
		hall._box(Vector3(center,y,-17.84),Vector3(6.22,0.052,0.32),blue)
		for j in 5:
			var duck := Node3D.new()
			hall.add_child(duck)
			duck.position=Vector3(center+(j-2)*1.12,y+0.23,-17.84)
			ducks.append(duck)
			for point in [Vector3.ZERO,Vector3(0.17,0.23,0)]:
				var ball := SphereMesh.new()
				ball.radius=0.16
				ball.height=0.32
				var part=hall._mesh(ball,yellow,point,duck)
				part.scale=Vector3(1.85,1.1,0.44) if point==Vector3.ZERO else Vector3(1,1,0.6)
			hall._box(Vector3(0.38,0.21,0),Vector3(0.21,0.08,0.06),pink,duck)
			hall._box(Vector3(0.2,0.27,0.094),Vector3(0.062,0.057,0.017),black,duck)
			hall._box(Vector3(-0.27,0.065,0),Vector3(0.18,0.12,0.05),yellow,duck).rotation.z=-0.45

func festoon(start:Vector3,span:Vector3,loops:int):
	var count:=loops*22
	var pine=hall._material("#173f36")
	var gold=hall._emissive(Color("#ffc36b"),1.2)
	var ice=hall._emissive(Color("#78bce9"),.9)
	for i in count+1:
		var u:=float(i)/count
		var pos:=start+span*u-Vector3.UP*(.33 if span.length()>3 else .22)*absf(sin(u*loops*PI))
		hall._sphere(pos,.09+.025*sin(i*1.72),pine)
		if i%2==0:
			hall._sphere(pos-Vector3.UP*.096,.035,ice if i%6==0 else gold)
		if i%11==5:
			hall._cylinder(pos-Vector3.UP*.15,.009,.009,.23,hall.mats.gold)
			hall._sphere(pos-Vector3.UP*.28,.096,hall.mats.red if i%2 else hall.mats.gold)

func gramophone():
	var p := Vector3(2.4,1.14,-0.91)
	var brass = hall._material("#955b22")
	brass.metallic=0.36
	brass.roughness=0.33
	hall._box(p+Vector3(0,0.114,0),Vector3(0.65,0.21,0.55),hall.trim)
	for y in [0.024,0.218]:
		hall._box(p+Vector3(0,y,0),Vector3(0.69,0.036,0.58),brass)
	hall._cylinder(p+Vector3(-0.043,0.25,0),0.222,0.222,0.024,hall.mats.soot,40)
	hall._cylinder(p+Vector3(-0.043,0.266,0),0.063,0.063,0.012,hall.mats.red)
	record=Node3D.new()
	hall.add_child(record)
	record.position=p+Vector3(-0.043,0.275,0)
	hall._box(Vector3(0.036,0,0),Vector3(0.034,0.006,0.011),brass,record)
	hall._cylinder(p+Vector3(0.245,0.49,-0.19),0.037,0.048,0.54,brass)
	hall._box(p+Vector3(0.174,0.31,0),Vector3(0.024,0.022,0.42),brass).rotation.y=-0.38
	var axis := Vector3(-0.69,0.32,0.61).normalized()
	var start := p+Vector3(0.245,0.72,-0.19)
	for i in 12:
		var cone := CylinderMesh.new()
		cone.radial_segments=14
		cone.cap_top=false
		cone.cap_bottom=false
		cone.height=0.056
		cone.bottom_radius=0.04+0.31*pow(i/12.0,3)
		cone.top_radius=0.04+0.31*pow((i+1)/12.0,3)
		brass.cull_mode=BaseMaterial3D.CULL_DISABLED
		hall._mesh(cone,brass,start+axis*(i+0.5)*0.055).quaternion=Quaternion(Vector3.UP,axis)
	var ring := TorusMesh.new()
	ring.inner_radius=0.335
	ring.outer_radius=0.365
	hall._mesh(ring,brass,start+axis*0.66).quaternion=Quaternion(Vector3.UP,axis)
	hall._lamp(p+Vector3(-0.62,1.14,0.6),Color("#ffd481"),0.22,1.8)

func tick(t: float):
	vendor.scale.y=1.0+0.006*sin(t*2.0)
	prompt.visible=hall.upstairs and hall.context()=="vendor"
	prompt.text=OS.get_keycode_string(hall.keys.use)+"  ·  Тир" if hall.keys.has("use") else "Тир"
	if hall.upstairs or hall.climbing:
		for demo in demos:
			demo.show_frame(t)
	if playing:
		record.rotation.y=t*3.4
	for i in ducks.size():
		ducks[i].position.x=-0.68+(i%5-2)*1.12+0.33*sin(t*1.35+(PI if i>=5 else 0.0))
