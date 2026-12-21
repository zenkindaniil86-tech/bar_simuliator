extends TextureRect
const X=[[124,124,122,129,126,113,110,110,113,128],[117,120,113,120,116,112,116,111,112,117],[119,114,118,115,115,101,107,104,103,119]]
const Y=[[5,8,6,0,0,6,1,0,0,4],[5,7,1,7,5,0,0,0,0,4],[6,7,4,0,7,2,1,0,0,7]]
func fit(target:TextureRect,skin:int,pose:=0):
	if not get_parent():
		texture=preload("res://assets/winter_cap.svg")
		expand_mode=TextureRect.EXPAND_IGNORE_SIZE
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		target.add_child(self)
	var ts:=target.texture.get_size()
	var image:=ts*minf(target.size.x/ts.x,target.size.y/ts.y)
	size=Vector2(image.x*0.343,image.y*0.181)
	position=(target.size-image)/2+image*Vector2(X[skin][pose]/256.0,Y[skin][pose]/320.0+0.082)-size*Vector2(0.39,0.82)
