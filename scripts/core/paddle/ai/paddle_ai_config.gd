## Tunables for a computer-driven paddle.

class_name PaddleAIConfig
extends Resource

@export_group("Tracking")
## Movement speed as a multiplier of paddle speed.
@export var speed_scale: float = 0.75

@export_group("Prediction")
## Seconds of a ball's flight followed ahead before it counts as too far off to plan for.
@export var prediction_seconds := 4.0

## Seconds sooner another ball must arrive before the paddle leaves the one it is playing.
@export var switch_lead_seconds := 0.1

@export_group("Feel")
## How fast the paddle gains or sheds speed while tracking, in pixels per second squared.
@export_range(1.0, 10000.0, 1.0, "or_greater") var tracking_acceleration: float = 1000.0

## Pixels from its target at which the paddle comes to rest.
@export var snap_threshold: float = 8.0

## Seconds the paddle stays crouched after a low ball, unless another one approaches.
@export var crouch_hold_seconds := 0.6

@export_group("Waiting")
## Seconds of a ball's flight across the court and back followed to choose where to wait for it.
@export var return_prediction_seconds := 15.0

## Seconds between fresh looks at where the next ball comes back.
@export var return_look_seconds := 0.25

## Speed of the drift to the waiting spot, as a fraction of tracking speed.
@export var waiting_drift_scale: float = 0.25

## How fast the drift gains or sheds speed, in pixels per second squared.
@export_range(1.0, 10000.0, 1.0, "or_greater") var waiting_acceleration: float = 600.0
