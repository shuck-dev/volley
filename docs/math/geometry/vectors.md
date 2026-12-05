# Vectors

A vector is an arrow. It says which way something is going and how fast. The ball's velocity is a vector: the arrow points where the ball is headed, and its length is the ball's speed.

## The idea

Think of a walk across a field: three paces east, four paces north. You end up five paces from where you started, in a straight line. The pair "three east, four north" is a vector. The five is its length.

## The notation

A vector is written as two numbers, across then up: `(x, y)`. The velocity `(300, 400)` means 300 pixels per second across and 400 up.

```
length          |(x, y)| = square root of (x² + y²)
add             (x₁, y₁) + (x₂, y₂) = (x₁ + x₂, y₁ + y₂)
scale           k · (x, y) = (k·x, k·y)
```

The length of `(300, 400)` is the square root of `90000 + 160000`, which is 500.

## Normalising

To normalise a vector is to keep its direction and set its length to a value you choose. Divide by the current length to get an arrow of length 1, then scale it to the length you want.

```
(300, 400) has length 500
divide by 500        (0.6, 0.8)      length 1, same direction
scale to 720         (432, 576)      length 720, same direction
```

## Worked example: the speed lock

Above the friendship-bound the ball flies at 720 px/s with velocity `(432, 576)`. The bend pulls it down; in one physics step that removes 5 px/s from the upward part:

```
after the bend      (432, 571)      length 716.0, slightly too slow
normalise to 720    (434.4, 574.2)  length 720, direction nudged
```

The length is back at 720, and the direction has tipped from 53.13° to 52.89° above horizontal. The pull changed where the ball points, and normalising stopped it changing how fast. Repeat that every step and the ball turns without speeding up or slowing down; [Turning at constant speed](../motion/turning-at-constant-speed.md) follows where that leads.

## Where Volley uses it

Every ball carries a velocity vector. The speed lock holds its length at the ball's current speed each physics step, and the arc above the bound steers its direction.

## Taking it further

Vectors add, so any number of pushes combine into one: a bend, a paddle's English, a comeback pull toward the opponent. Each is an arrow added to the velocity, and one normalise afterwards keeps the speed honest. [Angles and trigonometry](angles-and-trig.md) moves between the arrow form `(x, y)` and the angle-and-length form.
