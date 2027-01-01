# Layout capture

Dev tooling that turns "does this line up" into numbers and images. It never ships: `scripts/dev/*` is excluded from every export.

```sh
scripts/dev/capture/capture.sh                          # every scenario at 1920x1080 into build/layout-capture
scripts/dev/capture/capture.sh --out /tmp/shots --scenarios full_hud,shop_open \
    --size 1920x1080 --size 1280x720 --overlay          # outlines drawn into the images
scripts/dev/capture/capture.sh --scenarios full_hud --query Scoreboard --query 'Readouts/*'
scripts/dev/capture/capture.sh --compare main           # before/after against a git ref
scripts/dev/capture/capture.sh --out build/layout-capture/<branch> --scenarios shop_open \
    --frames 12 --frame-seconds 0.04 --crop 1200,600,400,300 --zoom 3   # an animation
```

Captures for a PR go to `build/layout-capture/<branch>`.

Scenarios: `fresh`, `full_hud`, `best_hover`, `best_beaten`, `halos`, `return_tag`, `shop_open`, `settings_open`, `feeder_dial`, `feeder_countdown`, `feeder_spark`, `feeder_reach`, `feeder_hopper`, `feeder_hopper_full`. Opt-in scenarios, named with `--scenarios`: `upgrade_over_shop`, `upgrade_hover_card` (meant for small window sizes such as 960x540 and 1280x720), `shop_long_price`, `refund_motes`, `halos_switching` (both halos going on, then off), `burst_with_sam_moving` and `dog_catch` (the fetcher dog going after a missed ball), all four meant for `--frames`, and `feeder_holding` (the feeder's lamp lit while Sam is full). Each size and scenario writes `<out>/<WxH>/<scenario>/` with `full.png`, crops of `KitZone`, `Scoreboard`, `ActionZone` and `Shop` (a missing or hidden node goes under `skipped_crops`), and `layout.json`. `--compare` writes `<out>/before`, `<out>/after` and `<out>/compare`.

A selector matches a node name, a path relative to the venue, or a glob over either, and a path also matches by its tail. Each match reports its rect, content rect, and per direct child the gaps to the content rect, vertical centre offset, and a Label's glyph top and baseline. Measurements are in the 1920x1080 canvas whatever the window size.

The runner swaps the save onto in-memory storage and never overwrites or clears the real save, though autoload startup can still re-save it before the swap. Only the wrapper, with its throwaway `XDG_DATA_HOME`, leaves it fully untouched. `LayoutOverlay.attach(host)` draws rects in red, stylebox content rects in green and text boxes in blue.

## Animation

`--frames N` (default 1, one still) films N frames, `--frame-seconds S` apart (default 0.04). Each scenario directory gains `frames/frame_000.png` onward, where frame 0 is also `full.png`, plus `animation.gif` (looping) and `contact_sheet.png` (a grid, each frame labelled with its index and time offset such as `03 · 0.12s`). Both follow the times the runner measured for each frame, kept in `frames/times.txt`, since a frame can take longer than `S` to render. The assembly needs ImageMagick.

With `N > 1` the settle wait after the scenario's trigger is skipped, so frame 0 is the instant after the trigger and a short animation such as the shop sliding in is not over before the first frame.

`--crop x,y,w,h` (screen pixels) crops every frame for the GIF and the contact sheet, and `--zoom K` (a whole number) upscales them with nearest-neighbour so a small effect reads. The files under `frames/` stay uncropped. Both apply only when filming (`--frames` above 1), and a bad value or a missing `magick` stops the run before Godot starts.
