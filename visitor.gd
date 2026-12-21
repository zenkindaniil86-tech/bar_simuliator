extends RefCounted

const DEFAULTS = {"forward":KEY_W,"back":KEY_S,"left":KEY_A,"right":KEY_D,"turn_l":KEY_LEFT,"turn_r":KEY_RIGHT,"use":KEY_E,"leave":KEY_BACKSPACE,"bag":KEY_TAB,"cold":KEY_1,"shelf":KEY_2,"book":KEY_3,"store":KEY_4,"make":KEY_SPACE,"run":KEY_SHIFT,"reload":KEY_R,"stow":KEY_G}
const TITLES = ["Вперёд","Назад","Влево","Вправо","Поворот влево","Поворот вправо","Действие","Отойти","Чемодан","Холодильник","Полка","Рецепты","Магазин","Смешать / выпить","Бег","Перезарядка","Убрать оружие"]
const SAVE := "user://visitor_keys.cfg"
const FEE := 300
var keys := DEFAULTS.duplicate()
var g
var layer: ColorRect
var sheet: Control
var mode := ""
var waiting := ""
var previous := 0
var slots := []
const SIDE := 9
var booth := preload("res://booth.gd").new()
var bag_note := ""
var selected := -1
var hint: Label
var track := 0
var saved_track: AudioStream
var local_title := ""
var previous_slot := -1

func setup(game):
	g=game
	var cfg := ConfigFile.new()
	if cfg.load(SAVE)==OK:
		for id in keys:
			keys[id]=cfg.get_value("keys",id,keys[id])
	reset()

func reset():
	booth.g=g
	booth.reset_view()
	booth.rounds=0
	booth.choice=0
	booth.verdict=""
	slots.clear()
	slots.resize(SIDE*SIDE)
	selected=-1

func key(id):
	return OS.get_keycode_string(keys[id])

func handle(event: InputEventKey, code: int):
	if mode in ["lost","final"]:return
	if mode=="round":
		if code==KEY_ESCAPE:booth.finish(false)
		return
	if mode=="bag" and code==KEY_ALT:
		sort_items()
		return
	if waiting!="":
		if code!=KEY_ESCAPE:
			if code in [KEY_F8,KEY_F11,KEY_F5,KEY_ALT,KEY_CTRL,KEY_META,0]:
				hint.text="Эта клавиша зарезервирована. Выбери другую."
				return
			var other=keys.find_key(code)
			if other!=null:
				keys[other]=keys[waiting]
			keys[waiting]=code
			save_keys()
		waiting=""
		draw_keys()
	elif code==KEY_ESCAPE or (mode=="bag" and code==keys.bag) or (mode!="keys" and code==keys.leave):
		close()

func save_keys():
	var config:=ConfigFile.new()
	for id in keys:
		config.set_value("keys",id,keys[id])
	config.save(SAVE)
	g.room.keys=keys
	g._refresh_panel()
	g._refresh_workbench()

func fit():
	if is_instance_valid(layer):
		layer.position=-g.view.position
		layer.size=g.size
		sheet.position=g.view.position+(Vector2(1440,900)-sheet.size)/2

func open(kind:String):
	if mode!="" or not g.animation.is_empty() and kind!="keys":
		return
	previous_slot=booth.active if g.winter.outside and kind in ["bag","stall"] else -1
	booth.stow()
	mode=kind
	previous=Input.mouse_mode
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	layer=ColorRect.new()
	layer.color=Color(0.014,0.012,0.01,0.8)
	g.view.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	if kind=="keys":
		g.pause_panel.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_DISABLED
	layer.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_ENABLED
	g.view.add_child(layer)
	sheet=Control.new()
	layer.add_child(sheet)
	sheet.size=Vector2(1020,742) if kind in ["keys","bag","vendor","stall","final"] else Vector2(700,386)
	fit()
	match mode:
		"wrap","story","stall","lost","final":g.winter.dialog()
		"vendor":
			booth.verdict=""
			booth.show_offer()
		"keys":draw_keys()
		"bag":
			bag_note=""
			g._play("latches")
			draw_bag()
		"record":draw_record()
		"stairs","exit":confirm()
	sheet.pivot_offset=sheet.size*0.5
	sheet.create_tween().tween_property(sheet,"scale",Vector2.ONE,0.28).from(Vector2(0.96,0.84)).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func close():
	layer.hide()
	layer.queue_free()
	layer=null
	if mode=="keys":
		g.pause_panel.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_ENABLED
	else:
		g.view.focus_behavior_recursive=Control.FOCUS_BEHAVIOR_INHERITED
	Input.mouse_mode=previous
	if previous_slot>=0:
		booth.build_view()
		booth.equip(previous_slot)
		previous_slot=-1
	mode=""
	waiting=""

