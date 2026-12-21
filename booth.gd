extends RefCounted

const ITEMS = ["Glock 17", "Дробовик", "Винтовка","Праздничный пакет"]
const SHAPES = [Vector2i(2,2),Vector2i(2,7),Vector2i(1,9),Vector2i(3,4)]
const Prop = preload("res://arcade_prop.gd")
var held:Sprite2D
const FRAMES=[preload("res://assets/booth_frames_0.png"),preload("res://assets/booth_frames_1.png"),preload("res://assets/booth_frames_2.png")]
var burst:Node2D
var counter:Label
var charge:=0
var reload_time:=0.0
const CYCLE=[1.05,.44,.51]
var meter:Node2D
var swap_cued:=false

func limit(id):
	return int(g.winter.stat(id,3)) if g.winter.outside else LIMITS[id]

func cycle():
	if not g.winter.outside:return CYCLE[active]
	return g.winter.stat(active,2)/(1 if active==0 else capacity)

func begin_reload():
	if g.winter.outside and active>=0 and g.winter.reserve[active]<=0:return
	if active<0 or charge==capacity or reload_time>0:return
	reload_time=cycle()+pulse
	wheel_time=0
	swap_cued=false
	if active==0:g._play("feed")

func advance_reload(dt):
	if reload_time<=0:return
	reload_time-=dt
	if active==0 and not swap_cued and reload_time<.34:
		swap_cued=true
		g._play("swap")
	while reload_time<=0:
		var amount=capacity-charge if active==0 else 1
		if g.winter.outside:
			amount=mini(amount,g.winter.reserve[active])
			g.winter.reserve[active]-=amount
		charge+=amount
		if active!=0:g._play("feed")
		if charge>=capacity or (g.winter.outside and g.winter.reserve[active]<=0):
			reload_time=0
			break
		reload_time+=cycle()

var pulse:=0.0
var capacity:=0
var reticle:Control
var flash:ColorRect
const COLORS = [Color("#80d6d2"),Color("#e3a06d"),Color("#bab2ef")]
const GOAL := 12
const PRIZE := 250
var g
var rounds := 0
var choice := 0
var left := 0.0
var hits := 0
var cooldown := 0.0
var hidden := []
var status: Label
var previous_camera: Transform3D
var previous_fov: float
var verdict := ""
var elapsed := 0.0

func cost():
	return 200 if rounds==0 else 100

func show_offer():
	var v=g.visitor
	var ui=v.sheet
	v.base("Призовой тир")
	var portrait=g._picture(ui,Rect2(27,128,350,568),preload("res://assets/vendor.png"))
	portrait.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	g._label(ui,"Билет   $%d     /     Баланс   $%d" % [cost(),g.money],Rect2(385,123,620,48),26,g.GOLD)
	g._label(ui,"Собери 12 уток за 20 секунд. Приз — $250.\nВыбранный предмет останется в чемодане.",Rect2(385,175,620,80),21,g.PAPER)
	for i in 3:
		var shape=SHAPES[i]
		var suffix="В чемодане" if v.owns(i) else "%d × %d" % [shape.x,shape.y]
		g._button(ui,ITEMS[i]+"     /     "+suffix,Rect2(385,274+i*74,581,60),select.bind(i),choice==i)
		ui.add_child(Prop.make(i,Rect2(395,279+i*74,125,48)))
	var fit=v.can_add(choice)
	var message=verdict
	if not fit:message="Не хватает места в чемодане."
	elif g.money<cost():message="До билета не хватает $%d." % (cost()-g.money)
	elif message=="":message="Мышь — обзор   ·   ЛКМ — выстрел   ·   Esc — выход"
	g._label(ui,message,Rect2(385,504,580,80),22,g.GOLD,false,HORIZONTAL_ALIGNMENT_LEFT,true)
	g._button(ui,"Начать за $%d" % cost(),Rect2(385,602,581,63),start,true,not fit or g.money<cost())

func select(i):
	choice=i
	show_offer()

