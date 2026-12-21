extends RefCounted
var g
var packed=false
var outside=false
var clock_title
var goal
var scene
var hud
var pos=Vector3(0,0,13)
var hp=100.0
var buff=0.0
var coins=12000
var sweets=0
var coupons=0
var reserve=[85,32,28]
var levels=[[0,0,0,0],[0,0,0,0],[0,0,0,0]]
var special=[0,0,0]
var tab=0
var wave=0
var spawned=0
var kills=0
var rest=0.0
var enemies=[]
var shots=[]
var loot=[]
var checkpoint={}
var guard=0.0
var push=0.0
var hurt=0.0
var ping=0.0
var message=""
var linger=0.0
var inside=false
var done=false

var rng=RandomNumberGenerator.new()
const BASE=[[1.6,.47,1.70,7],[4.,1.53,3.03,4],[2.,2.73,4.,4]]
const MAXIMUM=[[4.5,.27,.83,35],[8.,1.03,1.67,16],[15.,1.83,2.33,16]]
const PRICES=[[[8,15],[4,9],[5,10],[8,16]],[[15,20],[6,12],[7,15],[10,20]],[[13,23],[6,10],[9,18],[8,16]]]
const SPECIAL=[["Критический удар в голову +25%"],["Урон ×1,5","Темп стрельбы ×2"],["Темп стрельбы ×2","До трёх целей"]]
const STORY="Видишь дом? Там живёт наш постоялец. Я не буду говорить, кто это, но он приходит к нам после Нового года, 1 января. Можешь принести туда напитки и пожелать ему счастливого Нового года?"
func collection():
	var found={}
	for item in g.visitor.slots:
		if item is Array:found[item[0]]=true
	return found

func complete():
	return not packed and collection().size()==g.Data.DRINKS.size()

func objective():
	if not is_instance_valid(goal):
		goal=g._label(g.view,"",Rect2(34,58,330,22),14,g.GOLD)
	goal.text="Пакет готов · Выйди через дверь" if packed else "Собери напитки в чемодан   %d / 25"%collection().size()

func offer():
	if complete() and g.visitor.mode=="":
		g._say("Вам завернуть всё в пакет?")
		g.visitor.open("wrap")

func wrap():
	var v=g.visitor
	if not complete():return
	var original=v.slots.duplicate()
	var seen={}
	for i in v.slots.size():
		var item=v.slots[i]
		if item is Array and not seen.has(item[0]):
			seen[item[0]]=true
			v.slots[i]=null
	if not v.arrange({"id":3}):
		v.slots=original
		return
	packed=true
	objective()
	v.close()
	g._play("latches")
	g._say(STORY)
	g._set_room_mode("walk")
	v.open("story")

func dialog():
	var v=g.visitor
	var ui=v.sheet
	match v.mode:
		"wrap":
			v.base("Вся коллекция собрана")
			g._label(ui,"Вам завернуть всё в пакет?\nПо одному напитку каждого вида. Размер 3 × 4.",Rect2(40,125,630,110),23,g.PAPER)
			g._button(ui,"Нет, продолжить",Rect2(40,280,280,60),v.close)
			g._button(ui,"Да, завернуть",Rect2(350,280,306,60),wrap,true)
		"story":
			v.base("Последний заказ")
			g._label(ui,STORY,Rect2(40,112,620,165),21,g.PAPER,false,HORIZONTAL_ALIGNMENT_LEFT,true)
			g._button(ui,"К двери",Rect2(40,291,620,56),v.close,true)
		"stall":shop()
		"lost":
			g._box(ui,Rect2(0,0,700,386),g.INK,g.GOLD)
			g._label(ui,"Метель взяла верх",Rect2(50,45,600,74),38,g.PAPER,true)
			g._label(ui,"Пакет цел. Вернуться к началу волны?",Rect2(50,140,600,55),22,g.GOLD)
			g._button(ui,"Попробовать снова",Rect2(50,250,315,60),retry,true)
			g._button(ui,"В меню",Rect2(390,250,245,60),menu)
		"final":
			v.layer.color=Color.TRANSPARENT
			var end=preload("res://fireside.gd").new()
			g._place(end,ui,Rect2(0,0,1020,742))
			g._button(ui,"В главное меню",Rect2(700,649,270,54),menu,true)

func menu():
	g.visitor.close()
	g._show_menu()

