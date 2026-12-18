// Each soul mote's flight rides its instance transform, read back through MODEL_MATRIX.
// These accessors are the one place that knows which column holds what.

const float SHORTEST_TANGENT = 0.0001;

uniform float now;
uniform vec2 catcher_position;

vec2 flight_start(mat4 flight) {
	return flight[0].xy;
}

vec2 flight_drift(mat4 flight) {
	return flight[1].xy;
}

float flight_spawn_time(mat4 flight) {
	return flight[3].x;
}

float flight_seconds(mat4 flight) {
	return flight[3].y;
}

float flight_progress(mat4 flight) {
	return (now - flight_spawn_time(flight)) / flight_seconds(flight);
}

// A cubic Bezier from the start to the catcher's location this frame, bent by the drift point.
// Both middle control points are the drift point, so their weights 3r²p and 3rp² combine into 3rp.
vec2 flight_point(mat4 flight, float progress) {
	float remaining = 1.0 - progress;
	float start_weight = remaining * remaining * remaining;
	float drift_weight = 3.0 * remaining * progress;
	float catcher_weight = progress * progress * progress;

	return start_weight * flight_start(flight)
		+ drift_weight * flight_drift(flight)
		+ catcher_weight * catcher_position;
}

// The same curve's heading, from the rate each control point's weight changes at.
vec2 flight_direction(mat4 flight, float progress) {
	float remaining = 1.0 - progress;
	float start_rate = -3.0 * remaining * remaining;
	float drift_rate = 3.0 * (remaining - progress);
	float catcher_rate = 3.0 * progress * progress;
	vec2 tangent = start_rate * flight_start(flight)
		+ drift_rate * flight_drift(flight)
		+ catcher_rate * catcher_position;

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
