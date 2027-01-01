shader_type spatial;
// A puddle on market_acid_puddle.glb, or on a PlaneMesh, of any size, 1 cm above the floor.
// UV is the place on the mesh, from 0 to 1, and the outline follows it.
// The border and the bubbles are measured in metres, so a small puddle is not a shrunken large one.

#include "toy.gdshaderinc"

uniform vec2 body_tone;
uniform vec2 deep_tone;
uniform vec2 border_tone;
uniform float glow : hint_range(0.0, 2.0);
uniform float roughness_value : hint_range(0.0, 1.0);

const float BUBBLE_CELL = 0.42;

varying vec2 metres;
// flat: interpolation would shake the last bits, and the hash with them.
varying flat float seed;

void vertex() {
	metres = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xz;
	seed = dot(MODEL_MATRIX[3].xz, vec2(1.7, 2.3));
}

// The skin of a bubble that swells and pops, one in about half the cells of a grid.
float bubble(vec2 place) {
	vec2 cell = floor(place / BUBBLE_CELL);
	float chance = hash12(cell + seed);
	float life = fract(TIME * 0.22 + chance * 7.0);
	float radius = mix(0.02, 0.09, sqrt(life)) * step(0.45, chance);
	vec2 centre = (cell + 0.5 + 0.25 * vec2(sin(chance * 40.0), cos(chance * 40.0))) * BUBBLE_CELL;
	float inside = radius - distance(place, centre);
	return smoothstep(0.0, 0.012, inside) * mix(1.0, 0.35, smoothstep(0.014, 0.026, inside));
}

void fragment() {
	vec2 point = UV * 2.0 - 1.0;
	float angle = atan(point.y, point.x);
	float reach = max(length(point), 0.001);
	float wave = 0.08 * sin(angle * 3.0 + seed) + 0.05 * sin(angle * 5.0 - seed * 1.3)
		+ 0.012 * sin(angle * 4.0 + TIME * 0.9);
	// The waves meet in the middle, so they fade out before it.
	float outline = 0.84 + wave * smoothstep(0.1, 0.7, reach);
	float border = (outline - reach) * length(metres) / reach;
	if (border < 0.0) {
		discard;
	}
	vec3 col = mix(palette(body_tone), palette(deep_tone), smoothstep(0.12, 0.55, border));
	col = mix(palette(border_tone), col, smoothstep(0.045, 0.06, border));
	col = mix(col, palette(border_tone), bubble(metres));
	// The liquid stands above the floor, so its edge curves down.
	vec2 outward = metres / max(length(metres), 0.001) * smoothstep(0.12, 0.0, border);
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * vec3(outward.x, 0.0, outward.y));
	ALBEDO = col;
	EMISSION = col * glow;
	ROUGHNESS = roughness_value;
}
