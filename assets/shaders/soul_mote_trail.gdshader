// Draws each soul mote's additive trail on a strip mesh in the mote field.
shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/soul_mote_flight.gdshaderinc"

// Seconds of flight the trail reaches back over.
uniform float trail_seconds = 0.1;

// Width in pixels at the mote, tapering to nothing at the tail.
uniform float trail_width = 10.0;

// The strip mesh carries how far along the trail each vertex sits in x, and which side in y.
void vertex() {
	Flight flight = read_flight(MODEL_MATRIX, INSTANCE_CUSTOM);
	float along = VERTEX.x;
	float half_width = trail_width * 0.5 * along;

	if (flight.steered) {
		vec2 direction = steered_direction(flight);
		vec2 normal = vec2(-direction.y, direction.x);

		VERTEX = mix(flight.trail_tail, flight.position, along) + normal * VERTEX.y * half_width;
		COLOR.a *= along;
	} else {
		float progress = flight_progress(flight);

		if (is_in_flight(progress)) {
			float span = trail_seconds / flight.seconds;
			float point_progress = max(progress - span * (1.0 - along), 0.0);
			vec2 direction = flight_direction(flight, point_progress);
			vec2 normal = vec2(-direction.y, direction.x);

			VERTEX = flight_point(flight, point_progress) + normal * VERTEX.y * half_width;
			COLOR.a *= along;
		} else {
			hide_vertex(VERTEX, COLOR);
		}
	}
}
