// Streak of rain that faces the camera, thins out towards its ends, fades near the camera and is not drawn under the roofs of the campus.
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;

const int ROOFS = 2;

uniform vec4 streak_color : source_color = vec4(0.78, 0.86, 1.0, 0.42);
// Distances where a streak starts to show and where it shows whole.
uniform vec2 fade_near = vec2(0.4, 2.5);
// Roofed parts seen from above, as the smallest x and z and the largest x and z.
uniform vec4 roofs[ROOFS];

void vertex() {
	vec3 place = MODEL_MATRIX[3].xyz;
	for (int i = 0; i < ROOFS; i++) {
		if (all(greaterThan(place.xz, roofs[i].xy)) && all(lessThan(place.xz, roofs[i].zw))) {
			VERTEX = vec3(0.0);
		}
	}
	mat4 facing = mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = VIEW_MATRIX * facing;
}

void fragment() {
	ALBEDO = streak_color.rgb;
	float body = (1.0 - pow(abs(UV.x * 2.0 - 1.0), 2.0)) * smoothstep(0.0, 0.7, UV.y) * smoothstep(1.0, 0.94, UV.y);
	ALPHA = streak_color.a * body * smoothstep(fade_near.x, fade_near.y, length(VERTEX));
}
