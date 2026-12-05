# Turning at constant speed

A push sideways to a moving thing turns it without speeding it up or slowing it down. The ball's arc above the friendship-bound is built from that one fact, applied over and over. The field is kinematics: the study of motion.

## The idea

Swing a ball on a string around your head. The string pulls sideways to the ball's motion, so the ball keeps its speed and its direction keeps changing. A push along the motion changes the speed; a push across it changes the direction.

Gravity on a thrown ball does both at once, slowing it on the way up and speeding it on the way down. Above the bound, Volley keeps only the turning part. The ball flies at constant speed and curves over.

## The notation

Take a ball at speed `s`, pointing at angle `φ` above horizontal ([Angles and trigonometry](../geometry/angles-and-trig.md)), with a downward bend `a` ([Rates of change](../calculus/rates-of-change.md)). Normalising each step ([Vectors](../geometry/vectors.md)) removes the part of the bend along the motion. What remains is the sideways part, `a · cos φ`: the full bend when the ball moves flat, none when it moves straight up.

```
turn rate = a · cos φ / s       how fast the direction swings, in radians per second
```

A steep ball turns slowly and a flat one turns at its fastest. So the arc is slow to bend at first, bends harder as it levels, and has a rounded top.

## Not a parabola

A thrown ball under gravity traces a parabola. The constant-speed arc is a different curve, flatter at the top: the parabola's ball slows near the top and lingers there; the constant-speed ball does not.

## Adding up the turns

[Adding up all the little turns](../calculus/adding-up-small-pieces.md) from the entry angle `φ₀` to level flight gives three results. Here `s` is speed in px/s and `a` the bend in px/s²:

```
apex height      h = (s² / a) · ln(sec φ₀)
reach to apex    x = s² · φ₀ / a            (φ₀ in radians)
time to apex     t = (s / a) · ln(sec φ₀ + tan φ₀)
```

Reach is the plainest: every tiny turn of size `dφ` carries the ball across by `(s²/a) · dφ`, the same at any angle, so the total is that times the whole angle `φ₀`. Height adds slices that depend on steepness, and their sum is the logarithm. Time is the same sum with a different slice.

The descent mirrors the climb. The ball returns to the bound at the mirrored angle and the same speed, so full width is `2 · s² · φ₀ / a` and airtime is twice the time to apex.

## Capping the apex

A fast, steep entry would climb off the screen. The court sets a cap `H`, the highest apex allowed above the bound (120 px). To land the apex on the cap, solve the height formula for the bend:

```
a = s² · ln(sec φ₀) / H
```

The game uses the larger of that and the base bend of 600 px/s², so a shot whose natural apex is already under the cap keeps its natural shape.

When the cap is active, putting that bend into the reach formula cancels the speed:

```
width = 2 · H · φ₀ / ln(sec φ₀)
```

A capped shot's width depends on its angle alone. Speed still sets how long the shot takes.

## Worked example

`H = 120`; heights and widths in pixels, airtime in seconds.

| Speed | Angle | Capped | Bend (px/s²) | Apex | Width | Airtime |
|---|---|---|---|---|---|---|
| 720 | 20° | no | 600 | 53.7 | 603 | 0.855 |
| 720 | 45° | yes | 1497 | 120 | 544 | 0.848 |
| 720 | 70° | yes | 4635 | 120 | 273 | 0.539 |
| 300 | 70° | yes | 805 | 120 | 273 | 1.294 |

The 20° shot stays under the cap, so it keeps the base bend. The two 70° shots land the same width apart with different airtimes: that is the speed cancelling out of the width.

## A vertical shot

At 90° the sideways part `a · cos φ` is zero, so a bend cannot turn the ball at all. A dead-vertical climb has no turn to give; it slows under the bend like a thrown ball.

## Where Volley uses it

The ball turns this way above the friendship-bound, with the bend re-solved every physics step ([Time steps](../numerical-methods/time-steps.md)) against the court's `arc_height_max`. The code is `ArcMath.arc_acceleration` and `ArcMath.arc_step` in [`scripts/core/arc_math.gd`](https://github.com/shuck-dev/volley/blob/main/scripts/core/arc_math.gd).

## Taking it further

- **Predicting the landing.** The width and airtime formulas give the return point and time from the entry state alone, so a partner can position for it and the interface can draw it.
- **Other caps.** `H` is a number you choose: a different one per court, or a cap that rides above a moving bound, works with the same formulas.
- **A soft cap.** A hard cap hides speed once a shot is capped. To let speed show in height again, pass the natural apex `h` through `h' = H · (1 − e^(−h/H))` and solve for the bend that reaches `h'`. Small apexes pass nearly unchanged; big ones approach `H` without reaching it.
- **Other bends.** A bend proportional to speed, `a = k · s`, makes the turn rate `k · cos φ`. Height becomes `(s/k) · ln(sec φ₀)`, reach `s · φ₀ / k`, and airtime no longer depends on speed. A bend toward a point works the same way: only the part of the pull sideways to the motion turns the ball.
- **Lopsided curves.** If the turn rate depends on more than the angle, climb and descent differ. Add up the little turns for each half instead of mirroring.
