// Soul's light: a white core with a tight halo and a wide one round it in soul's colour, as neon glows.
shader_type canvas_item;
render_mode blend_add;

uniform vec4 soul_colour : source_color = vec4(1.0);
uniform float texel_scale = 1.0;
uniform float tight_radius = 2.0;
uniform float tight_strength = 1.6;
uniform float wide_radius = 7.0;
uniform float wide_strength = 0.9;
uniform float brightness = 1.0;
uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.1;
uniform float shimmer_speed = 2.0;
uniform float shimmer_spacing = 0.08;

const int TAPS = 5;

void fragment() {
	vec2 texel = TEXTURE_PIXEL_SIZE * texel_scale;
	float core = texture(TEXTURE, UV).a;
	float tight = 0.0;
	float wide = 0.0;
	float total = 0.0;
	float spread = float(TAPS) * 0.5;

	// The built-in TEXTURE cannot be passed to a function, so both blurs share this loop.
	for (int column = -TAPS; column <= TAPS; column++) {
		for (int row = -TAPS; row <= TAPS; row++) {
			vec2 offset = vec2(float(column), float(row));
			float weight = exp(-dot(offset, offset) / (2.0 * spread * spread));
			vec2 tap_offset = offset / float(TAPS) * texel;

			tight += texture(TEXTURE, UV + tap_offset * tight_radius).a * weight;
			wide += texture(TEXTURE, UV + tap_offset * wide_radius).a * weight;
			total += weight;
		}
	}

	float halo = (tight * tight_strength + wide * wide_strength) / total;
	float shimmer = 1.0 + shimmer_strength * sin(TIME * shimmer_speed + FRAGCOORD.x * shimmer_spacing);

	COLOR.rgb = (soul_colour.rgb * halo + vec3(core)) * brightness * shimmer;
	COLOR.a = 1.0;
}
