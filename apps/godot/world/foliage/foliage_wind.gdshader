// Foliage of the street trees swaying in the wind: the whole crown leans with slow gusts and the leaves flutter.
// Vertices move more the higher they stand above crown_base, so the trunk and the lower branches stay still.
// The leaf cards cut their outline from the alpha of the texture, hardened by its slope on screen so distant leaves keep
// their mass, and let some sunlight through; both faces of a card are lit by the normal of the crown. leaf_gain makes up
// for the light that a real crown scatters between its leaves, so the crowns in the shade are not black.
shader_type spatial;
render_mode cull_disabled;

uniform sampler2D albedo_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 albedo : source_color = vec4(1.0);
uniform float roughness : hint_range(0.0, 1.0) = 0.9;
uniform vec2 wind_direction = vec2(0.7, 0.7);
uniform float sway = 0.14;
uniform float flutter = 0.035;
uniform float crown_base = 2.0;
uniform float crown_span = 5.0;
uniform bool cut_out = false;
uniform float light_through : hint_range(0.0, 1.0) = 0.0;
uniform float leaf_gain = 1.5;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float weight = clamp((world.y - crown_base) / crown_span, 0.0, 1.0);
	float phase = world.x * 0.21 + world.z * 0.17;
	float gust = sin(TIME * 0.9 + phase) * 0.6 + sin(TIME * 2.1 + phase * 1.3) * 0.4;
	vec3 offset = vec3(wind_direction.x, 0.0, wind_direction.y) * gust * sway * weight;
	offset += vec3(sin(TIME * 5.3 + world.x * 2.1 + world.y * 1.7), 0.5 * sin(TIME * 4.7 + world.z * 1.9),
			cos(TIME * 4.1 + world.z * 2.3)) * flutter * weight;
	VERTEX += (inverse(MODEL_MATRIX) * vec4(offset, 0.0)).xyz;
}

void fragment() {
	vec4 leaf = texture(albedo_texture, UV);
	if (cut_out) {
		float mip = log2(max(length(dFdx(UV)), length(dFdy(UV))) * float(textureSize(albedo_texture, 0).x));
		float outline = leaf.a * (1.0 + max(mip, 0.0) * 0.25);
		if (outline < 0.5) {
			discard;
		}
		if (!FRONT_FACING) {
			NORMAL = -NORMAL;
		}
		BACKLIGHT = leaf.rgb * light_through;
	}
	ALBEDO = albedo.rgb * leaf.rgb * COLOR.rgb * (cut_out ? leaf_gain : 1.0);
	ROUGHNESS = roughness;
	SPECULAR = 0.25;
}
