shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/soul_mote_flight.gdshaderinc"

// Width and height in pixels the quad draws at.
uniform float size = 16.0;

void vertex() {
	float progress = flight_progress(MODEL_MATRIX);

	if (is_in_flight(progress)) {
		VERTEX = flight_point(MODEL_MATRIX, progress) + VERTEX * size;
	} else {
		VERTEX = vec2(0.0);
		COLOR.a = 0.0;
	}
}
