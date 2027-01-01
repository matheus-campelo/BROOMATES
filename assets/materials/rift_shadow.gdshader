shader_type spatial;
render_mode diffuse_burley, specular_disabled, cull_disabled;

// The Rift Shadow, as the one mesh MeshMerge makes of it (what each point brings: plain_paint).
// A dark that takes no light, with a violet edge so that it is read against the night. Its
// limbs stream away from the core and crumble at the ends. A torch on it (lit) washes it out,
// eats more of it and puts out its core, but never its eyes: nothing kills it.
// Opaque on purpose: what crumbles is cut, so it costs one call and needs neither glow nor fog.

#include "toy.gdshaderinc"

const float MOST_GLOW = 4.0;
// Below it, what does not glow: between two points its share comes out as almost zero.
const float GLOWS_FROM = 0.01;
// In the model's own metres, before the scene makes it bigger.
const float EYES_FROM_Y = 1.78;
const float STILL_TO = 0.45;
const float TIPS_AT = 1.25;

instance uniform float lit : hint_range(0.0, 1.0) = 0.0;

uniform vec3 core;
uniform vec2 edge_tone;
uniform vec2 pale_tone;
uniform float roughness_value : hint_range(0.0, 1.0);
uniform float stream_m;
uniform float edge_light;

varying vec3 place;
varying float reach;

float noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	vec2 low = cell.xy + cell.z * vec2(37.0, 17.0);
	vec2 high = low + vec2(37.0, 17.0);
	vec4 near_side = vec4(hash12(low), hash12(low + vec2(1.0, 0.0)), hash12(low + vec2(0.0, 1.0)), hash12(low + 1.0));
	vec4 far_side = vec4(hash12(high), hash12(high + vec2(1.0, 0.0)), hash12(high + vec2(0.0, 1.0)), hash12(high + 1.0));
	vec4 side = mix(near_side, far_side, f.z);
	return mix(mix(side.x, side.y, f.x), mix(side.z, side.w, f.x), f.y);
}

void vertex() {
	COLOR.rgb = to_linear(COLOR.rgb);
	place = VERTEX;
	// What glows holds still: the eyes and the core are what one aims a torch at.
	reach = smoothstep(STILL_TO, TIPS_AT, distance(VERTEX, core)) * step(1.0 - GLOWS_FROM, COLOR.a);
	vec3 wave = vec3(
			sin(TIME * 1.7 + VERTEX.y * 3.1 + VERTEX.z * 2.0),
			0.7 * sin(TIME * 1.3 + VERTEX.x * 3.7),
			sin(TIME * 2.1 + VERTEX.x * 2.3 + VERTEX.y * 1.9));
	VERTEX += wave * stream_m * reach * reach;
}

void fragment() {
	float glow = 1.0 - COLOR.a;
	bool glows = glow > GLOWS_FROM;
	vec3 tone = COLOR.rgb * palette(UV);
	vec3 edge = palette(edge_tone);
	// Squared, it keeps its violet: AgX fades a bright pale tone to white.
	edge *= edge;
	// By direction and distance, so that it flows out of the core. Time may only move the
	// distance: along each point's own direction, it would stretch the grain more every second.
	float far_m = distance(place, core);
	vec3 flow = vec3((place.xy - core.xy) / far_m * 9.0, far_m * 9.0 - TIME * 1.4);
	float grain = 0.65 * noise(flow) + 0.35 * noise(flow * 2.7);
	float eaten = smoothstep(0.45, 1.0, reach) * 0.62 + lit * (0.16 + 0.30 * reach);
	float left = grain - eaten;
	if (!glows && left < 0.0) {
		discard;
	}
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	float ember = (1.0 - smoothstep(0.0, 0.10, left)) * step(0.001, eaten);
	// Cracks that open and close on what is near the core.
	float crack = 1.0 - smoothstep(0.0, 0.035, abs(noise(place * 5.0 + vec3(0.0, TIME * 0.25, 0.0)) - 0.5));
	crack *= (1.0 - reach) * (0.55 + 0.45 * sin(TIME * 2.4));
	float beat = mix(0.85 + 0.25 * sin(TIME * 2.4) - 0.55 * lit, 1.0, step(EYES_FROM_Y, place.y));

	ALBEDO = mix(tone * 0.45, palette(pale_tone), lit * 0.35);
	ROUGHNESS = roughness_value;
	EMISSION = glows ? tone * glow * MOST_GLOW * beat
			: edge * edge_light * (rim * (1.0 - 0.5 * lit) + ember + crack * (1.0 - lit));
}
