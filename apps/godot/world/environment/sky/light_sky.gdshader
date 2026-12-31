// Light sky for the medium and low tiers: a gradient with the sun, clouds and stars on a sphere around the camera. It is
// drawn after the solid objects, so it costs only the pixels where the sky shows, and it needs no radiance map.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

const float CLOUD_GAIN = 1.9;

uniform sampler2D noise : filter_linear_mipmap, repeat_enable;
uniform vec3 top_color : source_color = vec3(0.3, 0.52, 0.85);
uniform vec3 horizon_color : source_color = vec3(0.66, 0.79, 0.93);
uniform vec3 ground_color : source_color = vec3(0.32, 0.36, 0.42);
uniform vec3 sun_color : source_color = vec3(1.0, 0.98, 0.94);
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
// How much of the sky the clouds cover and how bright they are, from 0 to 1.
uniform float cloud_cover = 0.35;
uniform float cloud_light = 1.0;
uniform float stars = 0.0;
// Offset of the clouds. The game moves it, so it never grows enough to lose precision on phones.
uniform vec2 drift = vec2(0.0);

varying vec3 direction;

void vertex() {
	direction = VERTEX;
	POSITION = PROJECTION_MATRIX * vec4(mat3(VIEW_MATRIX) * VERTEX, 1.0);
	POSITION.z = CLIP_SPACE_FAR * POSITION.w;
}

void fragment() {
	vec3 ray = normalize(direction);
	float height = max(ray.y, 0.0);
	vec3 color = mix(horizon_color, top_color, 1.0 - pow(1.0 - height, 3.5));
	color = mix(color, ground_color, smoothstep(0.0, -0.12, ray.y));
	float near_sun = max(dot(ray, to_sun), 0.0);
	float above = smoothstep(0.0, 0.03, ray.y);
	color += sun_color * pow(near_sun, 24.0) * 0.22 * above;
	vec2 plane = ray.xz / (height + 0.22);
	if (stars > 0.01) {
		vec2 cell = plane * 26.0;
		vec2 id = mod(floor(cell), 64.0);
		vec3 chance = fract(vec3(id.xyx) * vec3(0.1031, 0.1030, 0.0973));
		chance = fract(chance + dot(chance, chance.yzx + 33.33));
		float far = length(fract(cell) - 0.25 - chance.xy * 0.5);
		color += vec3(smoothstep(0.09, 0.02, far) * step(0.82, chance.z) * (0.3 + 0.7 * chance.x)) * stars * above;
	}
	float shape = texture(noise, plane * 0.16 + drift).r * 0.65 + texture(noise, plane * 0.47 + drift * 2.3).r * 0.35;
	float edge = 1.0 - cloud_cover;
	float cloud = smoothstep(edge * 0.72, edge * 0.72 + 0.24, shape) * smoothstep(0.02, 0.22, ray.y);
	color += sun_color * smoothstep(0.9993, 0.9997, near_sun) * 2.0 * above * (1.0 - cloud);
	// Brighter than white, because the tone mapping darkens the picture.
	vec3 lit = mix(horizon_color, vec3(1.0), 0.8) * cloud_light * CLOUD_GAIN;
	vec3 cloud_color = mix(lit, lit * 0.7, smoothstep(0.6, 1.0, shape)) + sun_color * pow(near_sun, 8.0) * 0.15 * cloud_light;
	ALBEDO = mix(color, cloud_color, cloud * 0.9);
	ALPHA = 1.0;
}
