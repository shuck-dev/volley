# Numerical integration

The physics runs 120 steps a second, and each step applies the rates for its slice:

```
velocity += acceleration × dt
position += velocity × dt
```

Read the two lines in order: the position uses the velocity the step just produced, so the bend is already in the movement. A ball at 720 px/s moves `720 / 120 = 6 px` a step, and the base bend adds 5 px/s.

## The cap

The court asks for a 120 px apex, but the ball moves in steps, so a rule that stops it exactly on the cap needs care. The bend is solved from where the next step will leave the ball, one step ahead, and re-solved from the current state every step. A paddle hit or a speed change is picked up by the next solve.

## Where Volley uses it

Above the bound, the bend is solved every physics step with the one-step look-ahead, so the apex lands on the court's height cap. See [Curvature](../motion/curvature.md) for the formula being solved.

## Taking it further

Any steady rule, such as a pull, a drag or a ramp to a tier speed, is "add a little each step".

Background: [Euler's method](https://tutorial.math.lamar.edu/Classes/DE/EulersMethod.aspx).
