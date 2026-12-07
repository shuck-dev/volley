# Spikes

Working notes: designs being prototyped, and decision records. Each one is a question: still open while the prototype answers it, or settled with what was chosen.

A spike is reference work: it stands on its own and is read on its own terms. Pages in the main wiki state their settled design without pointing here, so nothing in the wiki depends on reading a spike first. Come here when you want to know why a thing is the way it is, or what is being tried.

## Decisions and investigations

| Spike | The question |
|---|---|
| [Web Export Threading](2026-04-22-web-export-threading.md) | Shipping the threaded web build. |
| [Equip Loop Regime](2026-04-27-equip-loop-regime.md) | What happens when an item is released somewhere that is not a container. The home and loose model. |
| [Ball State Ownership](2026-05-19-ball-state-ownership.md) | Who owns a ball's placement, and what the ball's own state machine is left holding. |
| [Surface Physics Ownership](2026-06-03-surface-physics-ownership.md) | Which resource owns rest roll damping. |
| [Paddle Animation Collision](2026-06-06-paddle-animation-collision.md) | Whether animation drives collision. One fixed collider, the sprite animates over it. |
| [Paddle Sprite Sizing](2026-06-10-paddle-sprite-sizing.md) | Splitting how big the paddle looks from how big it plays. |
| [Web Lag RCA](2026-06-15-web-lag-rca.md) | Why the web build stuttered. |
| [Racket Position Per State](2026-06-22-racket-position-per-state.md) | Where the racket sits during the low swing. |
| [Player Upgrades](2026-11-29-player-upgrades.md) | Being prototyped: how the player spends soul to get better at the rally. |
| [Automation Loop](2026-12-06-automation-loop.md) | Being prototyped: how the player hands the serve and the fetch over to the court. |

## Prototype plans

| Spike | The question |
|---|---|
| [Prototype Design](2026-03-21-pong-prototype.md) | What the first idle pong prototype had to be: two paddles, a rally count, no win condition. |
| [HUD Pass](2026-03-21-hud-pass.md) | How the volley count and personal best reached the screen. |
| [Idle Play](2026-03-21-idle-play.md) | How the game plays itself on the desktop and rewards time away. |
| [Idle Progression](2026-03-21-idle-progression.md) | How friendship is earned, spent on upgrades and saved across sessions. |
| [Ball Scaling](2026-03-22-ball-scaling.md) | How the ball speeds up through a streak so the rally gets harder the longer it runs. |
| [Upgrade Shop](2026-03-30-upgrade-shop.md) | How the shop rotates items so the right ones appear at the right moments. |
| [Upgrade Mechanics](2026-03-30-upgrade-shop-mechanics.md) | How attribute upgrades gave way to items with a narrative identity. |
| [Item UI](2026-04-03-item-ui.md) | How items are presented and moved by hand in the interface. |
| [Bark System](2026-04-06-bark-system.md) | Whether partners should surface short unprompted lines during play. Deferred. |
| [Progression Manager](2026-04-08-progression-manager.md) | How milestone checks gather into one system that unlocks features as conditions are met. |
| [Shop Drag and Drop](2026-04-08-shop-drag-drop.md) | How the player moves items from the friend's things into a box to take them. |
| [Minified Paddle](2026-04-12-minified-paddle.md) | How small the paddle can get, and what the player sees at its smallest. |
| [Partner Upgrade Strategy](2026-04-12-partner-upgrade-strategy.md) | How partners scale with the player so none becomes a bottleneck or obsolete. |

## Items, the kit and the court

| Spike | The question |
|---|---|
| [Items, the Court, and the Kit](2026-04-16-items-court-kit.md) | How every owned thing became an item, and what the kit holds. |
| [ItemManager](2026-04-16-item-manager.md) | What data model and runtime sit behind items, roles, fixtures and the kit. |
| [Item Roles](2026-04-16-item-roles.md) | How a role decides where an item goes, who owns its prop and how it moves. |
| [The Kit](2026-04-16-kit.md) | Where inactive items sit and what passive friendship they earn there. |
| [Fixtures](2026-04-16-fixtures.md) | How a court item spawns and frees its physical prop as it moves. |
| [Balls on the Court](2026-04-16-balls-on-court.md) | How permanent and temporary balls arrive on the court. |
| [Shipments](2026-04-16-shipments.md) | How catalog orders from the friend's shop arrive on the shipment mat. |
| [The Shop](2026-04-16-shop.md) | How the friend's corner of the court is laid out: table, catalog, shipping counter. |
| [The Tinkerer at Work](2026-04-16-tinkerer-at-work.md) | How the workbench takes items, works at its own pace and returns them. |
| [Gear (design)](2026-05-15-gear-design.md) | What gear is and how it changes the way the character plays. |
| [Gear (narrative)](2026-05-15-gear-narrative.md) | Why gear on the rack carries an effect: each piece is imbued with soul. |
| [Gear (tech)](2026-05-15-gear-tech.md) | How the gear capacity model, drop target and timeout gate are built. |
| [Item Effect Blocks](2026-05-28-item-effect-blocks.md) | What each prototype item does, with its level table, cost and scaling. |
| [Rack State Ownership](2026-05-29-rack-state-ownership.md) | Whether the item manager should be the single owner of rack and inventory state. |

## Effect system

| Spike | The question |
|---|---|
| [Effect System](2026-04-01-effect-system-overview.md) | How all gameplay modifiers came to flow through one system. |
| [Anatomy of an Effect](2026-04-01-effect-system-anatomy.md) | What an effect is made of: trigger, condition and outcome. |
| [Evaluation](2026-04-01-effect-system-evaluation.md) | How an event resolves into an outcome. |
| [Effect System Reference](2026-04-01-effect-system-reference.md) | What the stable vocabulary of types and stat keys was. |
| [Effect System Runtime](2026-04-01-effect-system-runtime.md) | How stats resolve, oscillate and delay at runtime. |
| [Effect System Implementation Record](2026-04-01-effect-system-record.md) | What the prototype implementation built and where it lived. |

## Story and structure

| Spike | The question |
|---|---|
| [The Break Scene](2026-04-06-break-scene.md) | What the player walks through between pre-break and post-break. |
| [Milestones](2026-04-06-milestones.md) | How the protagonist moves through competition classes by qualifying and dueling. |
| [The Two Styles](2026-04-26-two-styles.md) | How Construction and Reality fit together as one game. |
| [Construction](2026-04-26-construction.md) | What shape the first part took: the tournament, the rally and the count. |
| [Reconstruction](2026-04-26-reconstruction.md) | What the arc after the break held: the search, memories and the key. |
| [Reality](2026-04-26-reality.md) | How the second style looks, sounds and is staged. |
| [The Cliff, the Gate, the Postgame](2026-04-26-postgame.md) | How the ending works and what comes after it. |
| [The Break](2026-05-24-the-break.md) | How the rupture between Construction and Reality was shaped. |
| [Times](2026-05-24-times.md) | Which periods the two styles sit in. |
| [Achievements](2026-05-25-achievements.md) | How feats surface in the world's own voice rather than as a menu. |
