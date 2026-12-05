# Integration

Integration adds tiny pieces of a rate into a total. The climb is one: each tiny turn adds a slice of height, and the total is the apex.

```
∫ from 0 to φ₀ of tan φ dφ  =  ln(sec φ₀)
```

The total is a logarithm because the thing being added is a slope. At speed 720 px/s and bend 600 px/s², `s²/a` is 864:

| Entry angle | sec φ | ln(sec φ) | Apex height (px) |
|---|---|---|---|
| 20° | 1.064 | 0.06221 | 53.7 |
| 45° | 1.414 | 0.34657 | 299.4 |
| 70° | 2.924 | 1.07288 | 927.0 |
| 89° | 57.30 | 4.04831 | 3497.7 |

The input `sec φ` runs from 1.06 to 57 while its logarithm moves from 0.06 to 4.05. A near-vertical shot has a finite apex, but a very tall one, which is why the court needs a cap.

## Where Volley uses it

The apex height, the time to apex and the bend that holds the apex at the cap all come from sums of this kind. The results are laid out in [Curvature](../motion/curvature.md).

## Taking it further

Summing a rate over time works for anything with a rate: soul gathered per second, idle income, a ramp to a tier speed. The slow growth of `ln` builds soft caps and diminishing returns. [Numerical integration](../numerical-methods/numerical-integration.md) shows how the game does the adding.

Background: [integration](https://www.mathsisfun.com/calculus/integration-introduction.html), [logarithms](https://www.mathsisfun.com/algebra/logarithms.html).
