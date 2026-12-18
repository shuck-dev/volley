shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/soul_mote_flight.gdshaderinc"

// Seconds of flight the trail reaches back over.
uniform float trail_seconds = 0.1;

// Width in pixels at the mote, tapering to nothing at the tail.
uniform float trail_width = 10.0;

// The strip mesh carries how far along the trail each vertex sits in x, and which side in y.
void vertex() {
	float progress = flight_progress(MODEL_MATRIX);

	if (is_in_flight(progress)) {
		float along = VERTEX.x;
		float span = trail_seconds / flight_seconds(MODEL_MATRIX);
		float point_progress = max(progress - span * (1.0 - along), 0.0);
		vec2 direction = flight_direction(MODEL_MATRIX, point_progress);
		vec2 normal = vec2(-direction.y, direction.x);
		float half_width = trail_width * 0.5 * along;

		VERTEX = flight_point(MODEL_MATRIX, point_progress) + normal * VERTEX.y * half_width;
		COLOR.a *= along;
	} else {
		hide_vertex(VERTEX, COLOR);
	}
}
