# Layout capture

Dev tooling that turns "does this line up" into numbers and images. Nothing here ships: `scripts/dev/*` is excluded from every export.

```sh
# every scenario at 1920x1080 into build/layout-capture
scripts/dev/capture/capture.sh

# chosen scenarios, two sizes, outlines drawn into the images
scripts/dev/capture/capture.sh --out /tmp/shots --scenarios full_bar,shop_open \
    --size 1920x1080 --size 1280x720 --overlay

# answer an alignment question: prints a table and writes layout.<selector>.json
scripts/dev/capture/capture.sh --scenarios full_bar --query Scoreboard --query 'Readouts/*'

# before/after images against a git ref, from a temporary worktree
scripts/dev/capture/capture.sh --compare main
```

Scenarios: `fresh`, `full_bar`, `best_tag`, `autoplay_tag`, `shop_open`. Each size and scenario writes `<out>/<WxH>/<scenario>/` with `full.png`, crops of `InterfaceBar`, `KitZone`, `Scoreboard`, `ActionZone` and `Shop` (a missing or hidden node is listed under `skipped_crops`), and `layout.json`. With `--compare`, captures land in `<out>/before`, `<out>/after` and `<out>/compare`.

A selector matches a node name, a path relative to the venue, or a glob over either, and a path also matches by its tail. Each match reports its rect, its content rect, and for every direct child the gaps to that content rect, its vertical centre offset, and a Label's glyph top and baseline. Measurements are in the 1920x1080 canvas whatever the window size.

The wrapper runs one Godot process per scenario and size under a throwaway `XDG_DATA_HOME`, so the real save is never touched. `LayoutOverlay.attach(host)` draws rects in red, stylebox content rects in green and text boxes in blue.
