extends Control

var bag
var start := -1
var delta_cell := Vector2i.ZERO
var hover := -1
const CELL:=62

func _ready():
	for i in bag.slots.size():
		var item=bag.slots[i]
		if not item is Dictionary or item.id==3 or item.anchor!=i:continue
		var extent:=Vector2(item.shape)*CELL-Vector2(12,12)
		var vertical:=extent.y>extent.x
		var dims:=Vector2(extent.y,extent.x) if vertical else extent
		var icon=bag.booth.Prop.make(item.id,Rect2(origin(i)+Vector2(6,6)+(extent-dims)*.5,dims))
		icon.pivot_offset=dims*.5
		if vertical:icon.rotation=PI/2
		add_child(icon)

func origin(i:int)->Vector2:
	return Vector2(i%9,floori(i/9.0))*CELL

func cell(p:Vector2)->int:
	if not Rect2(Vector2.ZERO,size).has_point(p):return -1
	return floori(p.x/CELL)+floori(p.y/CELL)*9

func _gui_input(event):
	if event is InputEventMouseMotion:
		hover=cell(event.position)
		queue_redraw()
		return
	if not event is InputEventMouseButton:return
	var i:=cell(event.position)
	if event.button_index==MOUSE_BUTTON_RIGHT and event.pressed and i>=0:
		if bag.slots[i] is Dictionary:
			bag.selected=bag.slots[i].anchor
			bag.rotate_item()
		return
	if event.button_index!=MOUSE_BUTTON_LEFT:return
	if event.pressed:
		start=i
		if i>=0 and bag.slots[i]!=null:
			bag.selected=bag.slots[i].anchor if bag.slots[i] is Dictionary else i
			delta_cell=Vector2i((origin(i)-origin(bag.selected))/CELL)
		queue_redraw()
	elif i>=0 and start>=0:
		if start!=i and bag.slots[start]!=null:
			bag.move_item(cell(event.position-Vector2(delta_cell)*CELL))
		else:bag.choose_slot(i)
		start=-1
	else:
		start=-1
		queue_redraw()

func _draw():
	for i in bag.slots.size():
		var box:=Rect2(origin(i)+Vector2.ONE,Vector2(59,59))
		draw_rect(box,Color("#392b21") if hover==i else Color("#130f0d"))
		draw_rect(box,Color("#735139"),false,1)
	for i in bag.slots.size():
		var item=bag.slots[i]
		if item==null:continue
		if item is Dictionary and item.anchor!=i:continue
		var shape:Vector2i=item.shape if item is Dictionary else Vector2i.ONE
		var box:=Rect2(origin(i)+Vector2.ONE,Vector2(shape)*CELL-Vector2(3,3))
		if item is String:
			draw_rect(box.grow(-10),Color("#823c26") if item=="cocoa" else Color("#528544"))
			draw_string(ThemeDB.fallback_font,box.position+Vector2(7,36),"Какао" if item=="cocoa" else "Мохито",0,-1,12,Color.WHITE)
		elif item is Dictionary and item.id==3:
			draw_rect(box.grow(-6),Color("#963938"))
			draw_rect(Rect2(box.get_center().x-9,box.position.y+6,18,box.size.y-12),bag.g.GOLD)
			draw_rect(Rect2(box.position.x+6,box.get_center().y-10,box.size.x-12,20),bag.g.GOLD)
			for side in [-1,1]:draw_arc(box.get_center()+Vector2(side*21,-12),23,0,TAU,24,bag.g.PAPER,5)
		elif item is Array:
			var drink=bag.g.Data.DRINKS[item[0]]
			draw_texture_rect(bag.g.Stage.COUPE if drink[1]==0 else bag.g.Stage.TUMBLER,box.grow(-6),false,Color("#"+drink[4]).lightened(0.35))
		else:
			var accent:Color=bag.booth.COLORS[item.id]
			draw_rect(box,Color("#211e1a"))
			draw_rect(box,accent,false,2)
			var vertical:=shape.y>shape.x
			draw_set_transform(box.get_center(),PI/2 if vertical else 0.0)
			var w:=maxf(box.size.x,box.size.y)
			var h:=minf(box.size.x,box.size.y)
			for side in [-1,1]:
				for s in [-1,1]:draw_circle(Vector2(side*(w/2-9),s*(h/2-9)),2,accent)
			draw_set_transform(Vector2.ZERO)
		if bag.selected==i:draw_rect(box,bag.g.GOLD,false,3)
	if start>=0 and bag.slots[start]!=null and hover>=0:
		var obj=bag.slots[start]
		var shape:Vector2i=obj.shape if obj is Dictionary else Vector2i.ONE
		var at:=origin(hover)-Vector2(delta_cell)*CELL
		var preview:=Rect2(at,Vector2(shape)*CELL)
		draw_rect(preview.intersection(Rect2(Vector2.ZERO,size)),Color(1,0.78,0.39,0.3))
