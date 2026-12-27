shader_type spatial;
// The chart on the glass of the Star Map: the home star, four others, and the way to
// each. The one picked is lit, with its dashes on the move. In metres from the middle.
render_mode unshaded, shadows_disabled;

#include "toy.gdshaderinc"

const float DASH_M = 0.07;
const int STARS = 4;

uniform vec2 size_m = vec2(1.98, 1.28);
uniform vec2 home;
uniform vec2 stars[STARS];
uniform vec3 tones[STARS] : source_color;
uniform vec3 night : source_color;
uniform vec3 cream : source_color;
uniform int picked = 0;
// 1 while the group can still choose, 0 once it is on its way.
uniform float is_open = 1.0;

float disc(float away, float radius, float pixel) {
	return 1.0 - smoothstep(radius - pixel, radius + pixel, away);
}

// Four points, with sides that curve in.
float spark(vec2 at, float radius, float pixel) {
	vec2 arm = sqrt(abs(at) / radius);
	return disc(arm.x + arm.y, 1.0, pixel / radius);
}

void fragment() {
	vec2 at = (UV - 0.5) * vec2(size_m.x, -size_m.y);
	// Of the smooth place, not of each distance, which jumps from one cell to the next.
	float pixel = fwidth(at.y);
	vec3 col = night * (1.25 - 0.9 * length(at));
	vec2 grid = abs(fract(at / 0.16) - 0.5) * 0.16;
	col += cream * 0.035 * (1.0 - smoothstep(0.0, 0.004, 0.08 - max(grid.x, grid.y)));
	vec2 cell = floor(at / 0.11);
	vec2 spot = (cell + 0.2 + 0.6 * vec2(hash12(cell), hash12(cell + 7.0))) * 0.11;
	float twinkle = 0.6 + 0.4 * sin(TIME * 1.4 + 40.0 * hash12(cell + 3.0));
	col += cream * 0.5 * twinkle * step(0.55, hash12(cell + 11.0)) * disc(distance(at, spot), 0.004, pixel);
	for (int star = 0; star < STARS; star++) {
		bool lit = star == picked;
		float strength = lit ? 1.0 : mix(0.16, 0.5, is_open);
		vec2 way = stars[star] - home;
		float along = clamp(dot(at - home, way) / dot(way, way), 0.0, 1.0) * length(way);
		float aside = distance(at, home + normalize(way) * along);
		float dash = step(0.42, fract((along - (lit ? TIME * 0.12 : 0.0)) / DASH_M));
		float ends = step(0.1, along) * step(along, length(way) - 0.1);
		col = mix(col, tones[star], disc(aside, lit ? 0.011 : 0.006, pixel) * dash * ends * strength);
		vec2 off = at - stars[star];
		float pulse = fract(TIME * 0.55);
		float ring = disc(abs(length(off) - mix(0.05, 0.13, pulse)), 0.005, pixel) * (1.0 - pulse);
		col = mix(col, tones[star], lit ? ring : 0.0);
		col += tones[star] * (lit ? 0.4 : 0.1) * strength * exp(-length(off) * 22.0);
		col = mix(col, tones[star], spark(off, lit ? 0.1 : 0.068, pixel) * strength);
		col = mix(col, cream, lit ? disc(length(off), 0.018, pixel) : 0.0);
	}
	col = mix(col, cream, spark(at - home, 0.085, pixel));
	col *= 0.93 + 0.07 * step(0.5, fract(at.y / 0.016));
	ALBEDO = col;
}
