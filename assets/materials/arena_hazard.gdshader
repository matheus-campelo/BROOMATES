shader_type spatial;
// Borda do abismo: faixa zebrada coral/creme gasta (perigo legivel de
// longe e no voo), por posicao de mundo.
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 coral : source_color = vec4(0.86, 0.33, 0.22, 1.0);
uniform vec4 cream : source_color = vec4(0.93, 0.86, 0.72, 1.0);
uniform float roughness_value : hint_range(0.0, 1.0) = 0.86;

varying vec3 world_pos;

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float stripe = step(0.5, fract((world_pos.x + world_pos.z) / 0.7));
	vec3 col = mix(cream.rgb, coral.rgb, stripe);
	col *= 0.92 + 0.10 * hash12(floor(world_pos.xz * 4.0));
	ALBEDO = col;
	ROUGHNESS = roughness_value;
	METALLIC = 0.0;
	SPECULAR = 0.32;
}
