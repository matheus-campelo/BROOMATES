shader_type spatial;
// Borda do abismo: faixa zebrada coral/creme gasta (perigo legivel de
// longe e no voo), por posicao de mundo.
render_mode diffuse_burley, specular_schlick_ggx;

#include "toy.gdshaderinc"

uniform vec2 coral_tone;
uniform vec2 cream_tone;
uniform float roughness_value : hint_range(0.0, 1.0);

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float stripe = step(0.5, fract((world_pos.x + world_pos.z) / 0.7));
	vec3 col = mix(palette(cream_tone), palette(coral_tone), stripe);
	col *= 0.92 + 0.10 * hash12(floor(world_pos.xz * 4.0));
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
