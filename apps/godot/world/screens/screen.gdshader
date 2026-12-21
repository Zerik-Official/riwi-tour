shader_type spatial;
render_mode cull_back;

uniform sampler2D content : source_color, filter_linear_mipmap, repeat_disable;
uniform vec2 content_size = vec2(16.0, 9.0);
uniform float screen_aspect = 1.8;
uniform bool contain = false;
uniform float power : hint_range(0.0, 1.0) = 1.0;
uniform float emission_energy : hint_range(0.0, 4.0) = 1.2;

void fragment() {
	float content_aspect = content_size.x / max(content_size.y, 1.0);
	vec2 scale = vec2(1.0);
	float ratio = screen_aspect / content_aspect;
	if (contain) {
		if (ratio > 1.0) { scale.x = ratio; } else { scale.y = 1.0 / ratio; }
	} else {
		if (ratio > 1.0) { scale.y = 1.0 / ratio; } else { scale.x = ratio; }
	}
	vec2 uv = (UV - 0.5) * scale + 0.5;
	float inside = step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	vec3 picture = texture(content, clamp(uv, 0.0, 1.0)).rgb * inside;
	ALBEDO = vec3(0.015, 0.016, 0.02) * (1.0 - power);
	ROUGHNESS = mix(0.2, 0.6, power);
	SPECULAR = mix(0.7, 0.2, power);
	EMISSION = picture * power * emission_energy;
}