func stat(id,k,extra=0):
	var value=lerpf(BASE[id][k],MAXIMUM[id][k],(levels[id][k]+extra)/5.0)
	if k==0 and id==1 and special[id]==1:value*=1.5
	if k==1 and ((id==1 and special[id]==2) or (id==2 and special[id]==1)):value*=.5
	return roundi(value) if k==3 else snappedf(value,.01)

func price(k):
	var span=PRICES[tab][k]
	return roundi(1000*lerpf(span[0],span[1],levels[tab][k]/4.0))

func pick(i):
	tab=i
	shop()

func trade(action,i=0):
	var v=g.visitor
	if v.mode!="stall":return
	match action:
		"gear":
			if coins<4000 or v.owns(tab) or not v.add_gear(tab):return
			coins-=4000
		"upgrade":
			if not v.owns(tab) or levels[tab][i]>=5 or coins<price(i):return
			coins-=price(i)
			levels[tab][i]+=1
		"ammo":
			if coins<1200:return
			coins-=1200
			reserve[tab]+=[32,14,12][tab]
		"coupon":
			if sweets<15:return
			sweets-=15
			coupons+=1
		"special":
			if coupons<1 or special[tab] or not v.owns(tab):return
			coupons-=1
			special[tab]=i+1
		"drink":
			var free=v.slots.find(null)
			if free<0:return
			if i==1:
				if sweets<1:return
				sweets-=1
			else:
				var cost=2400 if i==0 else 3100
				if coins<cost:return
				coins-=cost
			v.slots[free]="mojito" if i==2 else "cocoa"
	g._play("cash")
	shop()

func consume():
	var v=g.visitor
	if v.selected<0:return
	if v.slots[v.selected]=="cocoa":hp=100.
	else:buff=40.
	v.slots[v.selected]=null
	v.selected=-1
	v.close()
	g._play("sip")

func shop():
	var v=g.visitor
	var ui=v.sheet
	v.base("Зимняя лавка")
	g._label(ui,"Леденцы  %d     ·     Карамель  %d     ·     Купоны  %d"%[coins,sweets,coupons],Rect2(40,111,930,39),22,g.GOLD)
	for i in 3:
		g._button(ui,v.booth.ITEMS[i],Rect2(40+i*202,165,192,46),pick.bind(i),i==tab)
	var owned=v.owns(tab)
	ui.add_child(v.booth.Prop.make(tab,Rect2(52,220,186,77)))
	if not owned:g._button(ui,"Купить   4 000",Rect2(285,239,320,45),trade.bind("gear",0),true,coins<4000 or not v.can_add(tab))
	else:g._label(ui,"В чемодане    ·    Запас %d"%reserve[tab],Rect2(275,230,365,52),21,g.PAPER)
	for k in 4:
		var y=308+k*53
		var lv=levels[tab][k]
		var line=["Урон","Интервал, с","Зарядка, с","Магазин"][k]
		g._label(ui,line+"   "+str(lv)+"/5",Rect2(40,y,190,43),18,g.PAPER)
		g._label(ui,str(stat(tab,k))+(" → "+str(stat(tab,k,1)) if lv<5 else ""),Rect2(239,y,207,43),19,g.GREEN)
		g._button(ui,str(price(k)) if lv<5 else "Макс.",Rect2(452,y,185,43),trade.bind("upgrade",k),false,not owned or lv==5 or coins<price(k))
	g._label(ui,"ОСОБОЕ   /   ОДИН ВАРИАНТ ЗА КУПОН",Rect2(40,521,610,35),16,g.GOLD)
	for i in SPECIAL[tab].size():
		g._button(ui,SPECIAL[tab][i],Rect2(40,565+54*i,598,46),trade.bind("special",i),special[tab]==i+1,not owned or coupons==0 or special[tab]!=0)
	g._button(ui,"Патроны +%d   ·   1200"%[32,14,12][tab],Rect2(664,165,317,46),trade.bind("ammo",0),false,coins<1200)
	var full=not v.slots.has(null)
	for i in 3:
		g._button(ui,["Какао   ·   2400","Какао   ·   1 карамель","Мохито   ·   3100"][i],Rect2(664,231+56*i,317,46),trade.bind("drink",i),false,full or [coins<2400,sweets<1,coins<3100][i])
	g._button(ui,"Купон   ·   15 карамелек",Rect2(664,410,317,46),trade.bind("coupon",0),false,sweets<15)
	g._label(ui,"Чемодан полон" if full else "Какао вернёт всё здоровье.\nМохито снизит урон на 35%\nна 40 секунд. Выпить — Tab.",Rect2(665,468,316,110),18,g.MUTED)
	g._button(ui,"Начать волну %d"%(wave+1),Rect2(665,610,315,57),start_wave,true,wave>=3 or not ready())
	g._label(ui,"Пробел — блок, повторно — толчок. Покупки приостанавливают отсчёт.",Rect2(40,679,940,36),18,g.MUTED)

