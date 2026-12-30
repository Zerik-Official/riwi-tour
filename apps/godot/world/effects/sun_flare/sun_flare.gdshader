// Glare of the sun as an eye or a good lens sees it: a blinding centre whose light spreads all around, many fine uneven
// rays, a faint coloured halo, and a few small, soft and round reflections on the other side of the picture.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec2 sun_position = vec2(0.5);
uniform float aspect = 1.7778;
uniform float visibility = 0.0;
uniform vec3 sun_color = vec3(1.0, 0.95, 0.86);

float hash(float n) {
	return fract(sin(n * 127.1) * 43758.5453);
}

// Noise around a circle, that closes on itself after `count` steps.
float around(float turn, float count, float seed) {
	float p = turn * count;
	float cell = floor(p);
	float f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(hash(mod(cell, count) + seed), hash(mod(cell + 1.0, count) + seed), f);
}

float rays(vec2 p, float r) {
	float turn = atan(p.y, p.x) / TAU + 0.5;
	float drift = (sun_position.x + sun_position.y) * 1.5;
	float broad = pow(mix(around(turn, 23.0, 3.0), around(turn, 23.0, 57.0), 0.5 + 0.5 * sin(drift)), 3.0);
	float fine = pow(mix(around(turn, 140.0, 11.0), around(turn, 140.0, 91.0), 0.5 + 0.5 * cos(drift * 1.7)), 2.0);
	float reach = 0.05 + 0.16 * broad;
	return exp(-r / reach) * (0.35 + 0.65 * fine) * smoothstep(0.0, 0.03, r);
}

vec3 halo(float r) {
	vec3 rings = vec3(0.150, 0.136, 0.124);
	return exp(-pow((vec3(r) - rings) / 0.012, vec3(2.0)));
}

vec3 reflection(vec2 uv, float along, float radius, vec3 tint) {
	vec2 centre = mix(sun_position, vec2(0.5), along);
	float d = length((uv - centre) * vec2(aspect, 1.0)) / radius;
	return tint * (exp(-d * d * 2.0) + 0.3 * smoothstep(1.35, 0.6, d));
}

void fragment() {
	vec2 p = (UV - sun_position) * vec2(aspect, 1.0);
	float r = length(p);
	float veil = 0.00055 / (r * r + 0.00045) + 0.012 / (r + 0.06);
	vec3 light = sun_color * (veil + 0.55 * rays(p, r)) + halo(r) * 0.022;
	light += reflection(UV, 1.55, 0.016, vec3(0.05, 0.13, 0.09));
	light += reflection(UV, 1.95, 0.035, vec3(0.05, 0.06, 0.1));
	light += reflection(UV, 2.35, 0.07, vec3(0.035, 0.025, 0.02));
	light += (hash(dot(UV, vec2(913.7, 271.3))) - 0.5) / 255.0;
	COLOR = vec4(max(light, vec3(0.0)) * visibility, 1.0);
}
