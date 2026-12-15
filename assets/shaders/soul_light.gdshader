// Soul's light: a tight halo and a wide one in soul's colour, turning white-hot toward each stroke's centre.
shader_type canvas_item;
render_mode blend_add;

uniform vec4 soul_colour : source_color = vec4(1.0);
uniform float texel_scale = 1.0;
uniform float tight_radius = 2.0;
uniform float tight_strength = 1.6;
uniform float wide_radius = 7.0;
uniform float wide_strength = 0.9;
uniform float brightness = 1.0;
uniform float white_from = 0.3;
uniform float white_at = 0.75;
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.1;
uniform float shimmer_speed = 2.0;
uniform float shimmer_spacing = 0.08;

const int TIGHT_TAPS = 4;
const int WIDE_TAPS = 8;

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE * texel_scale;
	float tight = 0.0;
	float tight_total = 0.0;
	float wide = 0.0;
	float wide_total = 0.0;

	// The built-in TEXTURE cannot be passed to a function, so each blur is its own loop.
	for (int column = -TIGHT_TAPS; column <= TIGHT_TAPS; column++) {
		for (int row = -TIGHT_TAPS; row <= TIGHT_TAPS; row++) {
			vec2 offset = vec2(float(column), float(row)) / float(TIGHT_TAPS);
			float weight = exp(-dot(offset, offset) * 2.0);

			tight += texture(TEXTURE, UV + offset * tight_radius * texel).a * weight;
			tight_total += weight;
		}
	}

	// The wide halo spreads far past a thin stroke, so it samples densely enough not to band.
	for (int column = -WIDE_TAPS; column <= WIDE_TAPS; column++) {
		for (int row = -WIDE_TAPS; row <= WIDE_TAPS; row++) {
			vec2 offset = vec2(float(column), float(row)) / float(WIDE_TAPS);
			float weight = exp(-dot(offset, offset) * 2.0);

			wide += texture(TEXTURE, UV + offset * wide_radius * texel).a * weight;
			wide_total += weight;
		}
	}

	tight /= tight_total;
	wide /= wide_total;

	float halo = tight * tight_strength + wide * wide_strength;
	float shimmer = 1.0 + shimmer_strength * sin(TIME * shimmer_speed + FRAGCOORD.x * shimmer_spacing);

	float whiteness = smoothstep(white_from, white_at, tight);

	COLOR.rgb = mix(soul_colour.rgb, vec3(1.0), whiteness) * halo * brightness * shimmer;
	COLOR.a = 1.0;
}