func base(title:String):
	g._clear(sheet)
	g._box(sheet,Rect2(Vector2.ZERO,sheet.size),g.INK,g.GOLD)
	g._label(sheet,title,Rect2(40,24,sheet.size.x-190,70),38,g.PAPER,true)
	g._button(sheet,"Esc   Закрыть",Rect2(sheet.size.x-176,39,138,40),close)
	g._fill(sheet,Rect2(40,107,sheet.size.x-80,1),g.EDGE)

func confirm():
	var stairs:=mode=="stairs"
	base("Второй этаж" if stairs else "Уйти из бара?")
	var line="Аркадный зал   ·   $300 за вход до закрытия.\nПовторные подъёмы бесплатны." if stairs else g.EXIT_LINE+"\nЕсли уйти, смена закончится."
	if stairs and g.money<FEE:
		line="За вход нужно $300. Не хватает $%d.\nМожно заработать у стойки." % (FEE-g.money)
	g._label(sheet,line,Rect2(40,128,620,104),23,g.PAPER)
	g._button(sheet,"Остаться",Rect2(40,270,262,60),close)
	g._button(sheet,"Заплатить $300" if stairs else "Уйти и подвести итоги",Rect2(322,270,338,60),accept,true,stairs and g.money<FEE)

func accept():
	if mode=="stairs":
		if g.money<FEE:return
		g.money-=FEE
		g.room.access=true
		g._play("cash")
		close()
		g._update_stats()
	elif mode=="exit":
		close()
		g._end_shift()

func draw_keys():
	base("Управление")
	var i:=0
	for id in keys:
		var x:=40 if i<9 else 525
		var y:=126+51*(i%9)
		g._label(sheet,TITLES[i],Rect2(x,y,244,48),21,g.PAPER)
		g._button(sheet,"Нажми клавишу" if waiting==id else key(id),Rect2(x+250,y,198,48),listen.bind(id),waiting==id)
		i+=1
	hint=g._label(sheet,"Esc отменяет ввод. Занятые клавиши меняются местами.",Rect2(40,585,940,43),20,g.GOLD)
	g._button(sheet,"По умолчанию",Rect2(40,650,290,51),restore)
	g._button(sheet,"Готово",Rect2(694,650,282,51),close,true)

func listen(id):
	waiting=id
	draw_keys()

func restore():
	keys=DEFAULTS.duplicate()
	waiting=""
	save_keys()
	draw_keys()

func draw_record():
	base("Граммофон")
	var labels=["Ночная смена","Синий час","Выключить"]
	if saved_track:labels.insert(2,local_title)
	for i in labels.size():
		var which:int=-1 if i==labels.size()-1 else i
		g._button(sheet,("♪   " if track==which and which!=-1 else "")+str(labels[i]).left(43),Rect2(40,125+60*i,620,48),select_track.bind(which),track==which)

func select_track(id):
	track=id
	if id==-1:g.music.stop()
	else:g._play_music([g.DEFAULT_MUSIC,preload("res://assets/blue_hour.wav"),saved_track][id])
	g.room.gallery.playing=id!=-1
	draw_record()

func pack_cost() -> int:
	if g.ready_recipe < 0 or g.prepaid:
		return 0
	return g.Data.payout(g.Data.DRINKS[g.ready_recipe], g.ready_quality)

func pack_label() -> String:
	var cost := pack_cost()
	return "В чемодан" if cost == 0 else "Убрать −$%d" % cost

func pack():
	if g.ready_recipe<0 or not g.animation.is_empty():return
	var id:=slots.find(null)
	var cost := pack_cost()
	if id<0 or cost>g.money:return
	g.money-=cost
	g._update_stats()
	slots[id]=[g.ready_recipe,g.ready_quality]
	selected=id
	g.ready_recipe=-1
	g.ready_quality=0
	g.prepaid=false
	g.premium_mix.clear()
	g.stage.filled=false
	g.stage.queue_redraw()
	g.speech=""
	g.notice=("Оплачено $%d   ·   " % cost if cost else "")+"Напиток в чемодане   ·   "+key("bag")
	g._play("latches")
	g._refresh_panel()
	g._refresh_workbench()
	g.winter.objective()
	if mode=="bag" and g.winter.complete():close()
	g.winter.offer()