func start():
	var v=g.visitor
	if v.mode!="vendor" or g.money<cost() or not v.add_gear(choice):return
	g.money-=cost()
	rounds+=1
	g._update_stats()
	g._play("cash")
	hits=0
	left=20
	elapsed=0
	cooldown=0.25
	hidden.clear()
	hidden.resize(10)
	hidden.fill(0.0)
	v.mode="round"
	g._clear(v.sheet)
	v.layer.color=Color.TRANSPARENT
	g.room_hud.hide()
	var cam=g.room.camera
	previous_camera=cam.transform
	previous_fov=cam.fov
	cam.position=Vector3(-0.68,5.27,-3.86)
	cam.rotation=Vector3.ZERO
	cam.fov=66.0
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	build_view()
	ammo=LIMITS.duplicate()
	equip(choice)
	var ui=v.sheet
	g._box(ui,Rect2(195,72,630,66),Color("#151623ed"),g.GOLD)
	status=g._label(ui,"",Rect2(195,72,630,66),26,g.PAPER,false,HORIZONTAL_ALIGNMENT_CENTER)
	step(0.0)

func step(dt):
	if g.visitor.mode!="round":return
	elapsed+=dt
	left=maxf(0,left-dt)
	g.time_left=maxf(g.time_left-dt,0)
	g._update_stats()
	if active>=0:animate_view(dt)
	var gallery=g.room.gallery
	gallery.tick(elapsed*2.35)
	for i in 10:
		hidden[i]=maxf(0,hidden[i]-dt)
		var d=gallery.ducks[i]
		d.visible=hidden[i]<=0
		d.position.y=5.77 if i>=5 else 4.72
		d.position.y+=0.04*sin(elapsed*4.0+i)
	status.text="%s       %02d / %d       %02d с       $%d" % [ITEMS[active] if active>=0 else "Тир",hits,GOAL,ceili(left),PRIZE]
	if left<=0 or g.time_left<=0:finish(false)

func target_pos(i):
	var p=g.room.camera.unproject_position(g.room.gallery.ducks[i].position)
	return p*g.room_area.size/Vector2(g.room_render.size)

func tap():
	if cooldown>0 or active<0 or charge<=0:return
	if reload_time>0:
		if active==0:return
		reload_time=0
	pulse=.23
	charge-=1
	ammo[active]=charge
	if wheel_time>0:wheel_time=0
	if charge==0:begin_reload()
	cooldown=g.winter.stat(active,1) if g.winter.outside else [0.22,0.65,0.43][active]
	g._play("impact"+str(active))
	if g.winter.outside:g.winter.fire(active)
	else:check(g.room_area.size*.5)

func check(point:Vector2):
	if g.visitor.mode!="round":return
	var zoom:=tan(deg_to_rad(25.0)*.5)/tan(deg_to_rad(g.room.camera.fov)*.5)
	var radius:float=[0.06,0.095,0.072][active]*g.room_area.size.y*zoom
	for i in 10:
		if hidden[i]>0:continue
		var distance=point.distance_to(target_pos(i))
		if distance<=radius:
			hidden[i]=1.05
			g.room.gallery.ducks[i].hide()
			hits+=1
			g._play("bell")
			var badge:Label=g._label(g.visitor.sheet,"+1",Rect2(Vector2.ZERO,Vector2(76,46)),32,g.GOLD,true,HORIZONTAL_ALIGNMENT_CENTER)
			badge.global_position=g.room_area.global_position+target_pos(i)-Vector2(38,23)
			var fade=badge.create_tween().set_parallel()
			fade.tween_property(badge,"position:y",badge.position.y-46,0.42)
			fade.tween_property(badge,"modulate:a",0.0,0.42)
			fade.chain().tween_callback(badge.queue_free)
			if hits>=GOAL:finish(true)
			return

