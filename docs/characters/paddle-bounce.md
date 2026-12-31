# Paddle Bounce

Implementation spec for the post-bounce direction computed when the ball strikes a paddle. Court-bound mechanics live in [`01-court-control.md`](../court/INDEX.md); ball state transitions live in [`02-ball-lifecycle.md`](../ball/INDEX.md).

## Player goal

The paddle is a tool the player aims with. Where the ball touches the paddle decides where the ball goes. Moving the paddle while striking imparts motion the player can feel. Centre hits don't read as the ball ignoring the paddle, and edge hits don't read as the ball getting stuck against the back wall.

## Genre convention

Volley's bounce replaces the incoming angle rather than reflecting it. That's the natural shape for the genre; preserving the incoming angle is the unnatural one. See [the paddle bounce survey](../research/paddle-bounce.md) for the survey and citations.

## Geometry

Paddles are vertical bodies on the left and right of the court. A bounce produces:

- A **horizontal sign** away from the struck paddle (the ball heads back across the court).
- A **vertical component** signed by how far above or below paddle centre the contact landed.

The ball's speed magnitude is preserved through the bounce; only direction changes.

## Components of the post-bounce direction

The direction is built in two steps:

### 1. Contact offset

Normalise the contact point against paddle half-height: `offset_norm = clamp((ball.y - paddle.y) / paddle.half_height, -1, +1)`. This is the primary aim signal. The mapping from `offset_norm` to the vertical component of the new direction is governed by `paddle_return_angle_max_degrees`, the steepest angle off horizontal an extreme edge hit can produce. Centre hit (`offset_norm = 0`) asks for a flat return, which the clamp below lifts to the floor; edge hit (`offset_norm = ±1`) returns at the configured max.

### 2. Minimum and maximum angle clamp

Clamp the angle from the contact offset so the post-bounce direction never lands within a band of pure horizontal or pure vertical. Pure horizontal at centre reads as "the ball ignored me." Pure vertical at the extreme edge reads as "I'm stuck bouncing off the back wall." A default floor of 12° and a fixed ceiling of 87°, both off horizontal, keep every bounce visibly directional without making the math non-monotonic in offset. On a true-zero angle (centre hit) the incoming y-sign breaks the tie so the ball continues in the direction it was already travelling.

## Resulting math (sketch)

```
horizontal_sign = sign(ball.vx_at_contact)      # already points away from struck paddle
offset_norm     = clamp((ball.y - paddle.y) / paddle.half_height, -1, +1)
offset_angle    = offset_norm * deg_to_rad(paddle_return_angle_max_degrees)
english_angle   = paddle.velocity.y * paddle_english_coefficient
incoming_y_sign = sign(ball.vy_at_contact)
target_angle    = blend_english_into_offset(offset_angle, english_angle)
target_angle    = clamp_off_horizontal_and_vertical(target_angle, incoming_y_sign)
direction       = Vector2(horizontal_sign * cos(target_angle), sin(target_angle))
ball.linear_velocity = direction * ball.speed
```

`blend_english_into_offset` returns `offset_angle` when english is zero, otherwise `(|offset_angle| + |english_angle|) * sign(english_angle)`. `clamp_off_horizontal_and_vertical` enforces the min/max magnitude and uses `incoming_y_sign` as the tie-breaker on zero.

## Tunables

Both live on `PaddleConfig`, and the paddle reads them straight from `GameRules.PADDLE`. The player paddle has its own method for the minimum angle, which subtracts the Return Angle upgrade.

- `paddle_return_angle_max_degrees`: maximum angle off horizontal an extreme edge hit produces.
- `paddle_bounce_min_angle_degrees`: floor on the return angle, so a centre hit never comes back dead flat; 12°. The player paddle's Return Angle upgrade lowers it by 3° a level, down to 3° at level 3, flattening the player's returns; the partner keeps the base.

The maximum angle is the constant `PaddleBounceMath.BOUNCE_MAX_ANGLE_DEGREES`: 87° off horizontal.

## Out of scope

- Spin / curve in flight. The bounce computes a new direction at the contact frame; the ball travels in a straight line afterwards as today.
- Different bounce behaviour per ball type or per paddle role. Player paddle, partner paddle, and AI paddle all use the same bounce.
- Swing-timing or held-input direction selection (Wii / Lethal League pattern). The Volley paddle is positional, not swing-based.
