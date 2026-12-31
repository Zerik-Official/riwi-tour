shader_type spatial;
render_mode blend_mix, depth_draw_never, shadows_disabled;

// Prints a logo on the wall behind it. The white of the paper is taken out of the picture, so a logo that comes in a
// white box looks the same as one with a transparent background, and a white logo is printed in dark ink.

uniform sampler2D logo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool has_logo = false;
uniform bool is_light = false;
uniform float logo_aspect = 1.0;
uniform float slot_aspect = 1.0;
uniform float padding : hint_range(0.0, 0.4) = 0.04;
uniform vec3 ink : source_color = vec3(0.17, 0.17, 0.2);

const float PAPER = 0.04;

void fragment() {
	vec2 fit = vec2(min(1.0, logo_aspect / slot_aspect), min(1.0, slot_aspect / logo_aspect));
	vec2 logo_uv = (UV - 0.5) / (fit * (1.0 - 2.0 * padding)) + 0.5;
	vec2 inside = step(vec2(0.0), logo_uv) * step(logo_uv, vec2(1.0));
	vec4 texel = texture(logo, clamp(logo_uv, 0.0, 1.0));
	float coverage = has_logo ? texel.a * inside.x * inside.y : 0.0;
	vec3 color = ink;
	if (!is_light) {
		float amount = 1.0 - min(texel.r, min(texel.g, texel.b));
		color = clamp((texel.rgb - (1.0 - amount)) / max(amount, 0.001), 0.0, 1.0);
		coverage *= smoothstep(PAPER, PAPER * 3.0, amount) * amount;
	}
	ALBEDO = color;
	ALPHA = coverage;
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
