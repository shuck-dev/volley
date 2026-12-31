# The Venue

The venue is the single scene the player lives in. The court (play area), the tinkerer's workshop, the ball rack, the gear rack, the shipment mat and any unlocked characters all live in `venue.tscn`. The player interface and the shop table sit on its interface layer. The camera moves within the scene to focus each interaction.

Other 08 docs are details of systems that live inside this venue.

---

## The venue scene

`venue.tscn` (renamed from today's `main.tscn`) is the root.

```
venue.tscn
├── Court                      (play area; paddles, ball, walls)
│   ├── BallRack               (inactive balls; see 08-kit.md)
│   ├── GearRack               (inactive equipment; see 08-kit.md)
│   └── ShipmentMat            (where boxes land; see 08-shipments.md)
├── InterfaceLayer             (CanvasLayer; player interface that ignores the camera)
│   ├── Hud                    (what stays on screen; its own scene)
│   │   ├── KitZone            (ball kit, floating in the bottom-left corner)
│   │   ├── Readouts           (row of boards at the bottom centre)
│   │   │   ├── Scoreboard     (volley count board; hidden until its upgrade is bought)
│   │   │   └── SoulBoard      (soul mote and balance)
│   │   ├── ActionZone         (autoplay button, recruit panel, upgrades button, shop button; floating in the bottom-right corner)
│   │   └── AutoplayTag        (autoplay status tag that rises above Scoreboard, or above Readouts while Scoreboard is hidden)
│   ├── Shop                   (table raised from the bottom edge, just left of ActionZone; hidden until friend unlocked; see docs/shop/INDEX.md)
│   └── UpgradeMenu
├── Workshop                   (see 08-tinkerer.md; hidden until tinkerer unlocked)
│   ├── TinkererCharacter
│   ├── Workbench
│   ├── DoneTray
│   └── DropOffBasket
├── Roles                      (court-fixture markers; see tech/06-roles.md)
├── DevHUD                     (CanvasLayer 128; added at the root by the DevTools autoload in debug builds)
└── Camera                     (single framing for the whole diorama)
```

Everything is reachable at all times by dragging from one area to another. Targets are always visible in the single frame; the player does not move a cursor-avatar.

Some actions require the main character to step off the court (equipping, dequipping). The player calls a timeout to do so; the rally plays out without a defender during the timeout.

---

## Single framing

One camera holds the whole venue as a readable diorama. Every interactive surface is visible at once; the camera does not pan between them.

---

## The court shows only the rally

Nothing but the rally and its world draws on the court. The volley count and the autoplay status read from the interface layer, so the camera never carries them away.

---

## Interface layer

`InterfaceLayer` is a `CanvasLayer` that ignores the camera. It carries the player interface that suits a fixed screen position. Each element goes on this layer or in the world, wherever it suits best. Diegetic stays the aim in both, so an interface element can carry an in-fiction look.

The interface floats bare on the screen. The ball kit sits in the bottom-left corner. The recruit panel, the upgrades button and the shop button sit in the bottom-right corner. The soul balance shows on its own board beside the volley count.

The shop is a drawer. The shop button raises the table from the bottom edge of the screen, standing just left of the buttons, and lowers it again.

The volley count shows on a red pixel-art seven-segment board at one size, scaling with the interface like the soul balance board. Each level of its digits upgrade adds one digit. When a rally passes the largest number it holds, it shows all nines. It sits at the bottom centre for now; the volley count moves onto the court as a fixture later. The autoplay status shows as a tag that rises from it.

---

## Dev HUD

`DevHUD` is a `CanvasLayer` (layer 128) that the `DevTools` autoload adds at the root in debug builds, and it finds the court itself. Screen-space. Only the developer overlay (FPS counter, state inspection, dev-panel toggles) lives here.

Stretch: `canvas_items` with `keep` aspect ratio. Steam Deck and desktop receive the same root scene at their native aspect; the stretch handles letterboxing.

---

## Character unlocks

```gdscript
var unlocked_characters: Array[StringName] = []
```

Persisted. Each character has a key (`&"friend"`, `&"tinkerer"`).

| Character | Trigger | Arrives with |
|---|---|---|
| Friend | First friendship threshold, or scripted early beat | The shop |
| Tinkerer | Later friendship threshold or post-friend beat | The workshop |
| Partners | Existing partner track (see [Partner](../partner/INDEX.md)) | Themselves |

On unlock: arrival animation plays once, the area becomes visible, future loads start with the character already present.

Starting state: empty court with the ball rack, the gear rack, and the shipment mat.

---

## Milestones

Migration redresses `venue.tscn` rather than relocating characters. Shipments and commissions in flight continue ticking through the dressing change.

---

## Two kinds of installed thing

- **Character areas** (workshop; the shop table on the interface layer). Gated by `unlocked_characters`. Hidden until unlock.
- **Item fixtures** (bot dock, jukebox). Gated by court presence of an item with a fixture. Spawned and freed by `FixtureManager` (see `08-fixtures.md`).

---

## Offline catch-up

All wall-clock systems (kit passive friendship, shipments, tinkerer commissions) share a single offline cap constant:

```
offline_cap_seconds: int = 28800   # 8 hours
```

On resume, each system advances by `min(elapsed, offline_cap_seconds)`. Defined once here so future systems use the same value.

---

## Out of scope

- Windowed desktop mode: `SH-51` territory. Desktop is secondary.

---

## Open questions

1. **Visual density** once shop, workshop, bot dock, and partners are all unlocked. Leaning: camera framing tightens on the court during play; periphery rides the edges.

---

## Rough issue outline

Not filing yet.

1. `venue.tscn` rebuild: a court that holds only the rally, with ball rack, gear rack, shipment mat, character-area markers, role markers and camera. The interface sits on the interface layer, and the dev HUD sits beside it.
2. Character unlock system: `unlocked_characters`, arrival beats, show/hide of child scenes.
3. Diorama layout pass.
4. Milestone migration hook.
