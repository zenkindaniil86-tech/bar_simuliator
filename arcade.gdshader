shader_type spatial;
render_mode unshaded;
uniform sampler2D picture : source_color, filter_nearest;
void fragment(){
 vec2 p=UV*2.-1.;
 vec2 uv=UV+0.009*p*dot(p,p);
 float mask=step(max(abs(uv.x-.5),abs(uv.y-.5)),.5);
 ALBEDO=texture(picture,uv).rgb*mask*(1.17-.16*dot(p,p))*(.91+.09*sin(uv.y*753.98));
}