func finish(won:bool):
	var v=g.visitor
	if v.mode!="round":return
	stow()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	v.mode="vendor"
	g.room.camera.transform=previous_camera
	g.room.camera.fov=previous_fov
	g.room_hud.show()
	for i in 10:
		var d=g.room.gallery.ducks[i]
		d.show()
		d.position.y=4.72+1.05*floori(i/5.0)
	if won:
		g.money+=PRIZE
		g._play("cash")
	g._update_stats()
	verdict="Победа!  +$250" if won else "Попаданий %d из %d. Без приза." % [hits,GOAL]
	if g.time_left<=0:
		v.close()
		g._end_shift()
		return
	v.layer.color=Color(0.014,0.012,0.01,0.8)
	show_offer()


const ORDER=[1,0,2]
const LIMITS=[7,4,5]
var ammo=[7,4,5]
var active:=-1
var overlay:Control
var wheel:Control
var wheel_time:=0.0

func reset_view():
	stow()
	ammo=LIMITS.duplicate()

var scoped:=false
var lens:ColorRect

func scope(enabled:bool):
	if enabled==scoped:return
	scoped=enabled
	g.room.camera.fov=18.0 if enabled else 66.0
	lens.visible=enabled
	held.visible=not enabled
	reticle.visible=not enabled
	wheel_time=0
	wheel.hide()
	if enabled:
		lens.size=g.room_area.size
		lens.material.set_shader_parameter("extent",lens.size)

func stow():
	scope(false)
	if is_instance_valid(overlay):
		overlay.hide()
		overlay.queue_free()
	overlay=null
	active=-1
	wheel_time=0
	cooldown=0
	reload_time=0
	pulse=0

func equip(id:int):
	scope(false)
	if active==id:return
	active=id
	capacity=limit(id)
	charge=ammo[id]
	reload_time=0
	pulse=0
	if charge==0:begin_reload()
	held.texture=FRAMES[id]
	animate_view(0)

func walk_step(dt):
	if g.room.mode!="walk" or not g.animation.is_empty():
		if active>=0:stow()
		return
	if active>=0:
		elapsed+=dt
		animate_view(dt)

func control(event,code):
	var playing=g.visitor.mode=="round"
	if active==2 and event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_RIGHT:
		scope(event.pressed)
		return true
	if active>=0 and code==g.visitor.keys.stow:
		stow()
		return true
	if active>=0 and code==g.visitor.keys.reload:
		begin_reload()
		return true
	if playing and event is InputEventMouseMotion:
		var cam=g.room.camera
		var speed:=.00038 if scoped else .0016
		cam.rotation.y=clampf(cam.rotation.y-event.relative.x*speed,-.32,.32)
		cam.rotation.x=clampf(cam.rotation.x-event.relative.y*speed,-.16,.16)
		return true
	var slot:int=[KEY_1,KEY_2,KEY_3].find(code)
	if event is InputEventMouseButton and event.pressed:
		if event.button_index==MOUSE_BUTTON_LEFT and active>=0:
			if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:tap()
			else:Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
			return true
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			var direction=1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
			var start_slot=ORDER.find(active) if active>=0 else (-1 if direction==1 else 0)
			for n in range(1,4):
				var candidate=posmod(start_slot+n*direction,3)
				if g.visitor.owns(ORDER[candidate]):
					slot=candidate
					break
	if slot<0:return false
	var id:int=ORDER[slot]
	if not g.visitor.owns(id):return false
	if not playing and active==id and event is InputEventKey:
		stow()
		return true
	if active<0:
		build_view()
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	equip(id)
	show_wheel()
	return true

func show_wheel():
	g._clear(wheel)
	wheel_time=1.15
	wheel.modulate.a=1
	wheel.show()
	for s in 3:
		var id:int=ORDER[s]
		var owned=g.visitor.owns(id)
		var pos:Vector2=[Vector2(-207,-47),Vector2(-80,-156),Vector2(47,-47)][s]
		var card=Panel.new()
		card.mouse_filter=Control.MOUSE_FILTER_IGNORE
		wheel.add_child(card)
		card.position=pos
		card.size=Vector2(160,94)
		var style=StyleBoxFlat.new()
		style.bg_color=Color("#453f39ee") if active==id else Color("#090b10da")
		style.border_color=g.PAPER if active==id else Color("#736959")
		style.set_border_width_all(2)
		style.shadow_color=Color("#ffe6c273")
		style.shadow_size=14 if active==id else 0
		card.add_theme_stylebox_override("panel",style)
		g._label(card,str(s+1),Rect2(10,4,24,24),19,g.PAPER)
		if owned:
			card.add_child(Prop.make(id,Rect2(24,12,116,53)))
			g._label(card,"%d / %d"%[ammo[id],limit(id)],Rect2(0,63,148,26),19,Color("#b7dc93"),false,HORIZONTAL_ALIGNMENT_RIGHT)
		else:card.modulate.a=.48

