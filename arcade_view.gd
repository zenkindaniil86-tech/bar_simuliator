extends TextureRect

var scene := SubViewport.new()
var rig := Node3D.new()
var kind:int
var ink:Material
var steel:Material
var mid:Material
var chrome:Material
var wood:Material
var leather:Material
var skin:Material
var nail:Material
var wool:Material
var rib:Material
var key := OmniLight3D.new()
var rest:Vector3

func build(index:int):
	kind=index
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode=TextureRect.STRETCH_SCALE
	scene.transparent_bg=true
	scene.own_world_3d=true
	scene.msaa_3d=Viewport.MSAA_2X
	scene.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	add_child(scene)
	scene.add_child(rig)
	var cam:=Camera3D.new()
	cam.fov=55
	cam.current=true
	scene.add_child(cam)
	texture=scene.get_texture()
	var env:=Environment.new()
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color.TRANSPARENT
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("#b7c8e3")
	env.ambient_light_energy=.58
	cam.environment=env
	for info in [[Vector3(-3,4,0),"#ffd9ae",2.4],[Vector3(5,2,-12),"#7cc5ff",3.3],[Vector3(-6,0,-13),"#ff9b59",1.3]]:
		var light:=OmniLight3D.new()
		light.position=info[0]
		light.light_color=Color(info[1])
		light.light_energy=info[2]
		light.omni_range=22
		scene.add_child(light)
	scene.add_child(key)
	var softbox:=DirectionalLight3D.new()
	scene.add_child(softbox)
	softbox.rotation_degrees=Vector3(-46,-43,0)
	softbox.light_color=Color("#e2ecff")
	softbox.light_energy=1.02
	key.light_color=Color("#ffb662")
	key.omni_range=11
	ink=mat("#151924",.32,.42)
	steel=mat("#596472",.34,.31)
	mid=mat("#38414d",.28,.4)
	chrome=mat("#87909a",.56,.25)
	wood=mat("#87452b",0,.43,1)
	leather=mat("#35241f",0,.71)
	skin=mat("#b47752",0,.64,2)
	nail=mat("#cd9479",0,.54)
	wool=mat("#272627",0,.95,3)
	rib=mat("#161619",0,.92,3)
	if kind==0: compact()
	else: long_prop()
	right_hand()
	rest=Vector3(2.18,-2.95,-8.85) if kind==0 else Vector3(2.45,-3.42,-7.6)
	pose(0,Vector2.ZERO,0,0)

func mat(color:String,metal:float,rough:float,finish:=0)->Material:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://view_surface.gdshader")
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("metal",metal)
	m.set_shader_parameter("rough",rough)
	m.set_shader_parameter("finish",finish)
	return m

func piece(mesh:Mesh,p:Vector3,m:Material)->MeshInstance3D:
	var obj:=MeshInstance3D.new()
	obj.mesh=mesh
	obj.material_override=m
	obj.position=p
	rig.add_child(obj)
	return obj

func oval(p:Vector3,s:Vector3,m:Material)->MeshInstance3D:
	var mesh:=SphereMesh.new()
	mesh.radial_segments=24
	mesh.rings=14
	var obj:=piece(mesh,p,m)
	obj.scale=s*2.0
	return obj

func tube(a:Vector3,b:Vector3,r:float,m:Material,r2:=-1.0)->MeshInstance3D:
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=28
	mesh.bottom_radius=r
	mesh.top_radius=r if r2<0 else r2
	mesh.height=a.distance_to(b)
	var obj:=piece(mesh,(a+b)*.5,m)
	obj.quaternion=Quaternion(Vector3.UP,(b-a).normalized())
	return obj

