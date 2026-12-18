// Each soul mote's flight rides its instance transform, read back through MODEL_MATRIX.
// Column 0 holds its start, column 1 its drift point, column 3 its spawn time and flight time.

uniform float now;
uniform vec2 catcher_position;

float flight_progress(mat4 flight) {
	return (now - flight[3].x) / flight[3].y;
}

// A cubic curve from the start, bowing out through the drift point, ending on the catcher as it is now.
vec2 flight_point(mat4 flight, float progress) {
	float rest = 1.0 - progress;

	return rest * rest * rest * flight[0].xy
		+ 3.0 * rest * progress * flight[1].xy
		+ progress * progress * progress * catcher_position;
}

vec2 flight_direction(mat4 flight, float progress) {
	float rest = 1.0 - progress;
	vec2 tangent = -3.0 * rest * rest * flight[0].xy
		+ 3.0 * (1.0 - 2.0 * progress) * flight[1].xy
		+ 3.0 * progress * progress * catcher_position;

	return tangent / max(length(tangent), 0.0001);
}

bool is_in_flight(float progress) {
	return progress >= 0.0 && progress < 1.0;
}
