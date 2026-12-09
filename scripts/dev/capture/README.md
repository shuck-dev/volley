# Layout capture

Dev tooling that turns "does this line up" into numbers and consistent images. Nothing here ships: `scripts/dev/*` is excluded from every export preset.

## Pieces

- `scripts/dev/layout/layout_probe.gd` (`LayoutProbe`): pure static measuring. `snapshot(root)` lists every visible Control with its global rect, minimum size, stylebox content and expand margins, and for a Label the drawn text box, baseline and glyph top. `query(root, selector)` answers per-component questions, and `gaps`, `inset` and `vertical_centre` are the helpers behind it.
- `scripts/dev/layout/layout_overlay.gd` (`LayoutOverlay`): a 1px outline of every rect (red), stylebox content rect (green) and text box (blue). `LayoutOverlay.attach(host)` puts it on canvas layer 100, `detach()` removes it. Nothing adds it unless a caller does.
- `scripts/dev/capture/capture.gd`: the SceneTree entry point. `capture_runner.gd` stages the scenarios.
- `scripts/dev/capture/capture.sh`: runs the capture under Xvfb with a throwaway `XDG_DATA_HOME`, so the real save is never read or written.

## Commands

```sh
# every scenario at 1920x1080 into build/layout-capture
scripts/dev/capture/capture.sh

# chosen scenarios, two sizes, with outlines drawn into the images
scripts/dev/capture/capture.sh --out /tmp/shots --scenarios full_bar,shop_open \
    --size 1920x1080 --size 1280x720 --overlay

# answer an alignment question from the layout, printed and written as JSON
scripts/dev/capture/capture.sh --scenarios full_bar --query Scoreboard --query 'Readouts/*'

# capture a git ref from a temporary worktree and write before/after images side by side
scripts/dev/capture/capture.sh --compare main --scenarios full_bar
```

Without the wrapper:

```sh
godot --path . -s res://scripts/dev/capture/capture.gd -- --out /abs/dir --scenarios fresh,full_bar --overlay
```

`--out` must be absolute when calling Godot directly. The wrapper resolves it for you and runs one Godot process per scenario and size, so autoload state never leaks from one capture into the next.

## Scenarios

| Name | State |
| --- | --- |
| `fresh` | a new save |
| `full_bar` | both readouts owned, two balls in the kit, a recruit offered, a volley count shown |
| `best_tag` | readouts and kit owned, then only the personal best changes |
| `autoplay_tag` | readouts and kit owned, then only autoplay switches on |
| `shop_open` | a new save with the shop table slid out |

Waits are real time (`--settle <seconds>` to the script, 0.6 by default), not frame counts, because frames fly by under Xvfb.

## Output

For each size and scenario, in `<out>/<WxH>/<scenario>/`:

- `full.png`, the whole window.
- `InterfaceBar.png`, `KitZone.png`, `Scoreboard.png`, `ActionZone.png`, `Shop.png`: crops of the named node's real rect plus a 12px margin. A node missing on the branch, or hidden, is skipped and listed under `skipped_crops` in `layout.json`.
- `layout.json`, the `LayoutProbe.snapshot` of the venue.
- `layout.<selector>.json` for each `--query`, with `/` written as `_` and `*` as `star`.

With `--compare <ref>` the ref's captures land in `<out>/before`, the working tree's in `<out>/after`, and the side-by-side images in `<out>/compare`. The temporary worktree is removed afterwards.

## Queries

A selector matches a node name, a path relative to the venue, or a glob over either: `Scoreboard`, `InterfaceBar/Row/*`, `*Button`. A path also matches by its tail, so `Row/*` finds `InterfaceLayer/InterfaceBar/Row/KitZone`.

Each match reports its rect, its content rect (the rect less the stylebox content margins), and for every direct child the gaps to that content rect, the vertical offset of its centre from the content centre, and for a Label the glyph top and baseline. "Is the content vertically centred" reads as two numbers: the top and bottom gaps.

Measurements are in the 1920x1080 canvas, whatever the window size. Crops and images are in window pixels.