func drink_selected():
	if mode!="bag" or selected<0 or not slots[selected] is Array or not g.animation.is_empty():
		return
	var id:int=slots[selected][0]
	slots[selected]=null
	selected=-1
	close()
	g.winter.objective()
	if g.winter.outside:
		if id==19:g.winter.buff=40
		g._play("sip")
	else:g._drink_from_case(id)

func unpack():
	if selected<0 or not slots[selected] is Array or g.ready_recipe>=0 or g.room.mode!="service":return
	g._return_mix()
	g.recipe=slots[selected][0]
	g.ready_recipe=g.recipe
	g.ready_quality=slots[selected][1]
	g.prepaid=true
	slots[selected]=null
	selected=-1
	g.winter.objective()
	var entry=g.Data.DRINKS[g.recipe]
	g.stage.liquid=Color("#"+entry[4])
	g.stage.glass_kind=entry[1]
	g.stage.filled=true
	g.stage.queue_redraw()
	g.speech=""
	g.notice="Уже оплачено. Повторной выплаты за подачу нет."
	close()
	g._refresh_panel()
	g._refresh_workbench()

func owns(id:int) -> bool:
	for item in slots:
		if item is Dictionary and item.id==id:return true
	return false

func can_add(id:int) -> bool:
	var shape:Vector2i=booth.SHAPES[id]
	return owns(id) or slots.count(null)>=shape.x*shape.y

func cells(anchor:int,shape:Vector2i) -> Array:
	var result:=[]
	if anchor<0 or anchor%SIDE+shape.x>SIDE or floori(anchor/float(SIDE))+shape.y>SIDE:return result
	for y in shape.y:
		for x in shape.x:result.append(anchor+x+y*SIDE)
	return result

func place(grid:Array,item,anchor:int,shape:Vector2i) -> bool:
	var footprint:=cells(anchor,shape)
	if footprint.is_empty():return false
	for i in footprint:
		if grid[i]!=null and (item is String or not is_same(grid[i],item)):return false
	if item is String:
		if is_same(grid,slots) and selected>=0:grid[selected]=null
	else:
		for i in grid.size():
			if is_same(grid[i],item):grid[i]=null
	if item is Dictionary:
		item.anchor=anchor
		item.shape=shape
	for i in footprint:grid[i]=item
	return true

func arrange(extra=null,vertical:=false) -> bool:
	var gear:=[]
	var drinks:=[]
	var result:=[]
	result.resize(slots.size())
	for i in slots.size():
		var item=slots[i]
		if item is Array or item is String:drinks.append(item)
		elif item is Dictionary and item.anchor==i:gear.append(item.duplicate())
	if extra!=null:gear.append(extra)
	gear.sort_custom(func(a,b):return booth.SHAPES[a.id].y>booth.SHAPES[b.id].y)
	for item in gear:
		var shape:Vector2i=booth.SHAPES[item.id]
		var free:=result.find(null)
		var dims=shape if vertical or item.id==3 else Vector2i(shape.y,shape.x)
		var fits=false
		for pos in range(free,result.size()):
			if pos>=0 and place(result,item,pos,dims):
				fits=true
				break
		if not fits:return false
	for item in drinks:
		var free:=result.find(null)
		if free<0:return false
		result[free]=item
	slots=result
	selected=-1
	return true

func add_gear(id:int) -> bool:
	if owns(id):return true
	if not can_add(id):return false
	var item={"id":id}
	var shape:Vector2i=booth.SHAPES[id]
	for i in slots.size():
		if place(slots,item,i,Vector2i(shape.y,shape.x)):return true
	return arrange(item)

func sort_items():
	if arrange():
		bag_note="Предметы отсортированы"
		g._play("click")
	draw_bag()

func rotate_item():
	if selected<0 or not slots[selected] is Dictionary:return
	var item=slots[selected]
	var shape:=Vector2i(item.shape.y,item.shape.x)
	if shape==item.shape:
		bag_note="Квадрат 2 × 2"
		draw_bag()
		return
	var candidates:=range(slots.size())
	candidates.sort_custom(func(a,b):return abs(a%SIDE-selected%SIDE)+abs(a/SIDE-selected/SIDE)<abs(b%SIDE-selected%SIDE)+abs(b/SIDE-selected/SIDE))
	bag_note="Нет места для поворота"
	for i in candidates:
		if place(slots,item,i,shape):
			selected=i
			bag_note=""
			break
	# Two full-length objects can only fit when parallel.
	if bag_note!="" and arrange(null,shape.y>shape.x):
		for cell in slots:
			if cell is Dictionary and cell.id==item.id:
				selected=cell.anchor
				break
		bag_note="Раскладка обновлена"
	draw_bag()

