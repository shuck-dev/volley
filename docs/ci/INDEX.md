# Continuous integration

The build and delivery pipeline. How assets get to the game, and how the game gets to a player.

| Doc | What it covers |
|---|---|
| [Asset Versioning](asset-versioning.md) | Where binary assets live and how they are split between required and opt in. |
| [LFS Proxy](lfs-proxy.md) | The Cloudflare Worker fronting R2, the auth model, and the preview and release split. |
| [Web Export](../spikes/2026-04-22-web-export-threading.md) | The threaded web build. |
| [Settings](settings.md) | The settings autoload and screen. |
| [Overnight bug bot](bug-bot.md) | The workflow that diagnoses a triaged bug, shows it in the job summary and writes it to Linear on a real run. |
