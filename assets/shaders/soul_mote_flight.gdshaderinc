// Each soul mote's flight rides its instance data, which read_flight unpacks in one place.
// The transform holds single precision: start and end in columns 0 and 1, times in column 3.
// The half-float custom data holds what a pixel of error cannot show: the control point,
// and whether the flight ends on the catcher's location this frame instead of its fixed end.

const float SHORTEST_TANGENT = 0.0001;

uniform float now;
uniform vec2 catcher_position;

struct Flight {
	vec2 start;
	vec2 control;
	vec2 end;
	float spawn_time;
	float seconds;
};

Flight read_flight(mat4 transform, vec4 custom) {
	bool follows_catcher = custom.z > 0.5;

	Flight flight;
	flight.start = transform[0].xy;
	flight.end = follows_catcher ? catcher_position : transform[1].xy;
	flight.control = custom.xy;
	flight.spawn_time = transform[3].x;
	flight.seconds = transform[3].y;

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

	return start_weight * flight.start + control_weight * flight.control + end_weight * flight.end;
}

// The same curve's heading, from the rate each control point's weight changes at.
vec2 flight_direction(Flight flight, float progress) {
	float remaining = 1.0 - progress;
	float start_rate = -3.0 * remaining * remaining;
	float control_rate = 3.0 * (remaining - progress);
	float end_rate = 3.0 * progress * progress;
	vec2 tangent = start_rate * flight.start + control_rate * flight.control + end_rate * flight.end;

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
void place_quad(Flight flight, float size, inout vec2 vertex, inout vec4 colour) {
	float progress = flight_progress(flight);

	if (is_in_flight(progress)) {
		vertex = flight_point(flight, progress) + vertex * size;
	} else {
		hide_vertex(vertex, colour);
	}
}