func enter():
	var v=g.visitor
	var b=v.booth
	b.stow()
	outside=true
	goal.text="Доставка   /   1 января"
	g.room_hud.hide()
	g.wind.volume_db=linear_to_db(maxf(g.effects_level,.0001))-17
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	scene=preload("res://courtyard.gd").new()
	g.room.add_child(scene)
	scene.build(g.room)
	hud=preload("res://winter_hud.gd").new()
	hud.game=self
	g.room_area.add_child(hud)
	hud.z_index=0
	g.room.yaw=0
	g.room.pitch=0
	b.ammo=[7,4,4]
	if not (v.owns(0) or v.owns(1) or v.owns(2)):v.add_gear(0)
	for id in 3:
		if v.owns(id):
			tab=id
			b.build_view()
			b.equip(id)
			break
	camera()
	say("Зайди в лавку слева. Подготовься к трём волнам.",6)

func camera():
	var cam=g.room.camera
	cam.position=scene.position+pos+Vector3.UP*1.56
	cam.rotation=Vector3(g.room.pitch,g.room.yaw,0)

func input(event,code):
	if inside and (code in [KEY_1,KEY_2,KEY_3,KEY_SPACE] or event is InputEventMouseButton):return true
	if event is InputEventKey and event.physical_keycode==KEY_SPACE and not event.pressed:
		guard=0.
	if code==KEY_SPACE:
		if push>0:
			for e in enemies:
				if e.node.position.distance_to(pos)<3.7:
					e.stun=1.1
					e.node.position+=(e.node.position-pos).normalized()*2.2
			push=0
			g._play("swap")
		else:
			guard=1.
			push=.85
		return true
	if code==g.visitor.keys.use:
		if done and not inside and pos.distance_to(scene.DOOR)<3:
			inside=true
			g.visitor.booth.stow()
			scene.interior()
			pos=scene.HOME+Vector3(0,0,2.4)
			g.room.yaw=0
			g.room.pitch=-.11
			g.wind.stop()
			goal.text="В гостях у Деда Мороза"
			camera()
		elif inside and pos.distance_to(scene.NPC)<3:
			for i in g.visitor.slots.size():
				var item=g.visitor.slots[i]
				if item is Dictionary and item.id==3:g.visitor.slots[i]=null
			hud.hide()
			g._play("bell")
			pos=scene.HOME+Vector3(0,0,.68)
			g.room.yaw=-.345
			g.room.pitch=-.15
			camera()
			g.visitor.open("final")
		elif not done and ((wave==0 and near_stall()) or rest>0):
			g.visitor.open("stall")
		return true
	if event is InputEventMouseButton and event.pressed and event.button_index==MOUSE_BUTTON_LEFT and g.visitor.booth.active<0 and not enemies.is_empty():
		shove()
		return true
	return false

func near_stall():
	return pos.distance_to(Vector3(-5,0,10))<4.2

func ready():
	for id in 3:
		if g.visitor.owns(id) and (reserve[id]>0 or g.visitor.booth.ammo[id]>0):return true
	return false

func say(line,seconds=1.6):
	message=line
	linger=seconds

func start_wave():
	var v=g.visitor
	if wave>=3 or not enemies.is_empty() or done:return
	if v.mode=="stall":v.close()
	if not ready():
		for id in 3:
			if v.owns(id):
				reserve[id]+=12
				break
	if v.booth.active<0:
		for id in [tab,0,1,2]:
			if v.owns(id):
				v.booth.build_view()
				v.booth.equip(id)
				break
	checkpoint={"coins":coins,"sweets":sweets,"reserve":reserve.duplicate(),"ammo":v.booth.ammo.duplicate(),"slots":v.slots.duplicate(),"buff":buff}
	wave+=1
	spawned=0
	kills=0
	rest=0
	loot=[]
	for j in 8:
		var batch=[]
		for i in 20:batch.append(0 if i<13 else (1 if i<19 else 2))
		batch.shuffle()
		loot.append_array(batch)
	say("Волна %d   ·   Отбей нападение"%wave)
	spawn()

