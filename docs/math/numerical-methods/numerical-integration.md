# Numerical integration

A computer cannot follow a smooth motion; it checks in at fixed moments and moves everything forward by one slice of time. The craft of doing that accurately is numerical methods, and stepping a motion by adding its rates over slices is numerical integration. This page covers how the game steps, where stepping goes slightly wrong, and how it is corrected.

## The idea

A flip book. Each page is the scene a moment later, and the motion appears in the flipping. Between pages, nothing exists.

## The notation

The physics runs 120 times a second, so one step is `dt = 1/120` of a second, about 8.3 ms ([Notation](../notation.md) names the symbols). Each step applies the [rates of change](../calculus/derivatives.md) for that slice:

```
velocity += acceleration × dt
position += velocity × dt
```

Read the two lines in order. The position uses the velocity this step has just produced, so the step's bend is already in the movement; the other order would lag the movement a step behind the force.

In one step the base bend of 600 px/s² adds `600 / 120 = 5 px/s`, and a ball at 720 px/s moves `720 / 120 = 6 px`. This is the sum from [Integration](../calculus/integration.md), done with slices of 1/120 s.

## Worked example: overshoot, and looking ahead

Suppose a rule says the ball must stop climbing exactly 120 px above the bound. The ball jumps from one position to the next, so a step can land just past the exact top. Near the apex the ball moves mostly sideways and climbs under a pixel a step, so the miss is small, but it always points the same way: past the cap.

Two habits remove the error:

1. Solve from where the next step will leave the ball, one step ahead, so the rule is aimed at the position the ball will take next.
2. Solve again every step from the ball's current velocity and height. If anything changed the ball in between (a paddle hit, a speed change, a wobble), the next solve starts from the truth.

The game runs 120 steps a second, and the tests step the arc at 60, the harsher case with steps twice as long. The cap still holds.

## Where Volley uses it

Above the bound, the bend is solved every physics step with the one-step look-ahead, so the apex lands on the court's height cap. See [Curvature](../motion/curvature.md) for the formula being solved.

## Taking it further

Any steady rule, such as a pull, a drag or a ramp to a tier speed, is "add a little each step". Smaller steps follow the smooth curve more closely at more cost; the look-ahead buys most of that accuracy at the same step size. "Solve for a value each frame" suits any quantity with a target: a speed to hold, a height to reach, a point to arrive at.
