// Places soul motes along their flight, for the shaders that draw them.
// Its transform holds start, end and time for a curve, or position, tail and heading if steered.

const float SHORTEST_TANGENT = 0.0001;

uniform float now;

struct Flight {
	bool steered;
	vec2 start;
	vec2 control;
	vec2 fixed_end;
	vec2 position;
	vec2 heading;
	vec2 trail_tail;
	float spawn_time;
	float seconds;
};

Flight read_flight(mat4 transform, vec4 custom) {
	Flight flight;

	flight.steered = custom.z > 0.5;
	flight.start = transform[0].xy;
	flight.control = custom.xy;
	flight.fixed_end = transform[1].xy;
	flight.spawn_time = transform[3].x;
	flight.seconds = transform[3].y;
	flight.position = transform[0].xy;
	flight.trail_tail = transform[1].xy;
	flight.heading = transform[3].xy;

	return flight;
}

float flight_progress(Flight flight) {
	return (now - flight.spawn_time) / flight.seconds;
}

// A cubic Bezier from the start to the end, bent by the control point.
// Both middle control points are the control point, so weights 3r²p and 3rp² combine into 3rp.
vec2 flight_point(Flight flight, float progress) {
	float remaining = 1.0 - progress;
	float start_weight = remaining * remaining * remaining;
	float control_weight = 3.0 * remaining * progress;
	float end_weight = progress * progress * progress;

	return start_weight * flight.start + control_weight * flight.control + end_weight * flight.fixed_end;
}

// The same curve's heading, from the rate each control point's weight changes at.
vec2 flight_direction(Flight flight, float progress) {
	float remaining = 1.0 - progress;
	float start_rate = -3.0 * remaining * remaining;
	float control_rate = 3.0 * (remaining - progress);
	float end_rate = 3.0 * progress * progress;
	vec2 tangent = start_rate * flight.start + control_rate * flight.control + end_rate * flight.fixed_end;

	return tangent / max(length(tangent), SHORTEST_TANGENT);
}

vec2 steered_direction(Flight flight) {
	vec2 trail_chord = flight.position - flight.trail_tail;
	float chord_length = length(trail_chord);

	if (chord_length <= SHORTEST_TANGENT) {
		return flight.heading;
	}

	return trail_chord / chord_length;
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
void place_quad(Flight flight, float size, inout vec2 vertex, inout vec4 colour) {
	if (flight.steered) {
		vertex = flight.position + vertex * size;

		return;
	}

	float progress = flight_progress(flight);

	if (is_in_flight(progress)) {
		vertex = flight_point(flight, progress) + vertex * size;
	} else {
		hide_vertex(vertex, colour);
	}
}
