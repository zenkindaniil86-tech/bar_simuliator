extends Control
var t=0.
func _process(dt):
	t+=dt
	queue_redraw()

func _draw():
	var ink=Color("#130d0ad9")
	var cream=Color("#fff0cc")
	var gold=Color("#ebab61")
	draw_rect(Rect2(535,100,480,500),ink)
	draw_line(Vector2(535,100),Vector2(1015,100),gold,3)
	draw_string(ThemeDB.fallback_font,Vector2(560,170),"С Новым годом!",HORIZONTAL_ALIGNMENT_CENTER,430,39,cream)
	draw_multiline_string(ThemeDB.fallback_font,Vector2(568,242),"«Все двадцать пять! Спасибо,\nчто добрался сквозь метель».",HORIZONTAL_ALIGNMENT_CENTER,414,23,-1,cream)
	draw_string(ThemeDB.fallback_font,Vector2(560,354),"Дед Мороз   ·   1 января",HORIZONTAL_ALIGNMENT_CENTER,430,20,gold)
	draw_line(Vector2(600,411),Vector2(950,411),Color("#854433"),1)
	var credits=["ДОСТАВКА ЗАВЕРШЕНА","Новогодний бар","Бармены","Тимофей   ·   Дмитрий   ·   Паша","Защитник праздника — ты","Спасибо за игру!"]
	draw_string(ThemeDB.fallback_font,Vector2(545,512),credits[mini(5,int(t/2.5))],HORIZONTAL_ALIGNMENT_CENTER,460,24,cream)

