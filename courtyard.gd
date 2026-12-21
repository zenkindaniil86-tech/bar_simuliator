extends Node3D
var r
var mats={}
var snow
var lamp
var trim
var ice
var coal
var red
func material(c):
	if c is Object:return c
	if not mats.has(c):mats[c]=r._material(c)
	return mats[c]

func box(parent,p,s,c):
	return r._box(p,s,material(c),parent)

func ball(parent,p,s,c):
	var mesh=SphereMesh.new()
	mesh.radial_segments=10
	mesh.rings=5
	var n=r._mesh(mesh,material(c),p,parent)
	n.scale=s
	return n

func cone(parent,p,t,b,h,c):
	var m=CylinderMesh.new()
	m.top_radius=t
	m.bottom_radius=b
	m.height=h
	m.radial_segments=10
	return r._mesh(m,material(c),p,parent)

func group(parent,p,label=""):
	var n=Node3D.new()
	parent.add_child(n)
	n.position=p
	if label!="":n.name=label
	return n

func sign_at(p,line,pixels):
	var label=Label3D.new()
	add_child(label)
	label.position=p
	label.text=line
	label.font_size=58
	label.pixel_size=pixels
	label.modulate=Color("#ffe6a0")
	label.outline_size=9

func build(room):
	r=room
	position=Vector3(100,0,0)
	lamp=r._emissive(Color("#ffbf64"),1.8)
	red=r._emissive(Color("#ff4324"),1.4)
	trim=r.wood
	ice=material("#e2f0ff")
	coal=material("#182435")
	var sky=material("#b2cced")
	sky.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	sky.albedo_texture=preload("res://assets/snowyard.png")
	sky.uv1_triplanar=false
	sky.uv1_scale=Vector3(.595,.82,1)
	sky.uv1_offset=Vector3(.02,.09,0)
	sky.cull_mode=BaseMaterial3D.CULL_DISABLED
	for i in 4:
		var q=QuadMesh.new()
		q.size=Vector2(76,68)
		var pane=r._mesh(q,sky,Vector3(0,6,-36).rotated(Vector3.UP,i*PI/2),self)
		pane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pane.rotation.y=i*PI/2
	box(self,Vector3(0,-.18,0),Vector3(76,.36,76),"#7186a4")
	box(self,Vector3(0,39,0),Vector3(76,.2,76),"#425773").cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var moon=DirectionalLight3D.new()
	add_child(moon)
	moon.rotation=Vector3(-1.1,-.5,0)
	moon.light_color=Color("#c1d9ff")
	moon.light_energy=.22
	moon.shadow_enabled=true
	var rng=RandomNumberGenerator.new()
	rng.seed=401
	for i in 65:
		var x=rng.randf_range(14,26)*(-1 if i%2 else 1)
		var z=rng.randf_range(-32,24)
		if i<15:
			x=rng.randf_range(-16,16)
			z=rng.randf_range(19,27)
		var tree=group(self,Vector3(x,0,z))
		tree.scale=Vector3.ONE*rng.randf_range(.65,1.56)
		cone(tree,Vector3.UP,.18,.23,2,trim)
		for j in 3:
			cone(tree,Vector3.UP*(1.9+j*1.14),0,1.65-j*.31,2.7,"#17444b")
			cone(tree,Vector3.UP*(2.25+j*1.14),0,1.52-j*.31,2.4,ice)
	for side in [-1,1]:
		for z in range(-23,19,3):
			var post=Vector3(side*13,.55,z)
			box(self,post,Vector3(.22,1.18,.22),trim)
			box(self,post+Vector3.UP*.65,Vector3(.3,.15,.3),ice)
			for y in [-.24,.31]:box(self,post+Vector3(0,y,1.5),Vector3(.1,.18,3),trim)
			if z%2:
				ball(self,post+Vector3.UP*.92,Vector3.ONE*.32,lamp)
				r._lamp(position+post+Vector3.UP*1.1,Color("#ffb76a"),2,5)
	lodge()
	box(self,Vector3(-5,1.5,10),Vector3(4.5,3,.18),trim)
	box(self,Vector3(-5,.53,10.94),Vector3(4.6,1.06,1.1),"#234351")
	box(self,Vector3(-5,1.09,10.95),Vector3(4.9,.13,1.2),trim)
	box(self,Vector3(-5,3,10),Vector3(5.1,.5,3),"#83363b")
	box(self,Vector3(-5,3.35,10),Vector3(5.2,.23,3.1),ice)
	sign_at(Vector3(-5,3,11.55),"ЗИМНЯЯ  ЛАВКА",.005)
	for i in [-1,1]:box(self,Vector3(-5+2.17*i,1.9,11.27),Vector3(.18,1.92,.17),trim)
	for j in 16:
		ball(self,Vector3(-7.12+j*.28,2.68-.24*sin(PI*j/15),11.35),Vector3.ONE*.095,lamp if j%3 else red)
	stall_goods()
	var merchant=Sprite3D.new()
	add_child(merchant)
	merchant.texture=preload("res://assets/vendor.png")
	merchant.pixel_size=2.3/merchant.texture.get_height()
	merchant.position=Vector3(-5,1.22,10.48)
	r._lamp(position+Vector3(-5,2.4,11.6),Color("#ffbd74"),3.2,6)
	snow=CPUParticles3D.new()
	add_child(snow)
	snow.amount=4200
	snow.lifetime=7
	snow.preprocess=6
	snow.position=Vector3(0,10,-4)
	snow.emission_shape=CPUParticles3D.EMISSION_SHAPE_BOX
	snow.emission_box_extents=Vector3(19,2,25)
	snow.direction=Vector3(.2,-1,.1)
	snow.spread=14
	snow.initial_velocity_min=1.6
	snow.initial_velocity_max=2.4
	snow.gravity=Vector3(.06,0,0)
	snow.mesh=BoxMesh.new()
	snow.mesh.size=Vector3.ONE*.055
	snow.mesh.material=r._emissive(Color("#f4fcff"),1.)

