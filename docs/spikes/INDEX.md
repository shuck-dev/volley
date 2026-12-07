# Spikes

Working notes: designs being prototyped, and decision records. Each one is a question: still open while the prototype answers it, or settled with what was chosen.

A spike is reference work: it stands on its own and is read on its own terms. Pages in the main wiki state their settled design without pointing here, so nothing in the wiki depends on reading a spike first. Come here when you want to know why a thing is the way it is, or what is being tried.

## Decisions and investigations

| Spike | The question |
|---|---|
| [Player Upgrades](player-upgrades.md) | Being prototyped: how the player spends soul to get better at the rally. |
| [Automation Loop](automation-loop.md) | Being prototyped: how the player hands the serve and the fetch over to the court. |
| [Ball State Ownership](ball-state-ownership.md) | Who owns a ball's placement, and what the ball's own state machine is left holding. |
| [Equip Loop Regime](equip-loop-regime.md) | What happens when an item is released somewhere that is not a container. The home and loose model. |
| [Paddle Animation Collision](paddle-animation-collision.md) | Whether animation drives collision. One fixed collider, the sprite animates over it. |
| [Paddle Sprite Sizing](paddle-sprite-sizing.md) | Splitting how big the paddle looks from how big it plays. |
| [Racket Position Per State](racket-position-per-state.md) | Where the racket sits during the low swing. |
| [Surface Physics Ownership](surface-physics-ownership.md) | Which resource owns rest roll damping. |
| [Web Export Threading](web-export-threading.md) | Shipping the threaded web build. |
| [Web Lag RCA](web-lag-rca.md) | Why the web build stuttered. |

## Prototype plans

| Spike | The question |
|---|---|
| [Prototype Design](pong-prototype.md) | What the first idle pong prototype had to be: two paddles, a rally count, no win condition. |
| [HUD Pass](hud-pass.md) | How the volley count and personal best reached the screen. |
| [Ball Scaling](ball-scaling.md) | How the ball speeds up through a streak so the rally gets harder the longer it runs. |
| [Idle Play](idle-play.md) | How the game plays itself on the desktop and rewards time away. |
| [Idle Progression](idle-progression.md) | How friendship is earned, spent on upgrades and saved across sessions. |
| [Progression Manager](progression-manager.md) | How milestone checks gather into one system that unlocks features as conditions are met. |
| [Upgrade Shop](upgrade-shop.md) | How the shop rotates items so the right ones appear at the right moments. |
| [Upgrade Mechanics](upgrade-shop-mechanics.md) | How attribute upgrades gave way to items with a narrative identity. |
| [Shop Drag and Drop](shop-drag-drop.md) | How the player moves items from the friend's things into a box to take them. |
| [Item UI](item-ui.md) | How items are presented and moved by hand in the interface. |
| [Minified Paddle](minified-paddle.md) | How small the paddle can get, and what the player sees at its smallest. |
| [Bark System](bark-system.md) | Whether partners should surface short unprompted lines during play. Deferred. |
| [Partner Upgrade Strategy](partner-upgrade-strategy.md) | How partners scale with the player so none becomes a bottleneck or obsolete. |

## Items, the kit and the court

| Spike | The question |
|---|---|
| [Items, the Court, and the Kit](items-court-kit.md) | How every owned thing became an item, and what the kit holds. |
| [ItemManager](item-manager.md) | What data model and runtime sit behind items, roles, fixtures and the kit. |
| [Item Roles](item-roles.md) | How a role decides where an item goes, who owns its prop and how it moves. |
| [Item Effect Blocks](item-effect-blocks.md) | What each prototype item does, with its level table, cost and scaling. |
| [The Kit](kit.md) | Where inactive items sit and what passive friendship they earn there. |
| [Fixtures](fixtures.md) | How a court item spawns and frees its physical prop as it moves. |
| [Balls on the Court](balls-on-court.md) | How permanent and temporary balls arrive on the court. |
| [Shipments](shipments.md) | How catalog orders from the friend's shop arrive on the shipment mat. |
| [The Shop](shop.md) | How the friend's corner of the court is laid out: table, catalog, shipping counter. |
| [The Tinkerer at Work](tinkerer-at-work.md) | How the workbench takes items, works at its own pace and returns them. |
| [Gear (design)](gear-design.md) | What gear is and how it changes the way the character plays. |
| [Gear (narrative)](gear-narrative.md) | Why gear on the rack carries an effect: each piece is imbued with soul. |
| [Gear (tech)](gear-tech.md) | How the gear capacity model, drop target and timeout gate are built. |
| [Rack State Ownership](rack-state-ownership.md) | Whether the item manager should be the single owner of rack and inventory state. |

## Effect system

| Spike | The question |
|---|---|
| [Effect System](effect-system-overview.md) | How all gameplay modifiers came to flow through one system. |
| [Anatomy of an Effect](effect-system-anatomy.md) | What an effect is made of: trigger, condition and outcome. |
| [Evaluation](effect-system-evaluation.md) | How an event resolves into an outcome. |
| [Effect System Reference](effect-system-reference.md) | What the stable vocabulary of types and stat keys was. |
| [Effect System Runtime](effect-system-runtime.md) | How stats resolve, oscillate and delay at runtime. |
| [Effect System Implementation Record](effect-system-record.md) | What the prototype implementation built and where it lived. |

## Story and structure

| Spike | The question |
|---|---|
| [The Two Styles](two-styles.md) | How Construction and Reality fit together as one game. |
| [Construction](construction.md) | What shape the first part took: the tournament, the rally and the count. |
| [Reconstruction](reconstruction.md) | What the arc after the break held: the search, memories and the key. |
| [Reality](reality.md) | How the second style looks, sounds and is staged. |
| [The Cliff, the Gate, the Postgame](postgame.md) | How the ending works and what comes after it. |
| [The Break](the-break.md) | How the rupture between Construction and Reality was shaped. |
| [The Break Scene](break-scene.md) | What the player walks through between pre-break and post-break. |
| [Milestones](milestones.md) | How the protagonist moves through competition classes by qualifying and dueling. |
| [Achievements](achievements.md) | How feats surface in the world's own voice rather than as a menu. |
| [Times](times.md) | Which periods the two styles sit in. |