func spawn():
	var left=150-spawned
	var choices=[]
	for n in range(20,36):
		var rem=left-n
		if rem==0 or rem in range(20,36) or rem>=40:choices.append(n)
	var count=choices.pick_random()
	for i in count:
		var point=Vector3(rng.randf_range(-11,11),0,rng.randf_range(-15,0))
		if point.distance_to(pos)<8:point.z=13 if pos.z<4 else -15
		var kind=rng.randi_range(0,3) if rng.randf()<.62 else 0
		var model=scene.elf(kind)
		model.position=point
		enemies.append({"node":model,"kind":kind,"life":1.55+(wave-1)*1.95,"wait":rng.randf_range(.8,2.7),"wind":0.0,"stun":0.0,"speed":rng.randf_range(1.0,1.7)+.27*wave,"phase":randf()*TAU})
	spawned+=count

func clear_field():
	for e in enemies:e.node.queue_free()
	for s in shots:s.node.queue_free()
	enemies.clear()
	shots.clear()

func retry():
	g.visitor.close()
	clear_field()
	coins=checkpoint.coins
	sweets=checkpoint.sweets
	reserve=checkpoint.reserve.duplicate()
	g.visitor.booth.ammo=checkpoint.ammo.duplicate()
	g.visitor.slots=checkpoint.slots.duplicate()
	buff=checkpoint.buff
	wave-=1
	hp=100.
	pos=Vector3(0,0,12)
	g.room.yaw=0
	g.room.pitch=0
	rest=20.
	hurt=0
	guard=0
	camera()
	say("Попытка восстановлена. Лавка открыта.",4)

func damage(amount):
	if hurt>0:return
	hp=maxf(0,hp-amount*(.1 if guard>0 else 1.)*(.65 if buff>0 else 1.))
	hurt=.52
	g._play("click")

func defeat(e):
	if e.life>0 or not enemies.has(e):return
	var where=e.node.position
	enemies.erase(e)
	e.node.queue_free()
	kills+=1
	var drop=loot.pop_back()
	scene.spark(where,drop)
	match drop:
		0:
			coins+=2850
			say("+2 850 леденцов",.7)
		1:
			var id=g.visitor.booth.active
			if id<0:id=tab
			reserve[id]+=[6,3,3][id]
			say("+%d патронов   ·   "%[6,3,3][id]+g.visitor.booth.ITEMS[id],.7)
		2:
			sweets+=1
			say("+1 карамель",1.3)

func shove():
	if push>0:return
	push=.6
	for e in enemies.duplicate():
		if e.node.position.distance_to(pos)<2.6:
			e.life-=1.5
			e.stun=.85
			defeat(e)

func fire(id):
	var cam=g.room.camera
	var dir=-cam.global_basis.z
	var candidates=[]
	for e in enemies:
		var d=e.node.position-pos
		if d.dot(dir)<0:continue
		var head=d+Vector3.UP*(1.34-1.56)
		var body=d+Vector3.UP*(.79-1.56)
		var radius=.45+(.038*d.length() if id==1 else 0.)
		var bomb=e.kind==3 and (e.node.get_node("Arm/Fuse").global_position-cam.global_position).cross(dir).length()<.24
		var high=head.cross(dir).length()<.34
		if bomb or high or body.cross(dir).length()<radius:
			candidates.append([d.length(),e,high,bomb])
	candidates.sort_custom(func(a,b):return a[0]<b[0])
	var remaining=3 if id==2 and special[id]==2 else 1
	for hit in candidates:
		var e=hit[1]
		if not enemies.has(e):continue
		ping=.15
		if hit[3]:
			explode(e.node.position)
		else:
			var power=stat(id,0)
			if hit[2]:
				power*=2.0 if id==2 else 1.4
				if id==0 and special[0] and randf()<.25:power*=3.
			e.life-=power
			e.stun=.24
			defeat(e)
		remaining-=1
		if remaining==0:break

func explode(at):
	g._play("impact1")
	scene.spark(at,3)
	for other in enemies.duplicate():
		if other.node.position.distance_to(at)<3.7:
			other.life-=10
			defeat(other)
	if pos.distance_to(at)<3:damage(19)

func attack(e):
	if e.kind==0:
		if pos.distance_to(e.node.position)<2.15:damage(8+wave*2)
		return
	var start=e.node.position+Vector3.UP*1.25
	var model=scene.projectile(e.kind)
	model.position=start
	var land=pos+Vector3.UP*1.1
	shots.append({"node":model,"from":start,"to":land,"p":0.,"kind":e.kind,"duration":maxf(.66,start.distance_to(land)/(7+wave))})

