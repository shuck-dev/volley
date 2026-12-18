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
		float span = trail_seconds / MODEL_MATRIX[3].y;
		float point_progress = max(progress - span * (1.0 - along), 0.0);
		vec2 direction = flight_direction(MODEL_MATRIX, point_progress);
		vec2 normal = vec2(-direction.y, direction.x);

		VERTEX = flight_point(MODEL_MATRIX, point_progress) + normal * VERTEX.y * trail_width * 0.5 * along;
		COLOR.a *= along;
	} else {
		VERTEX = vec2(0.0);
		COLOR.a = 0.0;
	}
}