func elf(kind):
	var n=group(self,Vector3.ZERO)
	var cloth=["#238453","#c44837","#426ea5","#8a498d"][kind]
	var skin="#ffbe92"
	ball(n,Vector3(0,.01,0),Vector3(.79,.016,.53),"#7487a1")
	for i in 2:
		var side=i*2-1
		var leg=group(n,Vector3(.145*side,.55,0),"Leg"+str(i))
		cone(leg,Vector3(0,-.21,0),.095,.075,.46,cloth)
		box(leg,Vector3(0,-.445,.065),Vector3(.21,.17,.35),coal)
		ball(n,Vector3(side*.333,1.37,0),Vector3(.265,.18,.11),skin).rotation.z=side*.51
		ball(n,Vector3(.116*side,1.38,.298),Vector3(.065,.098,.06),coal)
		box(n,Vector3(.118*side,1.466,.30),Vector3(.155,.036,.035),coal).rotation.z=side*.32
	cone(n,Vector3.UP*.8,.245,.37,.69,cloth)
	cone(n,Vector3.UP*.725,.33,.346,.11,coal)
	box(n,Vector3(0,.728,.343),Vector3(.14,.12,.04),lamp)
	ball(n,Vector3.UP*1.365,Vector3(.695,.63,.61),skin)
	ball(n,Vector3(0,1.277,.296),Vector3(.19,.14,.12),"#db5942")
	cone(n,Vector3.UP*1.802,.02,.376,.62,cloth)
	cone(n,Vector3.UP*1.539,.39,.39,.115,ice)
	ball(n,Vector3.UP*2.115,Vector3.ONE*.165,ice)
	box(n,Vector3(-.337,.94,.13),Vector3(.16,.42,.16),cloth).rotation.x=-.5
	var arm=group(n,Vector3(.34,1.07,0),"Arm")
	box(arm,Vector3(0,-.205,0),Vector3(.18,.41,.19),cloth)
	ball(arm,Vector3(0,-.445,0),Vector3.ONE*.21,coal)
	var grip=Vector3(.1,-.455,.29)
	box(arm,grip,Vector3(.07,.08,.75),trim)
	match kind:
		0:box(arm,grip+Vector3(0,0,.24),Vector3(.05,.18,.56),ice).rotation.x=-.19
		1:box(arm,grip+Vector3(0,0,.28),Vector3(.12,.42,.23),"#94b4cc")
		2:
			for j in 7:box(arm,grip+Vector3((j-3)*.125,0,.16-.025*pow(j-3,2)),Vector3(.135,.095,.1),red if j%2 else ice)
		3:
			var fuse=cone(arm,grip,.136,.136,.39,red)
			fuse.name="Fuse"
			ball(arm,grip+Vector3.UP*.235,Vector3.ONE*.145,lamp)
	return n

