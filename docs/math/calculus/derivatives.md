# Derivatives

A rate says how much something changes per second. Velocity is the rate at which position changes; acceleration is the rate at which velocity changes. Calculus is the study of rates and of what they add up to, and a rate at one instant is a derivative.

## The idea

A car that gains 10 km/h every second has an acceleration of 10 km/h per second. Hold the pedal for five seconds and it is going 50 km/h faster. The acceleration is the rule; the speed is what the rule has built up so far.

## The notation

```
new velocity = old velocity + acceleration × time
new position = old position + velocity × time
```

Acceleration is written `a`, in pixels per second per second, `px/s²`. A rate that changes continuously is written `dφ/dt`: a tiny change in `φ` divided by the tiny change in time. Read it as "how fast `φ` is changing right now"; [Notation](../notation.md) names every symbol.

## Worked example: the bend

The base bend above the soul bound is `a = 600 px/s²`. Every second of pulling changes the velocity by 600 px/s. A 120th of a second, which is one physics step, changes it by 5 px/s. That is the nudge in the [vectors](../geometry/vectors.md) speed-lock example.

A rate can also be a turn rate. For a ball at 720 px/s pointing at 53.13°, the bend turns its direction at `600 · cos(53.13°) / 720 = 0.5 radians per second`, about 28.6° per second. One physics step is 1/120 s, so the angle moves about 0.24° a step.

The cosine is the sideways share of a downward push: a bend barely turns a ball that is climbing straight up. The division by speed is the other half: the same sideways nudge bends a fast ball through a smaller angle than a slow one. [Curvature](../motion/curvature.md) follows both halves to the shape of the arc.

## Where Volley uses it

The bend `a`, the ball's speed and the turn rate of the arc are all rates. Every per-second tunable in the game is one.

## Taking it further

A rate tells you the change in one instant. To learn the change over a whole stretch (how high the ball climbs, how far it travels), add up the rate over time; that is [Integration](integration.md). The game does the adding in time steps; see [Numerical integration](../numerical-methods/numerical-integration.md).