# Chamfered cross sections, independently shaded facets and soft edge highlights.
func slab(p:Vector3,s:Vector3,m:Material,bevel:=.045)->MeshInstance3D:
	var w:=s.x*.5
	var h:=s.y*.5
	var z:=s.z*.5
	var b:=minf(bevel,minf(w,h)*.8)
	var rim:=[Vector2(-w+b,h),Vector2(w-b,h),Vector2(w,h-b),Vector2(w,-h+b),Vector2(w-b,-h),Vector2(-w+b,-h),Vector2(-w,-h+b),Vector2(-w,h-b)]
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 8:
		var a:=Vector3(rim[i].x,rim[i].y,0)
		var c:=Vector3(rim[(i+1)%8].x,rim[(i+1)%8].y,0)
		var d:=Vector3.BACK*z
		var n:=(c-a).cross(Vector3.BACK).normalized()*-1
		for v in [a+d,a-d,c-d,a+d,c-d,c+d]:
			st.set_normal(n)
			st.add_vertex(v)
		for side in [1,-1]:
			for v in [Vector3.ZERO,a,c]:
				st.set_normal(Vector3.BACK*side)
				st.add_vertex(v+d*side)
	return piece(st.commit(),p,m)

func compact():
	slab(Vector3(0,-.52,0),Vector3(.66,2.1,1.02),ink,.16).rotation.x=.15
	slab(Vector3(0,.52,-1.02),Vector3(.75,.39,3.04),mid,.085)
	slab(Vector3(0,.96,-1.07),Vector3(.78,.63,3.28),steel,.115)
	slab(Vector3(0,.694,-1.05),Vector3(.793,.044,3.23),ink)
	slab(Vector3(0,.945,.58),Vector3(.57,.44,.049),ink,.09)
	slab(Vector3(0,.95,.613),Vector3(.48,.35,.038),mid,.07)
	for i in 8:
		slab(Vector3(0,1.0,.38-i*.082),Vector3(.799,.41,.035),mid).rotation.x=-.12
	for side in [-1,1]:
		slab(Vector3(side*.21,1.34,.27),Vector3(.17,.145,.27),ink)
		oval(Vector3(side*.21,1.35,.411),Vector3(.037,.037,.012),chrome)
	slab(Vector3(0,1.34,-2.53),Vector3(.098,.135,.17),mid)
	slab(Vector3(0,1.279,-1.23),Vector3(.34,.012,.67),mid)
	slab(Vector3(-.386,.55,-.37),Vector3(.07,.1,.4),ink)

func long_prop():
	var scoped:=kind==2
	var end:=-9.2 if scoped else -7.6
	tube(Vector3(0,.84,end),Vector3(0,.84,-1.36),.16 if scoped else .215,steel)
	tube(Vector3(0,.84,end+.12),Vector3(0,.84,end+.26),.226,ink)
	slab(Vector3(0,.47,-.91),Vector3(.88,.94,3.16),mid,.17)
	slab(Vector3(0,.89,-.95),Vector3(.78,.3,3.22),steel,.125)
	slab(Vector3(0,.15,1.36),Vector3(.84,.89,2.54),wood,.19).rotation.x=.25
	slab(Vector3(0,.49,.59),Vector3(.8,.68,.19),ink,.11)
	slab(Vector3(0,.38,-3.71),Vector3(.71,.64,2.55),wood,.18)
	for i in 4:
		oval(Vector3(-.44,.55,-1.8+i*.58),Vector3(.024,.053,.053),chrome)
	if scoped:
		for z in [-1.89,-.27]:
			slab(Vector3(0,1.22,z),Vector3(.54,.44,.29),ink)
			tube(Vector3(0,1.68,z),Vector3(0,1.68,z+.24),.4,ink)
		tube(Vector3(0,1.68,-3.48),Vector3(0,1.68,.7),.335,steel)
		tube(Vector3(0,1.68,-3.5),Vector3(0,1.68,-2.6),.56,mid,.35)
		tube(Vector3(0,1.68,.04),Vector3(0,1.68,.72),.34,mid,.54)
		for i in 5:
			tube(Vector3(0,1.68,.71+i*.06),Vector3(0,1.68,.75+i*.06),.555,steel if i%2 else ink)
		oval(Vector3(0,1.68,.99),Vector3(.457,.457,.09),mat("#1b3653",.23,.1))
		tube(Vector3(0,1.91,-1.03),Vector3(0,2.22,-1.03),.226,mid)
	else:
		tube(Vector3(0,.4,end+.68),Vector3(0,.4,-4.1),.177,mid)
		for i in 14:
			slab(Vector3(0,.38,-4.84+i*.156),Vector3(.74,.665,.055),leather,.19)
		slab(Vector3(0,1.065,-.8),Vector3(.215,.054,2.8),ink)
	left_hand()

