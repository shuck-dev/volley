# Notation

The pages use a handful of symbols. Each is a short name for something the game already has a word for. Read this once and the rest follows.

## How to read a formula

A formula is a sentence with `=` in it. The left side is what you get; the right side is how to get it.

```
turn rate = a · cos φ / s
```

Read it left to right: the turn rate is the bend's sideways share, divided by the speed. A dot means multiply. A slash means divided by, or per. The letters are not a secret code: each stands for a quantity, and the table below names the ones that recur.

## The symbols

| Symbol | What it means | A value from the game |
|---|---|---|
| φ | the angle a path makes above the flat | a shot leaving at 70° |
| φ₀ | the angle at the start, before the climb turns | the entry angle of an arc |
| s | speed: distance covered per second | 720 px/s |
| a | bend: downward speed added per second | 600 px/s² |
| x | distance across the court | how far the ball has travelled sideways |
| y, h | height above the bound; `h` is the highest point | the climb and its apex |
| H | the court's cap on the apex | 120 px |
| r | radius: the size of the circle a turn follows | 864 px when the arc is flat |
| k | a steady number chosen for a variant | the ratio in `a = k · s` |
| t | time in seconds | airtime |
| dt | one physics step of time | 1/120 s |
| dφ/dt | how fast the angle changes per second | the turn rate |
| ln | natural logarithm | `ln 2` is 0.693 |
| e | the number the natural logarithm counts in, about 2.718 | multiplying by `e` adds 1 to `ln` |
| cos φ | the across share of an arrow at angle `φ` | 0.342 at 70° |
| sin φ | the up share of an arrow at angle `φ` | 0.940 at 70° |
| sec φ | `1 / cos φ` | how much longer a slanted path is than its ground |
| tan φ | `sin φ / cos φ`, the slope | rise over run |
| ∫ | add up tiny pieces | the climb, added from slices |
| ² | the number times itself | `s²` is `s × s` |
| ^ | raise to a power | `2^3` is 2 × 2 × 2 |
| ₀ | the value at the start | `φ₀`, the entry angle |
| ₁, ₂ | labels that tell two of the same kind apart | `x₁` and `x₂` are two across values |

`φ` is simply the letter physics uses for an angle. A shot has an angle at every instant, so the pages name it instead of saying "the angle" each time.

## Two conventions

Angles in a formula are in radians unless the text says degrees. A quarter turn is 1.5708 radians; one radian is about 57.3°. Radians feel awkward in a sentence, so the pages often give degrees instead, but an angle multiplied by a rate is in radians.

A subscript nought marks the start. `φ₀` is the entry angle and `h₀` would be the starting height. The pages write `px` for a pixel and `px/s²` for a speed that changes by that many pixels per second, every second.
