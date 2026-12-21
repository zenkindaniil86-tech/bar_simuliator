shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

uniform sampler2D courtyard : source_color, filter_linear_mipmap;
uniform vec2 parallax = vec2(0.0);
uniform bool narrow_pane = false;

vec2 hash2(vec2 cell) {
	vec2 dot_products = vec2(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)));
	return fract(sin(dot_products) * 43758.5453);
}

float snow_layer(vec2 uv, vec2 density, vec2 drift, float radius) {
	vec2 grid = uv * density + drift;
	vec2 id = floor(grid);
	vec2 flake = 0.18 + hash2(id) * 0.64;
	flake.x += sin(TIME * 1.3 + flake.y * 19.0) * 0.105;
	vec2 d = fract(grid) - flake;
	d.y *= 0.73;
	float snow = 1.0 - smoothstep(radius * 0.58, radius, length(d));
	return snow * (0.32 + hash2(id + vec2(19.0, 7.0)).x * 0.68);
}

float mist(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
	return mix(mix(hash2(i).x, hash2(i + vec2(1,0)).x, f.x),
		mix(hash2(i + vec2(0,1)).x, hash2(i + vec2(1,1)).x, f.x), f.y);
}

void fragment() {
	vec2 frame = narrow_pane ? UV * vec2(0.55,0.67) + vec2(0.355,0.165) : UV * 0.94 + 0.03;
	vec2 yard = frame - parallax * 0.026;
	float gust = sin(TIME * 0.86) * 0.65 + sin(TIME * 1.79) * 0.35;
	float branches = (1.0 - smoothstep(0.22,0.49,yard.x)) * (1.0 - smoothstep(0.29,0.67,yard.y));
	vec2 sway = vec2(gust * 0.005, sin(TIME * 1.7 + yard.x * 13.0) * 0.002);
	vec3 art = texture(courtyard, yard + branches * (sway + parallax * 0.015)).rgb;
	vec3 night = art * vec3(0.61, 0.72, 0.83);
	float glow = smoothstep(0.04,0.18,art.r - art.b) * smoothstep(0.65,0.72,yard.x);
	night *= 1.0 + glow * (0.18 + 0.15 * sin(TIME * 1.6 + yard.x * 44.0) + 0.06 * gust);

	float rise = 0.43 - yard.y;
	float center = 0.838 - 0.073 * smoothstep(0.0,0.27,rise) + sin(rise * 28.0 - TIME * 1.6) * max(rise,0.0) * 0.085;
	float plume = (yard.x - center) / (0.011 + max(rise,0.0) * 0.21);
	float smoke = exp(-plume * plume) * smoothstep(0.0,0.034,rise) * (1.0 - smoothstep(0.14,0.33,rise));
	vec2 flow = vec2(plume * 1.2, rise * 19.0 - TIME * 1.25);
	night += vec3(0.10,0.13,0.16) * smoke * (mist(flow) + 0.35 * mist(flow * 2.3));
	float powder = mist(yard * vec2(5,32) - vec2(TIME * 0.72, gust * 0.28));
	night += vec3(0.04,0.06,0.09) * smoothstep(0.3,0.95,powder) * (1.0 - smoothstep(0.01,0.16,abs(yard.y - 0.77)));
	float soft_wind = sin(TIME * 0.38) * 0.52 + gust * 0.42;
	float snow = snow_layer(yard, vec2(23.0, 16.0), vec2(-TIME * 1.14 + soft_wind, -TIME * 2.7), 0.042) * 0.24;
	snow += snow_layer(yard + parallax * 0.014, vec2(14.0, 10.0), vec2(-TIME * 1.65 + soft_wind, -TIME * 3.4), 0.045) * 0.38;
	snow += snow_layer(frame, vec2(9.0, 7.0), vec2(-TIME * 1.98 + soft_wind, -TIME * 4.7), 0.041) * 0.56;
	float cold_edges = pow(abs(UV.x - 0.5) * 2.0, 6.0) + pow(abs(UV.y - 0.5) * 2.0, 7.0);
	float reflection = exp(-pow(abs(UV.x + UV.y * 0.3 - 0.73) * 47.0, 2.0)) * 0.05;
	ALBEDO = night + snow * vec3(0.71, 0.83, 1.0) + cold_edges * vec3(0.013, 0.023, 0.032) + reflection;
}
