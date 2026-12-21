shader_type canvas_item;
uniform bool rear=false;

// Keep the grip and ribbed cuff intact. Extend only the coat past the sprite edges.
void fragment() {
	vec2 p = UV / TEXTURE_PIXEL_SIZE;
	vec4 original = texture(TEXTURE, UV);
	float end = max(smoothstep(683.0,738.0,p.x),smoothstep(878.0,939.0,p.y));
	float thumb = smoothstep(239.,254.,p.y + max(0.,172.-p.x)*0.89);
	float palm = smoothstep(286.,310.,p.x + max(0.,p.y-95.)*.17);
	float front = max(thumb,palm);
	if (rear) {
		COLOR=vec4(original.rgb*.75,original.a*(1.-front));
	} else if (end > 0.0) {
		float along = dot(p - vec2(739.,607.),vec2(.62,.785));
		float across = dot(p - vec2(739.,607.),vec2(.785,-.62));
		float folds = sin(along*.034)*4.0+sin(along*.072)*2.0;
		float width = 444.0+0.12*along;
		float mask = (1.0-smoothstep(-2.,1.,across-folds-.052*along))
			* smoothstep(-1.,2.,across+width-folds);
		vec2 repeat_uv = abs(mod(p-vec2(736.,934.),vec2(360.,272.))-vec2(180.,136.));
		vec2 sample_at = vec2(556.,798.)+repeat_uv;
		vec3 cloth = texture(TEXTURE,sample_at*TEXTURE_PIXEL_SIZE).rgb;
		float depth = clamp(-across/width,0.,1.);
		float shade = .62+.42*sin(depth*3.14+.6)+.06*sin(along*.047+depth*4.);
		COLOR = mix(original,vec4(cloth*shade,mask),end);
	} else {
		COLOR = vec4(original.rgb,original.a*front);
	}
}
