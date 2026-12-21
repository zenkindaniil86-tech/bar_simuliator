extends Node2D

# Four seconds of sprite animation, sampled at 16 fps on each CRT.
var game := 0
var frame := -1
const GOLD := Color("#ffdf53")
const RED := Color("#ff435f")
const SKY := Color("#52dafa")
const DARK := Color("#170e36")
const SNOW := Color("#fff9dc")

func show_frame(time:float):
	var next := int(time*16)%64
	if frame==next:return
	frame=next
	queue_redraw()
	get_viewport().render_target_update_mode=SubViewport.UPDATE_ONCE

func rect(x,y,w,h,c):
	draw_rect(Rect2(roundf(x),roundf(y),w,h),c)

func dot(x,y,r,c):
	draw_circle(Vector2(roundf(x),roundf(y)),r,c)

func _draw():
	if frame<0:return
	var t:=frame/64.0
	match game:
		0: pond(t)
		1: circuit(t)
		2: runner(t)
		3: canyon(t)
	rect(0,0,160,11,DARK)
	for n in 3:
		rect(5+n*8,3,5,5,RED)
	for n in 10:
		rect(100+n*5,4,4,3,GOLD if n<=frame/7 else Color("#594179"))
	rect(80,4,3,3,SNOW)

func pond(t):
	rect(0,0,160,120,Color("#48b4e6"))
	dot(127,30,13,GOLD)
	for i in 4:
		var x:=fposmod(i*53-t*53,212)-24
		rect(x,23+i%2*13,28,5,SNOW)
		rect(x+7,19+i%2*13,14,5,SNOW)
	for i in 21:
		dot(i*8,86+sin(i*4.0)*6,14,Color("#15755d"))
	rect(0,88,160,32,Color("#1867af"))
	for i in 24:
		rect(fposmod(i*33+t*160,160),90+(i*17)%28,8,2,SKY)
	for i in 3:
		var q:=fposmod(t+i/3.0,1.0)
		var x:=q*198-19
		var y:=55+15*sin(q*TAU+i*2)
		rect(x-11,y-3,18,8,Color("#863c29"))
		rect(x-7,y+3,12,3,SNOW)
		rect(x+3,y-9,8,9,Color("#084a36"))
		rect(x+8,y-7,2,2,SNOW)
		rect(x+11,y-4,5,3,GOLD)
		var flap:=sin(q*TAU*7)*9
		rect(x-7,y+minf(flap,0),7,absf(flap)+3,SNOW)
		rect(x-11,y+flap,6,3,DARK)
	for x in [3,11,16,146,153,159]:
		rect(x,82+x%9,3,38,Color("#79bc32"))
		rect(x-1,77+x%9,5,9,Color("#703525"))

func circuit(t):
	rect(0,0,160,120,DARK)
	for i in 4:
		for j in 3:
			var x:=17+i*36
			var y:=25+j*30
			rect(x,y,20,16,Color("#5264ff"))
			rect(x+2,y+2,16,12,DARK)
			rect(x+6,y+5,8,6,Color("#352f8c"))
	var path:=PackedVector2Array([Vector2(9,18),Vector2(81,18),Vector2(81,78),Vector2(153,78),Vector2(153,108),Vector2(9,108),Vector2(9,18)])
	var route:=Curve2D.new()
	for p in path:route.add_point(p)
	var total:=route.get_baked_length()
	for i in 56:
		if i/56.0<t:continue
		draw_circle(route.sample_baked(i*total/56),1.6,GOLD)
	for i in 3:
		var p:=route.sample_baked(fposmod(t-0.058*i,1.0)*total)
		var c:Color=[SKY,RED,Color("#f87bff")][i]
		rect(p.x-6,p.y-5,12,10,c)
		rect(p.x-4,p.y-8,2,4,c)
		rect(p.x+2,p.y-8,2,4,c)
		rect(p.x-4,p.y-2,8,3,DARK)
		rect(p.x-3,p.y-2,2,2,SNOW)
		rect(p.x+2,p.y-2,2,2,SNOW)
		rect(p.x-5+frame%2*3,p.y+5,5,2,c)

func runner(t):
	rect(0,0,160,120,Color("#523798"))
	dot(114,44,22,Color("#ff9972"))
	for i in 12:
		var x:=fposmod(i*32-t*96,192)-16
		var y:=52+(i%3)*9
		rect(x,y,27,64,Color("#1e2862"))
		for j in 4:rect(x+4+j*6,y+4,3,6,SKY)
	rect(0,94,160,26,Color("#351958"))
	rect(0,94,160,4,SKY)
	for i in 11:rect(fposmod(i*16-t*320,176)-8,103,10,5,Color("#a043ca"))
	var u:=fposmod(t*2,1.0)
	var jump:=maxf(0,sin((u-0.19)*PI/0.61))
	var y:=83-40*jump
	var x:=129-u*160
	rect(x,78,16,16,RED)
	rect(x+3,81,10,10,DARK)
	for i in 5:
		var px:=x-24+i*16
		var py:=55-14*sin(i*PI/4)
		if px>53:
			rect(px,py-4,3,9,GOLD)
			rect(px-3,py-1,9,3,GOLD)
	for i in 4:rect(13+i*7,y+i%2*6,7,3,RED)
	rect(38,y-10,15,18,Color("#15e897"))
	rect(41,y-8,15,7,DARK)
	rect(48,y-7,6,3,SNOW)
	rect(35,y+7,8,4,GOLD)
	rect(48,y+7-(frame%4)*2,9,4,GOLD)

func canyon(t):
	rect(0,0,160,120,Color("#ffc266"))
	dot(80,27,13,SNOW)
	for side in [-1,1]:
		for i in 5:
			rect(72+side*(26+i*13),18+i%3*7,16,42,Color("#cc5550"))
	rect(0,43,160,77,Color("#7e3149"))
	for j in 38:
		var w:=8+j*1.72
		rect(80-w,43+j*2,w*2,2,Color("#3b2a57"))
		for side in [-1,1]:
			rect(80+w*side-2,43+j*2,4,2,GOLD if (j+frame)%8<4 else RED)
	for i in 8:
		var q:=fposmod(t*2+i/8.0,1.0)
		var y:=43+q*q*85
		var w:=12+q*q*81
		for side in [-1,1]:
			rect(80+side*w-3,y-21*q,6,24*q,Color("#47203e"))
			dot(80+side*w,y-21*q,9*q,Color("#169477"))
		if i%2==0:dot(80+w*0.4*sin(i*2.0),y,4*q,GOLD)
	var x:=80+30*sin(t*TAU*2)
	var y:=91-14*maxf(0,sin(t*TAU*4))
	rect(x-13,y,26,12,RED)
	rect(x-8,y-7,16,9,SKY)
	for side in [-1,1]:
		rect(x+side*13-3,y+3,6,11,DARK)
		rect(x+side*7-3,y+4,6,3,GOLD)
		rect(x+side*6-1,y+12,3,4+frame%4,SKY)