func finger(path:Array,r:float):
	for i in path.size():
		var radius:=r*(1.0-.065*i)
		oval(path[i],Vector3.ONE*radius,skin)
		if i>0:tube(path[i-1],path[i],radius+r*.065,skin,radius)

func arm(a:Vector3,b:Vector3):
	var axis:=(b-a).normalized()
	tube(a,a+axis*1.72,.49,skin,.593)
	oval(a,Vector3(.52,.51,.51),skin)
	tube(a+axis*1.18,b,.7,wool,1.05)
	for i in 13:
		var p:=a+axis*(.84+i*.048)
		tube(p,p+axis*.05,.635 if i%2 else .65,rib if i%2 else wool)
	for i in 4:
		var p:=a+axis*(1.46+i*.28)
		tube(p,p+axis*.14,.735+i*.03,wool,.81+i*.03)
		tube(p+axis*.14,p+axis*.28,.81+i*.03,wool,.75+i*.03)

func right_hand():
	var delta:=Vector3(0,-.29,0) if kind!=0 else Vector3.ZERO
	var wrist:=Vector3(.58,-.52,.83)+delta
	arm(wrist,Vector3(3.79,-2.4,4.52))
	oval(Vector3(.38,-.37,.68)+delta,Vector3(.54,.56,.47),skin)
	oval(Vector3(.38,-.34,.32)+delta,Vector3(.54,.81,.65),skin).rotation.x=.19
	oval(Vector3(.13,-.39,.56)+delta,Vector3(.57,.65,.42),skin).rotation.z=.28
	oval(Vector3(-.14,-.2,.55)+delta,Vector3(.33,.51,.345),skin).rotation.z=.5
	for i in 4:
		var y:=.21-i*.321
		finger([Vector3(.47,y,.08)+delta,Vector3(.31,y,-.46)+delta,Vector3(-.24,y-.02,-.58)+delta,Vector3(-.43,y-.04,-.29)+delta,Vector3(-.42,y-.035,.27-i*.042)+delta],.184-i*.004)
	finger([Vector3(.12,-.36,.63)+delta,Vector3(-.28,-.02,.52)+delta,Vector3(-.51,.19,.23)+delta,Vector3(-.525,.235,-.19)+delta],.232)
	oval(Vector3(-.695,.26,-.15)+delta,Vector3(.029,.095,.15),nail)

func left_hand():
	var wrist:=Vector3(-.54,-.27,-3.14)
	arm(wrist,Vector3(-4.65,-3.8,1.25))
	oval(Vector3(-.24,-.1,-3.6),Vector3(.53,.44,.75),skin)
	for i in 4:
		var z:=-4.15+i*.311
		finger([Vector3(-.26,-.17,z),Vector3(.38,-.09,z),Vector3(.5,.23,z),Vector3(.44,.49,z)],.159)
	finger([Vector3(-.51,-.08,-3.31),Vector3(-.57,.22,-3.43),Vector3(-.49,.47,-3.75),Vector3(-.45,.54,-4.04)],.19)

func pose(t:float,aim:Vector2,pulse:float,reload_time:float):
	var phase:=1.0-reload_time/1.05
	var dip:=smoothstep(.0,.44,phase)*(1.0-smoothstep(.55,1.,phase))
	var kick:=sin(PI*pulse/.23)*pulse/.23
	var drift:=sin(t*1.73)*.029
	rig.position=rest+Vector3(aim.x*1.42+.42*dip,drift-aim.y*.43-3.54*dip+.31*kick,.43*kick)
	rig.rotation=Vector3(-.14+.15*kick-.48*dip+drift*.1,.302-.26*aim.x+.13*dip,-.085-.53*dip+aim.x*.07)
	key.position=rig.position+Vector3(-.8,1,-2)
	key.light_energy=maxf(0,pulse-.13)*43

func resize_frame(dim:Vector2):
	if size==dim:return
	size=dim
	scene.size=Vector2i(dim)

