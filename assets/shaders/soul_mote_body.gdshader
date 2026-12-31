// Draws each soul mote's body on its quad in the mote field.
shader_type canvas_item;
render_mode skip_vertex_transform;

#include "res://assets/shaders/soul_mote_flight.gdshaderinc"

// Width in pixels the body draws at.
uniform float size = 15.36;

void vertex() {
	place_quad(read_flight(MODEL_MATRIX, INSTANCE_CUSTOM), size, VERTEX, COLOR);
}