func move_item(i:int):
	var item=slots[selected]
	var shape:Vector2i=item.shape if item is Dictionary else Vector2i.ONE
	if place(slots,item,i,shape):
		selected=i
		bag_note=""
	else:bag_note="Здесь предмет не помещается"
	draw_bag()

func choose_slot(i):
	if slots[i]==null and selected>=0 and slots[selected]!=null:
		move_item(i)
		return
	selected=slots[i].anchor if slots[i] is Dictionary else i
	bag_note=""
	draw_bag()

func draw_bag():
	g._clear(sheet)
	var leather=g._fill(sheet,Rect2(0,0,1020,742),Color.WHITE)
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://leather.gdshader")
	leather.material=mat
	g._box(sheet,Rect2(20,20,980,702),Color("#241913"),Color("#bd8851"))
	for x in [96,840]:
		for y in [0,713]:
			g._box(sheet,Rect2(x,y,85,29),Color("#9d703c"),g.GOLD)
			g._fill(sheet,Rect2(x+17,y+8,51,13),Color("#553319"))
	g._label(sheet,"Чемодан",Rect2(53,34,410,62),40,g.PAPER,true)
	g._label(sheet,"%d / 81" % (slots.size()-slots.count(null)),Rect2(491,44,135,44),23,g.GOLD)
	g._button(sheet,"Закрыть   ·   Esc",Rect2(771,49,188,43),close)
	if not g.winter.packed:
		g._label(sheet,"Собери все напитки    %d / 25"%g.winter.collection().size(),Rect2(53,668,550,34),18,g.GOLD)
	var grid=preload("res://case_grid.gd").new()
	grid.bag=self
	g._place(grid,sheet,Rect2(53,109,558,558))
	g._label(sheet,"СОДЕРЖИМОЕ",Rect2(648,111,312,30),17,g.GOLD)
	var item=slots[selected] if selected>=0 else null
	var title="Выбери предмет"
	var detail="ЛКМ — выбрать или перетащить.\nПКМ — повернуть предмет."
	if item is Array:
		var entry=g.Data.DRINKS[item[0]]
		title=entry[0]
		detail="Оплачено   $%d\nБармену   +%s\n\nМожно выпить здесь или переложить в пустую ячейку." % [g.Data.payout(entry,item[1]),g._format_bonus(g.Data.bonus(entry))]
	elif item is Dictionary:
		title=booth.ITEMS[item.id]
		detail="Аркадный тир   ·   %d × %d\n\nЛКМ — перетащить\nПКМ — повернуть" % [item.shape.x,item.shape.y]
		if item.id==3:detail="Все 25 напитков для постояльца. Доставь к дому за заснеженной поляной."
	elif item is String:
		title="Какао" if item=="cocoa" else "Мохито"
		detail="Полностью восстановит здоровье" if item=="cocoa" else "На 40 секунд снижает урон на 35%."
	if g.winter.outside and item is Array:
		detail="Сопротивление урону 35% на 40 секунд" if item[0]==19 else "Напиток из бара"
	g._label(sheet,title,Rect2(648,146,320,85),27,g.PAPER,true,HORIZONTAL_ALIGNMENT_LEFT,true)
	g._label(sheet,detail,Rect2(648,234,322,158),20,g.MUTED,false,HORIZONTAL_ALIGNMENT_LEFT,true)
	g._label(sheet,bag_note,Rect2(648,396,330,38),18,g.GOLD)
	if item is Dictionary:
		g._button(sheet,"Повернуть   ·   ПКМ",Rect2(648,442,317,48),rotate_item,true)
	elif item is String:
		g._button(sheet,"Выпить",Rect2(648,442,317,48),g.winter.consume,true)
	elif item is Array:
		g._button(sheet,"Выпить",Rect2(648,442,317,48),drink_selected,true)
		if g.room.mode=="service":
			g._button(sheet,"На стойку",Rect2(648,499,317,48),unpack,false,g.ready_recipe>=0)
	if g.room.mode=="service" and g.ready_recipe>=0:
		g._button(sheet,pack_label() if pack_cost()<=g.money else "Не хватает $%d" % (pack_cost()-g.money),Rect2(648,556,317,48),func():
			pack()
			if mode=="bag":draw_bag(),false,not slots.has(null) or pack_cost()>g.money)
	g._button(sheet,"Сортировать   ·   Alt",Rect2(648,619,317,48),sort_items)
