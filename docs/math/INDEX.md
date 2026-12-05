# Math

The formulas the game runs on, one section each: what it is for, the equation, where it lives in code.

## Arc

Above the soul bound a ball flies without gravity at constant speed. The arc keeps its apex under a cap, so the ball's top edge stays inside the screen. The cap is 120 above the bound at y -400, and the screen top sits at y -540.

Each frame, `ArcMath.arc_step` adds a downward bend to the velocity, then re-normalises the result to the ball's speed. Held at constant speed `s`, the climb turns at `a * cos(phi) / s`, where `a` is the bend and `phi` is the angle of the velocity from horizontal. From entry angle `phi`, the climb levels off after:

```
h = s^2 * ln(1 / cos(phi)) / a
```

An arc whose natural apex (bend 600) stays under `arc_height_max` keeps the 600 bend. A capped arc gets the bend that puts its apex on the cap:

```
a = s^2 * ln(1 / cos(phi)) / (cap - height already climbed)
```

The bend is solved again every frame, one frame ahead, from the ball's current velocity and its height above the bound. Entry overshoot, speed changes and self-steering balls (cheater wobble, comeback pull) never pass the cap.

A dead-vertical climb cannot be turned by holding speed, so it slows under the bend instead.

Code: `ArcMath.arc_acceleration` and `ArcMath.arc_step` in [`scripts/core/arc_math.gd`](https://github.com/shuck-dev/volley/blob/main/scripts/core/arc_math.gd), called from the PLAY_ARC branch of `Ball._physics_process` in [`scripts/entities/ball/ball.gd`](https://github.com/shuck-dev/volley/blob/main/scripts/entities/ball/ball.gd). The cap is `arc_height_max` on the court scene.
