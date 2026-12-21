extends Node2D

func update_cycle(progress:float):
	visible=true
	queue_redraw()
	p=progress

var p:=0.0

func _draw():
	var gold=Color("#ffce78")
	# Two pixel-art magazine silhouettes cross the lower edge in succession.
	var incoming=p>=.44
	var t=smoothstep(.44,.67,p) if incoming else smoothstep(.08,.44,p)
	var pos=Vector2(-95,8).lerp(Vector2(-36,-108),t) if incoming else Vector2(-34,-95).lerp(Vector2(-128,24),t)
	if incoming:pos+=Vector2(45,115)*smoothstep(.67,.83,p)
	draw_set_transform(pos.round(),.23 if incoming else -.45*t)
	draw_rect(Rect2(-4,-4,36,100),Color("#101320"))
	draw_rect(Rect2(0,0,28,92),Color("#39465e"))
	draw_rect(Rect2(0,0,5,92),Color("#8194ab"))
	draw_rect(Rect2(-6,82,40,12),Color("#171c27"))
	for i in 7:
		draw_rect(Rect2(10,6+10*i,12,6),gold if incoming else Color("#151b26"))
	draw_set_transform(Vector2.ZERO)
