// Positions and times ride the single-precision transform, which read_flight unpacks.
// The half-float custom data holds only what a pixel of error cannot show.

const float SHORTEST_TANGENT = 0.0001;
const float SHORTEST_HOMING_SPAN = 0.0001;

uniform float now;
uniform vec2 catcher_position;

struct Flight {
	vec2 start;
	vec2 control;
	vec2 fixed_end;
	bool follows_catcher;
	float drift_share;
	float spawn_time;
	float seconds;
};

Flight read_flight(mat4 transform, vec4 custom) {
	bool follows_catcher = custom.z > 0.5;

	Flight flight;
	flight.start = transform[0].xy;
	flight.fixed_end = transform[1].xy;
	flight.follows_catcher = follows_catcher;
	flight.control = custom.xy;
	flight.drift_share = custom.w;
	flight.spawn_time = transform[3].x;
	flight.seconds = transform[3].y;

	return flight;
}

float flight_progress(Flight flight) {
	return (now - flight.spawn_time) / flight.seconds;
}

// A flight that follows the catcher ends at its control point while it drifts.
// It then homes on the catcher over the rest of its flight.
vec2 flight_end(Flight flight, float progress) {
	if (!flight.follows_catcher) {
		return flight.fixed_end;
	}

	float homing_span = max(1.0 - flight.drift_share, SHORTEST_HOMING_SPAN);
	float homing_progress = clamp((progress - flight.drift_share) / homing_span, 0.0, 1.0);

	return mix(flight.control, catcher_position, smoothstep(0.0, 1.0, homing_progress));
}

// A cubic Bezier from the start to the end, bent by the control point.
// Both middle control points are the control point, so weights 3r²p and 3rp² combine into 3rp.
vec2 flight_point(Flight flight, float progress) {
	float remaining = 1.0 - progress;
	float start_weight = remaining * remaining * remaining;
	float control_weight = 3.0 * remaining * progress;
	float end_weight = progress * progress * progress;

	vec2 end = flight_end(flight, progress);

	return start_weight * flight.start + control_weight * flight.control + end_weight * end;
}

// The same curve's heading, from the rate each control point's weight changes at.
vec2 flight_direction(Flight flight, float progress) {
	float remaining = 1.0 - progress;
	float start_rate = -3.0 * remaining * remaining;
	float control_rate = 3.0 * (remaining - progress);
	float end_rate = 3.0 * progress * progress;
	vec2 end = flight_end(flight, progress);
	vec2 tangent = start_rate * flight.start + control_rate * flight.control + end_rate * end;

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
