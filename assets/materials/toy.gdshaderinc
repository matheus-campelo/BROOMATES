// What the toy shaders share.

uniform sampler2D palette_atlas : source_color, filter_linear, repeat_disable;

// A tone of the atlas, by its point (docs/ART_DIRECTION.md section 2).
// Level 0 on purpose: the smallest mipmaps mix a tone with its neighbours.
vec3 palette(vec2 point) {
	return textureLod(palette_atlas, point, 0.0).rgb;
}

// What a mesh brings in COLOR is in sRGB, and the light is added up in linear.
vec3 to_linear(vec3 srgb) {
	return mix(srgb / 12.92, pow((srgb + 0.055) / 1.055, vec3(2.4)), step(0.04045, srgb));
}

float hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
