class_name PaddleAIConfig
extends Resource

@export_group("Tracking")
## Frames of latency between seeing the ball and reacting, where zero reacts at once.
@export var reaction_delay_frames: int = 0

## Movement speed as a multiplier of paddle speed, slower below 1.0 and faster above.
@export var speed_scale: float = 0.75

@export_group("Prediction")
## Standard deviation (pixels) of noise on the predicted intercept, sampled once per ball flight.
@export_range(0.0, 120.0) var noise: float = 0.0

## Seconds of a ball's flight followed ahead before it counts as too far off to plan for.
@export var prediction_seconds := 4.0

## Seconds sooner another ball must arrive before the paddle leaves the one it is playing.
@export var switch_lead_seconds := 0.1

## Whether the paddle keeps chasing a ball it cannot reach before it arrives.
@export var chases_unreachable := false

@export_group("Feel")
## How fast the paddle gains or sheds speed while tracking, in pixels per second squared.
@export_range(1.0, 10000.0, 1.0, "or_greater") var tracking_acceleration: float = 1000.0

## Pixels from its target at which a tracking paddle comes to rest.
@export var snap_threshold: float = 8.0

@export_group("Waiting")
## Seconds of a ball's flight across the court and back followed to choose where to wait for it.
@export var return_prediction_seconds := 15.0

## Seconds between fresh looks at where the next ball comes back.
@export var return_look_seconds := 0.25

## Speed of the drift to the waiting spot, as a fraction of tracking speed.
@export var waiting_drift_scale: float = 0.25

## Lerp factor for drift velocity changes.
@export_range(0.01, 1.0) var waiting_drift_smoothing: float = 0.025
