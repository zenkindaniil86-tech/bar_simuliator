extends Control

# Shared artwork for the ticket counter, suitcase and first-person arcade view.
var kind:=0
var first_person:=false
const STEEL:=Color("#536174")
const EDGE:=Color("#a8b7c8")
const DARK:=Color("#131823")
const OAK:=Color("#8c492b")
const HONEY:=Color("#be8051")

static func make(id:int, rect:Rect2, fp:=false):
	var node=load("res://arcade_prop.gd").new()
	node.kind=id
	node.position=rect.position
	node.size=rect.size
	node.mouse_filter=Control.MOUSE_FILTER_IGNORE
	node.first_person=fp
	return node

func _ready():
	var finish:=ShaderMaterial.new()
	finish.shader=preload("res://arcade_finish.gdshader")
	material=finish
	if not first_person:return
	for rear in [true,false]:
		var hand:=Sprite2D.new()
		hand.texture=preload("res://assets/visitor_grip.png")
		hand.centered=false
		hand.offset=Vector2(-231,-170)
		hand.region_enabled=true
		hand.region_rect=Rect2(0,0,1580,1760)
		var fabric:=ShaderMaterial.new()
		fabric.shader=preload("res://sleeve.gdshader")
		fabric.set_shader_parameter("rear",rear)
		hand.material=fabric
		hand.show_behind_parent=rear
		hand.position=Vector2(252,224) if kind==0 else Vector2(260,221)
		hand.rotation=-.11
		hand.scale=Vector2.ONE*.32
		add_child(hand)
		if kind!=0:
			var other:=hand.duplicate() as Sprite2D
			other.position=Vector2(122,131)
			other.rotation=-0.42
			other.scale=Vector2(-.268,.268)
			add_child(other)

func poly(coords:Array,c:Color):
	var pts:=PackedVector2Array()
	for i in range(0,coords.size(),2):pts.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(pts,c)
	pts.append(pts[0])
	draw_polyline(pts,DARK,1.3,true)

func band(a:Vector2,b:Vector2,width:float,c:Color):
	var normal:=(b-a).normalized().orthogonal()
	draw_line(a,b,DARK,width+2,true)
	draw_line(a,b,c,width,true)
	draw_line(a+normal*width*.34,b+normal*width*.34,c.lightened(.42),width*.14,true)
	draw_line(a-normal*width*.29,b-normal*width*.29,c.darkened(.48),width*.29,true)

func _draw():
	if first_person:
		draw_view()
		return
	var design:=Vector2(135,99) if kind==0 else Vector2(420,98)
	var fit:=minf(size.x/design.x,size.y/design.y)
	var zoom:=Vector2.ONE*fit
	if kind==2:zoom.x=minf(size.x/design.x,fit*2.15)
	draw_set_transform((size-design*zoom)*.5,0,zoom)
	if kind==0:
		poly([18,30,61,32,49,94,5,94,20,47],DARK)
		poly([27,38,53,38,43,86,13,86],Color("#32363e"))
		for i in 9:draw_line(Vector2(24-i,45+4*i),Vector2(47-i,45+4*i),DARK,1.5)
		draw_arc(Vector2(62,37),17,0,PI,20,DARK,4)
		band(Vector2(17,21),Vector2(129,21),29,STEEL)
		for i in 6:draw_line(Vector2(23+4*i,11),Vector2(20+4*i,26),DARK,1.4)
		draw_rect(Rect2(24,2,10,5),DARK)
	else:
		band(Vector2(161,36),Vector2(415,36),13 if kind==1 else 9,STEEL)
		poly([3,50,53,42,110,43,139,34,217,34,207,54,143,54,119,78,97,62,54,70,6,93],OAK)
		draw_line(Vector2(8,56),Vector2(111,47),HONEY,4,true)
		draw_line(Vector2(7,86),Vector2(64,65),OAK.darkened(.45),5,true)
		band(Vector2(141,40),Vector2(218,40),29,STEEL)
		if kind==1:
			band(Vector2(216,51),Vector2(353,51),12,STEEL)
			band(Vector2(241,51),Vector2(320,51),27,OAK)
			for i in 12:draw_line(Vector2(245+i*6,42),Vector2(245+i*6,60),OAK.darkened(.5),2)
		else:
			band(Vector2(219,48),Vector2(326,48),12,OAK)
			band(Vector2(120,14),Vector2(229,14),14,STEEL)
			band(Vector2(122,14),Vector2(143,14),23,DARK)
			band(Vector2(204,14),Vector2(232,14),24,STEEL)
			for x in [159,190]:draw_rect(Rect2(x,17,8,11),DARK)

func draw_view():
	if kind==0:
		poly([198,154,276,157,285,269,210,257],DARK)
		poly([113,67,170,59,279,120,207,133],STEEL)
		poly([113,67,207,133,209,196,115,105],Color("#323c4a"))
		poly([207,133,279,120,278,183,209,196],DARK)
		poly([217,141,269,132,268,174,217,183],Color("#434957"))
		draw_line(Vector2(125,68),Vector2(213,125),DARK,5)
		draw_line(Vector2(211,137),Vector2(276,124),EDGE,2)
		draw_line(Vector2(120,98),Vector2(198,166),DARK,5)
		draw_line(Vector2(115,68),Vector2(207,133),EDGE,3,true)
		for i in 7:draw_line(Vector2(162+6*i,110+4*i),Vector2(164+6*i,131+4*i),DARK,3)
	else:
		poly([44,68,57,59,197,122,171,161],STEEL)
		draw_line(Vector2(54,63),Vector2(187,133),EDGE,3,true)
		poly([74,103,148,128,163,165,99,145],OAK)
		band(Vector2(48,72),Vector2(168,134),13,STEEL)
		poly([142,118,184,102,307,167,229,212],STEEL)
		poly([142,118,229,212,239,274,149,162],Color("#303641"))
		poly([229,212,307,167,393,253,334,337,239,274],OAK)
		draw_line(Vector2(149,119),Vector2(228,208),EDGE,3,true)
		draw_line(Vector2(151,133),Vector2(221,206),STEEL,4,true)
		draw_line(Vector2(184,107),Vector2(295,167),EDGE,3,true)
		draw_line(Vector2(173,117),Vector2(249,173),DARK,6,true)
		draw_line(Vector2(250,193),Vector2(297,168),DARK,4,true)
		draw_line(Vector2(307,171),Vector2(387,251),HONEY,3,true)
		for i in 7:
			draw_line(Vector2(170+i*5,156+i*5),Vector2(172+i*5,176+i*5),STEEL,2,true)
		for i in 4:draw_line(Vector2(295,188+i*10),Vector2(367,265+i*9),OAK.lightened(.13),2,true)
		if kind==2:
			band(Vector2(134,58),Vector2(277,136),46,STEEL)
			for ring in [[49,DARK],[44,STEEL],[38,DARK],[31,Color("#253651")]]:
				draw_circle(Vector2(282,134),ring[0],ring[1])
			draw_arc(Vector2(282,134),27,3.55,5.1,16,EDGE,3,true)