func combat(dt):
	for e in enemies:
		var n=e.node
		var path=pos-n.position
		var distance=path.length()
		n.rotation.y=atan2(path.x,path.z)
		e.phase+=dt*8
		e.wait-=dt
		e.stun-=dt
		var reach=[1.55,8.,11.,7.][e.kind]
		var moving=false
		if e.stun>0:
			n.rotation.x=-.24
		elif e.wind>0:
			e.wind=maxf(0,e.wind-dt)
			if e.wind<=0:
				attack(e)
				e.wait=randf_range(1.65,3.8)
		elif distance>reach:
			n.position+=path.normalized()*dt*e.speed
			moving=true
		elif e.wait<=0:e.wind=.75
		if e.stun<=0:n.rotation.x=0.
		for peer in enemies:
			if peer==e:continue
			var off=n.position-peer.node.position
			if off.length_squared()<.75:n.position+=off.normalized()*dt*1.6
		n.position.x=clampf(n.position.x,-12,12)
		n.position.z=clampf(n.position.z,-16,16)
		if Rect2(-7.6,8.5,5.2,3).has_point(Vector2(n.position.x,n.position.z)):
			n.position.z=8.45 if n.position.z<10 else 11.55
			n.position.x+=dt*2 if n.position.x>-5 else -dt*2
		n.get_node("Arm").rotation.x=-sin(e.wind*PI/.75)*2.7 if e.wind>0 else (-.55 if e.kind else -.22)
		for j in 2:n.get_node("Leg"+str(j)).rotation.x=sin(e.phase+j*PI)*.57 if moving else 0.
	for s in shots.duplicate():
		s.p+=dt/s.duration
		s.node.position=s.from.lerp(s.to,minf(1,s.p))+Vector3.UP*sin(PI*s.p)*(0. if s.kind==2 else 1.8)
		s.node.rotation.z+=dt*9
		if s.p>=1:
			if s.kind==3:explode(s.to-Vector3.UP*1.1)
			elif s.node.position.distance_to(pos+Vector3.UP*1.1)<1.1:damage(8+wave*2)
			s.node.queue_free()
			shots.erase(s)
	if hp<=0:
		g.visitor.open("lost")
		return
	if enemies.is_empty():
		if spawned<150:spawn()
		else:
			clear_field()
			g._play("bell")
			if wave==3:
				done=true
				say("Путь свободен. Неси пакет к освещённому дому!",6)
			else:
				sweets+=8
				rest=20.
				say("Волна пройдена! +8 карамелек. Лавка открыта.",4)

func step(dt):
	dt=minf(dt,.1)
	var v=g.visitor
	var b=v.booth
	var keys=v.keys
	b.walk_step(dt)
	if not b.scoped and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		var dir=Vector3(float(Input.is_physical_key_pressed(keys.right))-float(Input.is_physical_key_pressed(keys.left)),0,float(Input.is_physical_key_pressed(keys.back))-float(Input.is_physical_key_pressed(keys.forward)))
		var next=pos+dir.normalized().rotated(Vector3.UP,g.room.yaw)*dt*(6. if Input.is_physical_key_pressed(keys.run) else 3.7)
		if inside:
			next.x=clampf(next.x,51.25,58.75)
			next.z=clampf(next.z,-1.92,3.8)
			if next.distance_to(scene.NPC)<.95 or (next.x<53.1 and next.z<-.96):next=pos
		else:
			next.x=clampf(next.x,-12,12)
			next.z=clampf(next.z,-23.6 if done else -16.,16.)
		if not Rect2(-7.6,8.5,5.2,3).has_point(Vector2(next.x,next.z)):pos=next
	camera()
	hurt=maxf(0,hurt-dt)
	push=maxf(0,push-dt)
	ping=maxf(0,ping-dt)
	buff=maxf(0,buff-dt)
	linger-=dt
	if not Input.is_physical_key_pressed(KEY_SPACE):guard=0.
	if rest>0:
		rest=maxf(0,rest-dt)
		if rest==0:start_wave()
	if wave>0 and not done and rest<=0:combat(dt)
	if b.active>=0 and b.charge==0 and b.reload_time<=0 and reserve[b.active]>0:b.begin_reload()
	clock_title.text="В ГОСТЯХ" if inside else "К ДОМУ" if done else "ВОЛНА  %d / 3"%wave
	g.stats.text="%d / 150"%kills if wave else "Лавка"
	g.balance.text=str(coins)
	if hud.get_index()!=g.room_area.get_child_count()-1:g.room_area.move_child(hud,-1)
	hud.queue_redraw()

