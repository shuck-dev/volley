## The hopper's shape: how many tubes stand in its row and where each ball sits.
## It also says how wide the chassis must be to carry them.

class_name HopperLayout
extends RefCounted

## The drawn radius of a loaded ball, in pixels.
const BALL_RADIUS: float = 10.0

## The chassis art's drawn width, and where its two ends meet the bay that stretches.
const BODY_WIDTH: float = 80.0
const BODY_HEIGHT: float = 112.0
const BODY_TOP: float = -BODY_HEIGHT
const BODY_MIDDLE_LEFT: float = 34.0
const BODY_MIDDLE_RIGHT: float = 46.0

## The dial cap and the serve mouth on the art, from its top left corner.
const DIAL_CAP_IN_BODY: Vector2 = Vector2(67.0, 90.0)
const SERVE_MOUTH_IN_BODY: Vector2 = Vector2(1.5, 83.0)

## How many balls the hopper holds in all.
var capacity: int = 3

## How many balls stack in one tube.
var balls_per_tube: int = 3

## The width one tube takes in the row, in pixels.
var tube_width: float = 28.0

## The centre of the row's foot, where the tubes stand on the deck.
var foot: Vector2 = Vector2.ZERO


## How many tubes the capacity needs, with a part-filled last tube counting as one.
func tube_count() -> int:
	return ceili(float(capacity) / balls_per_tube)


## The width of the row of tubes, in pixels.
func row_width() -> float:
	return tube_count() * tube_width


## The x of a tube's centre, counting the tubes from the left starting at zero.
func tube_centre_x(tube: int) -> float:
	return foot.x + (tube - (tube_count() - 1) * 0.5) * tube_width


## The top edge of the stack in a tube, which is where its highest ball's art starts.
func tube_top_y() -> float:
	return foot.y - BALL_RADIUS * (2 * balls_per_tube - 1)


## The centre of the ball in a tube's slot, counting up from the bottom starting at zero.
func ball_centre(tube: int, slot: int) -> Vector2:
	return Vector2(tube_centre_x(tube), foot.y - slot * 2.0 * BALL_RADIUS)


## The press area over the stack, which stays within the glass.
func grab_rect() -> Rect2:
	var stack_height: float = 2.0 * BALL_RADIUS * balls_per_tube

	return Rect2(foot.x - row_width() * 0.5, tube_top_y(), row_width(), stack_height)


## The chassis carries one bay per tube, so it spans the row plus the art's own two ends.
func body_width() -> float:
	return row_width() + BODY_WIDTH - tube_width


## How much wider than the art's own bay the stretched middle band draws.
func bay_width() -> float:
	return body_width() - BODY_WIDTH


## The x of the chassis's left edge, which keeps the chassis centred on the foot.
func body_left() -> float:
	return foot.x - body_width() * 0.5


## Where a served ball leaves the chassis, at the mouth painted on its left end.
func serve_mouth() -> Vector2:
	return Vector2(body_left(), BODY_TOP) + SERVE_MOUTH_IN_BODY


## Where the dial's magnifier sits, on the cap painted on the chassis's right end.
func dial_cap() -> Vector2:
	return Vector2(body_left() + body_width() - BODY_WIDTH, BODY_TOP) + DIAL_CAP_IN_BODY
