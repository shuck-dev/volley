# Curvature

A push sideways to a moving thing turns it without speeding it up or slowing it down. The ball's arc above the soul bound is built from that one fact, applied over and over. Curvature names how tightly a path turns, and the arc's curvature changes as it climbs.

## The idea

Swing a ball on a string around your head. The string pulls sideways to the ball's motion, so the ball keeps its speed and its direction keeps changing. A push along the motion changes the speed; a push across it changes the direction.

Gravity on a thrown ball does both at once, slowing it on the way up and speeding it on the way down. Above the bound, Volley keeps only the turning part. The ball flies at constant speed and curves over.

## The notation

Take a ball at speed `s`, pointing at angle `φ` above the flat ([Trigonometry](../geometry/trigonometry.md); [Notation](../notation.md) lists the symbols), with a downward bend `a` ([Derivatives](../calculus/derivatives.md)). Normalising each step ([Vectors](../geometry/vectors.md)) removes the part of the bend along the motion. What remains is the sideways part, `a · cos φ`: the full bend when the ball moves flat, none when it moves straight up.

```
turn rate = a · cos φ / s       how fast the direction swings, in radians per second
```

A steep ball turns slowly and a flat one turns at its fastest. So the arc is slow to bend at first, bends harder as it levels, and has a rounded top.

## The angle unwinds evenly

Two facts follow from the turn rate. The first is about the distance across the court. The ball crosses at `s · cos φ` pixels a second, so the angle's change per pixel across is the turn rate divided by that speed:

```
dφ/dx = a / s²
```

The angle drops by the same amount for every pixel crossed, whatever its angle. Write `c = s² / a`; then the angle drops one radian every `c` pixels across. At the base bend `c = 720² / 600 = 864 px`.

Reach follows at once. A shot enters at `φ₀` and levels after turning through `φ₀` radians, so it crosses `c · φ₀` pixels. At the base bend, a 70° shot would cross 864 × 1.222 = 1056 px; the cap raises the bend and shortens that, as Capping the apex shows.

The second fact is the tightness of the turn. A ball at speed `s` on a circle of radius `r` needs a sideways push of `s² / r` to hold that circle. The sideways push here is `a · cos φ`, so the circle the ball is on at any instant has

```
radius = s² / (a · cos φ) = c / cos φ
```

Flat, the radius is `c`, 864 px; at 70° it is 2526 px. Curvature is one over the radius, so a small radius is a tight turn. The arc is a gentle turn at the start that tightens as the ball levels, the same fact as the turn rate rising.

## Not a parabola

A thrown ball under gravity traces a parabola. Compare the two from the same launch, 720 px/s at 45°, with the same downward pull of 600 px/s² and no cap on either. The parabola trades speed for height as it climbs; the constant-speed arc keeps its speed.

```
apex     = s² · sin²φ / (2a)
width    = 2 · s² · sinφ · cosφ / a
airtime  = 2 · s · sinφ / a
```

At 720 px/s and 45° with a bend of 600, those give 216 px, 864 px and 1.70 s.

| | Parabola | Constant-speed arc |
|---|---|---|
| Apex height | 216 px | 299 px |
| Width | 864 px | 1357 px |
| Airtime | 1.70 s | 2.12 s |
| Speed at the top | 509 px/s | 720 px/s |
| Radius at the top | 432 px | 864 px |

Keeping the speed makes the ball climb higher, stay up longer, and turn more gently at the top. The arc is the game's deliberate departure from a throw, and without the cap it would carry the ball off the screen.

## Adding up the turns

[Adding up all the little turns](../calculus/integration.md) from the entry angle `φ₀` to level flight gives three results. Here `s` is speed in px/s and `a` the bend in px/s²:

```
apex height      h = (s² / a) · ln(sec φ₀)
reach to apex    x = s² · φ₀ / a            (φ₀ in radians)
time to apex     t = (s / a) · ln(sec φ₀ + tan φ₀)
```

Reach is the plainest: the angle falls by `a / s²` per pixel across, so turning through all of `φ₀` takes `(s²/a) · φ₀` pixels. Height adds the slope over that crossing, and the slope is `tan φ`. Airtime adds the path stretch over the same turn, and the stretch is `sec φ`. Both sums are logarithms, and the [calculus page](../calculus/integration.md) shows why: each logarithm's own rate is the thing being added.

