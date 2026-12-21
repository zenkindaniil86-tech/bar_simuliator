extends Node2D
var game
func line(text,p,w,size,c):
	draw_string(ThemeDB.fallback_font,p,text,HORIZONTAL_ALIGNMENT_CENTER,w,size,c)

func _draw():
	var g=game.g
	var dims=g.room_area.size
	if game.inside:
		var prompt=game.g.visitor.key("use")+"   Передать пакет" if game.pos.distance_to(game.scene.NPC)<3 else "Подойди к Деду Морозу"
		draw_rect(Rect2(dims.x*.5-200,dims.y-89,400,56),Color("#101b25e3"))
		line(prompt,Vector2(dims.x*.5-200,dims.y-53),400,21,g.GOLD)
		return
	var elapsed=Time.get_ticks_msec()*.001
	for j in 145:
		var speed=24.+(j%11)*8.
		var y=fposmod(j*129.47+elapsed*speed,dims.y+16)-8.
		var x=fposmod(j*337.34+elapsed*speed*.19+sin(j*3.+elapsed*.9)*18.,dims.x)
		var flake=Vector2(x,y)
		var radius=1.+(j%7)*.29
		var tint=Color(.91,.97,1.,.36+.2*sin(elapsed+j))
		draw_circle(flake,radius,tint)
		if j%8==0:
			for k in 3:
				var arm=Vector2(radius*2.7,0).rotated(k*PI/3+elapsed*.45)
				draw_line(flake-arm,flake+arm,tint,1.2,true)
	var center=dims-Vector2(131,126)
	var b=g.visitor.booth
	var gold=g.GOLD
	var light=Color("#efeee0")
	if game.hurt>0:draw_rect(Rect2(Vector2.ZERO,dims),Color(.76,.11,.08,game.hurt*.34))
	if game.ping>0:
		for i in 4:
			var dir=Vector2.ONE.rotated(i*PI*.5)
			draw_line(dims*.5+dir*11,dims*.5+dir*16,gold,3)
	draw_circle(center,98,Color("#0c151cde"))
	draw_arc(center,92,-PI*.61,PI*1.1,80,Color("#374246"),12,true)
	draw_arc(center,92,-PI*.61,-PI*.61+PI*1.71*game.hp/100.,80,Color("#72d596") if game.hp>30 else Color("#ff6756"),11,true)
	if game.guard or game.buff>0:draw_arc(center,102,-PI*.61,PI*1.1,80,Color("#79e7ff"),4,true)
	var origin=center-Vector2(90,0)
	if b.active>=0:
		line(b.ITEMS[b.active],origin+Vector2(0,-9),180,19,gold)
		line("%d / %d"%[b.charge,game.reserve[b.active]],origin+Vector2(0,27),180,28,light)
	else:line("Свободные руки",origin,180,16,light)
	if game.guard:line("БЛОК",origin+Vector2(0,58),180,17,gold)
	var msg=""
	var use=g.visitor.key("use")
	if game.done:msg=use+"   Войти в дом" if game.pos.distance_to(game.scene.DOOR)<3 else "Иди по следам к дому справа"
	elif game.rest>0:msg="%s   Лавка    ·    Следующая волна через %d с"%[use,ceili(game.rest)]
	elif game.wave==0:msg=use+"   Зимняя лавка" if game.near_stall() else "Подойди к лавке у начала тропы"
	elif not game.ready():msg=g.visitor.key("stow")+"   Убрать оружие    ·    ЛКМ   Отбиться"
	if game.linger>0 and msg=="":msg=game.message
	if msg!="":
		draw_rect(Rect2(dims.x*.5-322,dims.y-89,644,56),Color("#101b25e3"))
		line(msg,Vector2(dims.x*.5-322,dims.y-53),644,21,light)
	if game.wave>0 and game.linger>0 and msg!=game.message:line(game.message,Vector2(0,47),dims.x,21,gold)

