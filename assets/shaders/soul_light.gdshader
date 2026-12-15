// Soul's light: added onto what lies beneath, with a slow shimmer running along the strokes.
shader_type canvas_item;
render_mode blend_add;

uniform float shimmer_strength : hint_range(0.0, 1.0) = 0.15;
uniform float shimmer_speed = 2.0;
uniform float shimmer_spacing = 0.08;

void fragment() {
	float shimmer = 1.0 + shimmer_strength * sin(TIME * shimmer_speed + FRAGCOORD.x * shimmer_spacing);
	COLOR.rgb *= shimmer;
}
