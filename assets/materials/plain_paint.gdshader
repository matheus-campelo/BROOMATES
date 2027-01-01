shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

// Draws pieces that look different in one call (MeshMerge). Each point of the mesh brings:
// COLOR.rgb  its color, in sRGB, times the tone of the palette at UV, if UV is on it
// COLOR.a    1 for no glow, 0 for the strongest, in the color of the point
// UV2        how rough it is and how much of a metal
// Lit as the materials it stands for: a shader that names no light mode has no highlight.
// Both sides, because the models have open shells.
// power is of each mesh: without any, what glows is as dark as the rest (Blackout).
// soot too: a piece of loot that is worth nothing is all burnt, and glows no more (LootWear).

#include "toy.gdshaderinc"

const float MOST_GLOW = 4.0;
const vec3 BURNT = vec3(0.34, 0.31, 0.32);

instance uniform float power : hint_range(0.0, 1.0) = 1.0;
instance uniform float soot : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	COLOR.rgb = mix(COLOR.rgb / 12.92, pow((COLOR.rgb + 0.055) / 1.055, vec3(2.4)),
			step(0.04045, COLOR.rgb));
}

void fragment() {
	vec3 tone = COLOR.rgb;
	if (UV.x >= 0.0) {
		tone *= palette(UV);
	}
	tone *= mix(vec3(1.0), BURNT, soot);
	ALBEDO = tone;
	ROUGHNESS = UV2.x;
	METALLIC = UV2.y;
	EMISSION = tone * (1.0 - COLOR.a) * MOST_GLOW * power * (1.0 - soot);
}
