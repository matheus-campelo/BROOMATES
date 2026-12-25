shader_type spatial;
// What the camera behind the glass sees, in the shape of an arch, with two streaks of
// light across it. From far away, only the streaks over the colour of the sky.
render_mode unshaded, shadows_disabled;

uniform sampler2D seen : filter_linear, repeat_disable;
uniform bool is_on = false;
uniform vec2 size_m = vec2(0.94, 1.74);
uniform vec3 far_low : source_color;
uniform vec3 far_high : source_color;

void fragment() {
	vec2 at = (UV - 0.5) * vec2(size_m.x, -size_m.y);
	float radius = size_m.x * 0.5;
	vec2 over = vec2(at.x, max(at.y - (size_m.y * 0.5 - radius), 0.0));
	if (length(over) > radius) {
		discard;
	}
	// The camera looks back at whoever looks, so its left is their right.
	vec3 col = is_on ? texture(seen, vec2(1.0 - UV.x, UV.y)).rgb
			: mix(far_low, far_high, 1.0 - UV.y);
	float across = at.x * 0.8 + at.y;
	float streaks = smoothstep(0.0, 0.03, across - 0.3) * (1.0 - smoothstep(0.17, 0.2, across - 0.3))
			+ smoothstep(0.0, 0.02, across - 0.56) * (1.0 - smoothstep(0.05, 0.07, across - 0.56));
	ALBEDO = col * vec3(0.95, 0.98, 1.0) + 0.05 * streaks;
}
