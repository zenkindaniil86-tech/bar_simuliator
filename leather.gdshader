shader_type canvas_item;
float hash(vec2 p){return fract(sin(dot(p,vec2(23.37,91.35)))*43758.5);}
void fragment(){
 vec2 p=UV*vec2(1020.,742.);
 vec2 d=min(p,vec2(1020.,742.)-p);
 float edge=min(d.x,d.y);
 vec3 hide=vec3(.39,.19,.096)+.13*hash(floor(p))+.065*hash(floor(p/3.));
 hide*=.52+.48*sin(clamp(edge/20.,0.,1.)*3.14);
 if(abs(edge-10.)<1.&&mod(max(d.x,d.y),10.)<6.)hide=vec3(.83,.57,.34);
 COLOR*=vec4(hide,1.);
}
