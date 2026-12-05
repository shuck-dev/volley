# Derivatives

A rate says how much something changes per second. Velocity is the rate at which position changes; acceleration is the rate at which velocity changes. Calculus is the study of rates and of what they add up to, and a rate at one instant is a derivative.

## The idea

A car that gains 10 km/h every second has an acceleration of 10 km/h per second. Hold the pedal for five seconds and it is going 50 km/h faster. The acceleration is the rule; the speed is what the rule has built up so far.

## The notation

```
new velocity = old velocity + acceleration × time
new position = old position + velocity × time
```

Acceleration is written `a`, in pixels per second per second, `px/s²`. A rate that changes continuously is written `dφ/dt`: the tiny change in `φ` divided by the tiny change in time ([Notation](../notation.md) names the symbols). Read it as "how fast `φ` is changing right now".

## Worked example: the bend

The base bend above the soul bound is `a = 600 px/s²`. Every second of pulling changes the velocity by 600 px/s. A 120th of a second, which is one physics step, changes it by 5 px/s. That is the nudge in the [vectors](../geometry/vectors.md) speed-lock example.

A rate can also be a turn rate. For a ball at 720 px/s pointing at 53.13°, the bend turns its direction at `600 · cos(53.13°) / 720 = 0.5 radians per second`, about 28.6° per second. The cosine is the sideways share of a downward push, and the speed underneath is why a fast ball turns through a smaller angle than a slow one. [Curvature](../motion/curvature.md) follows that into the arc.

## Where Volley uses it

The bend `a`, the ball's speed and the turn rate of the arc are all rates. Every per-second tunable in the game is one.

## Taking it further

A rate tells you the change in one instant. To learn the change over a whole stretch (how high the ball climbs, how far it travels), add up the rate over time; that is [Integration](integration.md). The game does the adding in time steps; see [Numerical integration](../numerical-methods/numerical-integration.md).
