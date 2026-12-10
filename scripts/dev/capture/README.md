# Layout capture

Dev tooling that turns "does this line up" into numbers and images. It never ships: `scripts/dev/*` is excluded from every export.

```sh
scripts/dev/capture/capture.sh                          # every scenario at 1920x1080 into build/layout-capture
scripts/dev/capture/capture.sh --out /tmp/shots --scenarios full_bar,shop_open \
    --size 1920x1080 --size 1280x720 --overlay          # outlines drawn into the images
scripts/dev/capture/capture.sh --scenarios full_bar --query Scoreboard --query 'Readouts/*'
scripts/dev/capture/capture.sh --compare main           # before/after against a git ref
```

Scenarios: `fresh`, `full_bar`, `best_tag`, `autoplay_tag`, `shop_open`, `feeder_dial`, `feeder_spark`, `feeder_reach`. Each size and scenario writes `<out>/<WxH>/<scenario>/` with `full.png`, crops of `InterfaceBar`, `KitZone`, `Scoreboard`, `ActionZone` and `Shop` (a missing or hidden node goes under `skipped_crops`), and `layout.json`. `--compare` writes `<out>/before`, `<out>/after` and `<out>/compare`.

A selector matches a node name, a path relative to the venue, or a glob over either, and a path also matches by its tail. Each match reports its rect, content rect, and per direct child the gaps to the content rect, vertical centre offset, and a Label's glyph top and baseline. Measurements are in the 1920x1080 canvas whatever the window size.

The runner swaps the save onto in-memory storage and never overwrites or clears the real save, though autoload startup can still re-save it before the swap. Only the wrapper, with its throwaway `XDG_DATA_HOME`, leaves it fully untouched. `LayoutOverlay.attach(host)` draws rects in red, stylebox content rects in green and text boxes in blue.
