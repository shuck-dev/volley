# Adding up small pieces

Integration is adding up a great many tiny pieces. If you know how fast something changes at every instant, adding the pieces tells you the total change. Sometimes the total is a logarithm, which this page also introduces.

## The idea

A tap fills a bath at a steady rate. Litres per minute times minutes gives the total. If the tap is turned up and down, cut the time into thin slices, treat the rate as steady within each slice, and add the slices. Thinner slices give a better answer; the exact total is what the sum approaches as the slices shrink.

## The notation

The sum of tiny pieces is written with a stretched S: `∫`. The bounds say where to start and stop.

```
total change = ∫ (rate) dt
```

Read `dt` as one tiny slice of time. The arc needs two sums (every symbol is in [Notation](../notation.md)): one adds the ball's slope to get its height, and one adds how much longer its slanted path is than its ground to get its airtime.

```
height       ∫ from 0 to φ₀ of tan φ dφ  =  ln(sec φ₀)
airtime      ∫ from 0 to φ₀ of sec φ dφ  =  ln(sec φ₀ + tan φ₀)
```

Both come out as logarithms. That is not a coincidence.

## Logarithms

`ln` is the natural logarithm: it counts how many times you multiply. How many zeros does 1000 have? Three, because 10 × 10 × 10 = 1000; that is the base-10 logarithm. `ln` counts in a base of about 2.718 instead. Anchors: `ln(1) = 0`, `ln(2) = 0.693`.

Two facts carry the idea. `ln(a × b) = ln(a) + ln(b)`, so multiplying becomes adding. And a logarithm is a sum of `1/x` slices: a 1% rise in a quantity adds about 0.01 to its logarithm.

The second fact is why the arc's sums land on logs. Each logarithm has a rate, and that rate is exactly the thing being added:

| Function | How fast it changes per radian of turn |
|---|---|
| `ln(cos φ)` | `-tan φ` |
| `ln(sec φ + tan φ)` | `sec φ` |

Adding `tan φ` over the turn from flat to `φ₀` gives `ln(sec φ₀)`: the first row read backwards, with the minus sign absorbed because `sec φ = 1 / cos φ`. Adding `sec φ` gives `ln(sec φ₀ + tan φ₀)`, the second row read backwards. Both totals are zero at a flat start, where `ln 1 = 0`.

Read the table as a rule of thumb: a logarithm is what you get when the thing you add is a ratio. The arc adds rise over run for height and path over ground for airtime, so both totals are logs.

## Worked example: the apex height

A ball rises while its steepness slowly drops from the entry angle `φ₀` to flat. Each tiny turn lifts it by a slice proportional to `tan φ` (see [Angles and trigonometry](../geometry/angles-and-trig.md)). Adding the slices gives the apex height `(s²/a) · ln(sec φ₀)`. At speed 720 px/s and bend 600 px/s², `s²/a` is 864:

| Entry angle | sec φ | ln(sec φ) | Apex height (px) |
|---|---|---|---|
| 20° | 1.064 | 0.06221 | 53.7 |
| 45° | 1.414 | 0.34657 | 299.4 |
| 70° | 2.924 | 1.07288 | 927.0 |
| 89° | 57.30 | 4.04831 | 3497.7 |

The input `sec φ` runs from 1.06 to 57 while its logarithm moves from 0.06 to 4.05. A near-vertical shot has a finite apex, but a very tall one, which is why the court needs a cap.

## Where Volley uses it

The apex height, the time to apex and the bend that holds the apex at the cap all come from sums of this kind. The results are laid out in [Turning at constant speed](../motion/turning-at-constant-speed.md).

## Taking it further

Summing a rate over time works for anything with a rate: soul gathered per second, idle income, a ramp to a tier speed. The slow growth of `ln` and its partner `e^x` build soft caps and diminishing returns: any value that should keep rising and flatten out. [Time steps](../numerical-methods/time-steps.md) shows how the game does the adding.
