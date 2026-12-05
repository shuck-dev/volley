# Trigonometry

Sine and cosine split an arrow into its across and up parts.

```
across = s · cos φ
up     = s · sin φ
```

Tangent is the slope, `sin φ / cos φ`. Secant is the path's stretch over its ground, `1 / cos φ`. At 720 px/s, 70° gives 246 across and 677 up; at 45° the two parts are equal.

## Where Volley uses it

A launch or a bounce sets a direction, which the physics reads as `(across, up)`. The arc maths works in the angle `φ` because the bend's effect on the ball depends on how steep it is. Tangent and secant appear in the arc's height and airtime.

## Taking it further

Aim assists, trajectory previews and paddle-angle bounces are this conversion plus vectors.

Background: [sine, cosine and tangent](https://www.mathsisfun.com/sine-cosine-tangent.html).