func build_view():
	overlay=Control.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.room_area.add_child(overlay)
	var ui=overlay
	held=Sprite2D.new()
	held.hframes=4
	held.vframes=4
	held.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	held.offset=Vector2(0,-60)
	meter=preload("res://reload_meter.gd").new()
	ui.add_child(meter)
	ui.add_child(held)
	burst=preload("res://booth_burst.gd").new()
	held.add_child(burst)
	burst.show_behind_parent=true
	flash=g._fill(ui,Rect2(0,0,1,1),Color.TRANSPARENT)
	lens=g._fill(ui,Rect2(),Color.WHITE)
	lens.material=ShaderMaterial.new()
	lens.material.shader=preload("res://lens.gdshader")
	lens.hide()
	counter=g._label(ui,"",Rect2(0,0,202,52),23,g.GOLD,false,HORIZONTAL_ALIGNMENT_RIGHT)
	counter.add_theme_color_override("font_outline_color",g.INK)
	counter.add_theme_constant_override("outline_size",6)
	reticle=Control.new()
	ui.add_child(reticle)
	for axis in [Vector2.RIGHT,Vector2.LEFT,Vector2.UP,Vector2.DOWN]:
		var extent=axis.abs()*7+Vector2.ONE*2
		var mark=Rect2(axis*10-extent*.5,extent)
		g._fill(reticle,mark.grow(1.5),Color("#10101bcc"))
		g._fill(reticle,mark,Color.WHITE)
	wheel=Control.new()
	ui.add_child(wheel)

func animate_view(dt):
	cooldown-=dt
	advance_reload(dt)
	pulse=maxf(0,pulse-dt)
	ammo[active]=charge
	var center:Vector2=g.room_area.size*.5
	overlay.size=g.room_area.size
	if scoped and lens.size!=overlay.size:
		lens.size=overlay.size
		lens.material.set_shader_parameter("extent",lens.size)
	wheel.position=center
	wheel_time=maxf(0,wheel_time-dt)
	wheel.modulate.a=minf(1,wheel_time*4)
	wheel.visible=wheel_time>0
	reticle.position=center
	counter.position=overlay.size-Vector2(235,78)
	var factor:float=g.room_area.size.y/[312.0,320.0,352.0][active]
	held.scale=Vector2.ONE*factor
	var frame:=0
	var progress=clampf(1.0-reload_time/cycle(),0,1)
	meter.position=g.room_area.size*Vector2(.5,1.0)
	meter.scale=Vector2.ONE*factor*.72
	meter.hide()
	if pulse>0:
		frame=clampi(1+floori((.23-pulse)*6/.23),1,6)
	elif reload_time>0:
		if active==0:
			meter.update_cycle(progress)
			frame=clampi(7+floori(progress*9),7,15)
		else:
			frame=[7,8,9,9,8,7][clampi(floori(progress*6),0,5)]
	held.frame=frame
	burst.visible=frame in [1,2]
	burst.position=[Vector2(-3,-96),Vector2(-3,-99),Vector2(0,-105)][active]
	burst.scale=Vector2.ONE*(1.0 if frame==1 else 0.62)
	var base:Vector2=g.room_area.size*Vector2(.5,1.0)
	held.position=base+factor*Vector2(roundf(sin(elapsed*1.6)),2+roundf(sin(elapsed*2.35)))
	counter.visible=not g.winter.outside
	counter.text="%d  /  %d" % [charge,capacity]
	flash.size=overlay.size
	flash.color=Color(1,.73,.32,maxf(0,pulse-.15)*1.6)

