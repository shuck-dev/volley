# Angles and trigonometry

Sine and cosine answer one question: given an arrow's length and its angle, how much of it points up and how much points across? They let you move between "720 px/s at 70°" and "246 across, 677 up".

## The idea

Stand a ladder against a wall. The steeper the ladder, the more of its length goes up the wall and the less goes along the ground. Cosine is the share along the ground; sine is the share up the wall.

The ladder is one picture of a right triangle. Put a point on a circle of radius 1 at angle `φ` and its coordinates are `(cos φ, sin φ)`: cosine again measures across, sine up. The ladder is that same triangle scaled to whatever length the arrow has.

## The notation

Angles are measured from horizontal, in one of two units:

| Unit | A quarter turn | Notes |
|---|---|---|
| Degrees | 90° | Friendly to read. |
| Radians | 1.5708 | The unit the formulas want. 180° is 3.1416 radians, so 1 radian is about 57.3°. |

For an arrow of length `s` at angle `φ` above the flat (phi; every symbol is listed in [Notation](../notation.md)):

```
across = s · cos φ
up     = s · sin φ
```

Two relatives are handy. Tangent is up divided by across, the steepness: `tan φ = sin φ / cos φ`. Secant is one over cosine: `sec φ = 1 / cos φ`. Both are built from the [vectors](vectors.md) picture: they compare the two parts of the arrow.

Secant has a plain reading. A straight slanted path at angle `φ` is `sec φ` times longer than the ground it covers. Flat, a metre of ground carries a metre of path, so sec is 1; at 70°, it carries 2.924. That reading returns in [Turning at constant speed](../motion/turning-at-constant-speed.md), where the ball's airtime is its path length divided by its speed.

## Worked example: how steep is steep

A ball at 720 px/s:

| Angle | Radians | Across | Up | tan | sec |
|---|---|---|---|---|---|
| 20° | 0.349 | 676.6 | 246.3 | 0.364 | 1.064 |
| 45° | 0.785 | 509.1 | 509.1 | 1.000 | 1.414 |
| 70° | 1.222 | 246.3 | 676.6 | 2.747 | 2.924 |

At 45° the two parts are equal. At 70° the shot is mostly up: the numbers for 20° and 70° swap places. As the angle nears 90°, the across part shrinks toward nothing while `tan` and `sec` grow without limit.

## Where Volley uses it

A launch or a bounce sets a direction, which the physics reads as `(across, up)`. The arc maths works in the angle `φ` because the bend's effect on the ball depends on how steep it is. Tangent and secant appear in the arc's height and airtime.

## Taking it further

Anything described as "this fast at this angle" converts to arrows this way, and back. Aim assists, trajectory previews and paddle-angle bounces are this conversion plus vectors. To see what a steady pull does to a ball at angle `φ`, read [Rates of change](../calculus/rates-of-change.md) and then [Turning at constant speed](../motion/turning-at-constant-speed.md).