When the same bend acts on both halves, the descent mirrors the climb: full width is `2 · s² · φ₀ / a` and airtime is twice the time to apex. That holds for a shot under the cap, where both halves use 600. Capped shots are the exception; see [Capping the apex](#capping-the-apex).

## Capping the apex

A fast, steep entry would climb off the screen. The court sets a cap `H`, the highest apex allowed above the bound (the shipped court sets 120 px). To land the apex on the cap, solve the height formula for the bend:

```
a = s² · ln(sec φ₀) / H
```

The game uses the larger of that and the base bend of 600 px/s², so a shot whose natural apex is already under the cap keeps its natural shape.

When the cap is active, putting that bend into the reach formula leaves only the angle:

```
ascent reach = H · φ₀ / ln(sec φ₀)
```

The ascent's reach depends on its angle alone. Speed still sets how long the ascent takes. A larger bend also packs the turn into less ground: at 70° the capped bend is 4635 px/s², so `c` falls to about 112 px and the ascent covers 137 px.

The descent is not a mirror of the ascent. Once the ball is falling, the code uses the base bend of 600 px/s², so a capped shot comes down under a gentler bend than it went up. At 70° and 720 px/s the ascent covers 137 px in 0.27 s; the fall from 120 px covers 445 px in 0.65 s, so the whole shot is 582 px wide and lasts 0.92 s. At 300 px/s the ascent covers the same width and the fall is narrower but slower: 165 px in 0.72 s, a 302 px shot lasting 1.37 s.

## Worked example

`H = 120`; heights and widths in pixels, airtime in seconds.

| Speed | Angle | Capped | Bend (px/s²) | Apex | Ascent width | Ascent airtime | Full width | Full airtime |
|---|---|---|---|---|---|---|---|---|
| 720 | 20° | no | 600 | 53.7 | 302 | 0.428 | 603 | 0.855 |
| 720 | 45° | yes | 1497 | 120 | 272 | 0.424 | 717 | 1.071 |
| 720 | 70° | yes | 4635 | 120 | 137 | 0.270 | 582 | 0.917 |
| 300 | 70° | yes | 805 | 120 | 137 | 0.647 | 302 | 1.366 |

The 20° shot stays under the cap, so its two halves match and the full shot is twice the ascent. The two 70° shots share an ascent width and differ in ascent airtime: that is the speed cancelling out of the ascent. Their full shots differ because the fall is not mirrored.

## A vertical shot

At 90° the sideways part `a · cos φ` is zero, so a bend cannot turn the ball at all. A dead-vertical climb has no turn to give; it slows under the bend like a thrown ball.

## Where Volley uses it

The ball turns this way above the soul bound, with the bend re-solved every physics step ([Numerical integration](../numerical-methods/numerical-integration.md)) against the court's `arc_height_max`. The code is `ArcMath.arc_acceleration` and `ArcMath.arc_step` in [`scripts/core/arc_math.gd`](https://github.com/shuck-dev/volley/blob/main/scripts/core/arc_math.gd).

## Taking it further

- **Predicting the landing.** The ascent's reach and airtime come from the entry state alone. The fall from the apex is a second, base-bend piece, so the return point and time need both halves.
- **Other caps.** `H` is a number you choose: a different one per court, or a cap that rides above a moving bound, works with the same formulas.
- **A soft cap.** A hard cap hides speed once a shot is capped. To let speed show in height again, pass the natural apex `h` through `h' = H · (1 − e^(−h/H))` and solve for the bend that reaches `h'`. Small apexes pass nearly unchanged; big ones approach `H` without reaching it.
- **Other bends.** A bend proportional to speed, `a = k · s`, makes the turn rate `k · cos φ`. Height becomes `(s/k) · ln(sec φ₀)`, reach `s · φ₀ / k`, and airtime no longer depends on speed. A bend toward a point works the same way: only the part of the pull sideways to the motion turns the ball.
- **Lopsided curves.** If the turn rate depends on more than the angle, climb and descent differ. Add up the little turns for each half instead of mirroring.
- **The curve by name.** Turned upside down, the arc is the catenary of equal strength, the shape a hanging chain takes when its thickness grows with the load. Measured down from the apex, it is `drop = c · ln(sec(x/c))`.
- **The same logarithm on a map.** The airtime's `ln(sec φ + tan φ)` is the vertical coordinate of a Mercator map, the projection that stretches Greenland. A steep shot takes longer for the same reason the poles stretch.
