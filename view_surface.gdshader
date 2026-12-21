shader_type spatial;
render_mode cull_disabled;
uniform vec3 tint:source_color;
uniform float metal;
uniform float rough;
uniform int finish;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
 float grit=fract(sin(dot(floor(p*95.),vec3(19.2,13.2,81.7)))*16432.)-.5;
 float value=1.+grit*.08;
 if(finish==1){
  float wood=p.y*68.+sin(p.z*7.)*1.6+p.x*24.+sin(p.x*11.+p.z*2.)*4.;
  value+=.074*sin(wood)+.062*sin(wood*2.35);
 }
 if(finish==3)value+=.12*sin(atan(p.z,p.x)*94.)+.15*grit;
 ALBEDO=tint*value;
 METALLIC=metal;
 ROUGHNESS=rough+grit*.07;
 if(finish==2){RIM=.12;RIM_TINT=.6;}
}
