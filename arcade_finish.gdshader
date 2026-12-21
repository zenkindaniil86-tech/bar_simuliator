shader_type canvas_item;
varying vec2 local_pos;
void vertex(){
	local_pos=VERTEX;
}
void fragment(){
	vec2 p=local_pos;
	float grain=fract(sin(dot(floor(p*1.6),vec2(12.98,78.23)))*43758.54);
	float shine=pow(.5+.5*sin(p.x*.054-p.y*.011),5.);
	float wood=step(COLOR.b,COLOR.r);
	float veins=sin(p.y*1.9+sin(p.x*.067)*1.8+p.x*.15);
	COLOR.rgb*=.71+.27*grain+.21*sin(p.y*.13)+.18*veins*wood;
	COLOR.rgb+=shine*mix(vec3(.12,.14,.16),vec3(.11,.06,.02),wood);
}
