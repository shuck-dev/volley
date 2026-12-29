// Draws pixel art at any size, keeping each art pixel flat and softening only the edges between them.
shader_type canvas_item;

void fragment() {
	vec2 art_position = UV / TEXTURE_PIXEL_SIZE;
	vec2 art_pixels_per_screen_pixel = max(fwidth(art_position), vec2(0.0001));
	vec2 nearest_edge = floor(art_position + 0.5);

	// Only the screen pixel crossing an edge blends, so the rest of each art pixel samples its centre.
	vec2 edge_blend = clamp((art_position - nearest_edge) / art_pixels_per_screen_pixel, -0.5, 0.5);
	vec2 sharp_uv = (nearest_edge + edge_blend) * TEXTURE_PIXEL_SIZE;

	// The original UV picks the mipmap, as the sharpened one jumps between art pixels.
	COLOR = textureGrad(TEXTURE, sharp_uv, dFdx(UV), dFdy(UV));
}
