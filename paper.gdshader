shader_type canvas_item;

void fragment() {
	vec2 p = floor(UV * vec2(1344.,796.));
	float grain = fract(sin(dot(p,vec2(12.9898,78.233))) * 43758.5453);
	float fold = abs(p.x - 717.);
	float edge = min(min(p.x,1344.-p.x),min(p.y,796.-p.y));
	float shade = 0.23 * exp(-fold/15.) + 0.12 * exp(-edge/8.);
	vec3 paper = vec3(0.956,0.895,0.757) + (grain-0.5)*0.043 - shade;
	COLOR *= vec4(paper,1.);
}
