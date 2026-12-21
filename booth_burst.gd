extends Node2D

func _draw():
	for y in range(-23,10):
		var radius:=maxf(0,9.0-absf(y+4)*.68)
		var edge:=floori(radius+2.0*sin(y*1.79)+1)
		if y< -8:edge=maxi(edge,1)
		if edge<1:continue
		for x in range(-edge,edge+1):
			var hot:=absf(x)+absf(y+3)*.35
			var shade:=Color("#ff5820") if hot>6 else Color("#ffb431") if hot>3.5 else Color("#fff9d6")
			draw_rect(Rect2(x,y,1,1),shade)
	for dot in [Vector2(-10,-13),Vector2(9,-17),Vector2(13,-6),Vector2(-6,-19)]:
		draw_rect(Rect2(dot,Vector2(2,2)),Color("#ffd265"))
