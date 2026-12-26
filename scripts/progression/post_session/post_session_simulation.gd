## Plays rallies out under the live rally rules, on data alone, for time the game was closed.

class_name PostSessionSimulation
extends RefCounted


## One ball's rally and when the ball next reaches a side of the court.
class Flight:
	extends RefCounted

	var rally: BallRally
	var arrival_seconds: float
	var is_heading_to_sam := true

	func _init(ball_rally: BallRally, seconds: float) -> void:
		rally = ball_rally
		arrival_seconds = seconds


var _config: PostSessionConfig
var _random: RandomNumberGenerator
var _has_partner: bool
var _flight_distance: float
var _cap_bonus: float
var _consolidation_bonus: float


func _init(
	config: PostSessionConfig,
	random: RandomNumberGenerator,
	has_partner: bool,
	flight_distance: float,
	cap_bonus: float,
	consolidation_bonus: float,
) -> void:
	_config = config
	_random = random
	_has_partner = has_partner
	_flight_distance = flight_distance
	_cap_bonus = cap_bonus
	_consolidation_bonus = consolidation_bonus


## Soul paid until Sam misses every ball, [param seconds] pass or [param hits_left] run out.
func play_out(rallies: Array[BallRally], seconds: float, hits_left: int) -> int:
	var flights: Array[Flight] = []

	for rally in rallies:
		flights.append(Flight.new(rally, _flight_seconds(rally)))

	var soul := 0

	while hits_left > 0 and not flights.is_empty():
		var flight: Flight = _next_to_arrive(flights)

		if flight.arrival_seconds > seconds:
			break

		var is_returned: bool = _is_returned(flight)

		if is_returned:
			soul += _hit(flight.rally)
			hits_left -= 1
		elif flight.is_heading_to_sam:
			flights.erase(flight)

		# A ball that gets past the partner comes back off the wall, so its rally goes on unhit.
		flight.is_heading_to_sam = not flight.is_heading_to_sam
		flight.arrival_seconds += _flight_seconds(flight.rally)

	return soul


func _next_to_arrive(flights: Array[Flight]) -> Flight:
	var next: Flight = flights[0]

	for flight in flights:
		if flight.arrival_seconds < next.arrival_seconds:
			next = flight

	return next


func _is_returned(flight: Flight) -> bool:
	if not flight.is_heading_to_sam and not _has_partner:
		return false

	return _random.randf() >= _config.miss_rate(flight.rally.pace.current_tier)


func _hit(rally: BallRally) -> int:
	if rally.hit(_cap_bonus):
		return rally.pay_out(_consolidation_bonus)

	return 0


func _flight_seconds(rally: BallRally) -> float:
	return _flight_distance / rally.pace.speed
