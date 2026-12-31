// Draws each soul mote's additive halo on its quad in the mote field.
shader_type canvas_item;
render_mode skip_vertex_transform, blend_add;

#include "res://assets/shaders/soul_mote_flight.gdshaderinc"

// Width in pixels the halo draws at.
uniform float size = 32.0;

void vertex() {
	place_quad(read_flight(MODEL_MATRIX, INSTANCE_CUSTOM), size, VERTEX, COLOR);
}
