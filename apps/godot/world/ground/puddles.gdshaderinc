// Water of the puddles, laid over the streets as one sheet that only shows where the ground is hollow. It darkens what lies
// under it, mirrors the sky and opens rings where the drops fall. With MIRROR it also mirrors what is on the screen, for
// which it follows the reflected ray over the depth of the picture.

#ifdef MIRROR
uniform sampler2D screen_picture : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D screen_depth : hint_depth_texture, filter_nearest, repeat_disable;
const int STEPS = 22;
#endif

// How much water lies on the ground, and how heavy the rain is, both from 0 to 1.
uniform float wetness = 0.0;
uniform float rain = 0.0;
uniform vec3 sky_tint = vec3(0.5, 0.54, 0.58);
uniform vec2 fade_far = vec2(30.0, 44.0);
uniform float ripple_distance = 14.0;

const float RIPPLE_RATE = 1.5;

varying vec3 world_place;

vec3 hash3(vec2 cell) {
	vec3 q = vec3(dot(cell, vec2(127.1, 311.7)), dot(cell, vec2(269.5, 183.3)), dot(cell, vec2(419.2, 371.9)));
	return fract(sin(q) * 43758.5453);
}

float smooth_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash3(cell).x, hash3(cell + vec2(1.0, 0.0)).x, f.x),
			mix(hash3(cell + vec2(0.0, 1.0)).x, hash3(cell + vec2(1.0, 1.0)).x, f.x), f.y);
}

// Slope of the rings that the drops open, one drop per cell and turn.
vec2 ripples(vec2 p, float seed) {
	vec2 cell = floor(p);
	float turn = TIME * RIPPLE_RATE + hash3(cell + seed).z;
	vec3 drop = hash3(cell + seed + floor(turn) * 7.31);
	float age = fract(turn);
	vec2 away = p - cell - (0.3 + 0.4 * drop.xy);
	float reach = length(away);
	float front = age * 0.3;
	float ring = sin((reach - front) * 90.0) * smoothstep(0.075, 0.0, abs(reach - front)) * (1.0 - age);
	return away / max(reach, 0.001) * ring * step(drop.z, rain);
}

#ifdef MIRROR
vec3 view_at(vec2 uv, mat4 from_clip) {
	vec4 point = from_clip * vec4(vec3(uv, textureLod(screen_depth, uv, 0.0).r) * 2.0 - 1.0, 1.0);
	return point.xyz / point.w;
}

vec3 mirrored(vec3 start, vec3 ray, mat4 to_clip, mat4 from_clip) {
	float reach = 0.25;
	float last = 0.0;
	vec2 uv = vec2(0.5, 1.0);
	for (int i = 0; i < STEPS; i++) {
		vec4 clip = to_clip * vec4(start + ray * reach, 1.0);
		uv = clip.xy / clip.w * 0.5 + 0.5;
		if (clip.w <= 0.0 || any(lessThan(uv, vec2(0.0))) || any(greaterThan(uv, vec2(1.0)))) {
			break;
		}
		float behind = view_at(uv, from_clip).z - (start.z + ray.z * reach);
		if (behind > 0.0 && behind < (reach - last) * 1.5 + 0.3) {
			for (int j = 0; j < 5; j++) {
				float middle = (last + reach) * 0.5;
				vec4 tried = to_clip * vec4(start + ray * middle, 1.0);
				uv = tried.xy / tried.w * 0.5 + 0.5;
				if (view_at(uv, from_clip).z > start.z + ray.z * middle) {
					reach = middle;
				} else {
					last = middle;
				}
			}
			break;
		}
		last = reach;
		reach *= 1.32;
	}
	vec2 edge = smoothstep(vec2(0.0), vec2(0.06), uv) * smoothstep(vec2(1.0), vec2(0.88), uv);
	return mix(sky_tint, textureLod(screen_picture, clamp(uv, 0.0, 1.0), 0.0).rgb, edge.x * edge.y);
}
#endif

void vertex() {
	world_place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 place = world_place.xz;
	float away = length(VERTEX);
	float hollow = smooth_noise(place * 0.3) * 0.6 + smooth_noise(place * 0.9 + 17.0) * 0.28
			+ smooth_noise(place * 4.0) * 0.12;
	float level = mix(1.0, 0.56, wetness);
	float puddle = smoothstep(level, level + 0.035, hollow) * (1.0 - smoothstep(fade_far.x, fade_far.y, away));
	if (puddle < 0.004) {
		discard;
	}
	vec2 slope = vec2(0.0);
	float close = 1.0 - smoothstep(0.4 * ripple_distance, ripple_distance, away);
	if (rain > 0.0 && close > 0.0) {
		slope = (ripples(place * 3.2, 0.0) + ripples(place * 4.7 + 0.5, 31.0)) * 0.16 * close;
	}
	vec3 water = normalize((VIEW_MATRIX * vec4(slope.x, 1.0, slope.y, 0.0)).xyz);
	vec3 sight = normalize(VERTEX);
	float mirror = mix(0.2, 1.0, pow(1.0 - clamp(dot(-sight, water), 0.0, 1.0), 2.6));
	vec3 picture = sky_tint;
#ifdef MIRROR
	picture = mirrored(VERTEX, reflect(sight, water), PROJECTION_MATRIX, INV_PROJECTION_MATRIX);
#endif
	float cover = 1.0 - 0.5 * (1.0 - mirror);
	ALBEDO = picture * mirror / cover;
	ALPHA = cover * puddle;
}
