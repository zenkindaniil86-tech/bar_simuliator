shader_type canvas_item;
uniform vec2 extent;
void fragment(){
	vec2 p = (UV - vec2(0.5)) * extent;
	float r = length(p);
	float edge = extent.y * 0.455;
	float rim = smoothstep(edge - 1.0, edge + 1.0, r);
	vec4 ink = vec4(0.018,0.023,0.033,1.0);
	vec4 glass = vec4(0.01,0.035,0.05,0.38*smoothstep(edge*0.69,edge,r));
	COLOR = mix(glass,ink,rim);
	if(abs(r-edge-5.0)<1.4) COLOR=vec4(0.32,0.33,0.34,1.);
	float axis=min(abs(p.x),abs(p.y));
	if (r<edge && r>5.0 && axis < (r>edge*0.6 ? 3.2 : 1.1)) COLOR=ink;
	if (r<edge*0.59 && axis<6. && abs(mod(r+18.,36.)-18.)<1.) COLOR=ink;
	if (r<2.8) COLOR=vec4(1.,0.38,0.17,1.);
}
