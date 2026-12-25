shader_type spatial;
// Glass for shop windows, bottles and screens: nearly clear in the middle,
// closed at the edges, with two diagonal streaks.
render_mode cull_disabled;

#include "toy.gdshaderinc"

uniform vec2 body_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec2 across;

void vertex() {
	// Metres on the screen plane, from the object's centre: the streaks slide over
	// the glass like a reflection when the camera moves, and have no seam on a curve.
	across = (MODELVIEW_MATRIX * vec4(VERTEX, 0.0)).xy;
}

float streak(float place, float from, float to) {
	return smoothstep(from, from + 0.02, place) * smoothstep(to, to - 0.02, place);
}

void fragment() {
	// Seen straight on, the product may round to more than 1, and pow() of less than
	// zero is no number: a black dot that the glow turns into a white stain.
	float edge = pow(max(1.0 - abs(dot(normalize(NORMAL), VIEW)), 0.0), 2.5);
	float place = fract((across.x + across.y) * 0.9 + 0.3);
	float shine = streak(place, 0.42, 0.62) + streak(place, 0.67, 0.72);
	vec3 col = palette(body_tone);
	ALBEDO = col;
	// A little of its own light, so that it is still seen in the cold storage.
	EMISSION = col * (0.12 * shine + 0.15 * edge);
	ALPHA = clamp(0.2 + 0.22 * shine + 0.6 * edge, 0.0, 1.0);
	ROUGHNESS = roughness_value;
}
