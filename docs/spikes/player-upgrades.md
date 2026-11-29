# Player Upgrades

A design being prototyped. See [Design Docs](../process/design-docs.md).

## Idea

The player spends soul to get better at the rally. Each upgrade is felt on the next rally.

## Shape

- A small tree. Buying the root opens the two upgrades that branch from it.
- Each upgrade has several levels; each level costs more soul than the last.
- Upgrades apply to the player only. The partner stays on base stats.
- Upgrades cost soul, so they compete with balls at Zach's stall.

| Upgrade | Raises | Felt as |
|---|---|---|
| Movement Speed (root) | `paddle_speed` | Reaching balls that used to get past. |
| Return Angle | `paddle_return_angle_max_degrees` | Sharper returns off the racket's edge. |
| Bend | `paddle_english_coefficient` | Moving while hitting bends the return. Off at base. |

All three are fields on `PaddleConfig` (`resources/paddle_stats.tres`). An upgrade adds to the base value per level.

## Questions

- Is each level felt, or only the first?
- Does the fork between Return Angle and Bend feel like a choice?
- How does spending soul here against balls at the stall feel?
- Where does the tree live in the garden?

## First slice

- The three upgrades, a few levels each, rough costs.
- A plain stand-in in the garden to buy from.
