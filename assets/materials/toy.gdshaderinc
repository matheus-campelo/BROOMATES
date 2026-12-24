// What the toy shaders share.

uniform sampler2D palette_atlas : source_color, filter_linear, repeat_disable;

// A tone of the atlas, by its point (docs/ART_DIRECTION.md section 2).
// Level 0 on purpose: the smallest mipmaps mix a tone with its neighbours.
vec3 palette(vec2 point) {
	return textureLod(palette_atlas, point, 0.0).rgb;
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