func projectile(kind):
	var n=group(self,Vector3.ZERO)
	box(n,Vector3.ZERO,Vector3(.1,.48,.11),lamp if kind==2 else trim)
	if kind==1:box(n,Vector3.UP*.17,Vector3(.41,.21,.13),ice)
	else:ball(n,Vector3.ZERO,Vector3.ONE*(.31 if kind==3 else .15),red)
	return n

func spark(at,kind):
	var n=group(self,at+Vector3.UP*.8)
	for i in 7:
		var item=ball(n,Vector3.ZERO,Vector3.ONE*(.48 if kind==3 else .17),[lamp,ice,red,red][kind])
		var t=item.create_tween().set_parallel()
		t.tween_property(item,"position",Vector3(randf()-.5,randf(),randf()-.5)*(3. if kind==3 else 1.),.43)
		t.tween_property(item,"scale",Vector3.ZERO,.49)
	var t=n.create_tween()
	t.tween_interval(.55)
	t.tween_callback(n.queue_free)
func garland(a,b,sag,count):
	for i in count:
		var t=float(i)/(count-1)
		var p=a.lerp(b,t)-Vector3.UP*sin(t*PI)*sag
		ball(self,p,Vector3(.18,.12,.1),"#154735" if i%2 else "#23583d")
		if i%2==0:ball(self,p+Vector3(0,-.045,.056),Vector3.ONE*.065,[lamp,red,ice][i%3])

func gift(p,s,c):
	box(self,p,s,c)
	box(self,p,s*Vector3(.16,1.03,1.04),"#edb554")
	box(self,p,s*Vector3(1.04,.15,1.04),"#edb554")
	for j in [-1,1]:
		ball(self,p+Vector3(j*s.x*.14,s.y*.56,0),s*Vector3(.31,.17,.22),"#fbd687").rotation.z=j*.45

func stall_goods():
	var pine="#175940"
	for side in [-1,1]:
		var x=-5+side*1.36
		garland(Vector3(-5,2.77,10.36),Vector3(-5+side*2.15,2.77,10.36),.26,23)
		for j in 3:
			var y=1.13+j*.43
			box(self,Vector3(x,y,10.25),Vector3(1.53,.055,.44),trim)
			box(self,Vector3(x,y+.005,10.478),Vector3(1.53,.03,.02),"#cb9850")
			for i in 7:
				var p=Vector3(x-.62+i*.205,y+.03,10.27)
				var c=["#b33c31",pine,"#d49c41","#376185","#682536"][(i+2*j)%5]
				if (i+j)%3==0:
					gift(p+Vector3.UP*.11,Vector3(.17,.22,.16),c)
				else:
					var height=.19+.05*((i+j)%3)
					cone(self,p+Vector3.UP*height*.5,.076,.078,height,c)
					cone(self,p+Vector3.UP*.113,.08,.08,.084,"#f2d6ad")
					cone(self,p+Vector3.UP*height,.08,.08,.035,"#c79a5c")
					if j==1:
						cone(self,p+Vector3.UP*(height+.05),.033,.05,.1,c)
						cone(self,p+Vector3.UP*(height+.1),.038,.038,.03,lamp)
		for k in 6:
			ball(self,Vector3(-5+side*(.8+k*.24),2.6-.11*(k%3),10.49),Vector3.ONE*.105,red if k%2 else lamp)
		var p=Vector3(-5+side*1.68,1.17,11.02)
		for j in 3:
			cone(self,p+Vector3.UP*(.2+.15*j),.01,.26-.05*j,.4,pine)
			ball(self,p+Vector3(0,.15+j*.15,.18-.04*j),Vector3.ONE*.065,lamp)
		ball(self,p+Vector3.UP*.7,Vector3.ONE*.11,lamp)
		gift(p+Vector3(-side*.27,.12,.12),Vector3(.3,.31,.29),"#a32939")
	for i in 3:
		var p=Vector3(-5.84+i*.206,1.25,11.22)
		cone(self,p,.083,.061,.17,"#9f3632")
		cone(self,p+Vector3.UP*.087,.077,.077,.008,"#54231c")
		for j in 3:box(self,p+Vector3(.035*cos(j*2.1),.099,.034*sin(j*2.1)),Vector3.ONE*.04,ice)
		ball(self,p+Vector3(.08,0,0),Vector3(.07,.08,.025),"#ffdcac")
	var jar=Vector3(-4.26,1.27,11.17)
	cone(self,jar,.13,.09,.26,"#27565d")
	for i in 5:
		var stick=group(self,jar+Vector3((i-2)*.037,.08,0))
		stick.rotation.z=(2-i)*.23
		for j in 9:cone(stick,Vector3.UP*.04*j,.023,.023,.041,red if j%2 else ice)
		for j in 6:ball(stick,Vector3(.052-.052*cos(j*.57),.32+.052*sin(j*.57),0),Vector3.ONE*.05,ice if j%2 else red)
	garland(Vector3(-7.12,1.09,11.61),Vector3(-2.88,1.09,11.61),.3,40)
	sign_at(Vector3(-5.78,1.24,11.445),"КАКАО",.00125)
	sign_at(Vector3(-4.24,1.24,11.445),"ЛЕДЕНЦЫ",.00115)

