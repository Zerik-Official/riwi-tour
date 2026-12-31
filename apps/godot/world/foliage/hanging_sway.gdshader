// Strands of a hanging plant swinging in a draught: still at the rim of the basket and wider towards their tips.
// Neighbouring strands swing out of step, and the lower part follows the upper one with some delay.
shader_type spatial;
render_mode cull_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.8;
// Height of the rim of the basket and length of the longest strand, in the axes of the model.
uniform float rim = -0.62;
uniform float strand_length = 0.85;
uniform float sway = 0.07;
uniform float flutter = 0.006;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float fall = clamp((rim - VERTEX.y) / strand_length, 0.0, 1.0);
	float phase = world.x * 1.7 + world.z * 2.3 - fall * 1.4;
	float weight = fall * (0.4 + 0.6 * fall);
	float swing = sin(TIME * 1.25 + phase) * 0.7 + sin(TIME * 2.3 + phase * 1.6) * 0.3;
	float drift = cos(TIME * 1.05 + phase * 1.2);
	VERTEX.x += (swing * sway + sin(TIME * 5.0 + world.y * 19.0) * flutter) * weight;
	VERTEX.z += (drift * sway * 0.6 + cos(TIME * 4.3 + world.y * 23.0) * flutter) * weight;
	VERTEX.y += abs(swing) * sway * 0.15 * weight;
}

void fragment() {
	ALBEDO = albedo.rgb;
	ROUGHNESS = roughness;
	SPECULAR = 0.25;
	if (!FRONT_FACING) {
		NORMAL = -NORMAL;
	}
}
