shader_type spatial;

uniform sampler2D logo : source_color, filter_linear_mipmap, repeat_disable;
uniform bool has_logo = false;
uniform float logo_aspect = 1.0;
uniform float slot_aspect = 1.0;
uniform float padding : hint_range(0.0, 0.4) = 0.06;
uniform vec4 panel_color : source_color = vec4(0.94, 0.95, 0.98, 1.0);
uniform float emission_strength : hint_range(0.0, 2.0) = 0.3;
uniform float panel_roughness : hint_range(0.0, 1.0) = 0.7;

void fragment() {
	vec3 albedo = panel_color.rgb;
	vec3 glow = vec3(0.0);
	if (has_logo) {
		vec2 fit = vec2(min(1.0, logo_aspect / slot_aspect), min(1.0, slot_aspect / logo_aspect));
		vec2 logo_uv = (UV - 0.5) / (fit * (1.0 - 2.0 * padding)) + 0.5;
		vec2 inside = step(vec2(0.0), logo_uv) * step(logo_uv, vec2(1.0));
		vec4 texel = texture(logo, clamp(logo_uv, 0.0, 1.0));
		float coverage = texel.a * inside.x * inside.y;
		albedo = mix(albedo, texel.rgb, coverage);
		glow = texel.rgb * coverage * emission_strength;
	}
	ALBEDO = albedo;
	EMISSION = glow;
	ROUGHNESS = panel_roughness;
}