const DOOR=Vector3(9,0,-24)
const HOME=Vector3(55,0,0)
const NPC=Vector3(54.15,0,-1.7)
var frost
var firelight
var flames=[]
func lodge():
	var base=group(self,DOOR)
	box(base,Vector3(0,2.2,-4.2),Vector3(11,4.4,8),trim)
	for j in 22:
		var w=11-j*.49
		box(base,Vector3(0,4.42+j*.145,-4.2),Vector3(w,.17,8),trim)
	for side in [-1,1]:
		for j in 2:
			box(base,Vector3(side*2.94,5.92+j*.28,-4.1),Vector3(7.14,.42,9.42),trim if j==0 else ice).rotation.z=-side*.535
		for x in [2.4,4.28]:
			var p=Vector3(side*x,2.4,-.085)
			box(base,p,Vector3(1.31,1.99,.24),lamp)
			for k in [-1,0,1]:
				box(base,p+Vector3(.65*k,0,.15),Vector3(.092,2.1,.19),trim)
				box(base,p+Vector3(0,.94*k,.15),Vector3(1.42,.09,.19),trim)
			box(base,p+Vector3(0,-1,.28),Vector3(1.52,.12,.42),ice)
		box(base,Vector3(side*1.53,1.75,1.34),Vector3(.22,3.55,.22),trim)
		ball(base,Vector3(side*1.54,2.26,1.52),Vector3.ONE*.25,lamp)
	box(base,Vector3(3.83,6.03,-5),Vector3(.93,3.45,.95),r.brick)
	box(base,Vector3(3.83,7.77,-5),Vector3(1.1,.16,1.15),ice)
	box(base,Vector3(0,3.59,.66),Vector3(3.85,.32,2.4),trim)
	box(base,Vector3(0,3.79,.66),Vector3(3.94,.18,2.45),ice)
	box(base,Vector3(0,1.55,-.075),Vector3(2,3.1,.28),"#832721")
	ball(base,Vector3(.71,1.35,.15),Vector3.ONE*.14,lamp)
	for j in 22:ball(base,Vector3(.43*cos(j*TAU/22),2+.43*sin(j*TAU/22),.138),Vector3.ONE*.24,"#235744" if j%4 else red)
	box(base,Vector3(0,5.51,-.06),Vector3(1.24,1.27,.3),lamp)
	for j in [-1,0,1]:
		box(base,Vector3(.6*j,5.5,.15),Vector3(.09,1.31,.1),trim)
		box(base,Vector3(0,5.5+.6*j,.15),Vector3(1.31,.09,.1),trim)
	for i in 48:ball(base,Vector3(i*.22-5.22,4.29-abs(sin(i*PI/16))*.28,.14),Vector3.ONE*.132,lamp if i%2 else red)
	r._lamp(position+DOOR+Vector3(0,3,2),Color("#ffac53"),4,10)
	for i in 85:
		var p=float(i)/84.
		box(self,Vector3(9*smoothstep(.15,1.,p)+sin(i*.18)*.4+(-.17 if i%2 else .17),.007,14-i*.45),Vector3(.19,.012,.33),"#526481").rotation.y=-.28+.17*cos(i*.7)

