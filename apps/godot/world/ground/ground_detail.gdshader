// Streets and sidewalks seen up close and far away from a single small texture: a very large and a very small repetition
// of it hide the tiling and add grain, and its brightness is read as height to tilt the normal, so the sun picks out the
// joints and the gravel without a normal map to download. The relief fades with the distance.
// Under the rain it darkens and shines, see WetGround.
shader_type spatial;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.85;
uniform float relief = 0.018;
uniform float relief_distance = 14.0;
uniform float mean_brightness = 0.2;
// How much water lies on the ground, from 0 to 1.
uniform float wetness = 0.0;
// Colour of the overcast sky that a wet ground mirrors, instead of the blue under the horizon of the sky itself.
uniform vec3 sky_tint = vec3(0.5, 0.54, 0.58);

float height_at(vec2 uv) {
	return dot(texture(albedo_texture, uv).rgb, vec3(0.333));
}

void fragment() {
	vec3 base = texture(albedo_texture, UV).rgb;
	float large = height_at(UV * 0.13 + vec2(0.37, 0.11)) / mean_brightness;
	float small = height_at(UV.yx * 5.3) / mean_brightness;
	float near = 1.0 - smoothstep(0.35 * relief_distance, relief_distance, length(VERTEX));
	ALBEDO = albedo.rgb * COLOR.rgb * base * mix(0.72, 1.28, clamp(large * 0.5, 0.0, 1.0))
			* mix(1.0, clamp(small, 0.6, 1.4), 0.55 * near);
	ROUGHNESS = clamp(roughness - (1.0 - clamp(large, 0.0, 1.0)) * 0.35, 0.3, 1.0);
	SPECULAR = 0.4;
	if (near > 0.0) {
		float here = dot(base, vec3(0.333)) + small * mean_brightness * 0.5;
		vec2 dx = dFdx(UV);
		vec2 dy = dFdy(UV);
		float rise_x = height_at(UV + dx) + height_at((UV + dx).yx * 5.3) * 0.5 - here;
		float rise_y = height_at(UV + dy) + height_at((UV + dy).yx * 5.3) * 0.5 - here;
		vec3 along_x = dFdx(VERTEX);
		vec3 along_y = dFdy(VERTEX);
		vec3 side_x = cross(along_y, NORMAL);
		vec3 side_y = cross(NORMAL, along_x);
		float area = dot(along_x, side_x);
		vec3 slope = sign(area) * (rise_x * side_x + rise_y * side_y);
		NORMAL = normalize(abs(area) * NORMAL - relief * near * slope);
	}
	if (wetness > 0.0) {
		ALBEDO *= mix(1.0, 0.6, wetness);
		ROUGHNESS = mix(ROUGHNESS, 0.45, wetness);
		RADIANCE = vec4(sky_tint, 0.8 * wetness);
	}
}
