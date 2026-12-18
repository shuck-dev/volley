// Each soul mote's flight rides its instance transform, read back through MODEL_MATRIX.
// Column 0 holds its start, column 1 its drift point, column 3 its spawn time and flight time.

const float SHORTEST_TANGENT = 0.0001;

uniform float now;
uniform vec2 catcher_position;

float flight_progress(mat4 flight) {
	return (now - flight[3].x) / flight[3].y;
}

// A cubic from the start, bowing out through the drift point, to the catcher's location this frame.
vec2 flight_point(mat4 flight, float progress) {
	float remaining = 1.0 - progress;

	return remaining * remaining * remaining * flight[0].xy
		+ 3.0 * remaining * progress * flight[1].xy
		+ progress * progress * progress * catcher_position;
}

vec2 flight_direction(mat4 flight, float progress) {
	float remaining = 1.0 - progress;
	vec2 tangent = -3.0 * remaining * remaining * flight[0].xy
		+ 3.0 * (1.0 - 2.0 * progress) * flight[1].xy
		+ 3.0 * progress * progress * catcher_position;

	return tangent / max(length(tangent), SHORTEST_TANGENT);
}

bool is_in_flight(float progress) {
	return progress >= 0.0 && progress < 1.0;
}

// Collapses a vertex to an invisible point, for a mote not yet released or already landed.
void hide_vertex(inout vec2 vertex, inout vec4 colour) {
	vertex = vec2(0.0);
	colour.a = 0.0;
}

// Centres a quad corner on the mote at a given width, or hides it when the mote is not flying.
void place_quad(mat4 flight, float size, inout vec2 vertex, inout vec4 colour) {
	float progress = flight_progress(flight);

	if (is_in_flight(progress)) {
		vertex = flight_point(flight, progress) + vertex * size;
	} else {
		hide_vertex(vertex, colour);
	}
}
