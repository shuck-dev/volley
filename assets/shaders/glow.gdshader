// Lights its own surface around a point, such as the knob's sparks.
shader_type canvas_item;

uniform vec2 light_position;
uniform float light_radius = 55.0;
uniform float light_energy = 0.0;
uniform vec3 light_colour : source_color = vec3(1.0, 0.74, 0.36);
uniform float light_lift = 0.4;

varying vec2 world_position;

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	float falloff = 1.0 - smoothstep(0.0, light_radius, distance(world_position, light_position));
	float amount = clamp(light_energy * falloff, 0.0, 1.0);
	vec3 lit = min(COLOR.rgb * light_colour + light_colour * light_lift, vec3(1.0));
	COLOR.rgb = mix(COLOR.rgb, lit, amount);
}
