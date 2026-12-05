# Curvature

A push sideways to a moving thing turns it without changing its speed. The ball's arc above the soul bound is built from that one fact, applied over and over. Unlike a thrown ball, it keeps its speed on the way up.

The ball moves at `s` and points at `φ`. Normalising each step removes the part of the bend along the motion, leaving the sideways part `a · cos φ`:

```
turn rate = a · cos φ / s
```

A steep ball turns slowly and a level one at its fastest. So the arc is slow to bend at first, bends harder as it levels, and has a rounded top.

## Adding up the turns

[Adding up all the little turns](../calculus/integration.md) from the entry angle `φ₀` to level flight gives three results. Here `s` is speed in px/s and `a` the bend in px/s²:

```
apex height      h = (s² / a) · ln(sec φ₀)
reach to apex    x = s² · φ₀ / a            (φ₀ in radians)
time to apex     t = (s / a) · ln(sec φ₀ + tan φ₀)
```

Reach is the plainest: every tiny turn of size `dφ` carries the ball across by `(s²/a) · dφ`, the same at any angle, so the total is that times the whole angle `φ₀`. Height adds slices that depend on steepness, and their sum is the logarithm. Time is the same sum with a different slice.

When the same bend acts on both halves, the descent mirrors the climb, so full width is twice the reach and airtime twice the time to apex.

## Capping the apex

A fast, steep entry would climb off the screen. The court sets a cap `H`, the highest apex allowed above the bound (120 px). To land the apex on the cap, solve the height formula for the bend:

```
a = s² · ln(sec φ₀) / H
```

The game uses the larger of that and the base bend of 600 px/s², so a shot whose natural apex is already under the cap keeps its natural shape.

When the cap is active, putting that bend into the reach formula leaves only the angle:

```
ascent reach = H · φ₀ / ln(sec φ₀)
```

The ascent's reach depends on its angle alone; speed still sets how long it takes. A capped shot falls under the base bend, so the full shot is wider and slower: at 70° and 720 px/s the climb covers 137 px and the fall from 120 px covers 445 px.

## Worked example

`H = 120`; heights and widths in pixels, airtime in seconds.

| Speed | Angle | Capped | Bend (px/s²) | Apex | Ascent width | Ascent airtime |
|---|---|---|---|---|---|---|
| 720 | 20° | no | 600 | 53.7 | 302 | 0.428 |
| 720 | 45° | yes | 1497 | 120 | 272 | 0.424 |
| 720 | 70° | yes | 4635 | 120 | 137 | 0.270 |
| 300 | 70° | yes | 805 | 120 | 137 | 0.647 |

The 20° shot stays under the cap, so its two halves match. The two 70° shots have the same ascent width and different ascent airtimes: the speed cancels out of the width.

## A vertical shot

At 90° the sideways part `a · cos φ` is zero, so a bend cannot turn the ball at all. A dead-vertical climb has no turn to give; it slows under the bend like a thrown ball.

## Where Volley uses it

The ball turns this way above the soul bound, with the bend re-solved every physics step ([Numerical integration](../numerical-methods/numerical-integration.md)) against the court's `arc_height_max`. The code is `ArcMath.arc_acceleration` and `ArcMath.arc_step` in [`scripts/core/arc_math.gd`](https://github.com/shuck-dev/volley/blob/main/scripts/core/arc_math.gd).

## Taking it further

- **Predicting the landing.** The ascent's reach and airtime come from the entry state alone. The fall from the apex is a base-bend piece, so the return point needs both halves.
- **Other caps.** `H` is a number you choose: a different one per court, or a cap that rides above a moving bound, works with the same formulas.
- **Other bends.** A bend toward a point works the same way: only the part of the pull sideways to the motion turns the ball.

Background: [curvature](https://tutorial.math.lamar.edu/Classes/CalcIII/Curvature.aspx), [circular motion](https://www.khanacademy.org/science/physics/centripetal-force-and-gravitation/centripetal-acceleration-tut/a/what-is-centripetal-acceleration).