func interior():
	var root=group(self,HOME)
	box(root,Vector3(0,-.12,0),Vector3(10,.24,10),r.floorboards)
	box(root,Vector3(0,4,0),Vector3(10,.25,10),trim)
	for side in [-1,1]:
		box(root,Vector3(0,2,side*4.5),Vector3(10,4,.21),trim)
		box(root,Vector3(side*4.5,2,0),Vector3(.21,4,10),trim)
	for j in 6:box(root,Vector3(0,3.8,-4+j*1.6),Vector3(9,.37,.22),trim)
	box(root,Vector3(0,.01,0),Vector3(4.8,.02,6),"#732526")
	for j in [-1,1]:
		box(root,Vector3(2.2*j,.025,0),Vector3(.08,.02,6),"#c59555")
	var hearth=group(root,Vector3(1.05,0,-3.9))
	box(hearth,Vector3(0,2.1,0),Vector3(2.8,4,1),r.brick)
	box(hearth,Vector3(0,.93,.52),Vector3(2,1.64,.1),"#130e10")
	box(hearth,Vector3(0,1.91,.73),Vector3(3.2,.19,.85),trim)
	box(hearth,Vector3(0,.12,.73),Vector3(3.2,.24,1.05),r.brick)
	for j in [-1,1]:box(hearth,Vector3(j*1.17,1,.65),Vector3(.43,1.7,.64),r.brick)
	for j in 22:
		var flame=ball(hearth,Vector3(-.84+j*.08,.61,.8+sin(j)*.15),Vector3(.23,.8,.24),lamp if j%2 else red)
		flames.append(flame)
	for j in 4:box(hearth,Vector3(0,.32+j*.055,1.),Vector3(1.75,.136,.14),trim).rotation.y=.24*cos(j*3.)
	garland(HOME+Vector3(-.5,2.1,-2.8),HOME+Vector3(2.6,2.1,-2.8),.2,32)
	var tree=Vector3(-3.11,0,-3.)
	for j in 4:
		cone(root,tree+Vector3.UP*(1+j*.56),0,1.16-.2*j,1.65,"#185034")
		for i in 13:
			var p=Vector3(sin(i*.48),0,cos(i*.48))*(.98-.19*j)
			ball(root,tree+p+Vector3.UP*(.45+j*.56),Vector3.ONE*.15,red if i%2 else lamp)
	for i in 5:gift(HOME+tree+Vector3(i*.47-1,.24,1.15),Vector3(.46,.48,.47),"#b92d32" if i%2 else "#277774")
	frost=Sprite3D.new()
	add_child(frost)
	frost.texture=preload("res://assets/ded_moroz.png")
	frost.pixel_size=2.19/frost.texture.get_height()
	frost.position=NPC+Vector3.UP*1.095
	frost.billboard=BaseMaterial3D.BILLBOARD_FIXED_Y
	frost.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	frost.alpha_scissor_threshold=.52
	firelight=r._lamp(position+HOME+Vector3(1,1.15,-2.1),Color("#ffa44a"),4,6)
	r._lamp(position+HOME+Vector3(-2,2,0),Color("#ffd48e"),2,6)

func _process(_dt):
	if not is_instance_valid(frost):return
	var t=Time.get_ticks_msec()*.001
	frost.scale.y=1+.005*sin(2*t)
	firelight.light_energy=3.7+.45*sin(t*12)+.4*sin(t*23)
	for i in flames.size():
		var f=flames[i]
		f.scale.y=.74+.35*sin(t*9+i)+.27*sin(t*13+i*3)
		f.position.y=.36+.39*f.scale.y
		f.rotation.z=.2*sin(t*7+i)


