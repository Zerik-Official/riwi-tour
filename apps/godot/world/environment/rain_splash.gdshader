// Drop breaking on the ground: a ring that opens on it and a few droplets that jump. Every instance repeats its life in
// turns, one after the other; RainSplashes moves it to a new place at the start of each one.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never, skip_vertex_transform;

const int DROPLETS = 5;

uniform vec4 splash_color : source_color = vec4(0.8, 0.88, 1.0, 0.6);
// Position in the turn of the first instance, from 0 to 1.
uniform float turn = 0.0;
uniform float instances = 1.0;
uniform vec2 fade_far = vec2(7.0, 13.0);

// Age, seed and whether it is the crown, in one varying: some phones do not have room for three.
varying vec3 drop;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.5453);
}

void vertex() {
	float age = fract(turn - float(INSTANCE_ID) / instances + 1.0);
	vec3 place = MODEL_MATRIX[3].xyz;
	float seed = hash(place.x * 13.7 + place.z * 7.1);
	float is_crown = COLOR.r;
	drop = vec3(age, seed, is_crown);
	vec3 right = normalize(vec3(INV_VIEW_MATRIX[0].x, 0.0, INV_VIEW_MATRIX[0].z));
	vec3 crown = place + right * VERTEX.x + vec3(0.0, VERTEX.y, 0.0);
	vec3 ring = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX = (VIEW_MATRIX * vec4(mix(ring, crown, is_crown), 1.0)).xyz;
	if (length(MODEL_MATRIX[0].xyz) < 0.01) {
		VERTEX = vec3(0.0);
	}
}

void fragment() {
	float age = drop.x;
	float seed = drop.y;
	float shape = 0.0;
	if (drop.z > 0.5) {
		vec2 p = vec2(UV.x - 0.5, 1.0 - UV.y);
		for (int i = 0; i < DROPLETS; i++) {
			float side = hash(seed * 31.0 + float(i)) - 0.5;
			float jump = 0.45 + 0.5 * hash(seed * 17.0 + float(i) * 3.0);
			vec2 droplet = vec2(side * 0.85 * age, 4.0 * jump * age * (1.0 - age));
			shape = max(shape, smoothstep(0.085, 0.03, length(p - droplet)));
		}
		shape *= 1.0 - age * age;
	} else {
		float reach = length(UV - vec2(0.5)) * 2.0;
		shape = smoothstep(0.16, 0.0, abs(reach - sqrt(age) * 0.85)) * (1.0 - age) * 0.32;
	}
	ALBEDO = splash_color.rgb;
	ALPHA = splash_color.a * shape * (1.0 - smoothstep(fade_far.x, fade_far.y, length(VERTEX)));
}
