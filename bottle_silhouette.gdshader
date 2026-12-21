shader_type spatial;
render_mode cull_disabled;

uniform sampler2D bottles : source_color, filter_linear_mipmap;

void fragment() {
	vec4 sample_color = texture(bottles, UV);
	float low_channel = min(sample_color.r, min(sample_color.g, sample_color.b));
	float high_channel = max(sample_color.r, max(sample_color.g, sample_color.b));
	if (sample_color.a < 0.81 || (low_channel > 0.65 && high_channel - low_channel < 0.11)) {
		discard;
	}
	ALBEDO = sample_color.rgb * vec3(0.54, 0.47, 0.38);
	ROUGHNESS = 0.61;
}
