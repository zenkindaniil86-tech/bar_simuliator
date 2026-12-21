shader_type canvas_item;

uniform float rhythm = 0.0;
uniform vec2 left_eye = vec2(0.42, 0.193);
uniform vec2 right_eye = vec2(0.53, 0.181);
uniform float eye_width = 0.034;
uniform float eye_height = 0.014;
uniform float blink = 0.0;
uniform float breath = 0.0;
uniform vec2 mouth_center = vec2(0.5, 0.25);
uniform float speech = 0.0;

void vertex() {
	float shoulders = exp(-pow((UV.y - 0.51) / 0.22, 2.0));
	VERTEX.y -= breath * (0.7 + shoulders * 2.7);
	VERTEX.x += shoulders * sin(rhythm) * (UV.x - 0.5) * 2.0;
}

vec2 close_eye(vec2 uv, vec2 eye, float amount) {
	vec2 d = (uv - eye) / vec2(eye_width, eye_height);
	float mask = (1.0 - smoothstep(0.54, 1.15, abs(d.x))) *
		(1.0 - smoothstep(0.46, 1.75, abs(d.y)));
	uv.y -= eye_height * amount * mask * max(0.58, 1.0 - abs(d.y) * 0.33);
	return uv;
}

void fragment() {
	vec2 uv = close_eye(UV, left_eye, blink);
	uv = close_eye(uv, right_eye, blink);
	vec2 mouth_distance = (uv - mouth_center) / vec2(0.066, 0.02);
	float mouth_weight = exp(-dot(mouth_distance, mouth_distance) * 1.7);
	uv.y -= clamp(mouth_distance.y, 0.0, 1.0) * mouth_weight * speech * 0.016;
	COLOR = texture(TEXTURE, uv);
}
